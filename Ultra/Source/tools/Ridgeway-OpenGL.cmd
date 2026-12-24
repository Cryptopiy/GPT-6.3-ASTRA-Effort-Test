@echo off
cd /d "%~dp0"
start "" "%~dp0Ridgeway.exe" --rendering-method gl_compatibility --rendering-driver opengl3
