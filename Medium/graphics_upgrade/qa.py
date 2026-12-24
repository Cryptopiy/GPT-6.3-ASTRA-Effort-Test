import subprocess,os,pathlib,time
root=pathlib.Path('graphics_upgrade').resolve()
os.environ['APPDATA']=str(root/'profile')
godot='godot'
for name in 'crashtest extended jumpplay flighttest hilltest physics_lab stream_check verify'.split():
 path=root/(name+'.log')
 try:
  result=subprocess.run([godot,'--headless','--path','Source','--log-file',str(path),'--script','res://tools/'+name+'.gd','--','audit'],timeout=160)
  s=path.read_text(encoding="utf-8",errors="replace")
  print(name,result.returncode,[line for line in s.splitlines() if 'ERROR' in line][:4],s[-160:],flush=True)
 except Exception as e:print(e)
