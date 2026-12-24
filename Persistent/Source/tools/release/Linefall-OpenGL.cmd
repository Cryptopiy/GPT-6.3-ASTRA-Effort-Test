@echo off
setlocal
pushd "%~dp0"
start "" "%~dp0Linefall.exe" --rendering-method gl_compatibility --windowed --resolution 1280x720
popd
