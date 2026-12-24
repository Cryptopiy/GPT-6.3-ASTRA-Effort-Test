from run import *
import re
folder=work/'qa'
folder.mkdir(exist_ok=True)
jobs={'collision':100,'wreck_run':20,'integration':30,'extra':30,'track':100,'lap':20}
visual=['damage_views','fleet','final_views','photos','perf','snap','w']
result=0
for job in sys.argv[1:] or list(jobs):
    args=source+(['--headless'] if job in jobs else ['--windowed','--borderless','--resolution','1280x720','--position','2548,1430','--disable-vsync','--quit-after','300'])
    if job in ['damage_views','fleet']:args+=['--rendering-method','gl_compatibility']
    args+=['--fixed-fps',str(jobs.get(job,30)),'--script','res://qa/'+job+'.gd','--','--qa']
    if job in ['wreck_run','damage_views']:args+=['--low']
    existing=set(base.glob('*.png'))
    rc=call(args,folder/job,timeout=360 if job in jobs else 130)
    dst=folder/job
    if job in visual:
        for img in set(base.glob('*.png'))-existing:
            img.replace(dst/img.name)
    s=(dst/'out.txt').read_text(encoding='utf-8',errors='replace')
    errors=[line for line in s.splitlines() if re.search('ERROR|FAIL |SCRIPT|FINISHED|FINAL index|END failed|CHECKS|FAILURES|^RESULT',line)]
    print(job,'screens',len(list(dst.glob('*.png'))),len(errors),*map(lambda a:a[:260],errors[:14]),sep='\n',flush=True)
    if rc!=0 or 'SCRIPT ERROR' in s or 'FAIL ' in s:result=1
sys.exit(result)
