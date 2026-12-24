S.render.engine='BLENDER_WORKBENCH'
S.display.shading.color_type='VERTEX'
S.display.shading.light='STUDIO'
S.display.shading.show_cavity=True
S.display.shading.cavity_type='WORLD'
S.display.render_aa='FXAA'
S.render.resolution_x=840
S.render.resolution_y=490
S.render.resolution_percentage=100
cam=bpy.data.objects.new("Check",bpy.data.cameras.new("Check"))
S.collection.objects.link(cam);S.camera=cam;cam.data.lens=57
cam.location=(5,-6.9,3.42)
cam.rotation_euler=(V((0,0,.67))-cam.location).to_track_quat('-Z','Y').to_euler()
for tag in preview:
 for o in bpy.data.objects:
  if o.type=='MESH':o.hide_render=not o.name.startswith(tag+'_') or '_Sport_' in o.name or '_Stripe' in o.name
 S.render.filepath=str(root.parent/(tag+'.png'))
 bpy.ops.render.render(write_still=True)
for o in bpy.data.objects:o.hide_render=False
bpy.data.objects.remove(cam,do_unlink=True)
