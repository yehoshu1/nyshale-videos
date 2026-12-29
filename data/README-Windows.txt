Nyshale Videos for Windows
==========================

This folder is self-contained.

Normal start: run nyshale-videos.exe. It uses the PC's OpenGL 3.3+ graphics
driver (the graphics-card driver on a normal PC).

No usable graphics driver (virtual machine, remote desktop, basic display)?
Run nyshale-videos-software.bat instead. It selects the bundled modern Mesa
llvmpipe renderer (opengl32sw.dll plus its companion DLLs). Qt only loads
opengl32sw.dll when software OpenGL is requested or desktop OpenGL fails, so
the normal executable leaves a working hardware driver in charge.

Files you open stay where they are. Preferences, mpv.conf and scripts live in
%LOCALAPPDATA%\nyshale-videos\ (videos.ini, mpv.conf, scripts\). Playback
history is positions.json in the same folder. Thumbnails and downloaded
subtitles are kept in %LOCALAPPDATA%\nyshale-videos\cache\. Screenshots go to
Pictures\Screenshots.

To run from a terminal:

    nyshale-videos.exe [FILE|URL...]
    nyshale-videos.exe --help
    nyshale-videos.exe --version

Optionally set NYSHALE_VIDEOS_HOME=<folder> to keep the Videos folder, data,
cache, config and screenshots together under one directory.

Windows uses Explorer for "Show in Files", SetThreadExecutionState to keep the
screen awake during video playback, and does not install MPRIS (a Linux desktop
service) or System Media Transport Controls yet. Picture in picture uses the
normal top-most window behaviour.

Nyshale Videos is free software under GPL-3.0-or-later (see LICENSE). libmpv,
FFmpeg, Qt and Mesa are separate upstream libraries; see their upstream
projects for their licence texts and corresponding sources.
