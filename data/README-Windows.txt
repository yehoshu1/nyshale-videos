Nyshale Videos for Windows
==========================

This folder is self-contained. Run nyshale-videos.exe.

Nyshale Videos needs a working OpenGL 3.3+ graphics driver. On a normal PC
that is the graphics-card driver. On a virtual machine or remote desktop with
no usable OpenGL, install a modern Mesa llvmpipe OpenGL driver for Windows
(as the Windows CI job does) and place its opengl32.dll with its companion
DLLs where the app can load them; the older Qt software OpenGL DLL
(Mesa 11.2 / OpenGL 3.0) is not sufficient for Qt 6.12 Quick.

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
FFmpeg and Qt are separate upstream libraries; see their upstream projects
for their licence texts and corresponding sources.
