import os,sys,bpy
from pathlib import Path
assert Path(bpy.data.filepath).resolve()==Path(__file__).resolve().parents[1]/"Opus55ForzaUltracodeEffort.blend"
sys.path.insert(0,os.environ["MCP_ADDON_DIR"])
import addon
addon.register()
bpy.context.scene.blendermcp_port=9882
bpy.context.scene.blendermcp_auto_start_server=False
bpy.ops.blendermcp.start_server()
print("MCP ready",bpy.types.blendermcp_server.port,flush=True)
