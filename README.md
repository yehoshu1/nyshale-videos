# Nyshale Videos

**Nyshale Videos** (`nyshale-videos`) is the video and music player of the
Nyshale desktop, published here as its own standalone application. It grows out of the **Wild OS Videos** libmpv engine
(`wildorigins/wildos`, `packages/wildos-videos`, GPL-3.0-or-later) and
reproduces the look and feature set of **IINA 1.5** (`iina/iina`, GPL-3.0) as
an independent Qt 6 / QML + C++ application. No IINA or Wild OS source code is
shipped: the Swift/AppKit interface and the Wild OS QML were used as
references, and everything was reimplemented.

- Native window chrome: the title bar uses **Linux/desktop window buttons**
  (minimise, maximise/restore, close on the right, as in GNOME/KDE) — there
  are **no macOS traffic-light decorations**.
- Everything stays on this PC: no accounts, no telemetry, no paid services.
  The only network requests are ones the user starts (opening a link, or
  searching for and downloading a subtitle from OpenSubtitles).

| IINA 1.5 reference | Nyshale Videos |
|---|---|
| ![IINA layout sidebar](docs/reference/iina/layout-sidebar.png) | ![Nyshale Videos layout sidebar](docs/reference/videos/layout.png) |
| ![IINA docked UI](docs/reference/iina/docked-ui.png) | ![Nyshale Videos docked inspector](docs/reference/videos/docked.png) |
| ![IINA settings, Video](docs/reference/iina/settings-video.png) | ![Nyshale Videos settings, Video](docs/reference/videos/settings-video.png) |
| ![IINA settings, Subtitles](docs/reference/iina/settings-subtitles.png) | ![Nyshale Videos settings, Subtitles](docs/reference/videos/settings-subtitles.png) |

More screenshots: [welcome library](docs/reference/videos/welcome.png),
[player + floating OSC](docs/reference/videos/player.png),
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

## Repository layout

| Path | Contents |
|---|---|
| `CMakeLists.txt` | Qt 6.8 / libmpv / zlib build of the one `nyshale-videos` executable, QML module `Nyshale.Videos`, install rules |
| `src/` | C++: libmpv player core, OpenGL video output, preferences, positions/history, thumbnails, library, MPRIS, inhibitor, app singleton and `main.cpp` |
| `qml/` | 37 QML files: theme + UI singletons, OSC (floating / top / bottom), sidebars, inspector, Music Mode, settings, sheets, welcome library |
| `data/` | Desktop entry (`org.nyshale.videos.desktop`), AppStream metainfo, scalable app icon |
| `packaging/build-deb.sh` | Builds `nyshale-videos_<version>_<arch>.deb` in Debian 13 |
| `README.md` | This document: feature map, controls, build, packaging, limits |
| `docs/reference/videos/` | Screenshots rendered from this repository (headless Xvfb + llvmpipe, plus live desktop run) |
| `docs/reference/iina/` | IINA 1.5 reference screenshots (downscaled) used for the comparison |
| `.github/workflows/ci.yml` | Debian 13 CI: build, `.deb`, headless UI snapshots, artifacts, tag release |

## Feature map

### Look and chrome

