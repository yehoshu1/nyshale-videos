# Changelog — Nyshale Videos

## Unreleased

### Windows support

- Windows x64 build with MSYS2 UCRT64 (Qt 6, libmpv, FFmpeg): CMake keeps
  D-Bus optional, platform sources provide Explorer file reveal and
  `SetThreadExecutionState` screen-awake inhibition, while MPRIS, the D-Bus
  inhibitor and KWin picture-in-picture remain Linux-only. Picture in picture
  on Windows uses the top-most window fallback.
- Portable self-contained ZIP (`packaging/build-windows.sh`) with Qt 6, QML
  modules/plugins, libmpv, FFmpeg, codec DLLs, MinGW runtime, CA bundle,
  `qt.conf`, README, licence and changelog.
- Preferences now live in `videos.ini` in the app config folder on every
  platform (not the Windows registry); old Linux preferences are imported
  once. Config, mpv.conf, scripts, cache and display paths share one path API;
  Windows keeps regenerable files under `cache\`. QML shows real platform
  paths. New single-instance name is hashed per user and works on Windows
  named pipes. Test/portable sandbox via `NYSHALE_VIDEOS_HOME`.
- Library path labels use Qt's relative-path API and case-insensitive prefix
  checks on Windows, so drive letters and native separators display correctly;
  file dialogs and drag/drop continue through `QUrl::fromLocalFile` and
  `toLocalFile`.
- Qt 6.12 compatibility: renamed the local context menu QML type to
  `PlayerContextMenu` so it no longer collides with the built-in
  `QtQuick.Controls.ContextMenu` attached type.
- Windows CI job: 13 QTest cases on Mesa llvmpipe, portable ZIP build, then
  extracted-ZIP render/capture smoke test with the build toolchain removed
  from `PATH`. `tests/windows_smoke.sh` covers the same flow locally.
- Optional software OpenGL fallback bundled as Mesa llvmpipe under Qt's
  `opengl32sw.dll` name with `nyshale-videos-software.bat`. The normal
  executable keeps the hardware driver; the batch file selects llvmpipe on
  machines without OpenGL 3.3+. The ZIP also ships Mesa's companion DLLs.
- Not yet implemented on Windows: System Media Transport Controls (media
  keys / media flyout) and a Windows installer.

## 0.3.0 (2026-12-28)

First public release on GitHub.

### Packaging

- Native packages built in each distribution's own environment:
  - Debian/Ubuntu `.deb` (`packaging/build-deb.sh`, Qt 6.8, shlibdeps +
    QML module deps + `libqt6svg6`, `qt6-svg-plugins`; recommends
    `qt6-wayland`);
  - Fedora and openSUSE Tumbleweed `.rpm` (`packaging/build-rpm.sh`,
    `packaging/rpm/nyshale-videos.spec.in` with per-distro Qt 6 / mpv
    requirements);
  - Arch Linux `.pkg.tar.zst` (`packaging/build-arch.sh`,
    `packaging/arch/PKGBUILD.in` with `qt6-base`, `qt6-declarative`,
    `qt6-svg`, `qt6-wayland`, `mpv`, `zlib`);
  - universal `.AppImage` (`packaging/build-appimage.sh`): bundles Qt 6
    libraries, QML modules, XCB/Wayland/image plugins, libmpv/FFmpeg and
    transitive shared libraries, `AppRun`, `qt.conf`, desktop entry and icon.
- Built and verified locally in Debian 13, Fedora 45, openSUSE Tumbleweed and
  Arch Linux containers; the AppImage passed a headless Xvfb smoke test
  without FUSE.

### GitHub Actions

- New workflow layout: `test` (tests, snapshots, `.deb`), `packages` (matrix:
  Fedora RPM, openSUSE RPM, Arch package), `appimage` (build + headless smoke
  test) and `release` (tag releases with all artifacts attached on GitHub
  Releases).
- Repository metadata: homepage/bug tracker URLs in the AppStream metainfo,
  desktop keywords, project URLs, README badges and download/install
  instructions for every format. Public GitHub repository at
  `yehoshu1/nyshale-videos`; no Code of Conduct.

## 0.2.2 (2026-12-28)

### App logo

- New app logo from the supplied logo project (dark rounded tile with three
  layered teal / blue / violet play polygons) replaces the placeholder icon:
  - `data/nyshale-videos.svg` (scalable desktop icon, hicolor theme + pixmaps),
  - `data/nyshale-logo.png` (256 px derivative used by QML),
  - shown in the welcome brand row, title bar (no video open), Settings ›
    General › About, the window/desktop icon and `docs/reference/logo.svg`.
- Package depends on `libqt6svg6` and `qt6-svg-plugins` so themed SVG icons
  also decode in `QIcon::fromTheme`.

### Performance (no features removed)

- Settings, context menu, online subtitle search, Open URL and shortcut
  sheet are now lazy `Loader`s (created on first use, then cached) instead of
  being instantiated at start-up; Settings alone is the largest QML file.
- Media passed on the command line / from Files is opened before QML is
  built, and the welcome library sits in a `Loader` that is only created when
  no video is open. Opening a video no longer instantiates the library, its
  Repeaters and local thumbnail jobs; the last browsed welcome folder is
  remembered in `Main`.
- `Player::applyPreferences()` skips all mpv option writes when no
  libmpv-related preference changed (theme, panels, sidebar width, sheet
  state, etc. no longer trigger ~30 async property sets).
- QML uses a pre-rendered 256 px PNG of the logo instead of decoding SVG for
  the brand row, title bar and About card.
- Early open failures (file passed before QML exists) are re-emitted after
  the window loads so the error UI still shows.

Measured (Debian 13 container, Xvfb + llvmpipe, median of 7 warm launches):
open file ready 1084 → 934 ms (−14 %), RSS after open 330 → 314 MB (−5 %);
welcome ready 310 → 242 ms (−22 %), RSS 254 → 232 MB (−9 %). Core tests
(12/12) and UI smoke test (131/131) still pass.

## 0.2.1 (2026-12-28)

### Settings audit — every remaining setting does what it says

- **Liquid Glass** switches now change the interface: OSD, on-screen
  controller (floating capsule, solid docked bars) and sidebars switch between
  translucent glass and opaque panels.
- **Edge-to-Edge Video** off now docks the sidebars and inspector into their
  own columns (the picture no longer runs underneath them), on either side as
  chosen by Sidebar Position; the title bar spans only the picture column.
- **Lock Window Aspect Ratio** implemented: resizing the window keeps the
  video's aspect ratio (including the title bar), in edge-to-edge mode.
- **Fit Window to Video** verified end-to-end (1360×800 → 16:9 + title bar).
- Sidebar open/tab state (`rightSidebarOpen`, `rightSidebarTab`,
  `leftSidebarOpen`, `leftSidebarTab`) is now persisted between launches.
- **Volume step** and **wheel seek step** are applied exactly (new
  `Player::adjustVolume`), including in the scroll-wheel handler.
- Subtitle **margins** and **preferred language** now reach libmpv
  (`sub-margin-x/y`, `slang`); **shadow colour** has its own swatches and
  works (libmpv aliases `sub-shadow-color` to `sub-back-color`, which was
  being overwritten with transparent black before).
- **Video threads** resets to automatic (`0`) when set back to 0.
- **Extra mpv options**: options removed from the text are restored to their
  previous values; options still apply live and may override standard prefs.
- `useMpvConfig`, `pluginScreenshots` and `pluginEqualizer` moved into the
  defaults so *Reset all settings* covers them; `pluginHistory` merged into
  `keepHistory` (the Plugins and General switches control one setting).
- Settings values read from a config file are coerced to their default types
  (hand-edited INI files with `false` / `7` work).
- Removed settings that could not work honestly on Linux: *Pause when
  minimised* (Wayland does not report minimisation), *Live Text* (macOS
  only), the disabled *Force override all key bindings* row, the fake *Other
  Styles* row, and unused keys `showTitlebar`, `onlineSubtitleProvider`,
  `pluginHistory`.
- Settings search index updated for the remaining settings.

### Functionality fixes

- Picture in picture: Ctrl+P now leaves PiP (the general "watching" shortcuts
  were disabled while PiP was active; only Esc worked). PiP keeps playback,
  seek, volume, mute, speed, loop, frame-step, subtitle-cycle and screenshot
  shortcuts; sheets/sidebar/music/full-screen shortcuts are disabled in PiP.
- Keyboard focus is handed back to the main surface when a sheet with a text
  field closes (Open URL, online subtitle search, Settings), so single-key
  shortcuts keep working after pressing Esc.
- Frame stepping (Alt+←/→) and subtitle seeking (Shift+←/→) tested; the
  latter now uses the real libmpv `sub-seek` command (it previously tried to
  set a non-existent `sub-seek` property).
- Positions are remembered correctly in all playback paths: `m_positionKnown`
  is also set from time updates and explicit seeks, not only the
  PLAYBACK_RESTART event (which headless/offscreen output may not deliver).
- Playlist "Loop playlist" no longer pretends to have a next item when the
  playlist holds a single entry.
- Continue Watching (`Positions::recent`) only lists videos with a remembered
  position or a watched mark; entries reset with "start from the beginning"
  drop off the shelf.
- Library sorting is natural and locale-independent ("Episode 2" before
  "Episode 10") even under C/POSIX locales.
- OpenSubtitles search refuses to run when the Online Subtitles plugin is
  switched off (enforced in `Player` as well as the sheet).

### Tests and CI

- New `tests/tst_videos.cpp` (Qt Test, 12 functions) covering preferences and
  persistence, every Prefs → libmpv mapping, playback/playlist/track
  operations, picture/speed/delay/loop controls, subtitles and local
  matching, equalizer, screenshots (PNG/JPEG and plugin switch), history and
  resume gating, subtitle matching, library tools. A hidden `VideoOutput`
  window gives mpv its real OpenGL render context.
- New `tests/ui_smoke.py` (131 checks): launches the real binary under Xvfb,
  drives it with xdotool (keyboard and mouse) and asserts on a JSON state
  dump enabled by `NYSHALE_VIDEOS_STATE_FILE`. Covers shortcuts, clicks,
  double clicks, wheel, right-click, OSC layouts, panels, sheets, PiP, full
  screen, OSD/auto-hide, aspect lock, Fit Window, docked/edge-to-edge modes,
  mpv.conf loading and window controls.
- CI runs both suites and still builds the `.deb` and renders the headless
  UI snapshots.
- New reference captures: Top/Bottom OSC, light theme, solid panels,
  edge-to-edge off; settings screenshots refreshed.

## 0.2.0 (2026-12-28)

First standalone release, extracted from the Nyshale monorepo
(`hyshale/apps/nyshale-videos`).

### Added

- IINA 1.5-inspired Qt 6/QML + C++ interface on libmpv/FFmpeg
  (GPL-3.0-or-later):
  - floating glass On Screen Controller plus docked Top and Bottom layouts,
    auto-hide, chaptered seek bar with hover bubble, OSD pill, resume toast;
  - Layout, Video, Audio and Subtitles sidebars (floating glass or docked
    column) with all IINA 1.5 Layout switches;
  - docked inspector with Jump, Playback Info, Filters and History modes;
  - Playlist / Chapters / Plugins sidebar, Music Mode, mini mode, picture in
    picture, full screen;
  - title bar with desktop-style minimise / maximise / close buttons (no
    macOS traffic-light decorations);
  - Settings sheet with search and 11 categories, key-binding table, shortcut
    cheat sheet, context menu, Open URL sheet, OpenSubtitles search sheet;
  - welcome library with Continue Watching, folders, locally generated covers
    and full history view.
- Playback tools: URL/HLS/RTSP/RTMP/MMS/FTP playback, playlists/queue,
  aspect/crop/rotation, picture adjustments, hardware-decoding modes, decoder
  threads, ICC/deinterlace toggles, 10-band equalizer with presets, audio and
  subtitle delay, subtitle text styling, external audio/subtitle files, local
  subtitle matching, OpenSubtitles REST search and gzip download, PNG/JPEG
  screenshots, frame stepping, optional `mpv.conf`/scripts loading and extra
  mpv options, switchable built-in plugins, single-instance handover and
  drag-and-drop.
- Packaging: `packaging/build-deb.sh` builds `nyshale-videos_<version>_<arch>.deb`
  with shlibdeps + QML module dependencies, desktop entry, AppStream
  metainfo, icon, README, LICENSE and changelog.
- CI: `.github/workflows/ci.yml` builds the app and `.deb` in Debian 13,
  renders 17 UI scenes headlessly under Xvfb + llvmpipe, checks logs for QML
  errors and uploads the `.deb` and snapshots; tagged builds publish a GitHub
  release.
- Docs and screenshots in `README.md`, `docs/reference/videos/` and
  `docs/reference/iina/`.

### Known limits

- IINA JavaScript plugin runtime and plugin store are not implemented.
- Key bindings are fixed to a Linux-adapted IINA table (read-only in Settings).
- Timeline hover shows time/chapter, not per-frame thumbnails.
- Some chaptered MKV files fall back to a placeholder library cover.
- PiP uses a KWin script when KWin is present, otherwise the X11 keep-above
  hint; Niri window rules are configured on the Nyshale shell side.
