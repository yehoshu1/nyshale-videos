#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Build a self-contained AppImage of Nyshale Videos.
#
# Builds the Release binary (unless SKIP_BUILD=1 and BUILD_DIR holds it),
# bundles the Qt 6 libraries, QML modules, Qt plugins, libmpv/FFmpeg and
# their shared library dependencies, adds an AppRun launcher, desktop entry
# and the app logo, then packs it with appimagetool.
#
# Run on Debian 13/Ubuntu with the Qt 6 dev packages, libmpv-dev, zlib1g-dev,
# cmake, ninja, pkg-config, patchelf? (not needed), squashfs-tools?, curl,
# and the runtime libraries for the XCB and Wayland platform plugins.
#
# Environment: VERSION, OUT_DIR, BUILD_DIR, WORK_DIR, SKIP_BUILD,
#              APPIMAGETOOL (path to an existing appimagetool AppImage).

set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
VERSION=${VERSION:-0.3.0}
OUT_DIR=${OUT_DIR:-$ROOT/dist}
BUILD_DIR=${BUILD_DIR:-$ROOT/build-appimage}
ARCH=${ARCH:-x86_64}
WORK=$(mktemp -d "${WORK_DIR:-/tmp}/nyshale-videos-appimage-XXXXXX")
if [ "${KEEP_WORK:-0}" != "1" ]; then
    trap 'rm -rf "$WORK"' EXIT
fi

if [ "${SKIP_BUILD:-0}" != "1" ]; then
    echo "==> cmake configure + build (Release)"
    cmake -S "$ROOT" -B "$BUILD_DIR" -G Ninja \
        -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF -DCMAKE_INSTALL_PREFIX=/usr
    cmake --build "$BUILD_DIR"
fi
BIN="$BUILD_DIR/nyshale-videos"
if [ ! -x "$BIN" ]; then
    echo "missing binary: $BIN" >&2
    exit 1
fi

QT_LIBDIR=$(pkg-config --variable=libdir Qt6Core)
QT_BASE="$QT_LIBDIR/qt6"
if [ ! -d "$QT_BASE/qml" ] || [ ! -d "$QT_BASE/plugins" ]; then
    echo "cannot find Qt 6 plugins/qml under $QT_BASE" >&2
    exit 1
fi

APPDIR="$WORK/NyshaleVideos.AppDir"
rm -rf "$APPDIR"
mkdir -p "$APPDIR/usr/bin" "$APPDIR/usr/lib" "$APPDIR/usr/plugins" "$APPDIR/usr/qml" \
    "$APPDIR/usr/share/applications" "$APPDIR/usr/share/icons/hicolor/scalable/apps" \
    "$APPDIR/usr/share/metainfo" "$APPDIR/usr/share/doc/nyshale-videos"

install -m 0755 "$BIN" "$APPDIR/usr/bin/nyshale-videos"
install -m 0644 "$ROOT/data/org.nyshale.videos.desktop" "$APPDIR/org.nyshale.videos.desktop"
install -m 0644 "$ROOT/data/org.nyshale.videos.desktop" "$APPDIR/usr/share/applications/org.nyshale.videos.desktop"
install -m 0644 "$ROOT/data/org.nyshale.videos.metainfo.xml" "$APPDIR/usr/share/metainfo/org.nyshale.videos.metainfo.xml"
install -m 0644 "$ROOT/data/nyshale-videos.svg" "$APPDIR/usr/share/icons/hicolor/scalable/apps/nyshale-videos.svg"
# Root icon for the AppImage (must match Icon= in the desktop file) and .DirIcon.
install -m 0644 "$ROOT/data/nyshale-logo.png" "$APPDIR/nyshale-videos.png"
cp "$APPDIR/nyshale-videos.png" "$APPDIR/.DirIcon"
install -m 0644 "$ROOT/README.md" "$APPDIR/usr/share/doc/nyshale-videos/README.md"
install -m 0644 "$ROOT/CHANGELOG.md" "$APPDIR/usr/share/doc/nyshale-videos/CHANGELOG.md"
install -m 0644 "$ROOT/LICENSE" "$APPDIR/usr/share/doc/nyshale-videos/LICENSE"

echo "==> bundling Qt QML modules and plugins"
# QML modules (install only the ones present; all of them are needed by the UI).
cp -a "$QT_BASE/qml/." "$APPDIR/usr/qml/"
# Qt plugins needed at runtime: platform plugins (XCB, Wayland), image formats
# (JPEG thumbnails, SVG icons), XCB GL integration, Wayland shell/decoration
# integration, TLS backends and input contexts.
for dir in platforms imageformats iconengines xcbglintegrations egldeviceintegrations \
           networkinformation tls platforminputcontexts generic \
           wayland-decoration-client wayland-graphics-integration-client \
           wayland-shell-integration; do
    if [ -d "$QT_BASE/plugins/$dir" ]; then
        mkdir -p "$APPDIR/usr/plugins/$dir"
        cp -a "$QT_BASE/plugins/$dir/." "$APPDIR/usr/plugins/$dir/"
    fi
