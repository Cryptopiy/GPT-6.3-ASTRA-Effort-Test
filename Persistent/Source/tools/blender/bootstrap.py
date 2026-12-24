"""Bootstrap an EMPTY studio file only when there is no existing project to open."""
import bpy
from pathlib import Path
target = Path(__file__).resolve().parents[2] / 'Opus55ForzaUltracodeEffort.blend'
if target.exists() or bpy.data.filepath or not bpy.app.background:
    raise ValueError('Start from --background --factory-startup without an existing master')
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.save_as_mainfile(filepath=str(target))