| IINA 1.5 | Nyshale Videos |
|---|---|
| Floating Liquid Glass On Screen Controller (capsule at the foot of the picture) | `OscFloating.qml`: frosted capsule with centred prev / play-pause / next, four quick buttons (playlist, PiP, subtitles, settings sidebar), time, chapter-ticked seek bar and duration. Compact variant via *Compact Interface*. |
| Docked **Top** and **Bottom** On Screen Controller | `OscTop.qml` and `OscBottom.qml`, chosen in Layout › On Screen Controller (or Settings › Interface). |
| Auto-hiding controls | Fades after 3.2 s while playing; returns on pointer movement or when paused; stays while hovering the controller; single-click behaviour can be *Play/Pause*, *Toggle Controls* or *Do Nothing*. |
| Seek bar with chapters, hover bubble | `SeekBar.qml`: chapter ticks, round thumb, scrub preview, hover bubble with time and chapter title, wheel seek. |
| Layout sidebar | `LayoutPane.qml`: Theme (Dark/Light/Auto), Liquid Glass toggles (OSD, OSC, Sidebar), Compact Interface, Edge-to-Edge Video, Lock Window Aspect Ratio, Fit Window to Video, OSC position cards (Floating/Top/Bottom), Sidebar Position pickers (Settings, Playlist and Chapters, Plugins). |
| Video sidebar | `VideoPane.qml`: track list (title, codec, resolution, fps), Aspect Ratio, Crop, Rotation, logarithmic Speed slider 0.25×–16×, Hardware Decoding toggle, Brightness / Contrast / Saturation / Gamma / Hue sliders. |
| Audio sidebar | `AudioPane.qml`: audio track picker, add external audio, Audio Delay, 10-band graphic equalizer with presets and reset, codec/volume/output info. |
| Subtitles sidebar | `SubtitlesPane.qml`: track picker incl. Off, Load from File…, Search Online…, local subtitle matches beside the video, Subtitle Delay, text style (size, colour, border style, outline width, vertical position). |
| Docked UI with inspector | `LeftInspector.qml`: full-height docked column with mode pill (Jump → Playback Info → Filters → History) and collapse button. **Jump** shows FPS / Frame / Time, editable Frame and Time fields, *Jump to Position* and Quick Access frames; **Playback Info** lists file/video/audio/subtitles/playback/mpv data; **Filters** shows active video/audio filters with toggles (deinterlace, ICC, equalizer, picture reset); **History** lists playback history with resume/remove/clear. |
| Playlist and Chapters sidebar | `PlaylistSidebar.qml`: floating glass panel, left or right as chosen. Playlist (add, shuffle, loop, clear, play, remove), Chapters (jump), Plugins. |
| Music Mode | `MusicMode.qml`: album-art stage with gradient backdrop, track title / artist / album, format chips, seek bar, large transport, shuffle / loop, volume, screenshot, playlist, *Back to Video*, and an *Up Next* queue. |
| Mini player | `Ui.miniMode` (compact window, controls hidden, playlist toggle in the title bar). |
| Picture in Picture | Same window shrinks to a compact always-on-top picture with transport; on KDE/KWin a short KWin script places and keeps it above; elsewhere the window resizes and uses the X11 keep-above hint. |
| Full screen | `F` / `F11` / `Ctrl+F`; title bar and sidebars hide (sidebars can still be toggled). |
| Settings window with search and sidebar categories | `SettingsOverlay.qml`: **General, Interface, Video, Audio, Subtitles, Network, Control, Key Bindings, Advanced, Plugins, Utilities** with sub-items, live search over all settings, grouped cards, option cards for the hardware decoder (Disabled / Auto / Auto (Copy)), steppers, sliders, fields, toggles and segmented controls. |
| OSD, transient messages, resume toast | `Ui.qml` + `Stage.qml`: top-centre OSD pill with icon and bar (volume, speed, seek, picture, equalizer, …), bottom toast with *Start over* / *Back to m:ss* resume offer, notices for screenshots/subtitles/downloads. |
| Right-click menu | `ContextMenu.qml`: play/pause, next/previous, sidebar/inspector toggles, submenus for Speed, Audio, Subtitles, Aspect Ratio, Rotation, screenshot, loop file/playlist, shuffle, PiP, full screen, Music Mode, online subtitle search, Show in Files, playback info, settings. |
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
  for the Nyshale media capsule, lock screen and media keys; `Raise()` brings
  the window forward.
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
  under `~/.cache/nyshale-videos/subtitles/` and loads it immediately.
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

