from pathlib import Path
import subprocess as sp
b=Path(__file__).parent.resolve()
exe=b.parent/'Solara.exe'
for name,args in [('build_qa',['--headless','--fixed-fps','60','--','--qa']),('build_reload',['--headless','--fixed-fps','60','--','--qa','--reload']),('smoke',[]),('gl_smoke',['--rendering-method','gl_compatibility','--','--lite'])]:
 log=b/(name+'.log')
 cmd=[str(exe),'--audio-driver','Dummy','--log-file',str(log)]
 if 'smoke' in name:cmd+=['--windowed','--position','-1800,-1400','--resolution','1280x720','--quit-after','32']
 cmd+=args
 r=sp.run(cmd,cwd=b.parent,timeout=140,creationflags=sp.CREATE_NO_WINDOW)
 lines=log.read_text('utf-8-sig',errors='replace').splitlines()
 print(name,r.returncode,[x for x in lines if x.startswith(('RESULT','FAIL','SOLARA','ERROR','SCRIPT ERROR','WARNING','SHADER ERROR','Vulkan','OpenGL'))][:12],flush=True)
