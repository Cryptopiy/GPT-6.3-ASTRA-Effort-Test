@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "PSModulePath=%SystemRoot%\System32\WindowsPowerShell\v1.0\Modules"
chcp 65001 >nul
title Daybreak - Cryptopiy
rem First run downloads the official ZIP to Windows next to this file.
rem При первом запуске архив попадёт в папку Windows рядом с этим файлом.
set "ASTRA_TARGET=%~dp0Windows"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -NonInteractive -Command ^
  "$ErrorActionPreference='Stop';" ^
  "function Assert-GameHash($file,$expected) {" ^
  "  if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $expected) { throw 'SHA-256 mismatch / Контрольная сумма не совпала' }" ^
  "};" ^
  "$root=$env:ASTRA_TARGET;" ^
  "$dir=Join-Path $root 'High';" ^
  "$game=Join-Path $dir 'Daybreak.exe';" ^
  "$zip=Join-Path $root 'High-Daybreak-Win64.zip';" ^
  "if (-not (Test-Path -LiteralPath $game -PathType Leaf)) {" ^
  "  [IO.Directory]::CreateDirectory($root) | Out-Null;" ^
  "  if (-not (Test-Path -LiteralPath $zip -PathType Leaf)) {" ^
  "    Write-Host 'Downloading / Загрузка / Daybreak / 192 MB';" ^
  "    $part=Join-Path $root ([IO.Path]::GetRandomFileName());" ^
  "    & (Join-Path $env:SystemRoot 'System32\curl.exe') --disable --fail --location --proto '=https' --proto-redir '=https' --retry 2 --progress-bar --output $part 'https://github.com/Cryptopiy/GPT-6.3-ASTRA-Effort-Test/releases/download/v1.0/High-Daybreak-Win64.zip';" ^
  "    if ($LASTEXITCODE -ne 0) { throw 'Download failed / Ошибка загрузки' };" ^
  "    Assert-GameHash $part '5977806919454c297e4caa7b861b800c39aada81f2b0082ee425322c50e74c01';" ^
  "    [IO.File]::Move($part,$zip);" ^
  "  };" ^
  "  Assert-GameHash $zip '5977806919454c297e4caa7b861b800c39aada81f2b0082ee425322c50e74c01';" ^
  "  Write-Host 'Extracting / Распаковка';" ^
  "  Expand-Archive -LiteralPath $zip -DestinationPath $root;" ^
  "};" ^
  "Assert-GameHash $game 'da509b3a03a244b34391647dcd2742e290fddfe4bdda842837bbb2c74057853e';" ^
  "Write-Host 'Starting / Запуск / Daybreak';" ^
  "Start-Process -FilePath $game -WorkingDirectory $dir"
if errorlevel 1 (
  echo.
  echo Launch failed. See README.md / Ошибка запуска. См. README.md
  echo https://github.com/Cryptopiy/GPT-6.3-ASTRA-Effort-Test/releases/download/v1.0/High-Daybreak-Win64.zip
  pause
  exit /b 1
)
exit /b 0
