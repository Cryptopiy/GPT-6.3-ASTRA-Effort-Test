param([string]$Godot = "godot", [switch]$Test)
$ErrorActionPreference = "Stop"
$Project = Split-Path -Parent $PSScriptRoot
$Target = Join-Path $Project "build"
New-Item -ItemType Directory -Force -Path $Target | Out-Null
function Invoke-SkylaneGodot {
    & $Godot --headless --path $Project @args
    if ($LASTEXITCODE -ne 0) { throw "Godot exited with $LASTEXITCODE" }
}
Invoke-SkylaneGodot --import
if ($Test) {
    Invoke-SkylaneGodot --fixed-fps 100 --script qa/collision.gd
    Invoke-SkylaneGodot --fixed-fps 20 --script qa/wreck_run.gd -- --qa --low
    Invoke-SkylaneGodot --fixed-fps 30 --script qa/integration.gd -- --qa
    Invoke-SkylaneGodot --fixed-fps 30 --script qa/extra.gd -- --qa
    Invoke-SkylaneGodot --fixed-fps 20 --script qa/lap.gd -- --qa
    Invoke-SkylaneGodot --fixed-fps 100 --script qa/track.gd -- --qa
}
Invoke-SkylaneGodot --export-release "Windows Desktop" (Join-Path $Target "Skylane.exe")
Copy-Item (Join-Path $Project "legal") $Target -Recurse -Force
Copy-Item (Join-Path $Project "README_RU.txt") $Target -Force
Copy-Item (Join-Path $Project "tools/Skylane-OpenGL.cmd") $Target -Force
