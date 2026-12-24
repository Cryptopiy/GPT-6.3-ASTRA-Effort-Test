import bpy,bmesh,math,random
from math import sin,cos,pi,tau
from mathutils import Vector,Matrix
from pathlib import Path
root=Path(bpy.data.filepath).parent
scene=bpy.context.scene
random.seed(717)
bpy.context.preferences.filepaths.save_version=0
def mat(name,h,metal=0,rough=.6):
 m=bpy.data.materials.get(name) or bpy.data.materials.new(name)
 m.use_nodes=True
 c=[(x/255)**2.2 for x in bytes.fromhex(h)]+[1.]
 m.diffuse_color=c
 p=m.node_tree.nodes.get('Principled BSDF')
 p.inputs['Base Color'].default_value=c
 p.inputs['Roughness'].default_value=rough
 p.inputs['Metallic'].default_value=metal
 m.use_backface_culling=False
 return m
def colour(h):return mat(h,h)
black=mat('Graphite','18202b',.26,.35)
rub=mat('Rubber','14151a')
rim=mat('Alloy','d4e1e6',.76,.22)
dark=mat('Carbon','303644',.45,.36)
red=mat('Stop','ff1536',.1,.2)
white=mat('LED','eaffff',.22,.12)
amber=colour('ff9e27')
glass=mat('Windows','1e3749',.38,.15)
def collection(n):
 global group
 old=bpy.data.collections.get(n)
 if old:
  for o in list(old.objects):bpy.data.objects.remove(o,do_unlink=True)
  bpy.data.collections.remove(old)
 group=bpy.data.collections.new(n)
 scene.collection.children.link(group)
def flush():
 global vs,fs,ms
 vs=[];fs=[];ms=[]
flush()
def poly(verts,faces,m):
 k=len(vs);vs.extend(verts)
 for j,f in enumerate(faces):fs.append([k+i for i in f]);ms.append(m[j] if isinstance(m,list) else m)
def link(rings,m,cap=True):
 n=len(rings[0]);f=[]
 for j in range(len(rings)-1):
  for i in range(n):
   a=j*n+i;b=j*n+(i+1)%n;f.append((a,b,b+n,a+n))
 if cap:f+=[list(reversed(range(n))),list(range(n*(len(rings)-1),n*len(rings)))]
 poly(sum(rings,[]),f,m)
def box(p,d,m,a=0,axis='X'):
 R=Matrix.Rotation(a,3,axis)
 link([[Vector(p)+R@Vector((x*d[0]/2,y*d[1]/2,z*d[2]/2)) for x,y in [(-1,-1),(1,-1),(1,1),(-1,1)]] for z in (-1,1)],m)
def tube(p,q,r,m,n=10,t=None):
 v=Vector(q)-Vector(p);R=v.to_track_quat('Z','Y').to_matrix()
 link([[Vector(k)+R@Vector((cos(i*tau/n)*l,sin(i*tau/n)*l,0)) for i in range(n)] for k,l in [(p,r),(q,r if t is None else t)]],m)
def obj(n,origin=(0,0,0)):
 mesh=bpy.data.meshes.new(group.name+'_'+n)
 mesh.from_pydata([Vector(i)-Vector(origin) for i in vs],[],fs)
 mats=list(dict.fromkeys(ms))
 for ma in mats:mesh.materials.append(ma)
 for f,ma in zip(mesh.polygons,ms):f.material_index=mats.index(ma)
 bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(mesh);bm.free()
 uv=mesh.uv_layers.new(name='Planar')
 for f in mesh.polygons:
  axis=max(range(3),key=lambda i:abs(f.normal[i]))
  for j in f.loop_indices:
   v=mesh.vertices[mesh.loops[j].vertex_index].co
   uv.data[j].uv=(v[(axis+1)%3],v[(axis+2)%3])
 o=bpy.data.objects.new(n,mesh);group.objects.link(o);o.location=origin
 flush()
 return o
def export(x,y):
 bpy.ops.object.select_all(action='DESELECT')
 for o in group.objects:o.select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(root/'assets/imported'/(group.name+'.glb')),export_format='GLB',use_selection=True,export_yup=True,export_cameras=False,export_animations=False)
 for o in group.objects:o.location+=Vector((x,y,0))
 print(group.name,len(group.objects))
