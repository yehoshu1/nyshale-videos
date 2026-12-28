# Changelog — Nyshale Videos

## 0.2.0 (2026-12-28)

First standalone release, extracted from the Nyshale monorepo
(`hyshale/apps/nyshale-videos`).

### Added

- IINA 1.5-inspired Qt 6/QML + C++ interface on the Wild OS Videos libmpv
  engine (GPL-3.0-or-later):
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
- Live Text is shown disabled (macOS-only feature).
- Some chaptered MKV files fall back to a placeholder library cover.
- PiP uses a KWin script when KWin is present, otherwise the X11 keep-above
  hint; Niri window rules are configured on the Nyshale shell side.