| Path | Content |
|---|---|
| `~/.local/share/nyshale-videos/positions.json` | Playback positions, watched marks and history (max 2000 entries, trimmed oldest first) |
| `~/.local/share/nyshale-videos/plugins/` | User plugin folder (opened from Plugins) |
| `~/.cache/nyshale-videos/` | Video cover thumbnails (made locally by a headless libmpv) |
| `~/.cache/nyshale-videos/subtitles/` | Downloaded subtitles |
| `~/Pictures/Screenshots/` | Screenshots |
| `~/.config/nyshale/videos.conf` | QSettings preferences (`Prefs`) |
| `~/.config/nyshale-videos/mpv.conf`, `scripts/` | Only read when *Use mpv configuration and scripts* is enabled in Settings › Advanced (`config=yes`, `load-scripts=yes`, `config-dir` set to this folder) |
| `~/.config/nyshale-videos/` | Configuration folder (opened from Settings) |

### Plugins

IINA's built-in tools are exposed as switchable plugins in the Plugins pane
(and Settings › Plugins): **Online Subtitles, Local Subtitles, Playback
History, Music Mode, Thumbnails, Screenshots, Equalizer**. Each switch is
honoured by the player/UI. IINA's JavaScript plugin runtime (`iina.*` API) is
*not* embedded; for mpv-level extensibility the app can load `mpv.conf` and
mpv scripts from its config folder (Settings › Advanced).

### Settings categories

- **General** — resume playback, playback history, pause when minimised,
  library info, config folder shortcut, About.
- **Interface** — theme, Liquid Glass, compact interface, edge-to-edge video,
  lock window aspect ratio, OSD, sidebar width, OSC position cards, single /
  double click, scroll wheel, volume step, wheel seek step, sidebar positions.
- **Video** — number of threads, hardware decoder option cards, Live Text
  (shown disabled: macOS-only feature), ICC profile, deinterlace, screenshot
  format, picture adjustments with reset.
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
| `S` / `B` / `I` | Settings sidebar / playlist and chapters / inspector |
| `G` | Search online subtitles |
| `T` | Music Mode |
| `Ctrl+P` | Picture in picture |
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

## Building and testing

Requirements on Debian 13: `cmake` (≥ 3.25), `ninja-build`, `g++`, `pkg-config`,
`qt6-base-dev` (Core, Gui, Widgets, DBus, OpenGL), `qt6-declarative-dev`
(Qml, Quick, QuickControls2), `libmpv-dev`, `zlib1g-dev`. Runtime: Qt 6.8
libraries, QML modules used by the app (QtQuick, Controls, Layouts, Window,
Shapes, Effects, Templates, Dialogs, QtQml.WorkerScript, QtCore),
`libmpv2`, `ca-certificates`, and a font (Inter recommended; DejaVu fallback).

```sh
# build
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build
./build/nyshale-videos path/to/video.mp4

# .deb (Debian 13 container; CI job `build` in .github/workflows/ci.yml)
VERSION=0.2.0 bash packaging/build-deb.sh
# writes dist/nyshale-videos_<version>_<arch>.deb
```

The package installs `/usr/bin/nyshale-videos`,
`/usr/share/applications/org.nyshale.videos.desktop`,
`/usr/share/metainfo/org.nyshale.videos.metainfo.xml`, the scalable app icon
and `/usr/share/doc/nyshale-videos/` (README and copyright).
Dependencies are computed from the binary with `dpkg-shlibdeps` plus the QML
module packages and `ca-certificates`.

Headless snapshot recipe (what CI runs, Xvfb + Mesa llvmpipe):

```sh
export HOME=/root LIBGL_ALWAYS_SOFTWARE=1 QT_QPA_PLATFORM=xcb
NYSHALE_VIDEOS_PREVIEW=layout \
NYSHALE_VIDEOS_PREVIEW_FILE="$HOME/Videos/Big_Buck_Bunny_1080p.mkv" \
NYSHALE_VIDEOS_PREVIEW_SEEK=2.4 NYSHALE_VIDEOS_PREVIEW_PAUSE=1 \
NYSHALE_VIDEOS_CAPTURE=/tmp/layout.png NYSHALE_VIDEOS_CAPTURE_DELAY=3000 \
  xvfb-run -a -s "-screen 0 1600x1000x24" ./build/nyshale-videos
```

