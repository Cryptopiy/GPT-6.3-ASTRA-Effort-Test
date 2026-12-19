@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "PSModulePath=%SystemRoot%\System32\WindowsPowerShell\v1.0\Modules"
chcp 65001 >nul
title Sierra - Cryptopiy
rem First run downloads the official ZIP to Windows next to this file.
rem При первом запуске архив попадёт в папку Windows рядом с этим файлом.
set "ASTRA_TARGET=%~dp0Windows"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -NonInteractive -Command ^
  "$ErrorActionPreference='Stop';" ^
  "function Assert-GameHash($file,$expected) {" ^
  "  if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $expected) { throw 'SHA-256 mismatch / Контрольная сумма не совпала' }" ^
  "};" ^
  "$root=$env:ASTRA_TARGET;" ^
  "$dir=Join-Path $root 'Low';" ^
  "$game=Join-Path $dir 'Sierra.exe';" ^
  "$zip=Join-Path $root 'Low-Sierra-Win64.zip';" ^
  "if (-not (Test-Path -LiteralPath $game -PathType Leaf)) {" ^
  "  [IO.Directory]::CreateDirectory($root) | Out-Null;" ^
  "  if (-not (Test-Path -LiteralPath $zip -PathType Leaf)) {" ^
  "    Write-Host 'Downloading / Загрузка / Sierra / 69 MB';" ^
  "    $part=Join-Path $root ([IO.Path]::GetRandomFileName());" ^
  "    & (Join-Path $env:SystemRoot 'System32\curl.exe') --disable --fail --location --proto '=https' --proto-redir '=https' --retry 2 --progress-bar --output $part 'https://github.com/Cryptopiy/GPT-6.3-ASTRA-Effort-Test/releases/download/v1.0/Low-Sierra-Win64.zip';" ^
  "    if ($LASTEXITCODE -ne 0) { throw 'Download failed / Ошибка загрузки' };" ^
  "    Assert-GameHash $part '79de8d6f2b8cb372fbb6c4c4d66e6b352687d355e287794ab440798413be662b';" ^
  "    [IO.File]::Move($part,$zip);" ^
  "  };" ^
  "  Assert-GameHash $zip '79de8d6f2b8cb372fbb6c4c4d66e6b352687d355e287794ab440798413be662b';" ^
  "  Write-Host 'Extracting / Распаковка';" ^
  "  Expand-Archive -LiteralPath $zip -DestinationPath $root;" ^
  "};" ^
  "Assert-GameHash $game 'e92d767a2f389af5340f2407bd0b1cbb160affe355ebd66445bbb9354bdc2a3f';" ^
  "Write-Host 'Starting / Запуск / Sierra';" ^
  "Start-Process -FilePath $game -WorkingDirectory $dir"
if errorlevel 1 (
  echo.
  echo Launch failed. See README.md / Ошибка запуска. См. README.md
  echo https://github.com/Cryptopiy/GPT-6.3-ASTRA-Effort-Test/releases/download/v1.0/Low-Sierra-Win64.zip
  pause
  exit /b 1
)
exit /b 0
