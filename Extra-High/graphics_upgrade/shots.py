from pathlib import Path
import subprocess as sp,sys,os,time
from PIL import Image
root=Path(__file__).resolve().parents[1]
dst=root/'graphics_upgrade'/sys.argv[1]
dst.mkdir(exist_ok=True)
godot=r'godot'
shots=dict(start="coast 16.3 0 0 --fast",city="bay 15 0",garage="garage 16.3 0",rain="bay 13 2",night="coast 23 0",mountain="pass 12 1",valley="valley 15 0",farm="farm 16 0",bridge="bay 16 1 --fast",seaside="headland 13 1",village="bourg 15 0",mill="mill 13 2",main="central 15 0",impact="coast 16 0 0 --impact 60 1 0 --settle",map="map 16 0",tunnel="tunnel 14 0",snow="summit 14 2",desert="desert 14 0")
for name in sys.argv[2:]:
    arg=shots[name].split()
    logfile=dst/(name+'.log')
    exe=('build' in dst.name)
    cmd=([str(root/'Solara.exe')] if exe else [godot,'--path',str(root/'Source')])+['--audio-driver','Dummy','--windowed','--position','-3100,-2000','--resolution','2560x1440','--fixed-fps','60','--log-file',str(logfile),'--quit-after','30']
    if 'gl' in dst.name: cmd+=['--rendering-method','gl_compatibility']
    cmd+=['--','--preview']+arg
    if 'gl' in dst.name:cmd+=['--lite']
    sp.run(cmd,cwd=root,stdout=sp.DEVNULL,stderr=sp.STDOUT,timeout=100,creationflags=sp.CREATE_NO_WINDOW)
    path=root/('shot'+arg[0]+'.png')
    if not path.exists():path=root.parent/path.name if exe else path
    if path.parent!=root or not path.is_file():
        print('FAILED',name,logfile.read_text('utf8')[-1300:],flush=True);break
    path.replace(dst/(name+'.png'))
    im=Image.open(dst/(name+'.png'))
    print(name,im.size, [s for s in logfile.read_text('utf8').splitlines() if 'ERROR' in s or 'SHOT' in s][:3],flush=True)
    im.thumbnail((1024,576))
    im.save(dst/(name+'.jpg'),quality=92)

