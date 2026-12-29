@echo off
rem Starts Nyshale Videos on the bundled Mesa llvmpipe renderer.
rem Use this on machines without a usable OpenGL 3.3+ graphics driver.
setlocal
set "QT_OPENGL=software"
set "GALLIUM_DRIVER=llvmpipe"
set "LIBGL_ALWAYS_SOFTWARE=1"
start "" "%~dp0nyshale-videos.exe" %*
endlocal
