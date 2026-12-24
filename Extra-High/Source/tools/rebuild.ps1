param([string] $Godot="godot", [switch] $Rebake)
$ErrorActionPreference="Stop"
Set-Location (Split-Path $PSScriptRoot)
function Invoke-SolaraStep {
    param([string] $Program, [string[]] $StepArgs)
    & $Program @StepArgs
    if ($LASTEXITCODE -ne 0) { throw "$Program failed ($LASTEXITCODE)" }
}
if ($Rebake) {
    foreach ($script in "island","dress","events") {
        Invoke-SolaraStep "python" @("tools/$script.py")
    }
}
New-Item -ItemType Directory -Force -Path "../win" | Out-Null
Invoke-SolaraStep $Godot @("--headless","--import")
Invoke-SolaraStep $Godot @("--headless","--fixed-fps","60","--","--qa")
Invoke-SolaraStep $Godot @("--headless","--fixed-fps","60","--","--qa","--reload")
Invoke-SolaraStep $Godot @("--headless","--export-release","Windows","../win/Solara.exe")
