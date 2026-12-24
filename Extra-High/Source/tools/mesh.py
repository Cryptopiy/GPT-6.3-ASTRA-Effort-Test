import bpy,math,random,os
from math import sin,cos,pi,sqrt
from mathutils import Vector,Matrix
from collections import defaultdict
tau=2*pi
ink='101422'; black='090d17'; rubber='171925'; steel='8d99af'; white='f5eee0'; red='fa1540'; glass='29455f'; gold='ffbc48'
def begin(title):
 global col,geom,parts
 old=bpy.data.collections.get(title)
 if old:
  for obj in list(old.objects):bpy.data.objects.remove(obj,do_unlink=True)
  bpy.data.collections.remove(old)
 col=bpy.data.collections.new(title);bpy.context.scene.collection.children.link(col)
 geom=defaultdict(lambda:[[],[],[]]);parts={}
def poly(m,pts,part='Body'):
 vs,fs,ms=geom[part];fs.append(tuple(range(len(vs),len(vs)+len(pts))));vs.extend(pts);ms.append(m)
def band(m,a,b,p='Body',closed=True):
 for i in range(0 if closed else 1,len(a)):poly(m,[a[i-1],a[i],b[i],b[i-1]],p)
def box(m,o,d,p='Body',angle=0,bevel=0):
 x,y,z=(k/2 for k in d);u=min(bevel,x*.7,y*.7,z*.65)
 def rim(zz,b):
  a=x-b;c=y-b
  pts=[(-a,-c),(a,-c),(a,c),(-a,c)] if not u else [(-a+u,-c),(a-u,-c),(a,-c+u),(a,c-u),(a-u,c),(-a+u,c),(-a,c-u),(-a,-c+u)]
  return [(o[0]+xx*cos(angle)-yy*sin(angle),o[1]+yy*cos(angle)+xx*sin(angle),o[2]+zz) for xx,yy in pts]
 a=rim(-z,u);poly(m,a[::-1],p)
 for zz,bb in ([(-z+u,0),(z-u,0),(z,u)] if u else [(z,0)]):
  b=rim(zz,bb);band(m,a,b,p);a=b
 poly(m,a,p)
def tube(m,a,b,r,n=10,p='Body',r2=None):
 a=Vector(a);b=Vector(b);v=(b-a).normalized();u=v.orthogonal().normalized();w=v.cross(u)
 def sect(c,t):return [tuple(c+t*(u*cos(i*tau/n)+w*sin(i*tau/n))) for i in range(n)]
 l=sect(a,r);h=sect(b,r if r2==None else r2);band(m,l,h,p);poly(m,l[::-1],p);poly(m,h,p)
def ball(m,o,d,n=7,p='Body',rough=0):
 last=None
 for j in range(5):
  t=(j-2)*.74;arr=[]
  for i in range(n):
   a=(i+j*.29)*tau/n;k=random.uniform(1-rough,1+rough)
   arr.append((o[0]+d[0]*cos(a)*cos(t)*k,o[1]+d[1]*sin(a)*cos(t)*k,o[2]+d[2]*sin(t)*k))
  if last:band(m,last,arr,p)
  else:poly(m,arr[::-1],p)
  last=arr
 poly(m,last,p)
def rgb(s):
 return tuple(((int(s[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4))+(1,)
def mat(name,color):
 m=bpy.data.materials.get(name)
 if m:return m
 m=bpy.data.materials.new(name);m.use_nodes=True;bs=m.node_tree.nodes.get('Principled BSDF')
 m.diffuse_color=rgb(color);bs.inputs['Base Color'].default_value=rgb(color)
 if name.startswith(('Paint','Rim','Metal','Glass')):
  bs.inputs['Metallic'].default_value=.46;bs.inputs['Roughness'].default_value=.22
 if name=='Palette':
  node=m.node_tree.nodes.new('ShaderNodeVertexColor');node.layer_name='Color'
  m.node_tree.links.new(node.outputs[0],bs.inputs['Base Color'])
 if name.startswith('LED'):
  bs.inputs['Emission Color'].default_value=rgb(color);bs.inputs['Emission Strength'].default_value=2.4
 return m
def finish(offset=(0,0,0),palette=False):
 bpy.ops.object.select_all(action='DESELECT')
 for key,(vs,fs,ms) in geom.items():
  origin=Vector(parts.get(key,(0,0,0)))
  me=bpy.data.meshes.new(col.name+'_'+key)
  me.from_pydata([Vector(v)-origin for v in vs],[],fs);me.update()
  ob=bpy.data.objects.new(key+'_'+col.name,me);col.objects.link(ob);ob.location=origin
  if palette:
   me.materials.append(mat('Palette','ffffff'));c=me.color_attributes.new(name='Color',type='FLOAT_COLOR',domain='POINT')
   colors={s:rgb(s) for s in set(ms)}
   for f,m in zip(fs,ms):
    for i in f:c.data[i].color=colors[m]
  else:
   slots=list(dict.fromkeys(ms))
   for s in slots:me.materials.append(mat(s,s[-6:]))
   for face,s in zip(me.polygons,ms):face.material_index=slots.index(s)
  uv=me.uv_layers.new(name='Atlas')
  for face in me.polygons:
   i=max(range(3),key=lambda j:abs(face.normal[j]))
   for li in face.loop_indices:
    v=me.vertices[me.loops[li].vertex_index].co;uv.data[li].uv=(v[(i+1)%3]*.2+.5,v[(i+2)%3]*.2+.5)
  ob.select_set(True);bpy.context.view_layer.objects.active=ob
 bpy.context.view_layer.update()
 path=os.path.abspath('assets/imported/'+col.name+'.glb')
 bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',use_selection=True,export_yup=True,export_cameras=False,export_animations=False,export_extras=False)
 for ob in col.objects:ob.location+=Vector(offset)
 print(col.name,os.stat(path).st_size)
def save():
 bpy.context.preferences.filepaths.save_version=0
 bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
