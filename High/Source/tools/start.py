from pathlib import Path
import bpy,sys
root=Path(__file__).resolve().parents[1]
master=root/'Opus55ForzaUltracodeEffort.blend'
if not master.exists():
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.wm.save_as_mainfile(filepath=str(master))
else:
 bpy.ops.wm.open_mainfile(filepath=str(master))
sys.path.insert(0,str(root.parent))
import addon
addon.register()
bpy.context.scene.blendermcp_port=9882
bpy.ops.blendermcp.start_server()
print('LISTENING',bpy.types.blendermcp_server.port,flush=True)
