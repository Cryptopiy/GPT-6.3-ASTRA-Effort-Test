$g='godot'
foreach($name in 'systems','savetest','roadtest','lap','airtest','crash','performance'){
 $env:APPDATA="$($PWD.Path)/graphics_upgrade/testing/$name"
 New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
 $flags=@('--headless')
 if($name -eq "savetest"){& $g --headless --path Source --script res://tools/qa/savetest.gd -- write *> graphics_upgrade/write-test.log}
 if($name -eq "performance"){$flags=@('--resolution','2560x1440','--borderless','--disable-vsync','--audio-driver','Dummy')}
 & $g @flags --path Source --script "res://tools/qa/$name.gd" --quit-after 15000 *> "graphics_upgrade/test-$name.log"
 "$name $LASTEXITCODE"
 Get-Content "graphics_upgrade/test-$name.log" -Tail 2
}