The CI job builds the app and `.deb`, generates a tiny chaptered MKV with
ffmpeg plus a matching `.srt` and three more clips, renders 17 scenes, fails
on QML load/runtime errors in the logs, and uploads the `.deb` and snapshots
as artifacts.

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
  cached under `~/.cache/nyshale-videos`. `src/library.{h,cpp}` — folder
  listing/ordering, places, file info, watching folders for changes.
- `src/prefs.{h,cpp}` — `Prefs` singleton: all preferences with defaults,
  persisted in QSettings, reactive `settings` map.
- `src/videosapp.{h,cpp}` — `VideosApp` singleton: single-instance socket,
  preview environment plumbing, window bring-up, config/plugin/subtitle
  folders, cache clearing, KWin PiP script or X11 fallback.
- `src/mpris.{h,cpp}` — MPRIS 2 root+player adaptors. `src/inhibitor.{h,cpp}`
  — screen/sleep inhibition over D-Bus.
- `qml/` — 37 QML files; `Theme.qml` and `Ui.qml` are singletons (`Theme`:
  dark/light tokens, accents, type, time/timecode/speed/bytes formatters;
  `Ui`: panel/tab/sheet state, OSD/toast helpers, preview scene presets).
  `Icon.qml` draws all glyphs from embedded 24×24 SVG path data with
  `QtQuick.Shapes`, so there is no external icon dependency.
- Preferences are applied live: `Prefs.settingsChanged` triggers
  `Player.applyPreferences()` (mpv options, subtitle styling, equalizer,
  extra options).

## Using it with the Nyshale desktop

- `.desktop`: `org.nyshale.videos.desktop` (`Exec=nyshale-videos %U`, MIME
  list incl. `x-scheme-handler/http`, `https`).
- MPRIS bus name: `org.mpris.MediaPlayer2.nyshalevideos`, object
  `/org/mpris/MediaPlayer2`; metadata and playback status are emitted for the
  shell's media capsule, lock screen and media keys.
- PiP uses a KWin script when KWin is running, else resize + X11 keep-above.
  Niri floating/PiP window rules for class `nyshale-videos` are configured in
  the Nyshale shell's generated Niri config (`niri_config.rs`).
- The app was extracted from the Nyshale monorepo (`hyshale/apps/nyshale-videos`)
  into this standalone project; its executable name, desktop id, data
  locations and MPRIS identity are unchanged.

## Known limits / next steps

- IINA's JavaScript plugin runtime and plugin store are not implemented; the
  built-in tools are switchable plugins and mpv scripts can be loaded through
  the mpv configuration option. No online plugin store (no telemetry/store).
- Live Text (macOS 13+) is shown disabled in Settings › Video.
- Niri window-rule integration (floating/PiP) and shell media-pill consumption
  are on the Nyshale shell side.
- Timeline hover previews show time and chapter, not per-frame thumbnails;
  library covers are single stills (a headless libmpv frame at 10 %).
- Some MKV files with chapters may not get a library cover (the thumbnail
  worker records the duration but libmpv's image writer produces no JPEG);
  the card falls back to a placeholder.
- Key bindings are fixed to the table above and shown read-only in Settings;
  IINA's key-recording editor and input.conf editing are not implemented.
- MPRIS reports metadata/track lists; MPRIS `Seek`/`SetPosition` and full
  TrackList support follow the Wild OS Videos implementation.
- Screenshots and tests in this repository were rendered headlessly under
  Xvfb/llvmpipe in a Debian 13 container; the app was also launched on a live
  KWin Wayland desktop and played a 4K AV1 video with subtitles.

## Licence

Nyshale Videos is licensed under the **GNU General Public License v3.0 or
later** (`GPL-3.0-or-later`), see [LICENSE](LICENSE). It derives from the
Wild OS Videos libmpv engine (GPL-3.0-or-later) and takes its interface and
feature set as a reimplementation of IINA 1.5 (GPL-3.0).
