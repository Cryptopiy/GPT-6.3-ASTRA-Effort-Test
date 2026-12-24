"""Start only our loopback bridge in a dedicated Blender launched on the studio file."""
from pathlib import Path
import bpy, addon_utils
expected = Path(__file__).resolve().parents[2] / 'Opus55ForzaUltracodeEffort.blend'
if Path(bpy.data.filepath).resolve() != expected or not expected.is_file():
    raise ValueError('Wrong file. This studio uses '+str(expected))
if getattr(bpy.types,'blendermcp_server',None):
    raise RuntimeError('Already bound. Launch a dedicated instance.')
addon_utils.enable('blender_mcp',default_set=False,persistent=False)
bpy.context.scene.blendermcp_port = 9882
bpy.context.scene.blendermcp_auto_start_server = True
print('Dedicated Blender MCP listener requested for',expected,9882,flush=True)
