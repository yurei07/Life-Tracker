{
  description = "Life Tracker — habits, tasks, goals and notes with an XP progression and a relations graph (Flutter, Linux)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };

      flutterVersion = "3.50.1";

      # Распакованный Flutter SDK — тот же релиз, что и CI.
      flutterSdk = pkgs.stdenv.mkDerivation {
        pname = "flutter-sdk";
        version = flutterVersion;
        src = pkgs.fetchurl {
          url =
            "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${flutterVersion}-stable.tar.xz";
          hash = "sha256:StF/yEYvvO8roZ/0p4wKFrcUf94a3YV44mfqYs25Jng=";
        };
        dontConfigure = true;
        dontBuild = true;
        installPhase = ''
          mkdir -p $out
          cd ..
          cp -r flutter/* $out/
          cp -r flutter/.git $out/
          cp -r flutter/.[!.]* $out/ 2>/dev/null || true
          chmod -R u+w $out
        '';
      };

      # Рабочая копия SDK с шимами вместо bootstrap-логики: app-jit
      # снапшоты flutter-инструментов не запускаются в песочнице nix,
      # а обычный JIT (dart run) — работает.
      prepareSdk = ''
        export HOME=$PWD/home
        mkdir -p "$HOME"
        cp -r "${flutterSdk}" "$PWD/flutter-sdk"
        chmod -R u+w "$PWD/flutter-sdk"
        interp="$(cat ${pkgs.stdenv.cc}/nix-support/dynamic-linker)"
        # Все нативные бинарники Google требуют системный интерпретатор:
        # dart-лаунчер перезапускает dartvm, impellerc компилирует шейдеры,
        # gen_snapshot собирает нативную часть. Патчим каждый ELF с
        # интерпретатором (print-interpreter отсекает скрипты и .so).
        find "$PWD/flutter-sdk/bin/cache" \
          -type f -perm -0100 | while read -r f; do
          if patchelf --print-interpreter "$f" >/dev/null 2>&1; then
            patchelf --set-interpreter "$interp" "$f" || true
          fi
        done

        cat > "$PWD/flutter-sdk/bin/flutter" <<SHIM
#!/bin/sh
set -e
DIR="\$(cd "\$(dirname "\$0")" && pwd -P)"
export FLUTTER_ROOT="\$(cd "\$DIR/.." && pwd -P)"
exec "\$FLUTTER_ROOT/bin/cache/dart-sdk/bin/dart" \
  --packages="\$FLUTTER_ROOT/packages/flutter_tools/.dart_tool/package_config.json" \
  run "\$FLUTTER_ROOT/packages/flutter_tools/bin/flutter_tools.dart" "\$@"
SHIM
        chmod +x "$PWD/flutter-sdk/bin/flutter"

        cat > "$PWD/flutter-sdk/bin/dart" <<SHIM
#!/bin/sh
set -e
DIR="\$(cd "\$(dirname "\$0")" && pwd -P)"
exec "\$DIR/cache/dart-sdk/bin/dart" "\$@"
SHIM
        chmod +x "$PWD/flutter-sdk/bin/dart"

        export PATH="$PWD/flutter-sdk/bin:$PATH"
        git config --global --add safe.directory "$PWD/flutter-sdk"
        export PUB_CACHE="$PWD/pub-cache"
        export XDG_CACHE_HOME="$PWD/cache"
        mkdir -p "$PUB_CACHE" "$XDG_CACHE_HOME"
      '';

      # Публикации из pubspec.lock и зависимости flutter-инструментов
      # фиксируются в отдельном выводе (сеть доступна только здесь);
      # сама сборка идёт офлайн. Абсолютные пути в package_config
      # совпадают, потому что обе деривации собираются в /build/source.
      pubDeps = pkgs.stdenv.mkDerivation {
        name = "life-tracker-pub-deps";
        src = self;
        # fixup-фаза перезаписывает шебанги скриптов из пакетов на
        # nix-пути — для фиксированного вывода это запрещено.
        dontFixup = true;
        nativeBuildInputs = [ pkgs.git pkgs.patchelf pkgs.which ];
        buildPhase = ''
          ${prepareSdk}
          (cd "$PWD/flutter-sdk/packages/flutter_tools" && dart pub get)
          cp -r "$src" ./src
          chmod -R u+w ./src
          (cd ./src && flutter pub get)
        '';
        installPhase = ''
          # Временные каталоги pub недетерминированы — убираем их,
          # чтобы вывод можно было зафиксировать хэшем.
          rm -rf "$PUB_CACHE/_temp" "$PUB_CACHE/.git" || true
          # Кэш версий pub.dev содержит _fetchedAt с текущим временем —
          # он не нужен офлайн-сборке и ломает фиксированный хэш.
          rm -rf "$PUB_CACHE/hosted"/*/.cache || true
          mkdir -p "$out/tool-dart-tool"
          cp -r "$PUB_CACHE/." "$out/pub-cache/"
          cp -r "$PWD/flutter-sdk/packages/flutter_tools/.dart_tool/." \
            "$out/tool-dart-tool/"
        '';
        outputHashMode = "recursive";
        outputHash = "sha256-Bmiu4XFc9ekyqVgiLXcygqNlM3TSTI5Qyw29u+gcY+o=";
      };

      # Официальная амальгамация SQLite для офлайн-компиляции
      # (pub.dev-пакет sqlite3 по умолчанию качает бинарники с GitHub).
      sqliteAmalgamation = pkgs.fetchurl {
        url = "https://sqlite.org/2026/sqlite-amalgamation-3540000.zip";
        hash = "sha256-aOkTsP6OxrTl85HFlKKIcohOgNbNBCoeUMlXvka1qk0=";
      };

      # Транзитивные .so libflutter_linux_gtk.so разрешаются линковщиком
      # только через rpath-link. Библиотеки nix-пакетов живут в разных
      # выходах (.out, .lib, .dev) — берём /lib из каждого выхода.
      allLibDirs = pkgs.lib.concatMap (p:
        pkgs.lib.filter (d: builtins.pathExists d) (
          map (out: "${builtins.getAttr out p}/lib") p.outputs
        )
      ) gtkDeps;
      # Кандидаты в rpath: только реально существующие каталоги.
      storeRpath = pkgs.lib.concatStringsSep ":" allLibDirs;
      runnerLinkFlags = pkgs.lib.concatStringsSep " " (
        map (d: "-L${d} -Wl,-rpath,${d}") allLibDirs
      );

      gtkDeps = with pkgs; [
        stdenv.cc.cc.lib
        zlib
        gtk3
        glib
        cairo
        pango
        gdk-pixbuf
        libepoxy
        atk
        harfbuzz
        fontconfig
        freetype
        sysprof
        libxkbcommon
        wayland
        libX11
        libXext
        libXi
        libXrandr
        libXcursor
        libXfixes
        libXcomposite
        libXdamage
        libxinerama
      ];

      life-tracker = pkgs.stdenv.mkDerivation (finalAttrs: {
        pname = "life-tracker";
        version = "0.13.0";
        src = self;

        nativeBuildInputs = with pkgs; [
          cmake
          ninja
          pkg-config
          git
          patchelf
          which
          clang
          unzip
          makeShellWrapper
          wrapGAppsHook3
        ];
        buildInputs = gtkDeps;

        dontConfigure = true;

        preBuild = ''
          # GTK держит часть зависимостей (X11 и др.) в Requires.private —
          # pkg-config их не отдаёт, добавляем руками.
          export CXXFLAGS="$CXXFLAGS $(pkg-config --cflags \
            x11 xext xi xrandr xcursor xfixes xcomposite xdamage xinerama \
            xkbcommon epoxy fontconfig freetype2 \
            wayland-client wayland-cursor wayland-egl)"
        '';

        # libflutter_linux_gtk.so тянет epoxy/wayland/fontconfig как
        # приватные зависимости — путей для поиска линковщику мало.
        NIX_LDFLAGS = pkgs.lib.concatStringsSep " " (
          map (d: "-L${d}") allLibDirs
        );

        buildPhase = ''
          ${prepareSdk}
          cp -r "${pubDeps}/pub-cache/." "$PUB_CACHE"
          chmod -R u+w "$PUB_CACHE"
          mkdir -p "$PWD/flutter-sdk/packages/flutter_tools/.dart_tool"
          cp -r "${pubDeps}/tool-dart-tool/." \
            "$PWD/flutter-sdk/packages/flutter_tools/.dart_tool/"

          cp -r "$src" ./src
          chmod -R u+w ./src
          cd ./src

          # sqlite3 из pub.dev по умолчанию скачивает прекомпилированные
          # библиотеки с GitHub — в офлайн-сборке это невозможно. Хук
          # поддерживает компиляцию из локального исходника: подкладываем
          # официальную амальгамацию.
          ${pkgs.unzip}/bin/unzip -o -j "${sqliteAmalgamation}" \
            "*/sqlite3.c" -d .
          printf '\nhooks:\n  user_defines:\n    sqlite3:\n      source: source\n      path: sqlite3.c\n' \
            >> pubspec.yaml

          printf '\nmessage(STATUS "life-tracker nix rpath")\nset(CMAKE_SKIP_BUILD_RPATH ON)\ntarget_link_options(life_tracker PRIVATE ${runnerLinkFlags})\n' \
            >> linux/CMakeLists.txt

          flutter pub get --offline
          flutter build linux --release
        '';

        installPhase = ''
          bundle=build/linux/x64/release/bundle
          # CMake оставляет build-rpath. Ставим чистый rpath: свои
          # библиотеки через $ORIGIN, системные — из nix store.
          find "$bundle/lib" -name '*.so' -exec \
            patchelf --set-rpath '$ORIGIN:${storeRpath}' {} \; || true
          patchelf --set-rpath '$ORIGIN/lib:${storeRpath}' \
            "$bundle/life_tracker" || true
          mkdir -p $out/share/life-tracker $out/bin

          cp -r "$bundle/data" "$bundle/lib" $out/share/life-tracker/
          # Имя бинарного файла задаёт XDG-каталог данных
          # (~/.local/share/life-tracker), поэтому переименовываем.
          cp "$bundle/life_tracker" $out/share/life-tracker/life-tracker
          chmod +x $out/share/life-tracker/life-tracker

          makeShellWrapper $out/share/life-tracker/life-tracker \
            $out/bin/life-tracker

          install -Dm644 "${./packaging/life-tracker.desktop}" \
            "$out/share/applications/life-tracker.desktop"
          install -Dm644 "${./packaging/life-tracker.svg}" \
            "$out/share/icons/hicolor/scalable/apps/life-tracker.svg"
        '';
      });
    in
    {
      packages.${system} = {
        default = life-tracker;
        inherit life-tracker;
      };

      apps.${system}.default = {
        type = "app";
        program = "${life-tracker}/bin/life-tracker";
      };
    };
}
