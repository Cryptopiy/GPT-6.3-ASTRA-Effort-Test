from run import *
import shutil,hashlib
# Use the installed 4.7.2 template in this project-local Godot data directory.
templates=pathlib.Path(app)/'Godot'/'export_templates'/'4.7.2.stable'
local=work/'user'/'Godot'/'export_templates'/templates.name
local.mkdir(exist_ok=True,parents=True)
for f in ['windows_release_x86_64.exe','windows_debug_x86_64.exe','version.txt']:
    if (templates/f).is_file() and not (local/f).is_file():shutil.copyfile(templates/f,local/f)
output=work/'stage'
output.mkdir(exist_ok=True)
exe=output/'Skylane.exe'
pck=output/'Skylane.pck'
rc=call(source+['--headless','--export-release','Windows Desktop',str(exe)],work/'export',timeout=280)
if rc or not exe.is_file() or not pck.is_file():
    print((work/'export'/'out.txt').read_text('utf8',errors='replace')[-1100:])
    sys.exit(1)
for f in [exe,pck]:
    print(f.name,f.stat().st_size,hashlib.sha256(f.read_bytes()).hexdigest())
