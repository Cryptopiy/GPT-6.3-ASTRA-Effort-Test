import bpy
from pathlib import Path
target=Path(__file__).resolve().parents[1]/"Opus55ForzaUltracodeEffort.blend"
if not target.exists() and bpy.app.background and not bpy.data.filepath:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(target))
