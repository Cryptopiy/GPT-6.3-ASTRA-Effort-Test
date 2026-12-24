import bpy,bmesh,math,random
from math import sin,cos,pi,sqrt
from mathutils import Vector as V,Matrix,Euler
from pathlib import Path
root=Path(bpy.data.filepath).parent
S=bpy.context.scene
bpy.context.preferences.filepaths.save_version=0
random.seed(214)
def collection(name,parent):
 c=bpy.data.collections.get(name)
 if c is None:
  c=bpy.data.collections.new(name)
  parent.children.link(c)
 return c
def begin(group,tag):
 global C,ID
 ID=tag
 C=collection(tag,collection(group,collection('SKYLANE',S.collection)))
 C.hide_render=False
 bpy.context.view_layer.layer_collection.children["SKYLANE"].children[group].children[tag].hide_viewport=False
 for o in list(C.objects):bpy.data.objects.remove(o,do_unlink=True)
def flush():
 for me in list(bpy.data.meshes):
  if me.users==0:bpy.data.meshes.remove(me)
 bpy.context.view_layer.update()
 bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath)
 print('Saved',len(bpy.data.objects))
def export():
 bpy.ops.object.select_all(action='DESELECT')
 for o in C.objects:o.select_set(True)
 bpy.context.view_layer.objects.active=C.objects[0]
 bpy.context.view_layer.update()
 out=root/'assets'/'imported'/(ID+'.glb')
 bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',use_selection=True,export_yup=True,export_animations=False,export_vertex_color='ACTIVE',export_apply=True)
 print(ID,len(C.objects),out.stat().st_size)
def col(s):
 if type(s)!=str:return s
 return tuple((int(s[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1.,)
def mat(m):
 if m in bpy.data.materials:return bpy.data.materials[m]
 a=bpy.data.materials.new(m);a.use_nodes=True
 p=a.node_tree.nodes.get('Principled BSDF')
 p.inputs['Roughness'].default_value=dict(Enamel=.21,Glass=.14,Alloy=.26).get(m,.68)
 p.inputs['Metallic'].default_value=dict(Enamel=.34,Glass=.56,Alloy=.68).get(m,.03)
 n=a.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='Tint'
 a.node_tree.links.new(n.outputs[0],p.inputs['Base Color'])
 return a
class Part:
 def __init__(p):p.verts=[];p.faces=[];p.colors=[]
 def geo(p,v,f,c):
  base=len(p.verts);p.verts.extend(v);p.colors.extend([col(c)]*len(v))
  p.faces.extend([tuple(i+base for i in face) for face in f])
 def quad(p,*a):p.geo(a[1:],[tuple(range(len(a)-1))],a[0])
 def loft(p,rings,c,cap=True):
  n=len(rings[0]);l=len(rings);f=[]
  for j in range(l-1):
   for i in range(n):
    a=j*n+i;b=j*n+(i+1)%n;f.append((a,b,b+n,a+n))
  if cap:f.extend([tuple(reversed(range(n))),tuple(range((l-1)*n,l*n))])
  p.geo(sum(rings,[]),f,c)
 def box(p,c,at,d,rot=(0,0,0),b=0):
  x,y,z=[i*.5 for i in d];b=min(b,x*.9,y*.9,z*.9)
  m=Euler(rot).to_matrix() if type(rot)!=Matrix else rot
  rings=[]
  for h,t in ([(-z,b*.6),(-z+b,0),(z-b,0),(z,b*.6)] if b else [(-z,0),(z,0)]):
   X=x-t;Y=y-t;q=max(.0002,b-t)
   r=[(-X+q,-Y),(X-q,-Y),(X,-Y+q),(X,Y-q),(X-q,Y),(-X+q,Y),(-X,Y-q),(-X,-Y+q)] if b else [(-x,-y),(x,-y),(x,y),(-x,y)]
   rings.append([V(at)+m@V((u,v,h)) for u,v in r])
  p.loft(rings,c)
 def beam(p,c,a,b,w,h=None):
  d=V(b)-V(a);p.box(c,(V(a)+V(b))/2,(w,h or w,d.length),d.to_track_quat('Z','Y').to_matrix())
 def tube(p,c,a,b,r,r2=None,n=10):
  m=(V(b)-V(a)).to_track_quat('Z','Y').to_matrix()
  p.loft([[V(t)+m@V((cos(i*2*pi/n)*u,sin(i*2*pi/n)*u,0)) for i in range(n)] for t,u in [(a,r),(b,r if r2==None else r2)]],c)
 def ball(p,c,pos,d,n=8,k=5,noise=0):
  rings=[]
  for j in range(k):
   a=pi*((j+.04)/(k-.92)-.5)
   def pt(b):
    t=1+random.uniform(-noise,noise)
    return V(pos)+V((t*d[0]*cos(a)*cos(b),t*d[1]*cos(a)*sin(b),t*d[2]*sin(a)))
   rings.append([pt((i+j*.45)*2*pi/n) for i in range(n)])
  p.loft(rings,c)
 def end(p,name,material='Tinted',pivot=(0,0,0)):
  name=ID+'_'+name;me=bpy.data.meshes.new(name)
  me.from_pydata(p.verts,[],p.faces);me.update()
  bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(me);bm.free()
  ca=me.color_attributes.new(name='Tint',type='FLOAT_COLOR',domain='POINT')
  for v,c in zip(ca.data,p.colors):v.color=c
  uv=me.uv_layers.new(name="UVMap")
  for f in me.polygons:
   nx,ny,nz=map(abs,f.normal);axis=(1,2) if nx>=max(ny,nz) else ((0,2) if ny>nz else (0,1))
   for i in f.loop_indices:
    v=me.vertices[me.loops[i].vertex_index].co;uv.data[i].uv=(v[axis[0]]*.15+.5,v[axis[1]]*.15+.5)
  me.materials.append(mat(material));ob=bpy.data.objects.new(name,me);ob.location=pivot;C.objects.link(ob)
  return ob
black='121927';rub='1b202b';alloy='c0ced4';glass='233951';gold='ffb733';white='ffffff'
