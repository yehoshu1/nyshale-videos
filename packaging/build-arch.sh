#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Build an Arch Linux package (.pkg.tar.zst) of Nyshale Videos with makepkg.
#
# Works as root (creates a temporary "builder" user because makepkg refuses
# to run as root) or as a normal user. Run on Arch with base-devel, cmake,
# ninja, pkgconf and the Qt 6 / mpv dependencies installed.
#
# Environment: VERSION, OUT_DIR, WORK_DIR.

set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
VERSION=${VERSION:-0.3.0}
OUT_DIR=${OUT_DIR:-$ROOT/dist}
WORK=$(mktemp -d "${WORK_DIR:-/tmp}/nyshale-videos-arch-XXXXXX")
if [ "$(id -u)" = 0 ]; then
    trap 'rm -rf "$WORK"' EXIT
else
    trap 'rm -rf "$WORK"' EXIT
fi

TARBALL="$WORK/nyshale-videos-$VERSION.tar.gz"
echo "==> source tarball nyshale-videos-$VERSION.tar.gz"
tar -C "$ROOT" \
    --exclude='./.git' --exclude='./build' --exclude='./build-*' \
    --exclude='./dist' --exclude='./target' --exclude='./.cache' \
    --transform "s,^\.,nyshale-videos-$VERSION," \
    -czf "$TARBALL" .
sed "s/@VERSION@/$VERSION/g" "$ROOT/packaging/arch/PKGBUILD.in" > "$WORK/PKGBUILD"
mkdir -p "$WORK/pkgs"

echo "==> makepkg"
if [ "$(id -u)" = 0 ]; then
    if ! id builder >/dev/null 2>&1; then
        useradd --create-home --shell /bin/bash builder
    fi
    chown -R builder "$WORK"
    runuser -u builder -- bash -c "cd '$WORK' && PKGDEST='$WORK/pkgs' makepkg -f --nodeps --noconfirm"
else
    (cd "$WORK" && PKGDEST="$WORK/pkgs" makepkg -f --nodeps --noconfirm)
fi

packages=$(find "$WORK/pkgs" -maxdepth 1 -name '*.pkg.tar.*' -type f | sort)
if [ -z "$packages" ]; then
    echo "makepkg produced no package" >&2
    exit 1
fi
mkdir -p "$OUT_DIR"
for pkg in $packages; do
    cp -v "$pkg" "$OUT_DIR/"
done
echo "==> built $(basename "$(echo "$packages" | head -n 1)")"
