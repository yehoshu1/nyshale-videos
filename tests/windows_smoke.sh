#!/usr/bin/env bash
# Launches the real Windows executable, renders the welcome and player scenes
# through libmpv/Qt Quick, and asserts that the captures were written and no
# QML load/runtime errors appeared.
#
# Usage (MSYS2 UCRT64, with ffmpeg available for the sample clip):
#   bash tests/windows_smoke.sh build-windows/nyshale-videos.exe [out-dir]
#   PACKAGED=1 bash tests/windows_smoke.sh extracted/nyshale-videos.exe [out-dir]
#
# PACKAGED=1 strips the MSYS2 toolchain from PATH for the app process, proving
# the extracted portable bundle carries its own Qt, libmpv and codec DLLs.
# The ZIP also bundles the optional Mesa llvmpipe fallback, so
#   QT_OPENGL=software PACKAGED=1 bash tests/windows_smoke.sh <bundled exe>
# renders without any external graphics DLLs. Without QT_OPENGL the normal
# executable uses the machine's OpenGL driver. Add EXTRA_PATH only when
# testing an unbundled build with an external renderer.
set -euo pipefail

if [ $# -lt 1 ]; then
    echo "usage: $0 <nyshale-videos.exe> [out-dir]" >&2
    exit 2
fi

EXE_DIR=$(cd "$(dirname "$1")" && pwd)
EXE="$EXE_DIR/$(basename "$1")"
OUT=${2:-$(pwd)/windows-smoke}
OUT=$(mkdir -p "$OUT" && cd "$OUT" && pwd)
ROOT=$(mktemp -d "${TMPDIR:-/tmp}/nyshale-windows-smoke-XXXXXX")
HOME_DIR="$ROOT/home"
mkdir -p "$HOME_DIR/Videos"

ffmpeg -v error -y \
    -f lavfi -i "testsrc2=size=1280x720:rate=25:duration=6" \
    -f lavfi -i "sine=frequency=330:duration=6" \
    -c:v libx264 -preset ultrafast -pix_fmt yuv420p -c:a aac -shortest \
    "$HOME_DIR/Videos/smoke.mp4"
printf '1\n00:00:00,500 --> 00:00:03,000\nWindows smoke subtitle\n' > "$HOME_DIR/Videos/smoke.en.srt"

if [ "${PACKAGED:-0}" = "1" ]; then
    RUN_PATH="/c/Windows/System32:/c/Windows${EXTRA_PATH:+:$EXTRA_PATH}"
else
    RUN_PATH="$PATH"
fi

run_scene() {
    local scene=$1 delay=$2
    local png="$OUT/$scene.png" log="$OUT/$scene.log"
    rm -f "$png" "$log"
    timeout 45 env PATH="$RUN_PATH" \
        QT_FORCE_STDERR_LOGGING=1 \
        NYSHALE_VIDEOS_HOME="$HOME_DIR" \
        NYSHALE_VIDEOS_MPV_LOG_FILE="$OUT/$scene-mpv.log" \
        NYSHALE_VIDEOS_PREVIEW="$scene" \
        NYSHALE_VIDEOS_PREVIEW_FILE="$HOME_DIR/Videos/smoke.mp4" \
        NYSHALE_VIDEOS_PREVIEW_SEEK=2 \
        NYSHALE_VIDEOS_PREVIEW_PAUSE=1 \
        NYSHALE_VIDEOS_CAPTURE="$png" \
        NYSHALE_VIDEOS_CAPTURE_DELAY="$delay" \
        "$EXE" > "$log" 2>&1 || true
    test -s "$png"
    if grep -E "Type .* unavailable|failed to load component|ReferenceError|TypeError|QQmlApplicationEngine failed" "$log"; then
        echo "QML error in scene $scene ($log)" >&2
        exit 1
    fi
    echo "PASS  $scene capture $(wc -c < "$png") bytes"
}

run_scene welcome 3000
run_scene player 3500
rm -rf "$ROOT"
