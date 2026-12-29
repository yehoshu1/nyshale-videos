<img src="docs/reference/logo.svg" width="88" align="left" alt="Nyshale Videos logo" />

# Nyshale Videos

[![CI](https://github.com/yehoshu1/nyshale-videos/actions/workflows/ci.yml/badge.svg)](https://github.com/yehoshu1/nyshale-videos/actions/workflows/ci.yml)
[![GitHub release](https://img.shields.io/github/v/release/yehoshu1/nyshale-videos?include_prereleases&sort=semver)](https://github.com/yehoshu1/nyshale-videos/releases)
[![License: GPL-3.0-or-later](https://img.shields.io/badge/license-GPL--3.0--or--later-blue.svg)](LICENSE)

**Nyshale Videos** (`nyshale-videos`) is a standalone video and music player
for Windows and Linux, built with Qt 6 / QML + C++ on upstream **libmpv** and
**FFmpeg**.
It takes **IINA 1.5** (`iina/iina`, GPL-3.0) as its design reference — floating
glass on-screen controls, docked and floating sidebars, inspector, Music Mode,
picture in picture, online subtitle search and an IINA-style settings window —
implemented independently in Qt 6 / QML.

- Native window chrome: the custom title bar uses **desktop window buttons**
  (minimise, maximise/restore, close on the right, as in GNOME/KDE and Windows).
- Everything stays on this PC: no accounts, no telemetry, no paid services.
  The only network requests are ones the user starts (opening a link, or
  searching for and downloading a subtitle from OpenSubtitles).

## Screenshots

Screenshots rendered from this repository:

[welcome library](docs/reference/videos/welcome.png),
[player + floating OSC](docs/reference/videos/player.png),
[Top OSC](docs/reference/videos/osc-top.png),
[Bottom OSC](docs/reference/videos/osc-bottom.png),
[Light theme](docs/reference/videos/theme-light.png),
[Edge-to-Edge Video off](docs/reference/videos/edge-to-edge-off.png),
[solid (non-glass) panels](docs/reference/videos/solid-ui.png),
[playlist](docs/reference/videos/playlist.png),
[chapters](docs/reference/videos/chapters.png),
[audio / equalizer](docs/reference/videos/audio.png),
[subtitles](docs/reference/videos/subtitles.png),
[Music Mode](docs/reference/videos/music.png),
[online subtitle search](docs/reference/videos/subtitlesearch.png),
[context menu](docs/reference/videos/context.png),
[OSD](docs/reference/videos/osd.png),
[Settings › Interface](docs/reference/videos/settings-interface.png),
[shortcuts sheet](docs/reference/videos/shortcuts.png).

## Download and install

Linux packages and a self-contained Windows x64 portable ZIP are built by
GitHub Actions for every release tag and attached to the
[Releases](https://github.com/yehoshu1/nyshale-videos/releases) page:

| Format | Built on / for | Install |
|---|---|---|
| `.zip` (Windows x64) | Windows 10/11 x64 | Unzip `nyshale-videos-<version>-windows-x64-portable.zip` and run `nyshale-videos.exe` (or `nyshale-videos-software.bat` on a machine without a usable graphics driver). No installer or separate Qt/mpv install is needed. |
| `.deb` | Debian 13 (trixie), usable on Debian 13+ and Ubuntu 25.04+ | `sudo apt install ./nyshale-videos_<version>_amd64.deb` |
| `.rpm` (Fedora) | Fedora 45 | `sudo dnf install ./nyshale-videos-<version>-1.fc45.x86_64.rpm` |
| `.rpm` (openSUSE) | openSUSE Tumbleweed | `sudo zypper install --allow-unsigned-rpm ./nyshale-videos-<version>-1.x86_64.rpm` |
| `.pkg.tar.zst` | Arch Linux | `sudo pacman -U ./nyshale-videos-<version>-1-x86_64.pkg.tar.zst` |
| `.AppImage` | any x86_64 Linux with glibc ≥ 2.38 (Ubuntu 24.04+, Debian 13+, Fedora 39+, openSUSE Tumbleweed, Arch) | `chmod +x nyshale-videos-<version>-x86_64.AppImage && ./nyshale-videos-<version>-x86_64.AppImage` |

The Windows ZIP bundles Qt 6 libraries, QML modules and plugins, libmpv,
FFmpeg, codec DLLs, the MinGW runtime, a CA bundle and the documentation, so it
can be extracted anywhere. It uses the machine's OpenGL driver by default and
also includes Mesa llvmpipe as an optional software fallback. On a machine
without a usable OpenGL 3.3+ driver, run `nyshale-videos-software.bat` instead
of the executable.

The AppImage bundles the Qt 6 libraries, QML modules, Qt plugins, libmpv and
FFmpeg libraries, so it needs no installation; on systems without FUSE run it
with `APPIMAGE_EXTRACT_AND_RUN=1 ./nyshale-videos-*.AppImage`. Native packages
install `/usr/bin/nyshale-videos`, the desktop entry, AppStream metadata, the
app logo and documentation; their Qt/mpv dependencies are resolved by the
distribution's package manager.

## Repository layout

| Path | Contents |
|---|---|
| `CMakeLists.txt` | Qt 6.8 / libmpv / zlib build of the one `nyshale-videos` executable, QML module `Nyshale.Videos`, install rules |
| `src/` | C++: libmpv player core, OpenGL video output, preferences, positions/history, thumbnails, library, MPRIS, inhibitor, app singleton and `main.cpp` |
| `qml/` | 37 QML files: theme + UI singletons, OSC (floating / top / bottom), sidebars, inspector, Music Mode, settings, sheets, welcome library |
| `data/` | Desktop entry (`org.nyshale.videos.desktop`), AppStream metainfo, app logo (`nyshale-videos.svg` + pre-rendered `nyshale-logo.png` for QML) |
| `packaging/build-deb.sh` | Builds `nyshale-videos_<version>_<arch>.deb` (Debian 13 / Ubuntu) |
| `packaging/build-rpm.sh`, `packaging/rpm/nyshale-videos.spec.in` | Builds an `.rpm` on Fedora/RHEL or openSUSE |
| `packaging/build-arch.sh`, `packaging/arch/PKGBUILD.in` | Builds an Arch Linux `.pkg.tar.zst` with `makepkg` |
| `packaging/build-appimage.sh` | Builds a self-contained `.AppImage` (Qt 6, QML, plugins, libmpv and FFmpeg libraries bundled) |
| `packaging/build-windows.sh` | Builds the self-contained Windows x64 portable ZIP on MSYS2 UCRT64 with `windeployqt6` |
| `data/windows/` | Windows icon (`.ico`) and executable resource file |
| `tests/` | `tst_videos.cpp` (QTest core suite: prefs → mpv mapping, playback, playlist, subtitles, equalizer, screenshots, history, library), `ui_smoke.py` (real binary driven by xdotool under Xvfb, asserting on a JSON state dump) and `windows_smoke.sh` (real app render/capture smoke on Windows, optionally with the toolchain stripped from `PATH`) |
| `README.md` | This document: feature map, controls, build, testing, packaging, limits |
| `docs/reference/videos/` | Screenshots rendered from this repository (headless Xvfb + llvmpipe, plus live desktop run) |
| `.github/workflows/ci.yml` | GitHub Actions: tests + snapshots + `.deb` on Debian 13; packages for Fedora, openSUSE Tumbleweed and Arch Linux; AppImage build + smoke test; Windows x64 build + QTest + portable ZIP smoke test; tag releases with all artifacts |

## Feature map

### Look and chrome

| IINA 1.5 | Nyshale Videos |
|---|---|
| Floating Liquid Glass On Screen Controller (capsule at the foot of the picture) | `OscFloating.qml`: frosted capsule with centred prev / play-pause / next, four quick buttons (playlist, PiP, subtitles, settings sidebar), time, chapter-ticked seek bar and duration. Compact variant via *Compact Interface*. |
| Docked **Top** and **Bottom** On Screen Controller | `OscTop.qml` and `OscBottom.qml`, chosen in Layout › On Screen Controller (or Settings › Interface). |
| Auto-hiding controls | Fades after 3.2 s while playing; returns on pointer movement or when paused; stays while hovering the controller; single-click behaviour can be *Play/Pause*, *Toggle Controls* or *Do Nothing*. In picture in picture the play/pause, seek, volume, mute, speed, loop, frame-step, subtitle-cycle and screenshot keys keep working, and Ctrl+P or Esc leaves PiP. |
| Seek bar with chapters, hover bubble | `SeekBar.qml`: chapter ticks, round thumb, scrub preview, hover bubble with time and chapter title, wheel seek. |
| Layout sidebar | `LayoutPane.qml`: Theme (Dark/Light/Auto); Liquid Glass switches for the OSD, OSC and sidebars (off = opaque panels); Compact Interface; Edge-to-Edge Video (off = docked UI, where sidebars and the inspector take their own columns and shrink the picture); Lock Window Aspect Ratio (keeps the window at the video's shape on resize); Fit Window to Video; OSC position cards (Floating/Top/Bottom); Sidebar Position pickers (Settings, Playlist and Chapters, Plugins) that work in both floating and docked modes. |
| Video sidebar | `VideoPane.qml`: track list (title, codec, resolution, fps), Aspect Ratio, Crop, Rotation, logarithmic Speed slider 0.25×–16×, Hardware Decoding toggle, Brightness / Contrast / Saturation / Gamma / Hue sliders. |
| Audio sidebar | `AudioPane.qml`: audio track picker, add external audio, Audio Delay, 10-band graphic equalizer with presets and reset, codec/volume/output info. |
| Subtitles sidebar | `SubtitlesPane.qml`: track picker incl. Off, Load from File…, Search Online…, local subtitle matches beside the video, Subtitle Delay, text style (size, colour, border style, outline width, vertical position). |
| Docked UI with inspector | `LeftInspector.qml`: full-height docked column (opening it switches to the docked layout) with mode pill (Jump → Playback Info → Filters → History) and collapse button. **Jump** shows FPS / Frame / Time, editable Frame and Time fields, *Jump to Position* and Quick Access frames; **Playback Info** lists file/video/audio/subtitles/playback/mpv data; **Filters** shows active video/audio filters with toggles (deinterlace, ICC, equalizer, picture reset); **History** lists playback history with resume/remove/clear. |
| Playlist and Chapters sidebar | `PlaylistSidebar.qml`: floating glass panel, left or right as chosen. Playlist (add, shuffle, loop, clear, play, remove), Chapters (jump), Plugins. |
| Music Mode | `MusicMode.qml`: album-art stage with gradient backdrop, track title / artist / album, format chips, seek bar, large transport, shuffle / loop, volume, screenshot, playlist, *Back to Video*, and an *Up Next* queue. |
| Mini player | `Ui.miniMode` (compact window, controls hidden, playlist toggle in the title bar). |
| Picture in Picture | Same window shrinks to a compact always-on-top picture with transport; on KDE/KWin a short KWin script places and keeps it above; elsewhere the window resizes and uses the X11 keep-above hint. |
| Full screen | `F` / `F11` / `Ctrl+F`; title bar and sidebars hide (sidebars can still be toggled). |
| Settings window with search and sidebar categories | `SettingsOverlay.qml`: **General, Interface, Video, Audio, Subtitles, Network, Control, Key Bindings, Advanced, Plugins, Utilities** with sub-items, live search over all settings, grouped cards, option cards for the hardware decoder (Disabled / Auto / Auto (Copy)), steppers, sliders, fields, toggles and segmented controls. |
| OSD, transient messages, resume toast | `Ui.qml` + `Stage.qml`: top-centre OSD pill with icon and bar (volume, speed, seek, picture, equalizer, …), bottom toast with *Start over* / *Back to m:ss* resume offer, notices for screenshots/subtitles/downloads. |
| Right-click menu | `PlayerContextMenu.qml`: play/pause, next/previous, sidebar/inspector toggles, submenus for Speed, Audio, Subtitles, Aspect Ratio, Rotation, screenshot, loop file/playlist, shuffle, PiP, full screen, Music Mode, online subtitle search, Show in Files, playback info, settings. |
| Welcome / library | `WelcomeView.qml` + `VideoCard.qml`: navigation column, quick actions (Open File/URL/Folder/Playlist, Settings, Shortcuts), *Continue Watching* shelf with progress, folders, the Videos folder as a card grid with locally generated thumbnails and durations, and a full History view. |

### Playback and engine

- **libmpv** (FFmpeg) renders into the Qt Quick scene through mpv's OpenGL
  render API (`VideoOutput`, `QQuickFramebufferObject`), with a software-renderer
  fallback (`gpu-dumb-mode`) for VMs/llvmpipe.
- Opens local files and folders, and direct URLs (`http`, `https`, HLS,
  `rtsp`, `rtmp`, `mms`, `ftp`, `sftp`). Single instance: a second launch hands
  its arguments to the running player over a local socket.
- Formats: anything libmpv/FFmpeg decodes (MP4, MKV, WebM, MOV, AVI, MPEG-TS,
  OGV, 3GP, FLV, WMV, …), plus audio for Music Mode.
- Tracks: audio and subtitle track pickers, cycling shortcuts, external
  subtitle and audio files, ASS/SSA styling left to libmpv.
- Playlist: the folder's videos by default, or the files opened together;
  queue editing, shuffle, loop file, loop playlist, next/previous, play index.
- Metadata: container title/artist/album shown in the video pane, Music Mode
  and online subtitle search.
- Per-file picture: aspect override, crop (4:3, 16:9, 16:10, 21:9), rotation,
  brightness, contrast, saturation, gamma, hue, hardware decoding
  (auto / auto-copy / disabled), decoder threads, ICC profile, deinterlace.
- Speed 0.25×–16×, audio delay ±10 s, subtitle delay ±10 s, frame stepping.
- Screenshots saved to `~/Pictures/Screenshots` (PNG or JPEG, as chosen).
- Resume playback: positions are remembered every 10 s and on pause/quit
  (optional, can be turned off); finished videos are marked watched at 95 %.
- MPRIS 2 (`org.mpris.MediaPlayer2.nyshalevideos`, `/org/mpris/MediaPlayer2`)
  for desktop media controls, lock screen and media keys; `Raise()` brings the
  window forward.
- Screen and sleep inhibition while a video is playing.
- Window title and MIME `.desktop` entry `org.nyshale.videos.desktop`
  registered for common video/audio types and `http`/`https` links.

### Subtitles

- Local matching: files named `Movie.srt`, `Movie.en.srt`, `Movie.forced.ass`,
  `Movie_*.vtt` beside the video, plus a `Subtitles/` subfolder; picked up
  automatically (IINA-style) and listed in the Subtitles pane for one-click add.
- **Online search (OpenSubtitles REST API, free, no account):** the
  *Find Online Subtitles* sheet pre-fills the video's title (dots and
  underscores turned into spaces), lets you edit the query and pick from 12
  languages, lists matching files with release name, format, language and
  download count, and downloads the chosen subtitle (gzip handled), saves it
  under the app's subtitle cache folder (`VideosPaths::subtitleFolder()`) and
  loads it immediately.
- Text styling for plain-text subtitles: font, size, colour swatches, border
  style (none / outline and shadow / opaque box), outline size and colour,
  vertical position, alignment, margins, preferred language.

### Sound

- 10-band graphic equalizer (31 Hz … 16 kHz, ±12 dB) with **Flat, Rock, Pop,
  Jazz, Classical, Bass Boost, Vocal, Custom** presets; applied live through
  an FFmpeg `lavfi` equalizer filter; resettable; switchable as a plugin.
- Volume, mute, volume step, audio delay, audio track selection, external
  audio tracks.

### History, library and data

All locations come from `QStandardPaths` through `VideosPaths`; preferences
and `mpv.conf` share the app's configuration folder.

| Content | Linux | Windows |
|---|---|---|
| Playback positions, watched marks and history (max 2000 entries) | `~/.local/share/nyshale-videos/positions.json` | `%LOCALAPPDATA%\nyshale-videos\positions.json` (Qt's generic data folder) |
| User plugin folder | `~/.local/share/nyshale-videos/plugins/` | `%LOCALAPPDATA%\nyshale-videos\plugins\` |
| Video covers, downloaded subtitles | `~/.cache/nyshale-videos/`, `.../subtitles/` | `%LOCALAPPDATA%\nyshale-videos\cache\`, `...\cache\subtitles\` |
| Screenshots | `~/Pictures/Screenshots/` | `%USERPROFILE%\Pictures\Screenshots\` (or the localized Pictures folder) |
| Preferences | `~/.config/nyshale-videos/videos.ini` | `%LOCALAPPDATA%\nyshale-videos\videos.ini` |
| `mpv.conf`, `scripts/` | `~/.config/nyshale-videos/` | `%LOCALAPPDATA%\nyshale-videos\` |

The INI file is used on every platform (not the Windows registry). Older
Linux builds kept preferences in `~/.config/nyshale/videos.conf`; that file is
imported once on first start. The actual folders are shown in Settings and the
welcome screen with native path separators. Only `mpv.conf`/scripts are read
when *Use mpv configuration and scripts* is enabled in Settings › Advanced
(`config=yes`, `load-scripts=yes`, `config-dir` set to the configuration
folder). Set `NYSHALE_VIDEOS_HOME=<folder>` to redirect videos, data, cache,
config and screenshots under one sandbox folder (used by the tests).

### Plugins

IINA's built-in tools are exposed as switchable plugins in the Plugins pane
(and Settings › Plugins): **Online Subtitles, Local Subtitles, Playback
History, Music Mode, Thumbnails, Screenshots, Equalizer**. Each switch is
honoured by the player/UI. IINA's JavaScript plugin runtime (`iina.*` API) is
*not* embedded; for mpv-level extensibility the app can load `mpv.conf` and
mpv scripts from its config folder (Settings › Advanced).

### Settings categories

- **General** — resume playback, playback history, library info, config
  folder shortcut, About.
- **Interface** — theme, Liquid Glass, compact interface, edge-to-edge video,
  lock window aspect ratio, OSD, sidebar width, OSC position cards, single /
  double click, scroll wheel, volume step, wheel seek step, sidebar positions.
- **Video** — number of threads, hardware decoder option cards (Disabled,
  Auto, Auto (Copy)), ICC profile, deinterlace, screenshot format (PNG/JPEG),
  picture adjustments with reset.
- **Audio** — equalizer presets and bands, audio delay, output device/volume.
- **Subtitles** — auto-load and language, text style rows (font, size, colour,
  border style, border size/colour, shadow offset, other styles), position
  (align X, margins, vertical position), online subtitles toggle + search,
  other notes.
- **Network** — online subtitle provider and toggle, preferred language,
  streaming link support, privacy statement.
- **Control** — single/double click, scroll wheel, seek step, volume step,
  gestures reference.
- **Key Bindings** — the full shortcut table, adapted from IINA's defaults for
  Linux (Ctrl in place of Command).
- **Advanced** — mpv config/scripts switch, extra mpv options (applied live,
  one `name=value` per line, 700 ms debounce), developer notes.
- **Plugins** — built-in plugin switches, plugin folder.
- **Utilities** — clear thumbnail cache, open subtitles/config folders, reset
  playback history and positions, reset all settings.

### Keyboard and mouse

| Keys | Action |
|---|---|
| `Space` | Play or pause |
| `←` / `→` | Seek back / forward by the seek step (default 5 s) |
| `Alt+←` / `Alt+→` | Step one frame back / forward |
| `Shift+←` / `Shift+→` | Previous / next subtitle |
| `↑` / `↓` | Volume up / down by the volume step (default 5 %) |
| `Alt+↑` / `Alt+↓` | Volume ±1 % |
| `M` | Mute / unmute |
| `F`, `F11`, `Ctrl+F` | Toggle full screen |
| `C` | Cycle subtitle tracks (including Off) |
| `A` | Cycle audio tracks |
| `N` / `P` | Next / previous video |
| `[` / `]` / `\` | Slower / faster (0.25× steps) / normal speed |
| `L` / `Shift+L` | Loop current file / loop playlist |
| `Ctrl+S` | Save a screenshot |
| `S` / `B` / `I` | Settings sidebar / playlist and chapters / inspector (not in PiP) |
| `G` | Search online subtitles |
| `T` | Music Mode |
| `Ctrl+P` | Picture in picture (also leaves it) |
| `Ctrl+O` / `Ctrl+Shift+O` | Open a file / open a URL |
| `Ctrl+,` | Settings |
| `?` | Shortcut cheat sheet |
| `Esc` | Close a sheet or menu; leave PiP/full screen/Music Mode; back to the library |

Single click (Play/Pause, Toggle Controls, or Do Nothing), double click
(Full Screen, Play/Pause, Do Nothing) and wheel (Volume, Seek, Do Nothing) are
configurable in Settings › Control. In PiP, dragging the picture moves the
window. Files, folders and subtitle files can be dropped on the window.

## Command line and preview scenes

```
nyshale-videos                 welcome / library window
nyshale-videos FILE|URL...     play the given media (folders expand to a playlist)
nyshale-videos --help | --version
```

Environment variables used by CI for headless snapshots:

| Variable | Meaning |
|---|---|
| `NYSHALE_VIDEOS_PREVIEW=<scene>` | Apply a preview scene: `welcome`, `player`, `layout`, `video`, `docked`, `audio`, `subtitles`, `playlist`, `chapters`, `plugins`, `music`, `mini`, `context`, `osd`, `history`, `filters`, `info`, `settings-video` (or `settings-<category>[-<search>]`), `subtitlesearch`, `openurl`, `shortcuts`, `pip` |
| `NYSHALE_VIDEOS_PREVIEW_FILE=<path>` | Media opened for the scene |
| `NYSHALE_VIDEOS_PREVIEW_SEEK=<sec>` / `NYSHALE_VIDEOS_PREVIEW_PAUSE=1` | Seek to and pause on a frame |
| `NYSHALE_VIDEOS_CAPTURE=<png>` | Grab the main window after a delay and quit |
| `NYSHALE_VIDEOS_CAPTURE_DELAY=<ms>` | Delay before the capture (default 2800) |
| `NYSHALE_VIDEOS_MPV_LOG=1` | Print libmpv's log |
| `NYSHALE_VIDEOS_MPV_LOG_FILE=<path>` | Write libmpv's log to a file (works in Windows GUI builds with no console) |
| `NYSHALE_VIDEOS_HOME=<dir>` | Sandbox videos, data, cache, config and screenshots under one folder (tests, portable runs) |

## Building and testing

Requirements on Debian 13: `cmake` (≥ 3.25), `ninja-build`, `g++`, `pkg-config`,
`qt6-base-dev` (Core, Gui, Widgets, DBus, OpenGL and Test for the test suite),
`qt6-declarative-dev` (Qml, Quick, QuickControls2), `libmpv-dev`, `zlib1g-dev`.
D-Bus is optional in CMake (`Qt6::DBus` is only requested on Unix, where it
drives MPRIS, the power inhibitor and KDE picture in picture).
For the tests and snapshots: `xvfb`, `xdotool`, `python3`, `ffmpeg`
(`libgl1-mesa-dri` for software OpenGL). Runtime: Qt 6.8
libraries, QML modules used by the app (QtQuick, Controls, Layouts, Window,
Shapes, Effects, Templates, Dialogs, QtQml.WorkerScript, QtCore),
`libmpv2`, `ca-certificates`, and a font (Inter recommended; DejaVu fallback).

### Linux

```sh
# build and run
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF
cmake --build build
./build/nyshale-videos path/to/video.mp4

# packages (each script writes into dist/)
VERSION=0.3.0 bash packaging/build-deb.sh       # Debian 13 / Ubuntu: .deb
VERSION=0.3.0 bash packaging/build-rpm.sh       # Fedora / openSUSE:  .rpm
VERSION=0.3.0 bash packaging/build-arch.sh      # Arch Linux:        .pkg.tar.zst
VERSION=0.3.0 bash packaging/build-appimage.sh  # universal AppImage (needs curl, file, qt6-wayland, qt6-svg-plugins)
```

### Windows (MSYS2 UCRT64, MinGW-w64)

Install MSYS2 and run these in the **UCRT64** shell. The same toolchain builds
the app and the Windows CI job.

```sh
pacman -S --needed \
  mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-cmake \
  mingw-w64-ucrt-x86_64-ninja mingw-w64-ucrt-x86_64-pkgconf \
  mingw-w64-ucrt-x86_64-qt6-base mingw-w64-ucrt-x86_64-qt6-declarative \
  mingw-w64-ucrt-x86_64-qt6-tools mingw-w64-ucrt-x86_64-qt6-svg \
  mingw-w64-ucrt-x86_64-mpv mingw-w64-ucrt-x86_64-ffmpeg \
  mingw-w64-ucrt-x86_64-zlib mingw-w64-ucrt-x86_64-ntldd

cmake -S . -B build-windows -G Ninja -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=ON
cmake --build build-windows -j 4
./build-windows/nyshale-videos.exe path/to/video.mp4

# self-contained portable ZIP -> dist/nyshale-videos-<version>-windows-x64-portable.zip
VERSION=0.3.0 bash packaging/build-windows.sh
```

`packaging/build-windows.sh` installs into a staging folder, writes a
`qt.conf`, runs `windeployqt6 --qmldir qml` (which also pulls libmpv, FFmpeg,
codec DLLs and the MinGW runtime), adds a CA bundle and archives the result.
The ZIP runs from any folder without MSYS2 installed. It normally uses the
machine's OpenGL driver. If MSYS2 Mesa is installed at build time, the script
also bundles Mesa llvmpipe as `opengl32sw.dll` plus
`nyshale-videos-software.bat`. Qt loads that DLL only when desktop OpenGL
fails or the batch file sets `QT_OPENGL=software`; `main.cpp` selects
llvmpipe for it. The package never ships Mesa as `opengl32.dll`, so it does
not override a working graphics driver.

On a machine without a hardware OpenGL driver (including GitHub's Windows
runners), the tests use `mingw-w64-ucrt-x86_64-mesa`, copying
`/ucrt64/bin/opengl32.dll` beside the test executable and selecting llvmpipe:

```sh
cd build-windows
cp /ucrt64/bin/opengl32.dll opengl32.dll
GALLIUM_DRIVER=llvmpipe LIBGL_ALWAYS_SOFTWARE=1 \
  NYSHALE_VIDEOS_HOME="$PWD/test-home" \
  ./nyshale-videos-tests.exe -o test-results.txt,txt
```

The packaged ZIP carries its own optional Mesa llvmpipe fallback, so its
smoke test needs no external renderer:

```sh
QT_OPENGL=software PACKAGED=1 bash tests/windows_smoke.sh path/to/extracted/nyshale-videos.exe
```

Build dependencies per distribution:

| Distribution | Install |
|---|---|
| Debian 13 / Ubuntu | `build-essential cmake ninja-build pkg-config qt6-base-dev qt6-declarative-dev libmpv-dev zlib1g-dev` |
| Fedora | `cmake ninja-build gcc-c++ pkgconf-pkg-config qt6-qtbase-devel qt6-qtdeclarative-devel mpv-devel zlib-devel rpm-build` |
| openSUSE Tumbleweed | `cmake ninja gcc-c++ pkg-config qt6-base-devel qt6-declarative-devel qt6-tools-devel mpv-devel zlib-devel rpm-build` |
| Arch Linux | `base-devel cmake ninja pkgconf qt6-base qt6-declarative qt6-tools qt6-svg qt6-wayland mpv zlib` |

The Debian package installs `/usr/bin/nyshale-videos`,
`/usr/share/applications/org.nyshale.videos.desktop`,
`/usr/share/metainfo/org.nyshale.videos.metainfo.xml`, the scalable app icon
and `/usr/share/doc/nyshale-videos/` (README, LICENSE, CHANGELOG and
copyright). Dependencies are computed from the binary with `dpkg-shlibdeps`
plus the QML module packages, `libqt6svg6`, `qt6-svg-plugins` and
`ca-certificates`. The RPM and Arch packages install the same files in their
distribution's usual locations.

The AppImage bundles the Qt 6 libraries, QML modules (QtQuick, Controls,
Layouts, Window, Shapes, Effects, Templates, Dialogs, QtQml), Qt platform and
image plugins (XCB and Wayland), libmpv/FFmpeg and all other shared library
dependencies (everything except glibc and GPU driver libraries), with an
`AppRun` launcher and a `qt.conf` so it runs from any directory.

Headless snapshot recipe (what CI runs, Xvfb + Mesa llvmpipe):

```sh
export HOME=/root LIBGL_ALWAYS_SOFTWARE=1 QT_QPA_PLATFORM=xcb
NYSHALE_VIDEOS_PREVIEW=layout \
NYSHALE_VIDEOS_PREVIEW_FILE="$HOME/Videos/Big_Buck_Bunny_1080p.mkv" \
NYSHALE_VIDEOS_PREVIEW_SEEK=2.4 NYSHALE_VIDEOS_PREVIEW_PAUSE=1 \
NYSHALE_VIDEOS_CAPTURE=/tmp/layout.png NYSHALE_VIDEOS_CAPTURE_DELAY=3000 \
  xvfb-run -a -s "-screen 0 1600x1000x24" ./build/nyshale-videos
```

GitHub Actions (`.github/workflows/ci.yml`) runs five jobs:

- **`test`** (Debian 13 container): builds the app + `.deb`, runs the 13 core
  tests and the 131-check UI smoke test, generates sample media with ffmpeg,
  renders 17 UI scenes, fails on QML load/runtime errors and uploads the
  `.deb` and snapshots.
- **`packages`** (matrix): native packages in each distribution's own
  container — **Fedora** (`.rpm`), **openSUSE Tumbleweed** (`.rpm`) and
  **Arch Linux** (`.pkg.tar.zst`), plus the Debian/Ubuntu `.deb` from the
  `test` job — so every package is built and linked against that
  distribution's Qt 6/mpv stack.
- **`appimage`** (Debian 13 container): builds the self-contained `.AppImage`
  and smoke-tests it headlessly under Xvfb without FUSE.
- **`windows`** (`windows-latest`, MSYS2 UCRT64): builds the app and tests,
  runs all 13 QTest cases on Mesa llvmpipe, builds the portable ZIP, extracts
  it and renders the welcome and player scenes with the toolchain stripped
  from `PATH` and `QT_OPENGL=software`, proving Qt, libmpv, FFmpeg and the
  optional bundled llvmpipe fallback come from the ZIP itself.
- **`release`** (on `v*` tags): downloads all package artifacts (including the
  Windows ZIP) and publishes them with generated release notes.

### Performance

The 0.2.2 pass keeps every feature while trimming start-up work:

- **Sheets and overlays are created on first use.** Settings (the largest QML
  component), the context menu, online subtitle search, Open URL and the
  shortcut sheet are loaded through `Loader`s and stay cached afterwards
  instead of being instantiated at launch.
- **Opening a file starts directly in the player layout.** Files/URLs from the
  command line or Files are handed to libmpv before the QML is built, so the
  welcome library, its cards and thumbnail jobs are never created only to be
  thrown away; the library is created lazily only when no video is open.
  Welcome folder browsing survives by remembering the last folder in Main.
- **`applyPreferences()` only talks to libmpv when a libmpv-related
  preference changed.** Switching theme, panel state, sidebar width, opening
  sheets, etc. no longer sends ~30 asynchronous mpv property writes each time.
- **PNG app-logo derivatives in QML** (one 256 px PNG, 6.7 KB) instead of
  decoding SVG at runtime for the brand row, title bar and About card.
- Files opened before QML are still validated: an early failure is re-emitted
  once the window is listening, so error messages/toasts behave as before.

Measured in a Debian 13 container under Xvfb + Mesa llvmpipe (median of 7
launches, page cache warm):

| Scenario | Before (0.2.1) | After (0.2.2) |
|---|---|---|
| Open a video file → window + file ready | 1084 ms | **934 ms** (−14 %) |
| RSS one second after opening a video | 330 MB | **314 MB** (−5 %) |
| Welcome window ready (empty library) | 310 ms | **242 ms** (−22 %) |
| RSS one second after welcome window | 254 MB | **232 MB** (−9 %) |

Both test suites (12 core + 131 UI checks) pass unchanged on the optimised
build.

### Tests

```sh
# 13 QTest cases: settings → libmpv mapping, playback, playlist, subtitles,
# equalizer, screenshots, history/resume gating, library sorting, etc.
# (creates a hidden VideoOutput window, so run under Xvfb)
xvfb-run -a -s "-screen 0 1280x800x24" ./build/tests/nyshale-videos-tests

# 131 UI checks: runs the real binary under Xvfb, drives it with xdotool
# (keys and mouse) and asserts on the JSON state dump the app writes when
# NYSHALE_VIDEOS_STATE_FILE is set.
xvfb-run -a -s "-screen 0 1600x1000x24" python3 tests/ui_smoke.py ./build/nyshale-videos

# Windows (MSYS2 UCRT64): 13 core cases on Mesa llvmpipe, then the packaged
# app's welcome and player renders (see "Windows" above for setup).
cd build-windows && ./nyshale-videos-tests.exe -o test-results.txt,txt
PACKAGED=1 bash ../tests/windows_smoke.sh <extracted>/nyshale-videos.exe
```

The UI smoke test covers every shortcut in the Key Bindings table that can be
driven headlessly, mouse clicks / double clicks / wheel / right-click, the
three OSC layouts, the floating and docked sidebar modes, Edge-to-Edge on and
off, sidebar side preferences, the inspector, Music Mode, picture in picture,
full screen, sheets, window controls, OSD and auto-hide, aspect-ratio
locking, Fit Window to Video, mpv.conf loading (`useMpvConfig`), and the
single-click / double-click / scroll prefs.

Every preference in `Prefs::defaults()` is wired to an observable effect and
exercised by either the core or the UI suite:

| Area | Settings verified |
|---|---|
| Appearance | theme (dark / light / auto), Liquid Glass (OSD, OSC, sidebar), Compact Interface, Edge-to-Edge Video, Lock Window Aspect Ratio, sidebar width, OSC position (floating / top / bottom), Sidebar Position (settings / playlist / plugins) |
| Sidebars | open/tab state persisted across launches (`rightSidebarOpen`, `rightSidebarTab`, `leftSidebarOpen`, `leftSidebarTab`) |
| Playback | resume playback, keep playback history, seek step, volume step, wheel seek step, single click, double click, scroll action, loop/shuffle |
| Video | hardware decoding (disabled / auto / auto (copy)), number of threads, ICC profile, deinterlace, brightness, contrast, saturation, gamma, hue, screenshot format (PNG / JPEG) |
| Audio | 10-band equalizer gains + presets, audio delay, audio track, external audio |
| Subtitles | auto load, plugin local subtitles, font, size, colour, border style (none / outline+shadow / opaque box), border size + colour, shadow offset + colour, horizontal alignment, vertical position, margins, preferred language (`slang`), subtitle delay, local matching, external files |
| Controls & sheets | Key Bindings, shortcut cheat sheet, context menu, OpenSubtitles search sheet (plugin switch, query, language), Open URL sheet, window buttons |
| Advanced | `useMpvConfig` (mpv.conf + scripts on next start), extra mpv options (applied live, override standard prefs, removed lines restore the previous values), Use mpv configuration switch, extra options |
| Plugins | Online Subtitles (blocks search when off), Local Subtitles, Playback History, Music Mode, Thumbnails, Screenshots, Equalizer |

Settings that could not be implemented honestly were **removed** rather than
left as dead switches: *Pause when minimised* (Wayland does not report
minimisation to clients), *Live Text* (macOS-only), *Force override all
key bindings* (no input.conf), *Other Styles* (a non-functional placeholder), and
unused storage keys (`showTitlebar`, `onlineSubtitleProvider`, `pluginHistory`).

## Implementation notes

- `src/player.{h,cpp}` — the single libmpv core (`Player` QML singleton):
  properties for time, duration, tracks, chapters, metadata, fps, codecs,
  speed, volume, aspect, crop, rotation, playlist, loops, shuffle, delays;
  file/URL opening, playlist editing, equalizer, preferences application,
  screenshots, subtitle/audio external files, gzipped subtitle download,
  OpenSubtitles search. mpv runs with `config=no`, `load-scripts=no`,
  `ytdl=no`, `osc=no`, `input-default-bindings=no` unless the user enables
  *Use mpv configuration and scripts*.
- `src/videooutput.{h,cpp}` — `QQuickFramebufferObject` renderer using mpv's
  OpenGL render API; chooses `gpu-dumb-mode` on llvmpipe/softpipe/swiftshader;
  passes Wayland/X11 display handles for hardware decoding.
- `src/positions.{h,cpp}` — `Positions` singleton: `positions.json` storage,
  history, progress/watched, recent list. `src/thumbnails.{h,cpp}` —
  `Thumbnails` singleton: background headless libmpv frame grab per video,
  cached in `VideosPaths::cacheFolder()`. `src/library.{h,cpp}` — folder
  listing/ordering, places, file info, watching folders for changes, and
  display paths for the QML settings.
- `src/paths.h`, `src/appsettings.{h,cpp}` — one place for data, cache,
  config, screenshots and the `NYSHALE_VIDEOS_HOME` sandbox override; the
  shared INI QSettings store and one-time import of old Unix prefs.
- `src/prefs.{h,cpp}` — `Prefs` singleton: all preferences with defaults,
  persisted through `appSettings()`, reactive `settings` map.
- `src/videosapp.{h,cpp}` — `VideosApp` singleton: preview environment
  plumbing, window bring-up, config/plugin/subtitle folders, cache clearing,
  KWin PiP script on KDE/Linux or the top-most window fallback on Windows and
  other X11 window managers. Single-instance sockets live in `main.cpp`.
- `src/platform*.cpp`, `src/inhibitor*.cpp` — selected by CMake: freedesktop
  file-manager reveal and D-Bus screen/sleep inhibition plus MPRIS on Linux;
  Explorer `/select,` reveal and `SetThreadExecutionState` inhibition on
  Windows. `src/mpris.{h,cpp}` is compiled only with Qt DBus.
- `qml/` — 37 QML files; `Theme.qml` and `Ui.qml` are singletons (`Theme`:
  dark/light tokens, accents, type, time/timecode/speed/bytes formatters;
  `Ui`: panel/tab/sheet state, OSD/toast helpers, preview scene presets).
  `Icon.qml` draws all glyphs from embedded 24×24 SVG path data with
  `QtQuick.Shapes`, so there is no external icon dependency.
- Preferences are applied live: `Prefs.settingsChanged` triggers
  `Player.applyPreferences()` (mpv options, subtitle styling, equalizer,
  extra options).

## Known limits / next steps

- IINA's JavaScript plugin runtime and plugin store are not implemented; the
  built-in tools are switchable plugins and mpv scripts can be loaded through
  the mpv configuration option. No online plugin store (no telemetry/store).
- macOS-only IINA features (Live Text, Touch Bar, native macOS window chrome)
  are not part of this app.
- Windows does not have MPRIS (a Linux desktop service) or a Windows System
  Media Transport Controls bridge yet, so hardware media keys and the Windows
  media flyout do not control playback. Screen-awake inhibition, Explorer
  reveal, top-most picture in picture and native file/folder dialogs work.
- The Windows ZIP uses the machine's OpenGL 3.3+ driver by default. On a
  GPU-less machine run `nyshale-videos-software.bat`, which selects the
  bundled modern Mesa llvmpipe (`opengl32sw.dll`). The older Mesa 11.2
  software DLL (OpenGL 3.0) is not enough for Qt 6.12's Quick backend.
- Timeline hover previews show time and chapter, not per-frame thumbnails;
  library covers are single stills (a headless libmpv frame at 10 %).
- Some MKV files with chapters may not get a library cover (the thumbnail
  worker records the duration but libmpv's image writer produces no JPEG);
  the card falls back to a placeholder.
- Key bindings are fixed to the table above and shown read-only in Settings;
  IINA's key-recording editor and input.conf editing are not implemented.
- MPRIS reports metadata and track lists; MPRIS `Seek`/`SetPosition` and full
  TrackList support are not implemented yet.
- Linux screenshots and tests in this repository were rendered headlessly
  under Xvfb/llvmpipe in a Debian 13 container; the app was also launched on a
  live KWin Wayland desktop and played a 4K AV1 video with subtitles. On
  Windows the 13 QTest cases pass on hardware OpenGL and Mesa llvmpipe, the
  packaged ZIP renders welcome/player screenshots with the build toolchain
  removed from `PATH` and its bundled llvmpipe fallback, and D3D11VA copy
  hardware decoding was observed active in mpv's log on an Intel GPU.

## Licence

Nyshale Videos is licensed under the **GNU General Public License v3.0 or
later** (`GPL-3.0-or-later`), see [LICENSE](LICENSE). It is based on the Wild OS
Videos player core (`wildorigins/wildos`, `packages/wildos-videos`,
GPL-3.0-or-later) and takes its interface and feature set as a reimplementation
of IINA 1.5 (GPL-3.0). libmpv and FFmpeg are used as separate upstream
libraries.
