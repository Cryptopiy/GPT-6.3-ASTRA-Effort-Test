from pathlib import Path
import subprocess as sp,sys,os,re,json,statistics,math
from PIL import Image,ImageChops,ImageStat
root=Path(__file__).resolve().parents[1]
output=root/'graphics_upgrade'
d=output/sys.argv[1]
d.mkdir(exist_ok=True)
godot=r'godot'
def play(name,args,build=False,gl=False,bench=False):
 log=d/(name+'.log')
 exe=([str(root/'Solara.exe')] if build else [godot,'--path',str(root/'Source')])
 cmd=exe+['--windowed','--borderless','--position','-3100,-2000','--resolution','2560x1440','--audio-driver','Dummy','--disable-vsync','--log-file',str(log),'--quit-after','420']
 if not bench:cmd+=['--fixed-fps','60']
 elif '--bench' in args:cmd[-1]=str(int(args.split()[1])+200)
 if gl:cmd+=['--rendering-method','gl_compatibility']
 cmd[cmd.index('2560x1440')]='320x180'
 cmd+=['--','--native-qhd']+args.split()
 if gl:cmd+=['--lite']
 handle=sp.Popen(cmd,cwd=root,stdout=sp.DEVNULL,stderr=sp.STDOUT,creationflags=sp.CREATE_NO_WINDOW)
 try:rc=handle.wait(timeout=95)
 except sp.TimeoutExpired:
  handle.kill()
  handle.wait()
  raise
 lines=log.read_text('utf-8-sig',errors='replace').splitlines()
 print(name,'exit',rc,[s for s in lines if any(k in s for k in ('ERROR','WARNING','PERF','READY','SHOT','SCRIPT ERROR'))][:8],flush=True)
 if bench:
  frames=[float(s.split()[3]) for s in lines if s.startswith('FRAME ') and int(s.split()[1])>44]
  if not frames:return
  frames.sort()
  return dict(size=next((s.split(' mean_ms')[0] for s in lines if s.startswith('PERF ')),'unknown'),n=len(frames),mean_fps=1000/statistics.mean(frames),median_ms=statistics.median(frames),p95_ms=frames[math.ceil(.95*len(frames))-1],p99_ms=frames[math.ceil(.99*len(frames))-1])
 path=root/('shot'+args.split()[1]+'.png')
 if path.exists():
  path.replace(d/(name+'.png'))
  im=Image.open(d/(name+'.png'))
  print(name,im.size,flush=True)
  im.thumbnail((1152,648))
  im.convert('RGB').save(d/(name+'.jpg'),quality=92)
if 'probe' in sys.argv:play('probe','--preview coast 16.3 0 0 --fast',True)
if 'match' in sys.argv:
 for label,flag in [('city','--preview coast 16.3 0 0 --fast'),('cliff','--preview headland 13 1'),('wet','--preview mill 13 2')]:
  for build in (False,True):play(label+('_build' if build else '_source'),flag,build)
  a,b=[Image.open(d/(label+x+'.png')).convert('RGB') for x in ('_source','_build')]
  if a.size==b.size:print(label,'MAE on 255',ImageStat.Stat(ImageChops.difference(a,b)).mean,flush=True)
if 'gl' in sys.argv:play('gl','--preview coast 15 0',True,True)
if 'bench' in sys.argv:
 results={}
 for label,q in [('coast','coast 0'),('headland','headland 1'),('rain','mill 2')]:
  results[label]=play(label,'--bench 220 --sector '+q,'source' not in sys.argv,bench=True)
  print(results[label],flush=True)
  (d/'results.json').write_text(json.dumps(results,indent=2))
if 'try' in sys.argv:play('try','--preview coast 16.3 0')
if 'rain-repeat' in sys.argv:
 stats=play('repeat','--bench 760 --sector mill 2',True,False,True)
 ms=[float(l.split()[3]) for l in (d/'repeat.log').read_text('utf-8-sig').splitlines() if l.startswith('FRAME ') and int(l.split()[1])>44]
 assert len(ms)==720
 stats.update(long_frames=sum(t>1000/60 for t in ms),max_ms=max(ms))
 print(stats,flush=True)
 (d/'repeat.json').write_text(json.dumps(stats,indent=2))
