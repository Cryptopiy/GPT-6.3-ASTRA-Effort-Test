"""Run bounded tests in the source project. A successful process alone is
insufficient, since a command-line timeout can exit Godot with code zero.
The game profile is disabled by the scripts. No graphical driver is used.
"""
import argparse
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
CARS='Pico Vesper Ferro Strale Caligo Mirra Riva Skarn Bison Lido'
# Name, completion marker, time step in Hz (zero = real time), extra switches.
SUITE=[
    ('main', 'BUILD RESULT checks 23 failures 0', 30, '--check-build'),
    ('assets', 'TRIANGLES 474319 FAILURES 0', 100, ''),
    ('mesh_check', 'Lido / parts ', 100, CARS),
    ('ui_check', 'FAILED 0 commands', 100, ''),
    ('input_drive','INPUT TESTS 32 FAILURES 0',100,''),
    ('state_check','FAILURES 0 WRECK',100,''),
    ('events_check','ERROR_COUNT 0',100,''),
    ('drive_bench','CHECKS 94 failed 0',100,''),
    ('grip','GRIP CHECKS 49 FAILURES 0',100,''),
    ('effects_check','EFFECT CHECKS 211 FAILURES 0',100,''),
    ('climate_check','CLIMATE 138 FAILURES 0',100,''),
    ('traffic_check','TRAFFIC FAILED 0',100,'trace'),
    ('passing','PASSING 12 failures 0',100,''),
    ('places_check','SITES 34/34',100,''),
    ('jumps','Jump failures 0 / 9 scored',100,''),
    ('runup','RUNUP goals 30 failed 0',100,''),
    ('wall_test','WALL CHECKS 136 FAILURES 0 impacts 16',100,''),
    ('footage','CAPTURE 1215 frames 2 strikes',30,'--slow-motion'),
    ('lap','Lap validation / failures 0',100,'scan'),
    ('audio_check','AUDIO 46/46',0,''),
    ('trials','LIVE COURSES 20 FAILED 0 RECORDS 20',100,''),
    ('full_lap','FULL LAP FAILURES 0',100,'twice')
]
def run(args):
    directory=args.out.resolve()
    directory.mkdir(exist_ok=True,parents=True)
    (directory/'tests').mkdir(exist_ok=True)
    env={**os.environ,'BASE':str(directory)}
    godot=[args.godot,'--headless','--path',str(ROOT)]
    jobs=[]
    if not args.skip_import:
        jobs.append(('import',godot+['--import'],'Godot Engine v4.7.'))
    for key,marker,hz,flags in SUITE:
        if args.only and key not in args.only:
            continue
        if not args.only and not args.full and key in ('lap','trials','full_lap','audio_check'):
            continue
        cmd=godot+['--quit-after',str(300000 if hz else 5000)]
        if hz:cmd+=['--fixed-fps',str(hz)]
        if key!='main':cmd+=['--script','res://tools/checks/'+key+'.gd']
        if flags:cmd+=['--',*flags.split()]
        jobs.append((key,cmd,marker))
    failures=0
    for key,cmd,marker in jobs:
        print('Checking',key,flush=True)
        dest=directory/(key+'.txt')
        try:
            results=subprocess.run(cmd,cwd=ROOT,env=env,timeout=1200,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
        except subprocess.TimeoutExpired as e:
            dest.write_bytes(e.output or b'')
            print('TIMEOUT',key)
            failures+=1
            continue
        report=results.stdout.decode('utf-8','replace').replace('\r\n','\n')
        report=re.sub(r'\x1b\[[\d;]*m','',report)
        dest.write_text(report,encoding='utf-8')
        issues=re.findall(r'^(?:ERROR:|SCRIPT ERROR|SHADER ERROR|FAIL(?:ED)?(?: |$)|Assertion failed).*',report,re.M)
        if results.returncode or issues or marker not in report or (key=='footage' and 'ERRORS 0' not in report):
            failures+=1
            print('FAILED',key,dest,issues[:3])
            if key=='import':break
        else:
            warnings=report.count('WARNING:')
            print('OK',key,'warnings',warnings,flush=True)
    print('Failed checks',failures)
    return int(bool(failures))
if __name__=='__main__':
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--godot',default=os.environ.get('GODOT','godot'),help='Use Godot 4.7.2 console on Windows')
    cli.add_argument('--out',type=Path,default=ROOT/'backups'/'qa')
    cli.add_argument('--skip-import',action='store_true')
    cli.add_argument('--full',action='store_true')
    cli.add_argument('--only',nargs='+',choices=[r[0] for r in SUITE])
    sys.exit(run(cli.parse_args()))
