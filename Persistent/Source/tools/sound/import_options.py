"""After the initial --import set the project-local stream options and reimport."""
from pathlib import Path
import re
root=Path(__file__).resolve().parents[2]/'audio'
for file in root.rglob('*.import'):
    s=file.read_text(encoding='utf8')
    if '.ogg.' in file.name:s=s.replace('loop=false','loop=true')
    elif file.parent.name in ['loops','motors']:
        s=re.sub(r'edit/loop_mode=[0-9]+','edit/loop_mode=2',s)
        s=re.sub('compress/mode=[0-9]+','compress/mode=0',s)
    if s!=file.read_text(encoding='utf8'):file.write_text(s,encoding='utf8')

