from pathlib import Path
import subprocess as sp,os,sys,time
root=Path(__file__).absolute().parent
engine='godot'
qa=root/'validation'
qa.mkdir(exist_ok=True)
suite='interfaces unlocks state events_check crash_physics crash_visuals drive_smoke audio_check soft_handling soft_post soft_collision soft_wheels drive_test drive_loop traffic_lap traffic_test world_routes world_run world_check world_laps crash_movie traffic_scene traffic_view light_check world_views'.split()
for t in sys.argv[1:] or suite:
    save=qa/t/'uisave'
    save.mkdir(parents=True,exist_ok=True)
    env=dict(os.environ,APPDATA=str(save),LOCALAPPDATA=str(save),XDG_DATA_HOME=save.as_posix())
    hz=30 if t in ['drive_loop','traffic_lap'] else 60 if t in ['world_laps','state','drive_smoke','interfaces','unlocks','crash_movie','crash_visuals'] else 120
    cmd=[engine,'--headless','--path','Source','--log-file',str(qa/(t+'.log')),'--fixed-fps',str(hz),'--script','res://tests/'+t+'.gd','--','--test']
    if t=='audio_check':del cmd[6:8]
    if t=='world_laps':cmd.append('--pace')
    if t in ['traffic_scene','traffic_view','light_check','world_views']:
        cmd=[engine,'--path','Source','--log-file',str(qa/(t+'.log')),'--disable-vsync','--audio-driver','Dummy','--resolution','1280x720','--borderless','--position','-3800,-2300','--fixed-fps','30','--quit-after','180','--script','res://tests/'+t+'.gd']
    start=time.monotonic()
    try:
        result=sp.run(cmd,env=env,stdout=sp.PIPE,stderr=sp.STDOUT,timeout=320,creationflags=sp.CREATE_NO_WINDOW)
        (qa/(t+'.txt')).write_bytes(result.stdout)
        print(t,'exit',result.returncode,'errors',result.stdout.count(b'ERROR:'),round(time.monotonic()-start,1),'s',flush=True)
    except sp.TimeoutExpired:print(t,'timeout',flush=True)
