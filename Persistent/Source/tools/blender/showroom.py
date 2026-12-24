# Photographic review of a turntable pose via Blender Cycles.
def setup_studio():
    global stage,cam
    stage=collection('Photography')
    for old in list(stage.objects):bpy.data.objects.remove(old,do_unlink=True)
    sc.render.engine='CYCLES'
    sc.cycles.samples=9
    sc.cycles.max_bounces=3
    sc.cycles.use_denoising=False
    sc.render.resolution_x=768;sc.render.resolution_y=448
    sc.render.resolution_percentage=100
    sc.render.image_settings.file_format='PNG'
    sc.render.film_transparent=False
    sc.view_settings.view_transform='AgX'
    sc.view_settings.look='AgX - Medium High Contrast'
    world=bpy.data.worlds.get('Hangar') or bpy.data.worlds.new('Hangar')
    sc.world=world;world.use_nodes=True
    world.node_tree.nodes['Background'].inputs['Strength'].default_value=.68
    world.node_tree.nodes['Background'].inputs['Color'].default_value=(.68,.778,1,1)
    me=bpy.data.meshes.new('Sweep')
    me.from_pydata([(-180,-180,-.014),(180,-180,-.014),(180,180,-.014),(-180,180,-.014)],[],[(0,1,2,3)])
    obj=bpy.data.objects.new('Plinth',me)
    stage.objects.link(obj)
    me.materials.append(mat('Ground','6a8197',.09,.58))
    cam=bpy.data.objects.new('Review',bpy.data.cameras.new('Review'))
    stage.objects.link(cam)
    sc.camera=cam;cam.data.lens=54
    for i,(loc,area,power,c) in enumerate([((-3,-4,5),5,730,(1,.925,.81)),((2,3,5),4,1150,(.78,.875,1)),((4,-1,2.3),3,330,(1,.69,.47)),((0,0,6),4,700,(1,1,1))]):
        l=bpy.data.lights.new('Card'+str(i),'AREA')
        l.energy=power
        l.shape='RECTANGLE'
        l.size=area
        l.size_y=area*.465
        l.color=c
        obj=bpy.data.objects.new('Card'+str(i),l)
        stage.objects.link(obj)
        obj.location=loc
        obj.rotation_euler=(Vector((0,0,.67))-obj.location).to_track_quat('-Z','Y').to_euler()
def render_asset(ident,loc,aim=(0,0,.64),suffix=''):
    hidden={o.name:o.hide_render for o in sc.objects}
    old=bpy.data.objects[ident].location.copy()
    try:
        for o in sc.objects:
            if o.name not in stage.objects and o.name not in bpy.data.collections[ident].objects:o.hide_render=True
        bpy.data.objects[ident].location=(0,0,0)
        cam.location=loc
        cam.rotation_euler=(Vector(aim)-cam.location).to_track_quat('-Z','Y').to_euler()
        sc.render.filepath=bpy.path.abspath('//backups/'+ident+suffix+'.png')
        bpy.ops.render.render(write_still=True)
    finally:
        bpy.data.objects[ident].location=old
        for o in sc.objects:o.hide_render=hidden[o.name]
def review_cars(ids):
    setup_studio()
    for idx in ids:
        id=FLEET[idx][0]
        scale=FLEET[idx][2]/4.53
        render_asset(id,tuple(q*scale for q in (-5.63,-6.43,2.79)),(0,0,FLEET[idx][4]*.49),'_rear')
        render_asset(id,tuple(q*scale for q in (5.91,5.97,2.64)),(0,0,FLEET[idx][4]*.49),'_front')
