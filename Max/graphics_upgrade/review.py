"""Run one graphics process at a time. Start from the project root."""
from run import *
def stage(name,script,*args):
    print(name,flush=True)
    with (work/(name+'.log')).open('wb') as out:
        ret=subprocess.run([sys.executable,'-B','-u',str(work/(script+'.py')),*args],stdout=out,stderr=subprocess.STDOUT,creationflags=0x08000000)
    print(name,'rc',ret.returncode,flush=True)
    if ret.returncode:sys.exit(ret.returncode)
if __name__=='__main__':
    if '--capture' in sys.argv:
        stage('after-run','run','exe','after','','2560x1440')
    stage('editor-run','run','editor','editor','','2560x1440')
    stage('validate','verify_frames')
    stage('opengl-run','run','exe','opengl','drive,coast,palms,rain','1280x720','--rendering-method','gl_compatibility')
    stage('smoke','smoke')
    if '--measure' in sys.argv:
        stage('measure-run','run','fps','measure','','2560x1440')
    if '--visual' in sys.argv:
        stage('visual-complete','checks','damage_views','fleet','final_views','photos','perf','snap','w')
