import bpy, mathutils
from pathlib import Path
D=bpy.data
scene=D.scenes.new('Inspect imports')
scene.collection.children.link(D.collections['Cars'])
camdata=D.cameras.new('Fleet inspection')
cam=D.objects.new('Fleet inspection',camdata)
scene.collection.objects.link(cam)
scene.camera=cam
camdata.type='ORTHO'
camdata.ortho_scale=24.8
cam.location=(5,-17,23)
cam.rotation_euler=(mathutils.Vector((0.,9.5,.6))-cam.location).to_track_quat('-Z','Y').to_euler()
scene.render.engine='BLENDER_WORKBENCH'
scene.render.resolution_percentage=100
scene.render.resolution_x=1280
scene.render.resolution_y=628
scene.render.image_settings.file_format='PNG'
scene.display.shading.light='STUDIO'
scene.display.shading.color_type='MATERIAL'
scene.display.shading.show_cavity=True
scene.display.shading.show_object_outline=False
scene.display.render_aa='FXAA'
scene.render.filepath=str(Path(ROOT).parent/'fleet-workbench.png')
try:
    bpy.ops.render.render(write_still=True,scene=scene.name)
    print('Fleet checked',scene.render.filepath)
finally:
    D.scenes.remove(scene)
    D.objects.remove(cam,do_unlink=True)
    D.cameras.remove(camdata)
