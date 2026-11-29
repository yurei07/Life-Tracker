#!/usr/bin/env bash
# Бэкап синк-базы и медиа Life Tracker.
# WAL-режим SQLite: копировать файл напрямую нельзя, нужен .backup.
# Раскладывает бэкапы по дням месяца (ротация 31 день).

set -euo pipefail

DATA_DIR="${LT_DATA_DIR:-/home/server/life-tracker-data}"
BACKUP_DIR="${LT_BACKUP_DIR:-/home/server/life-tracker-backups}"
KEEP_DAYS=31

DB="$DATA_DIR/sync.sqlite"
MEDIA="$DATA_DIR/media"

mkdir -p "$BACKUP_DIR/media"

stamp="$(date +%d)"
sqlite3 "$DB" ".backup '$BACKUP_DIR/sync-$stamp.sqlite'"
chmod 600 "$BACKUP_DIR/sync-$stamp.sqlite"

# Ротация: удалить бэкапы старше KEEP_DAYS дней
find "$BACKUP_DIR" -name 'sync-*.sqlite' -mtime +$KEEP_DAYS -delete

rsync -a --delete "$MEDIA/" "$BACKUP_DIR/media/"

echo "Бэкап готов: $BACKUP_DIR/sync-$stamp.sqlite ($(du -h "$BACKUP_DIR/sync-$stamp.sqlite" | cut -f1))"