done

cat > "$APPDIR/usr/bin/qt.conf" <<'EOF'
[Paths]
Prefix=..
Plugins=plugins
QmlImports=qml
Translations=share/translations
EOF

cat > "$APPDIR/AppRun" <<'EOF'
#!/bin/sh
# Nyshale Videos AppImage launcher
HERE="$(dirname "$(readlink -f "$0")")"
export LD_LIBRARY_PATH="$HERE/usr/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export QT_PLUGIN_PATH="$HERE/usr/plugins"
export QT_QPA_PLATFORM_PLUGIN_PATH="$HERE/usr/plugins/platforms"
export QML2_IMPORT_PATH="$HERE/usr/qml"
exec "$HERE/usr/bin/nyshale-videos" "$@"
EOF
chmod 0755 "$APPDIR/AppRun"

echo "==> collecting shared library dependencies"
is_excluded() {
    case "$1" in
        libc.so*|libm.so*|libdl.so*|librt.so*|libpthread.so*|libresolv.so*|libutil.so*|libnsl.so*|libanl.so*|\
        libnss_*.so*|ld-linux*.so*) return 0 ;;
        libGL.so*|libEGL.so*|libGLX.so*|libOpenGL.so*|libGLdispatch.so*|libdrm.so*|libglapi.so*|libgbm.so*|\
        libvulkan.so*|libcuda.so*|libnvidia-*.so*|libVk*.so*) return 0 ;;
    esac
    return 1
}

changed=1
passes=0
while [ "$changed" = "1" ]; do
    changed=0
    passes=$((passes + 1))
    if [ "$passes" -gt 20 ]; then
        echo "library dependency collection did not settle" >&2
        exit 1
    fi
    while IFS= read -r -d '' file; do
        while IFS= read -r lib; do
            [ -z "$lib" ] && continue
            base=$(basename "$lib")
            if is_excluded "$base"; then
                continue
            fi
            if [ ! -e "$APPDIR/usr/lib/$base" ]; then
                cp -L "$lib" "$APPDIR/usr/lib/$base"
                changed=1
            fi
        done < <(ldd "$file" 2>/dev/null | awk '/=> \// {print $3} /^\t\// {print $1}' | sort -u)
    done < <(find "$APPDIR" -type f \( -name '*.so*' -o -perm -u+x \) -print0)
done
echo "    bundled $(find "$APPDIR/usr/lib" -maxdepth 1 -type f | wc -l) libraries in $passes passes"

echo "==> packing AppImage"
TOOL_CACHE=${APPIMAGE_TOOL_DIR:-$ROOT/.cache/appimage}
if [ -z "${APPIMAGETOOL:-}" ]; then
    APPIMAGETOOL="$TOOL_CACHE/appimagetool-$ARCH.AppImage"
    if [ ! -x "$APPIMAGETOOL" ]; then
        mkdir -p "$TOOL_CACHE"
        echo "    downloading appimagetool"
        curl -fsSL --retry 3 -o "$APPIMAGETOOL" \
            "https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-$ARCH.AppImage"
        chmod +x "$APPIMAGETOOL"
    fi
fi
# The type2 runtime is downloaded once and cached, and passed explicitly so
# appimagetool does not try to fetch it again on every build.
RUNTIME_FILE=${APPIMAGE_RUNTIME_FILE:-$TOOL_CACHE/runtime-$ARCH}
if [ ! -s "$RUNTIME_FILE" ]; then
    mkdir -p "$(dirname "$RUNTIME_FILE")"
    echo "    downloading AppImage type2 runtime"
    curl -fsSL --retry 5 --retry-delay 2 -o "$RUNTIME_FILE" \
        "https://github.com/AppImage/type2-runtime/releases/download/continuous/runtime-$ARCH"
fi
mkdir -p "$OUT_DIR"
OUT_FILE="$OUT_DIR/nyshale-videos-$VERSION-$ARCH.AppImage"
rm -f "$OUT_FILE"
export ARCH
export NO_STRIP=1
# Works in containers without FUSE (extracts itself first).
export APPIMAGE_EXTRACT_AND_RUN=1
"$APPIMAGETOOL" --no-appstream --runtime-file "$RUNTIME_FILE" "$APPDIR" "$OUT_FILE"
chmod 0755 "$OUT_FILE"
echo "==> built $(basename "$OUT_FILE") ($(du -h "$OUT_FILE" | cut -f1))"
