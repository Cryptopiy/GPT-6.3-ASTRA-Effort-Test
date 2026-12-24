# Render a contact sheet of a family before exporting. Temporary layout only.
def group_photo(name, setup, width, look_z, angle=0.19, high=0.27):
    setup_studio()
    sc.cycles.samples=4
    sc.render.resolution_x=1056
    sc.render.resolution_y=528
    hidden={o.name:o.hide_render for o in sc.objects}
    old={id:bpy.data.objects[id].matrix_world.copy() for id,x,y,s,*zs in setup}
    active=[bpy.data.collections[i] for i in old]
    sun=bpy.data.objects.new('SoftKey',bpy.data.lights.new('WarmKey','SUN'))
    stage.objects.link(sun)
    sun.data.energy=2.18
    sun.rotation_euler=(.66,.41,-.152)
    try:
        for obj in sc.objects:
            if obj.name.endswith('__Distance') or (obj.name not in stage.objects and not any(obj.name in group.objects for group in active)):obj.hide_render=True
            if obj.type=='LIGHT' and obj.data.type=='AREA':
                obj.location*=width*.36
                obj.data.energy*=width**2*.106
                obj.data.size*=width*.39
                obj.data.size_y*=width*.39
        for id,x,y,s,*zs in setup:
            ob=bpy.data.objects[id]
            ob.location=(x,y,zs[0] if zs else 0)
            ob.scale=(s,)*3
        cam.data.type='ORTHO'
        cam.data.ortho_scale=width
        cam.data.clip_end=2500
        cam.location=(width*angle,-width,look_z+width*high)
        cam.rotation_euler=(Vector((0,0,look_z))-cam.location).to_track_quat('-Z','Y').to_euler()
        sc.render.filepath=bpy.path.abspath('//backups/'+name+'.png')
        bpy.ops.render.render(write_still=True)
    finally:
        for id,m in old.items():bpy.data.objects[id].matrix_world=m
        for obj in sc.objects:
            if obj.name in hidden:obj.hide_render=hidden[obj.name]
        bpy.data.objects.remove(sun,do_unlink=True)
        setup_studio()

