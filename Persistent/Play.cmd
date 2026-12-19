@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "PSModulePath=%SystemRoot%\System32\WindowsPowerShell\v1.0\Modules"
chcp 65001 >nul
title Linefall - Cryptopiy
rem First run downloads the official ZIP to Windows next to this file.
rem При первом запуске архив попадёт в папку Windows рядом с этим файлом.
set "ASTRA_TARGET=%~dp0Windows"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -NonInteractive -Command ^
  "$ErrorActionPreference='Stop';" ^
  "function Assert-GameHash($file,$expected) {" ^
  "  if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $expected) { throw 'SHA-256 mismatch / Контрольная сумма не совпала' }" ^
  "};" ^
  "$root=$env:ASTRA_TARGET;" ^
  "$dir=Join-Path $root 'Persistent';" ^
  "$game=Join-Path $dir 'Linefall.exe';" ^
  "$zip=Join-Path $root 'Persistent-Linefall-Win64.zip';" ^
  "if (-not (Test-Path -LiteralPath $game -PathType Leaf)) {" ^
  "  [IO.Directory]::CreateDirectory($root) | Out-Null;" ^
  "  if (-not (Test-Path -LiteralPath $zip -PathType Leaf)) {" ^
  "    Write-Host 'Downloading / Загрузка / Linefall / 787 MB';" ^
  "    $part=Join-Path $root ([IO.Path]::GetRandomFileName());" ^
  "    & (Join-Path $env:SystemRoot 'System32\curl.exe') --disable --fail --location --proto '=https' --proto-redir '=https' --retry 2 --progress-bar --output $part 'https://github.com/Cryptopiy/GPT-6.3-ASTRA-Effort-Test/releases/download/v1.0/Persistent-Linefall-Win64.zip';" ^
  "    if ($LASTEXITCODE -ne 0) { throw 'Download failed / Ошибка загрузки' };" ^
  "    Assert-GameHash $part 'bd0614f026996e33cc9992737ee29db70142b7cd19db02298b2e456016b0ff3a';" ^
  "    [IO.File]::Move($part,$zip);" ^
  "  };" ^
  "  Assert-GameHash $zip 'bd0614f026996e33cc9992737ee29db70142b7cd19db02298b2e456016b0ff3a';" ^
  "  Write-Host 'Extracting / Распаковка';" ^
  "  Expand-Archive -LiteralPath $zip -DestinationPath $root;" ^
  "};" ^
  "Assert-GameHash $game '8171f7dc8bcb49aec302d3a2cbf3783a0dab6af373551804bcff6a08d6db4371';" ^
  "Assert-GameHash (Join-Path $dir 'LinefallPress.dll') 'd5295114e26da1bea965b48065273db16b328f15ae085cc7af71e110ac9bf5ca';" ^
  "Write-Host 'Starting / Запуск / Linefall';" ^
  "Start-Process -FilePath $game -WorkingDirectory $dir"
if errorlevel 1 (
  echo.
  echo Launch failed. See README.md / Ошибка запуска. См. README.md
  echo https://github.com/Cryptopiy/GPT-6.3-ASTRA-Effort-Test/releases/download/v1.0/Persistent-Linefall-Win64.zip
  pause
  exit /b 1
)
exit /b 0
