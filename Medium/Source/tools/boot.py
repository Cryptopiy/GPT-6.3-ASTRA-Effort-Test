import bpy,sys,os
from pathlib import Path
root=Path(__file__).resolve().parents[1]
target=root/'Opus55ForzaUltracodeEffort.blend'
if not target.exists() and not bpy.data.filepath:
 bpy.ops.wm.save_as_mainfile(filepath=str(target))
assert bpy.data.filepath==str(target)
sys.path.insert(0,str(root.parent))
import addon
addon.register()
bpy.context.scene.blendermcp_port=9882
