from pathlib import Path
def edit(path,*pairs):
 p=Path(path)
 a=p.read_text()
 for old,new in pairs:
  assert old in a,old
  a=a.replace(old,new)
 p.write_text(a)
edit("graphics_upgrade/models.py",(" idx=next(k['mesh']",'''  if m=='Leaf':prim[-1]['attributes']['TEXCOORD_0']=acc([[0,0],[1,0],[0,1],[1,1]]*(len(v)//4),'VEC2')
 idx=next(k['mesh']'''),('width=1.008','width=1.012'),('3*dz*dz','4.72*dz*dz'),('width,.8','width,.746'),('(.62,top-.02)','(.62,top-.034)'),('1.8,.59,.13','1.74,.575,.13'),('box(0,.605,-2.354','''box(0,.322,-2.349,1.48,.145,.041,m='Dark')
for i in [-1,1]:
 box(.714*i,.309,-2.374,.21,.035,.01,m='Rim')
 box(.965*i,.41,-1.99,.034,.105,.25,m='Dark')
 box(.995*i,.76,-.382,.022,.035,.79,m='Dark')
for i in range(-5,6):box(i*.098,.332,-2.373,.017,.127,.013,m='Rim')
box(0,.605,-2.354'''),('box(0,-.013,.16,1.76,.062,.202','box(0,.005,.16,1.76,.059,.202'),('panel(0,.572,2.324,.921,.355,.125','panel(0,.572,2.324,.906,.355,.133'),('box(0,.23,0','box(0,.23,0'),('for i in range(-4,5):box(i*.034,.389,2.356,.019,.063,.01,m=\'Dark\')','''for j,n in enumerate([119,124,62,0,91,111,63,102]):
 for i in range(7):
  if n&(1<<i):
   x,y=[(0,1),(1,.5),(1,-.5),(0,-1),(-1,-.5),(-1,.5),(0,0)][i]
   box((j-3.5)*.041+x*.013,.389+y*.033,2.356,.026 if x==0 else .005,.005 if x==0 else .032,.006,m='Dark')'''))
p=Path("graphics_upgrade/scenery.py")
s=p.read_text()
s=s[:s.index('init()\nfor j in range(75)')]+'''def card(p,u,h):
 q=np.array(p)
 h=np.array(h)
 strip([[q-u,q+u],[q+h-u,q+h+u]],'Leaf')
def bush(p,r,n):
 for i in range(n):
  t=rand(0,pi*2);x=cos(t);z=sin(t)
  v=rand(.08,.72)
  q=np.array(p)+np.array([x*v,rand(-.06,.22),z*v])*r
  card(q,np.array([-z,0,x])*r*rand(.32,.54),np.array([x*.36,rand(.71,1.08)-v*.47,z*.36])*r)
init()
bush([0,0,0],1,52)
end('Heath')
'''+s[s.index('init()\nfor j in range(115)'):]
s=s.replace("tuft(p,1.31,13,['20301a','475525','4a6024','88924a'])","bush(p-[0,.62,0],1.84,8)")
s=s.replace("strip([[(0,y+1.57,0)]*2,[v+[.42,y,0],v+[-.42,y,0]],[(0,y-.21,0)]*2],color=['526445','263d2b','12271e'])","card([0,y+.34,0],np.array([-sin(a),0,cos(a)])*.82,v+[0,-.77,0])")
s=s.replace('for j in range(7):\n x=rand','for j in range(14):\n x=rand').replace('(.68,.53),(.94,.38)','(.45,.55),(.65,.53),(.76,.42),(.94,.38)').replace('rand(.7,1.26)','rand(.61,1.38)')
s=s.replace("  for k in range(12):","  for k in range(12):").replace(" if kind==3:\n",""" for j in range(4):
  x=-4.25+j*2.83
  detail(x,.38,2.46,.51,accent,.37)
  detail(x,.64,2.45,.04,trim,.4)
  for off in [-.45,.45]:detail(x+off,2.52,.04,.57,trim,.36)
  if j==1:
   detail(x,1.44,.072,2.7,accent,.39)
   detail(x+.15,1.21,.06,.36,trim,.43)
 if kind==3:
""")
p.write_text(s)
edit("Source/scripts/art.gd",("   if idx>=0:",'''   if mat.resource_name=="Leaf":
    mat.vertex_color_use_as_albedo=false
    mat.albedo_texture=texture("sprig")
    mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
    mat.alpha_scissor_threshold=.4
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    mat.roughness=.91
    mat.albedo_color=Color("acc6a4") if n!="Pine" else Color("779680")
   elif idx>=0:'''),('["grain","patina"]','["grain","patina","sprig"]'),('  w.library[n]=mesh','  w.library[n]=mesh'),('    mat.roughness=.19\n    mat.metallic=.38','    mesh.surface_set_material(k,material("shop",{"grain":texture("grain")}))'),(' st.generate_normals()', ' st.set_smooth_group(-1)\n st.generate_normals()'),(' st.begin(Mesh.PRIMITIVE_TRIANGLES)',' st.begin(Mesh.PRIMITIVE_TRIANGLES)\n st.set_smooth_group(-1)'),(' var last={}', ' var last={}'),('if i%6==3 and kind!=2','if i%6==3'),('["Fan","Grove","Grove","Pine"]','["Fan","Grove","Grove","Grove"]'),('p-up*.1,rng.randf_range(.76,1.19)','p-up*.1,rng.randf_range(.66,1.09)'),('if i%5==1 and kind!=3','if i%5==1 and kind!=3 and i%6!=3 and i%13!=2'))
edit('Source/scripts/paving.gdshader',(' if(lights)', ''' vec2 offset=pos.xz-driver.xz;
 vec2 car=vec2(dot(offset,heading.xz),dot(offset,vec2(heading.z,-heading.x)));
 vec2 delta=max(abs(car)-vec2(1.82,.77),vec2(0.));
 float contact=(1.-smoothstep(.0,.79,length(delta)))*(1.-smoothstep(.17,1.2,abs(pos.y-driver.y)));
 ALBEDO*=1.-.81*contact;
 SPECULAR*=1.-.82*contact;
 if(lights)'''))
edit('Source/scripts/main.gd',('environment.adjustment_contrast=1.15','environment.adjustment_contrast=1.18'),('environment.glow_intensity=.42','environment.glow_intensity=.28'),('environment.fog_light_energy=.62','environment.fog_light_energy=.52'))
