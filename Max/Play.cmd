@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "PSModulePath=%SystemRoot%\System32\WindowsPowerShell\v1.0\Modules"
chcp 65001 >nul
title Skylane - Cryptopiy
rem First run downloads the official ZIP to Windows next to this file.
rem При первом запуске архив попадёт в папку Windows рядом с этим файлом.
set "ASTRA_TARGET=%~dp0Windows"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -NonInteractive -Command ^
  "$ErrorActionPreference='Stop';" ^
  "function Assert-GameHash($file,$expected) {" ^
  "  if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $expected) { throw 'SHA-256 mismatch / Контрольная сумма не совпала' }" ^
  "};" ^
  "$root=$env:ASTRA_TARGET;" ^
  "$dir=Join-Path $root 'Max';" ^
  "$game=Join-Path $dir 'Skylane.exe';" ^
  "$zip=Join-Path $root 'Max-Skylane-Win64.zip';" ^
  "if (-not (Test-Path -LiteralPath $game -PathType Leaf)) {" ^
  "  [IO.Directory]::CreateDirectory($root) | Out-Null;" ^
  "  if (-not (Test-Path -LiteralPath $zip -PathType Leaf)) {" ^
  "    Write-Host 'Downloading / Загрузка / Skylane / 154 MB';" ^
  "    $part=Join-Path $root ([IO.Path]::GetRandomFileName());" ^
  "    & (Join-Path $env:SystemRoot 'System32\curl.exe') --disable --fail --location --proto '=https' --proto-redir '=https' --retry 2 --progress-bar --output $part 'https://github.com/Cryptopiy/GPT-6.3-ASTRA-Effort-Test/releases/download/v1.0/Max-Skylane-Win64.zip';" ^
  "    if ($LASTEXITCODE -ne 0) { throw 'Download failed / Ошибка загрузки' };" ^
  "    Assert-GameHash $part '3a5f3cb12110f75037843b81c0d6149a060e81899a467b5d70930f893e808bd9';" ^
  "    [IO.File]::Move($part,$zip);" ^
  "  };" ^
  "  Assert-GameHash $zip '3a5f3cb12110f75037843b81c0d6149a060e81899a467b5d70930f893e808bd9';" ^
  "  Write-Host 'Extracting / Распаковка';" ^
  "  Expand-Archive -LiteralPath $zip -DestinationPath $root;" ^
  "};" ^
  "Assert-GameHash $game '626bf557a84b1824f7d638e07c0642d25130e345f8595c41de7a90164fd406f8';" ^
  "Write-Host 'Starting / Запуск / Skylane';" ^
  "Start-Process -FilePath $game -WorkingDirectory $dir"
if errorlevel 1 (
  echo.
  echo Launch failed. See README.md / Ошибка запуска. См. README.md
  echo https://github.com/Cryptopiy/GPT-6.3-ASTRA-Effort-Test/releases/download/v1.0/Max-Skylane-Win64.zip
  pause
  exit /b 1
)
exit /b 0
