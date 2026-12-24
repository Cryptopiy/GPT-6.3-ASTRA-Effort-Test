import bpy, bmesh
D=bpy.data
col=D.collections.get('Gulls')
if col:
    for ob in list(col.objects):
        D.objects.remove(ob,do_unlink=True)
else:
    col=D.collections.new('Gulls')
    bpy.context.scene.collection.children.link(col)
def make(name,verts,faces,color):
    mesh=D.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    uv=bm.loops.layers.uv.verify()
    for f in bm.faces:
        for loop in f.loops:
            x,y,z=loop.vert.co
            loop[uv].uv=(.5+x*.45,.5+y*.9+z*.1)
    bm.to_mesh(mesh)
    bm.free()
    ob=D.objects.new(name,mesh);col.objects.link(ob)
    mat=D.materials.get('Gull.'+color) or D.materials.new('Gull.'+color)
    mat.use_nodes=True
    c=tuple((int(color[k:k+2],16)/255.)**2.2 for k in [0,2,4])+(1.,)
    mat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=c
    mat.diffuse_color=c
    mesh.materials.append(mat)
    return ob
def hull(name,loops,col):
    v=[]
    f=[]
    for x,y,z,w,h in loops:
        if v:
            i=len(v)
            for j in range(4):
                f.append((i-4+j,i-4+(j+1)%4,i+(j+1)%4,i+j))
        v.extend([(x-w,y,z),(x,y,z+h),(x+w,y,z),(x,y,z-h)])
    return make(name,v,f+[(3,2,1,0),tuple(range(len(v)-4,len(v)))],col)
body=hull('Gull',[(0,-.4,.05,.14,.005),(0,-.19,0,.048,.052),(0,.04,0,.086,.081),(0,.22,.055,.054,.063),(0,.28,.044,.032,.025)],'FAF4E7')
hull('Bill',[(0,.27,.046,.031,.023),(0,.375,.042,.002,.006)],'F6A623')
for side in [-1,1]:
    wing=[]
    ends=[]
    for x,y,z,w in [(.034,.01,.032,.11),(.28,.014,.113,.107),(.51,.064,.16,.082),(.67,-.01,.143,.067),(.855,-.178,.089,.008)]:
        wing.extend([(side*x,y-w,z),(side*x,y+w,z),(side*x,y,z+.02),(side*x,y,z-.01)])
    for k in range(4):
        i=k*4
        faces=[]
        for j,l in ((0,2),(2,1),(1,3),(3,0)):faces.append((j,l,l+4,j+4))
        make('GullFeather',wing[i:i+8],faces+[(0,2,1,3),(4,6,5,7)],'1F3249' if k==3 else 'D8E4EA')
bpy.ops.object.select_all(action='DESELECT')
for ob in col.objects:ob.select_set(True)
bpy.context.view_layer.objects.active=body
bpy.ops.object.join()
bpy.ops.export_scene.gltf(filepath=ROOT+'/assets/imported/props/gull.glb',export_format='GLB',use_selection=True,export_yup=True,export_animations=False)
body.location=(17,-46,2)
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
print('Objects',len(bpy.context.scene.objects),'Collections',[(c.name,len(c.all_objects)) for c in bpy.context.scene.collection.children])
