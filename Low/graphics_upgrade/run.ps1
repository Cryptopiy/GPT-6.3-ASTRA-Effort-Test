param($stage="check")
$g='godot'
$script=(Resolve-Path graphics_upgrade/capture.gd).Path
$out=(Resolve-Path graphics_upgrade/$stage).Path
if($stage -eq "after"){
 $exe=(Resolve-Path Sierra.exe).Path
 $p=Start-Process -FilePath $exe -WindowStyle Hidden -ArgumentList '--resolution 2560x1440 --borderless --disable-vsync --audio-driver Dummy --log-file graphics_upgrade/release.log --quit-after 1400 -- graphics-capture' -PassThru
 $p.WaitForExit()
 "Exit $($p.ExitCode)" | Set-Content graphics_upgrade/after.log
 return
}
& $g --path Source --resolution 2560x1440 --borderless --position 0,0 --disable-vsync --audio-driver Dummy --script $script --quit-after 600 -- $out *> "graphics_upgrade/$stage.log"
