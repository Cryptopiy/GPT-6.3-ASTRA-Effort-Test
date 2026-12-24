import bpy,sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]))
import addon
addon.register()
bpy.context.scene.blendermcp_port=9882
bpy.context.scene.blendermcp_auto_start_server=False
bpy.ops.blendermcp.start_server()
