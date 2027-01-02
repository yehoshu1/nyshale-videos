#!/usr/bin/env bash
# Builds the self-contained Windows x64 portable ZIP on MSYS2 UCRT64.
#
# Usage (in an MSYS2 UCRT64 shell or GitHub Actions msys2/setup-msys2):
#   VERSION=0.3.0 bash packaging/build-windows.sh
#
# Output: dist/nyshale-videos-<version>-windows-x64-portable.zip
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
VERSION=${VERSION:-0.3.0}
BUILD_DIR=${BUILD_DIR:-$ROOT/build-windows-package}
OUT_DIR=${OUT_DIR:-$ROOT/dist}
STAGE="$BUILD_DIR/stage"
export PATH="/ucrt64/bin:$PATH"

cmake -S "$ROOT" -B "$BUILD_DIR" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DBUILD_TESTING=OFF
cmake --build "$BUILD_DIR"

rm -rf "$STAGE"
cmake --install "$BUILD_DIR" --prefix "$STAGE"

# Qt relocates its install prefix to the executable directory only when it
# finds qt.conf there. Without it, the deployed qml/ and plugins/ folders are
# ignored (the build-tree qt.conf points at the MSYS2 prefix instead).
cat > "$STAGE/qt.conf" <<'EOF'
[Paths]
Prefix=.
EOF

windeployqt6 --release --no-translations --compiler-runtime \
    --qmldir "$ROOT/qml" "$STAGE/nyshale-videos.exe"
# If the build machine has Mesa installed, windeployqt copies its opengl32.dll
# as a third-party dependency. Never ship that as opengl32.dll: it would
# override the user's graphics driver. Instead pair Mesa's modern llvmpipe
# with Qt's software-GL name, opengl32sw.dll. Qt loads that DLL only when
# desktop OpenGL fails or QT_OPENGL=software is set (the .bat below).
rm -f "$STAGE/opengl32.dll" "$STAGE/opengl32sw.dll"
if [ -f /ucrt64/bin/opengl32.dll ]; then
    for dll in $(ntldd -R /ucrt64/bin/opengl32.dll | grep 'ucrt64' | awk '{print $1}' | sort -u); do
        if [ "$dll" != "opengl32.dll" ]; then
            cp "/ucrt64/bin/$dll" "$STAGE/$dll"
        fi
    done
    cp /ucrt64/bin/opengl32.dll "$STAGE/opengl32sw.dll"
    cp "$ROOT/packaging/windows/nyshale-videos-software.bat" "$STAGE/"
    echo "Bundled optional software OpenGL (Mesa llvmpipe as opengl32sw.dll)"
else
    echo "Warning: MSYS2 Mesa not installed; ZIP has no optional software OpenGL fallback." >&2
fi

# libcurl and FFmpeg inside libmpv trust this bundle when the app points
# SSL_CERT_FILE / CURL_CA_BUNDLE at it (see main.cpp).
if [ -f /ucrt64/etc/ssl/certs/ca-bundle.crt ]; then
    mkdir -p "$STAGE/etc/ssl/certs"
    cp /ucrt64/etc/ssl/certs/ca-bundle.crt "$STAGE/etc/ssl/certs/ca-bundle.crt"
fi

# Fail early if a non-system DLL imported by the executable is unresolved.
# A recursive ntldd walk also descends into Windows' own DLLs and reports their
# optional API-set and internal DLLs, which are supplied by the OS, so check
# the executable's direct imports here and run the extracted package with a
# stripped PATH in CI for the end-to-end proof.
# The UCRT api-ms-win-crt-* API sets are part of Windows 10 and later.
UNRESOLVED=$(ntldd "$STAGE/nyshale-videos.exe" | grep 'not found' | grep -v 'api-ms-win' || true)
if [ -n "$UNRESOLVED" ]; then
    echo "Unresolved DLL dependencies:" >&2
    echo "$UNRESOLVED" >&2
    exit 1
fi

mkdir -p "$OUT_DIR"
ARCHIVE="$OUT_DIR/nyshale-videos-${VERSION}-windows-x64-portable.zip"
rm -f "$ARCHIVE"
(cd "$STAGE" && cmake -E tar cf "$ARCHIVE" --format=zip -- .)
echo "Built $ARCHIVE"
ls -lh "$ARCHIVE"
