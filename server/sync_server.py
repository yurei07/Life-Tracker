#!/usr/bin/env python3
"""Сервер синхронизации Life Tracker.

Записи (привычки, задачи, заметки) лежат в SQLite на диске сервера.
Фото заметок лежат файлами в каталоге media. Конфликты решаются по времени
изменения (last-write-wins), удаления передаются метками deleted.
Работает только на стандартной библиотеке Python.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import secrets
import sqlite3
import threading
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse

TABLES = frozenset({"habits", "habit_logs", "habit_subtasks", "habit_slots", "tasks", "notes", "calendar_events", "goals", "task_subtasks", "day_entries"})
MAX_BODY_BYTES = 5 * 1024 * 1024
MAX_MEDIA_BYTES = 15 * 1024 * 1024
MAX_CHANGES_PER_REQUEST = 5000
APK_NAME = re.compile(r"[A-Za-z0-9._-]+\.apk")
MEDIA_ID = re.compile(r"[A-Za-z0-9-]{8,64}")
MEDIA_EXTENSIONS = {"image/jpeg": "jpg", "image/png": "png", "image/webp": "webp", "image/gif": "gif"}
MEDIA_TYPES = {ext: mime for mime, ext in MEDIA_EXTENSIONS.items()}

INDEX_HTML = """<!doctype html>
<html lang="ru"><meta charset="utf-8"><title>Life Tracker</title>
<body style="font-family:sans-serif;background:#000;color:#e8d8ff;padding:24px">
<h1>Life Tracker</h1>
<p><a style="color:#b58fff" href="/downloads/life-tracker.apk">Скачать APK для Android</a></p>
<p>Сервер синхронизации работает. Адрес и токен вводятся в приложении: Настройки → Синхронизация.</p>
</body></html>"""


class Store:
    def __init__(self, path: Path) -> None:
        self._lock = threading.Lock()
        self._db = sqlite3.connect(path, check_same_thread=False, isolation_level=None)
        self._db.execute("PRAGMA journal_mode=WAL")
        self._db.execute(
            """CREATE TABLE IF NOT EXISTS records (
                tbl TEXT NOT NULL,
                id TEXT NOT NULL,
                changed_at INTEGER NOT NULL,
                deleted INTEGER NOT NULL,
                data TEXT NOT NULL,
                seq INTEGER NOT NULL,
                PRIMARY KEY (tbl, id)
            )"""
        )
        self._db.execute("CREATE INDEX IF NOT EXISTS records_seq ON records (seq)")
        self._db.execute(
            "CREATE TABLE IF NOT EXISTS meta (key TEXT PRIMARY KEY, value INTEGER NOT NULL)"
        )
        self._db.execute("INSERT OR IGNORE INTO meta (key, value) VALUES ('seq', 0)")

    def apply(self, changes: list[dict]) -> None:
        with self._lock:
            self._db.execute("BEGIN IMMEDIATE")
            try:
                for change in changes:
                    row = self._db.execute(
                        "SELECT changed_at FROM records WHERE tbl = ? AND id = ?",
                        (change["table"], change["id"]),
                    ).fetchone()
                    if row is not None and row[0] >= change["changedAt"]:
                        continue
                    self._db.execute("UPDATE meta SET value = value + 1 WHERE key = 'seq'")
                    seq = self._db.execute(
                        "SELECT value FROM meta WHERE key = 'seq'"
                    ).fetchone()[0]
                    self._db.execute(
                        """INSERT OR REPLACE INTO records
                           (tbl, id, changed_at, deleted, data, seq)
                           VALUES (?, ?, ?, ?, ?, ?)""",
                        (
                            change["table"],
                            change["id"],
                            change["changedAt"],
                            int(change["deleted"]),
                            json.dumps(change["data"], ensure_ascii=False),
                            seq,
                        ),
                    )
                self._db.execute("COMMIT")
            except Exception:
                self._db.execute("ROLLBACK")
                raise

    def changes_since(self, cursor: int) -> tuple[int, list[dict]]:
        with self._lock:
            rows = self._db.execute(
                "SELECT tbl, id, changed_at, deleted, data, seq FROM records "
                "WHERE seq > ? ORDER BY seq",
                (cursor,),
            ).fetchall()
            current = self._db.execute("SELECT value FROM meta WHERE key = 'seq'").fetchone()[0]
        changes = [
            {
                "table": tbl,
                "id": record_id,
                "changedAt": changed_at,
                "deleted": bool(deleted),
                "data": json.loads(data),
                "seq": seq,
            }
            for tbl, record_id, changed_at, deleted, data, seq in rows
        ]
        return current, changes


def parse_changes(raw: object) -> list[dict]:
    if not isinstance(raw, list) or len(raw) > MAX_CHANGES_PER_REQUEST:
        raise ValueError("changes")
    parsed = []
    for item in raw:
        if not isinstance(item, dict):
            raise ValueError("change")
        table = item.get("table")
        record_id = item.get("id")
        changed_at = item.get("changedAt")
        data = item.get("data", {})
        if table not in TABLES:
            raise ValueError("table")
        if not isinstance(record_id, str) or not 0 < len(record_id) <= 200:
            raise ValueError("id")
        if not isinstance(changed_at, int) or isinstance(changed_at, bool) or changed_at < 0:
            raise ValueError("changedAt")
        if not isinstance(data, dict):
            raise ValueError("data")
        parsed.append(
            {
                "table": table,
                "id": record_id,
                "changedAt": changed_at,
                "deleted": bool(item.get("deleted", False)),
                "data": data,
            }
        )
    return parsed


class SyncHandler(BaseHTTPRequestHandler):
    server_version = "LifeTrackerSync/1.1"
    store: Store
    token: str
    downloads: Path
    media_dir: Path

    def log_message(self, format: str, *args: object) -> None:
        return

    def do_GET(self) -> None:
        path = urlparse(self.path).path
        if path in ("/", "/index.html"):
            self._send(HTTPStatus.OK, INDEX_HTML.encode("utf-8"), "text/html; charset=utf-8")
        elif path == "/api/health":
            self._send_json(HTTPStatus.OK, {"ok": True})
        elif path.startswith("/api/media/"):
            self._get_media(path[len("/api/media/"):])
        elif path.startswith("/downloads/"):
            self._send_download(path[len("/downloads/"):])
        else:
            self._send_json(HTTPStatus.NOT_FOUND, {"error": "not_found"})

    def do_POST(self) -> None:
        path = urlparse(self.path).path
        if path.startswith("/api/media/"):
            self._put_media(path[len("/api/media/"):])
            return
        if path != "/api/sync":
            self._send_json(HTTPStatus.NOT_FOUND, {"error": "not_found"})
            return
        if not self._is_authorized():
            self._send_json(HTTPStatus.UNAUTHORIZED, {"error": "unauthorized"})
            return
        length = self._content_length()
        if length is None or length > MAX_BODY_BYTES:
            self._send_json(HTTPStatus.REQUEST_ENTITY_TOO_LARGE, {"error": "body_too_large"})
            return
        try:
            body = json.loads(self.rfile.read(length) or b"{}")
            cursor = body.get("cursor", 0)
            if not isinstance(cursor, int) or isinstance(cursor, bool) or cursor < 0:
                raise ValueError("cursor")
            changes = parse_changes(body.get("changes", []))
        except (ValueError, AttributeError):
            self._send_json(HTTPStatus.BAD_REQUEST, {"error": "bad_request"})
            return
        self.store.apply(changes)
        current, outgoing = self.store.changes_since(cursor)
        self._send_json(HTTPStatus.OK, {"cursor": current, "changes": outgoing})

    def do_DELETE(self) -> None:
        path = urlparse(self.path).path
        if not path.startswith("/api/media/"):
            self._send_json(HTTPStatus.NOT_FOUND, {"error": "not_found"})
            return
        if not self._is_authorized():
            self._send_json(HTTPStatus.UNAUTHORIZED, {"error": "unauthorized"})
            return
        media_id = path[len("/api/media/"):]
        if not MEDIA_ID.fullmatch(media_id):
            self._send_json(HTTPStatus.BAD_REQUEST, {"error": "bad_id"})
            return
        for old in self.media_dir.glob(f"{media_id}.*"):
            old.unlink()
        self._send_json(HTTPStatus.OK, {"ok": True, "id": media_id})

    def _get_media(self, media_id: str) -> None:
        if not self._is_authorized():
            self._send_json(HTTPStatus.UNAUTHORIZED, {"error": "unauthorized"})
            return
        found = self._find_media(media_id)
        if found is None:
            self._send_json(HTTPStatus.NOT_FOUND, {"error": "not_found"})
            return
        self._send(HTTPStatus.OK, found.read_bytes(), MEDIA_TYPES[found.suffix[1:]])

    def _put_media(self, media_id: str) -> None:
        if not self._is_authorized():
            self._send_json(HTTPStatus.UNAUTHORIZED, {"error": "unauthorized"})
            return
        if not MEDIA_ID.fullmatch(media_id):
            self._send_json(HTTPStatus.BAD_REQUEST, {"error": "bad_id"})
            return
        mime = self.headers.get("Content-Type", "").split(";")[0].strip().lower()
        ext = MEDIA_EXTENSIONS.get(mime)
        if ext is None:
            self._send_json(HTTPStatus.UNSUPPORTED_MEDIA_TYPE, {"error": "unsupported_type"})
            return
        length = self._content_length()
        if length is None or length == 0 or length > MAX_MEDIA_BYTES:
            self._send_json(HTTPStatus.REQUEST_ENTITY_TOO_LARGE, {"error": "bad_size"})
            return
        data = self.rfile.read(length)
        for old in self.media_dir.glob(f"{media_id}.*"):
            old.unlink()
        temp = self.media_dir / f"{media_id}.{ext}.part"
        temp.write_bytes(data)
        os.replace(temp, self.media_dir / f"{media_id}.{ext}")
        self._send_json(HTTPStatus.OK, {"ok": True, "id": media_id})

    def _find_media(self, media_id: str) -> Path | None:
        if not MEDIA_ID.fullmatch(media_id):
            return None
        matches = [
            path
            for path in sorted(self.media_dir.glob(f"{media_id}.*"))
            if path.suffix[1:] in MEDIA_TYPES
        ]
        return matches[0] if matches else None

    def _content_length(self) -> int | None:
        try:
            length = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            return None
        return length if length >= 0 else None

    def _is_authorized(self) -> bool:
        header = self.headers.get("Authorization", "")
        return header.startswith("Bearer ") and secrets.compare_digest(header[7:], self.token)

    def _send_download(self, name: str) -> None:
        file_path = self.downloads / name
        if not APK_NAME.fullmatch(name) or not file_path.is_file():
            self._send_json(HTTPStatus.NOT_FOUND, {"error": "not_found"})
            return
        self._send(
            HTTPStatus.OK,
            file_path.read_bytes(),
            "application/vnd.android.package-archive",
            filename=name,
        )

    def _send_json(self, status: HTTPStatus, payload: dict) -> None:
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self._send(status, body, "application/json; charset=utf-8")

    def _send(
        self,
        status: HTTPStatus,
        body: bytes,
        content_type: str,
        filename: str | None = None,
    ) -> None:
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        if filename:
            self.send_header("Content-Disposition", f'attachment; filename="{filename}"')
        self.end_headers()
        self.wfile.write(body)


def main() -> None:
    parser = argparse.ArgumentParser(description="Сервер синхронизации Life Tracker")
    parser.add_argument("--host", default="0.0.0.0")
    parser.add_argument("--port", type=int, default=8787)
    parser.add_argument("--data-dir", type=Path, default=Path("/home/server/life-tracker-data"))
    parser.add_argument("--media-dir", type=Path, default=None, help="папка для фото заметок")
    parser.add_argument("--init", action="store_true", help="создать токен и выйти")
    args = parser.parse_args()

    data_dir: Path = args.data_dir
    media_dir: Path = args.media_dir or data_dir / "media"
    (data_dir / "downloads").mkdir(parents=True, exist_ok=True)
    media_dir.mkdir(parents=True, exist_ok=True)
    token_file = data_dir / "token"

    if args.init:
        if token_file.exists():
            raise SystemExit(f"Токен уже существует: {token_file}")
        token = secrets.token_urlsafe(32)
        fd = os.open(token_file, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            handle.write(token + "\n")
        print(f"Токен сохранён в {token_file} (права 600)")
        return

    if not token_file.exists():
        raise SystemExit("Токена нет. Сначала запусти с --init.")
    token = token_file.read_text(encoding="utf-8").strip()

    class Handler(SyncHandler):
        pass

    Handler.store = Store(data_dir / "sync.sqlite")
    Handler.token = token
    Handler.downloads = data_dir / "downloads"
    Handler.media_dir = media_dir

    server = ThreadingHTTPServer((args.host, args.port), Handler)
    print(
        f"Life Tracker sync: {args.host}:{args.port}, данные: {data_dir}, медиа: {media_dir}",
        flush=True,
    )
    server.serve_forever()


if __name__ == "__main__":
    main()
