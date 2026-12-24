$g='godot'
$ErrorActionPreference='Stop'
New-Item -ItemType Directory -Force graphics_upgrade/release,graphics_upgrade/project | Out-Null
& $g --headless --path Source --export-release Windows ../graphics_upgrade/release/VelaCoast.exe *> graphics_upgrade/export.log
Get-Content graphics_upgrade/export.log -Tail 6
if($LASTEXITCODE -ne 0){exit 1}
$env:APPDATA="$pwd/graphics_upgrade/profile"
$env:VELA_QA_DIR="$pwd/graphics_upgrade/project"
& $g --path Source --borderless --resolution 2560x1440 --position 0,0 --audio-driver Dummy --fixed-fps 60 --quit-after 35 -- port shot *> graphics_upgrade/project/run.log
$env:VELA_QA_DIR="$pwd/graphics_upgrade/release"
$p=Start-Process -FilePath "$pwd/graphics_upgrade/release/VelaCoast.exe" -WindowStyle Hidden -ArgumentList '--borderless --resolution 2560x1440 --position 0,0 --audio-driver Dummy --fixed-fps 60 --quit-after 35 --log-file run.log -- port shot' -WorkingDirectory "$pwd/graphics_upgrade/release" -PassThru
$p.WaitForExit()
Get-ChildItem graphics_upgrade/release
Get-Content graphics_upgrade/project/run.log -Tail 10
Get-Content graphics_upgrade/release/run.log -Tail 10
