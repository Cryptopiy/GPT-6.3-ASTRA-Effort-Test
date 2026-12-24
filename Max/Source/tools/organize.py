# Lay out the source scene for direct editing; leave individual part transforms unchanged.
bpy.ops.object.select_all(action='DESELECT')
for group in bpy.data.collections["SKYLANE"].children:
 for c in group.children:
  for o in c.objects:
   o.hide_set(False)
   o.hide_render='_Sport_' in o.name or '_Stripe' in o.name or '_RoofStripe' in o.name or '_Crack_' in o.name
   if o.hide_render:o.hide_set(True)
  layer=bpy.context.view_layer.layer_collection.children["SKYLANE"].children[group.name].children[c.name]
  layer.hide_viewport=c.name!='Sirocco'
  c.hide_render=c.name!='Sirocco'
for area in bpy.context.screen.areas:
 if area.type=='VIEW_3D':
  area.spaces.active.shading.type='SOLID'
  area.spaces.active.shading.color_type='VERTEX'
  area.spaces.active.overlay.show_overlays=False
  area.spaces.active.region_3d.view_distance=7.75
  area.spaces.active.region_3d.view_rotation=V((-5,7,-3.3)).to_track_quat('-Z','Y')
bpy.context.view_layer.objects.active=bpy.data.objects["Sirocco_Body"]
S.blendermcp_auto_start_server=False
S.blendermcp_server_running=False
flush()
