#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Build an RPM of Nyshale Videos from the source tree.
#
# Runs on any RPM distribution with rpm-build installed (Fedora, openSUSE
# Tumbleweed, RHEL). The spec selects the right Qt 6 and mpv build
# requirements for Fedora/RHEL or openSUSE.
#
# Environment: VERSION, OUT_DIR, WORK_DIR.

set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
VERSION=${VERSION:-0.3.0}
OUT_DIR=${OUT_DIR:-$ROOT/dist}
WORK=$(mktemp -d "${WORK_DIR:-/tmp}/nyshale-videos-rpm-XXXXXX")
trap 'rm -rf "$WORK"' EXIT

TOP="$WORK/rpmbuild"
mkdir -p "$TOP"/{BUILD,RPMS,SOURCES,SPECS,SRPMS} "$OUT_DIR"

TARBALL="$TOP/SOURCES/nyshale-videos-$VERSION.tar.gz"
echo "==> source tarball nyshale-videos-$VERSION.tar.gz"
tar -C "$ROOT" \
    --exclude='./.git' --exclude='./build' --exclude='./build-*' \
    --exclude='./dist' --exclude='./target' --exclude='./.cache' \
    --transform "s,^\.,nyshale-videos-$VERSION," \
    -czf "$TARBALL" .

sed "s/@VERSION@/$VERSION/g" "$ROOT/packaging/rpm/nyshale-videos.spec.in" > "$TOP/SPECS/nyshale-videos.spec"

echo "==> rpmbuild"
rpmbuild -bb --define "_topdir $TOP" "$TOP/SPECS/nyshale-videos.spec"

found=$(find "$TOP/RPMS" -name '*.rpm' -type f | sort)
if [ -z "$found" ]; then
    echo "rpmbuild produced no package" >&2
    exit 1
fi
for rpm in $found; do
    cp -v "$rpm" "$OUT_DIR/"
done
echo "==> built $(basename "$(echo "$found" | head -n 1)")"
