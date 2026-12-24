import sys,os,subprocess,pathlib
base=pathlib.Path.cwd()
work=base/'graphics_upgrade'
g=r'godot'
app=os.environ.get('APPDATA',r'.')
os.environ.update(APPDATA=str(work/'user'),LOCALAPPDATA=str(work/'local'),TEMP=str(work/'tmp'),TMP=str(work/'tmp'),PYTHONDONTWRITEBYTECODE="1")
for sub in ['user','local','tmp']:(work/sub).mkdir(exist_ok=True)
def call(args,folder,exe=g,timeout=140):
    folder.mkdir(exist_ok=True,parents=True)
    with open(folder/'out.txt','w') as f:
        p=subprocess.Popen([str(exe),'--log-file',str(folder/'log.txt'),'--audio-driver','Dummy']+args,cwd=base,stdout=f,stderr=subprocess.STDOUT,creationflags=0x08000000)
        print(folder.name,p.pid,flush=True)
        try: rc=p.wait(timeout)
        except subprocess.TimeoutExpired:
            p.kill()
            rc=p.wait()
            print('TIMEOUT',flush=True)
    print(rc,flush=True)
    return rc
source=['--path','Source']
def main():
    job,*a=sys.argv[1:]
    if job=='import':
        return call(source+['--headless','--import'],work/'import')
    dest,only,res,*extra=a
    folder=work/dest
    os.environ.update(SKY_CAP=folder.as_posix(),SKY_ONLY=only,SKY_WIDTH=res.split('x')[0],SKY_HEIGHT=res.split('x')[1])
    args=['--windowed','--borderless','--resolution',res,'--position','4500,2800','--disable-vsync','--quit-after','600','--fixed-fps','60','--script',str(work/'capture.gd')]+extra+['--','--qa']
    if job in ['testfps','fps']:
        args=['--windowed','--borderless','--resolution',res,'--position','2548,1430','--disable-vsync','--quit-after','6000','--script',str(work/'benchmark.gd')]+extra+['--','--qa']
    if job=='original':return call(['--main-pack',str(base/'Skylane.pck')]+args,folder)
    if job in ['capture','testfps']:return call(source+args,folder)
    index=args.index('--script')
    args=args[:index]+args[index+2:]+['--graphics-bench' if job=='fps' else '--graphics-views']
    if 'gl_compatibility' in extra:args+=['--low']
    if job=='editor':return call(source+args,folder)
    return call(args,folder,(work/'stage' if job=='staged' else base)/'Skylane.exe')
if __name__=='__main__':sys.exit(main())
