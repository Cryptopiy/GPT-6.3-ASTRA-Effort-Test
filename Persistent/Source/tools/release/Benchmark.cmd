@echo off
setlocal
pushd "%~dp0"
echo LINEFALL / Benchmark / Forward+
echo Four driving scenes. Your saved profile is not used.
start "" /wait "%~dp0Linefall.exe" --windowed --resolution 1920x1080 --disable-vsync -- --benchmark
if errorlevel 1 (
  echo The game could not start. Try Linefall-OpenGL.cmd.
  pause
) else (
  if exist "%APPDATA%\Linefall\Linefall_benchmark.txt" start "" notepad.exe "%APPDATA%\Linefall\Linefall_benchmark.txt"
)
popd
