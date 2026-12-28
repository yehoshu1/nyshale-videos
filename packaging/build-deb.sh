#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Build the nyshale-videos .deb.
#
# Run inside Debian 13 (trixie) with Qt 6.8 dev, libmpv-dev, cmake and
# ninja installed — CI does this in a container.
#
# Environment: VERSION, OUT_DIR, BUILD_DIR, ARCH, SKIP_BUILD=1.

set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
VERSION=${VERSION:-0.3.0}
OUT_DIR=${OUT_DIR:-$ROOT/dist}
BUILD_DIR=${BUILD_DIR:-$ROOT/build-deb}
ARCH=${ARCH:-$(dpkg --print-architecture)}
PKG=nyshale-videos
STAGE="$OUT_DIR/${PKG}_${VERSION}_${ARCH}"

if [ "${SKIP_BUILD:-0}" != "1" ]; then
    echo "==> cmake configure + build nyshale-videos"
    cmake -S "$ROOT" -B "$BUILD_DIR" -G Ninja \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX=/usr
    cmake --build "$BUILD_DIR"
fi

if [ ! -x "$BUILD_DIR/nyshale-videos" ]; then
    echo "missing binary: $BUILD_DIR/nyshale-videos" >&2
    exit 1
fi

rm -rf "$STAGE"
mkdir -p "$STAGE/DEBIAN" "$STAGE/usr/share/doc/$PKG"
DESTDIR="$STAGE" cmake --install "$BUILD_DIR" --strip >/dev/null

# Documentation and attribution.
install -m 0644 "$ROOT/README.md" "$STAGE/usr/share/doc/$PKG/README.md"
install -m 0644 "$ROOT/LICENSE" "$STAGE/usr/share/doc/$PKG/LICENSE"
install -m 0644 "$ROOT/CHANGELOG.md" "$STAGE/usr/share/doc/$PKG/CHANGELOG.md"
cat > "$STAGE/usr/share/doc/$PKG/copyright" <<'EOF'
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: Nyshale Videos
Source: https://github.com/nyshale/nyshale
License: GPL-3.0-or-later

Files: *
Copyright: Nyshale contributors
License: GPL-3.0-or-later

Comment: Nyshale Videos grows out of the Wild OS Videos libmpv engine
 (https://github.com/wildorigins/wildos, GPL-3.0-or-later) and reproduces the
 look and feature set of IINA 1.5 (https://github.com/iina/iina, GPL-3.0) in
 Qt 6 / QML with its own implementation. No IINA or Wild OS source files are
 shipped; the interfaces were reimplemented.
EOF
chmod 0644 "$STAGE/usr/share/doc/$PKG/copyright"

# Shared-library dependencies from the actual binary.
SHLIBS=""
if command -v dpkg-shlibdeps >/dev/null 2>&1; then
    SHLIB_WORK=$(mktemp -d)
    mkdir -p "$SHLIB_WORK/debian"
    printf 'Source: nyshale-videos\n\nPackage: nyshale-videos\nArchitecture: any\n' > "$SHLIB_WORK/debian/control"
    SHLIBS=$(cd "$SHLIB_WORK" && dpkg-shlibdeps -O "$STAGE/usr/bin/nyshale-videos" 2>/dev/null | sed -n 's/^shlibs:Depends=//p' || true)
    rm -rf "$SHLIB_WORK"
fi

QML_DEPS="qml6-module-qtcore, qml6-module-qtquick, qml6-module-qtquick-controls, qml6-module-qtquick-layouts, qml6-module-qtquick-window, qml6-module-qtquick-shapes, qml6-module-qtquick-effects, qml6-module-qtquick-templates, qml6-module-qtquick-dialogs, qml6-module-qtqml-workerscript, libqt6svg6, qt6-svg-plugins, libqt6quickcontrols2-6"
DEPENDS="${SHLIBS:+$SHLIBS, }$QML_DEPS, ca-certificates"

INSTALLED_SIZE=$(du -sk "$STAGE/usr" | cut -f1)
cat > "$STAGE/DEBIAN/control" <<EOF
Package: $PKG
Version: $VERSION
Section: video
Priority: optional
Architecture: $ARCH
Installed-Size: $INSTALLED_SIZE
Maintainer: Nyshale contributors <nyshale@users.noreply.github.com>
Homepage: https://github.com/nyshale/nyshale
Description: IINA-inspired video player for the Nyshale desktop
 Nyshale Videos plays films, clips and music with the libmpv engine from
 Wild OS Videos and an interface modelled on IINA 1.5, written in Qt 6 / QML:
 a floating glass on-screen controller (floating, top or bottom layouts),
 Layout / Video / Audio / Subtitles sidebars, a docked inspector for jumping,
 playback info and filters, the playlist, chapters and plugins sidebar, Music
 Mode, picture in picture, full screen, an audio equalizer, picture
 adjustments, online subtitle search (OpenSubtitles) and local subtitle
 matching, playback history, an IINA-style Settings window with search and
 key bindings, and a welcome library with locally made thumbnails.
 Everything stays on this PC: no accounts, no telemetry.
Depends: $DEPENDS
Recommends: fonts-inter, fonts-dejavu-core, ffmpeg, qt6-wayland, pulseaudio | pipewire-pulse
EOF

chmod 0755 "$STAGE" "$STAGE/DEBIAN"
chmod -R a+rX "$STAGE/usr"
dpkg-deb --root-owner-group --build "$STAGE" "${OUT_DIR}/${PKG}_${VERSION}_${ARCH}.deb"
rm -rf "$STAGE"
echo "==> built ${OUT_DIR}/${PKG}_${VERSION}_${ARCH}.deb"
