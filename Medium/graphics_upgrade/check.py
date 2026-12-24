from PIL import Image,ImageChops,ImageStat
from pathlib import Path
import hashlib,shutil
p=Path('graphics_upgrade')
for folder in ['before','after','project','release']:
 files=sorted((p/folder).glob('*.png'))
 print(folder,len(files),[f.name for f in files],flush=True)
 if folder in ("before","after"):
  for f in files:assert Image.open(f).size==(2560,1440)
 else: print("QA resolution",Image.open(files[0]).size)
a,b=[Image.open(p/folder/'port-shot.png').convert('RGB') for folder in ('project','release')]
diff=ImageStat.Stat(ImageChops.difference(a,b)).mean
print('rgb MAE',diff)
assert max(diff)<15
exe=p/'release/VelaCoast.exe'
assert exe.stat().st_size>100_000_000
for f in [*(p.glob('final-*.log')),p/'after.log',p/'motion.log',p/'release/run.log',p/'project/run.log',p/'export.log']:
 errors=[s for s in f.read_text(encoding="utf-8",errors="replace").splitlines() if 'ERROR:' in s or 'Assertion failed' in s]
 print(f.name,len(errors),errors[:2])
 assert not errors
if not (p/'VelaCoast-before.exe').exists():shutil.copy2('VelaCoast.exe',p/'VelaCoast-before.exe')
shutil.copy2(exe,'VelaCoast.exe')
digest=lambda f:hashlib.file_digest(open(f,'rb'),'sha256').hexdigest()
assert digest(exe)==digest('VelaCoast.exe')
print('sha256',digest(exe))

