@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "PSModulePath=%SystemRoot%\System32\WindowsPowerShell\v1.0\Modules"
chcp 65001 >nul
title VelaCoast - Cryptopiy
rem First run downloads the official ZIP to Windows next to this file.
rem При первом запуске архив попадёт в папку Windows рядом с этим файлом.
set "ASTRA_TARGET=%~dp0Windows"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -NonInteractive -Command ^
  "$ErrorActionPreference='Stop';" ^
  "function Assert-GameHash($file,$expected) {" ^
  "  if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $expected) { throw 'SHA-256 mismatch / Контрольная сумма не совпала' }" ^
  "};" ^
  "$root=$env:ASTRA_TARGET;" ^
  "$dir=Join-Path $root 'Medium';" ^
  "$game=Join-Path $dir 'VelaCoast.exe';" ^
  "$zip=Join-Path $root 'Medium-VelaCoast-Win64.zip';" ^
  "if (-not (Test-Path -LiteralPath $game -PathType Leaf)) {" ^
  "  [IO.Directory]::CreateDirectory($root) | Out-Null;" ^
  "  if (-not (Test-Path -LiteralPath $zip -PathType Leaf)) {" ^
  "    Write-Host 'Downloading / Загрузка / VelaCoast / 96 MB';" ^
  "    $part=Join-Path $root ([IO.Path]::GetRandomFileName());" ^
  "    & (Join-Path $env:SystemRoot 'System32\curl.exe') --disable --fail --location --proto '=https' --proto-redir '=https' --retry 2 --progress-bar --output $part 'https://github.com/Cryptopiy/GPT-6.3-ASTRA-Effort-Test/releases/download/v1.0/Medium-VelaCoast-Win64.zip';" ^
  "    if ($LASTEXITCODE -ne 0) { throw 'Download failed / Ошибка загрузки' };" ^
  "    Assert-GameHash $part '913ff6b8bdad97d324f25492d7e10a51f3b706dbc4c4260cd4f6eee6047b6292';" ^
  "    [IO.File]::Move($part,$zip);" ^
  "  };" ^
  "  Assert-GameHash $zip '913ff6b8bdad97d324f25492d7e10a51f3b706dbc4c4260cd4f6eee6047b6292';" ^
  "  Write-Host 'Extracting / Распаковка';" ^
  "  Expand-Archive -LiteralPath $zip -DestinationPath $root;" ^
  "};" ^
  "Assert-GameHash $game 'b4e550d6821d41de8e91921667ea342e8ebd36d3b76394e95da9efb34b6d3c12';" ^
  "Write-Host 'Starting / Запуск / VelaCoast';" ^
  "Start-Process -FilePath $game -WorkingDirectory $dir"
if errorlevel 1 (
  echo.
  echo Launch failed. See README.md / Ошибка запуска. См. README.md
  echo https://github.com/Cryptopiy/GPT-6.3-ASTRA-Effort-Test/releases/download/v1.0/Medium-VelaCoast-Win64.zip
  pause
  exit /b 1
)
exit /b 0
