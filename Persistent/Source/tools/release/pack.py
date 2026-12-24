"""Package an exported Windows x86-64 build, or the clean project from tracked files."""
import argparse, hashlib, pathlib, struct, subprocess, zipfile
Path=pathlib.Path
root=Path(__file__).resolve().parents[2]
files=Path(__file__).resolve().parent

def check_pe(binary,is_library):
    with binary.open('rb') as src:
        assert src.read(2)==b'MZ'
        src.seek(60)
        pe=struct.unpack('<I',src.read(4))[0]
        src.seek(pe)
        assert src.read(6)==b'PE\x00\x00\x64\x86', 'expected x86-64'
        src.seek(pe+22)
        assert bool(struct.unpack('<H',src.read(2))[0]&0x2000)==is_library, 'wrong PE image kind'

def windows(build):
    exe=build/'Linefall.exe'
    dll=build/'LinefallPress.dll'
    pck=build/'Linefall.pck'
    check_pe(exe,False)
    check_pe(dll,True)
    assert digest(dll)==digest(root/'native'/'press'/dll.name), 'Re-export to include the current LinefallPress build'
    with pck.open('rb') as src:
        assert src.read(4)==b'GDPC'
    yield exe,exe.name
    yield pck,pck.name
    yield dll,dll.name
    for file in ['README-RU.txt','Linefall-OpenGL.cmd','Benchmark.cmd']:
        yield files/file,file
    for p in sorted((root/'licenses').glob('*.txt')):
        yield p,'licenses/'+p.name

def code():
    if (root/'.git').is_dir():
        listing=subprocess.check_output(['git','ls-files','-z'],cwd=root).decode('utf8').split('\x00')
    else:
        listing=[p.relative_to(root).as_posix() for p in root.rglob('*') if p.is_file()]
    for name in listing:
        if not name or name=='override.cfg' or name.startswith(('.godot/','.git/','build/','backups/','export/','dist/')):continue
        if name.endswith(('.tmp','.exe','.pck','.log','.zip','.bak','.blend1','.pyc','.mp4','.avi')):continue
        if '/__pycache__/' in name or 'export_credentials' in name:continue
        yield root/name,name

def digest(path):
    h=hashlib.sha256()
    with open(path,'rb') as f:
        for chunk in iter(lambda:f.read(1<<20),b''):h.update(chunk)
    return h.hexdigest()

def save(dest,base,members,is_source=False):
    dest.parent.mkdir(exist_ok=True,parents=True)
    pending=dest.with_suffix('.new')
    with zipfile.ZipFile(pending,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=6) as z:
        for p,rel in members:
            if not is_source and (rel.endswith('.cmd') or rel=='README-RU.txt'):
                data=p.read_text(encoding='utf8').replace('\n','\r\n').encode('utf-8-sig' if rel.endswith('txt') else 'ascii')
                z.writestr(base+'/'+rel,data)
            else:z.write(p,base+'/'+rel)
    with zipfile.ZipFile(pending) as z:
        assert z.testzip() is None
        if is_source:
            assert len([v for v in z.namelist() if v.endswith('/project.godot')])==1
            assert len([v for v in z.namelist() if v.endswith('.glb') and '/cars/' in v])==10
        else:
            assert z.read(base+'/Linefall.exe')[:2]==b'MZ'
            assert z.read(base+'/LinefallPress.dll')==(root/'native'/'press'/'LinefallPress.dll').read_bytes()
            assert 'Полигон удара' in z.read(base+'/README-RU.txt').decode('utf-8-sig')
        print('Verified',len(z.namelist()),'entries')
    pending.replace(dest)
    print(dest,dest.stat().st_size,digest(dest))

if __name__=='__main__':
    cli=argparse.ArgumentParser()
    cli.add_argument('--export',type=Path,help='directory containing Linefall.exe, Linefall.pck and LinefallPress.dll')
    cli.add_argument('--source',action='store_true')
    cli.add_argument('--out',type=Path,required=True)
    opts=cli.parse_args()
    if opts.export:save(opts.out/'LINEFALL-Windows-x64.zip','LINEFALL',windows(opts.export))
    if opts.source:save(opts.out/'LINEFALL-Source.zip','LINEFALL-Source',code(),True)
