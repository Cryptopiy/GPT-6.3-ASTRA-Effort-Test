from pathlib import Path
def edit(path,*pairs):
 p=Path('Source')/path
 a=p.read_text()
 for old,new in pairs:
  assert old in a,old
  a=a.replace(old,new)
 p.write_text(a)
edit('project.godot',('GL Compatibility','Forward Plus'),('gl_compatibility','forward_plus'),('msaa_3d=1','msaa_3d=0\nanti_aliasing/quality/screen_space_aa=1\nlights_and_shadows/directional_shadow/size=4096'))
edit('export_presets.cfg',('../windows_release_x86_64.exe',''),('../win/VelaCoast.exe','../VelaCoast.exe'))
edit('data/car0.tres',('1.0,0.29411764705882354,0.12549019607843137','0.78,0.785,0.79'))
edit('scripts/world.gd',('var surface=', 'var art=preload("res://scripts/art.gd").new()\nvar surface='),('asphalt.shader=load("res://scripts/road.gdshader")','art.setup(self)'),(' add_child(water)',' add_child(water)\n art.ocean()'),(' obj.material_override=surface',' obj.material_override=art.soil'),(' for pair in batches.values():',' art.nature()\n for pair in batches.values():'),('  add_child(obj)\n batches.clear()', '''  if pair[0] in ["Heath","Sedge","Grass","Shrub","Local0","Local1","Local2"]:
   obj.visibility_range_end=115
   obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  elif pair[0] in ["Palm","Fan","Grove","Oak","Fir","Pine","Rock","Bluff"]:obj.visibility_range_end=340
  add_child(obj)
 batches.clear()'''),('  quad(st,a-s*w,b-t*w','  st.set_uv(Vector2(1 if r==0 and art.district(i)==2 else 0,0))\n  quad(st,a-s*w,b-t*w'),('   if barrier(r,i):','   if barrier(r,i) and r!=0:'),('   if i%7==0 and not tunnel','   if i%7==0 and not tunnel and (r!=0 or i>605)'),(' if solid>0:', ' if solid>0:'))
edit('scripts/main.gd',('RADIANCE_SIZE_32','RADIANCE_SIZE_128'),('Environment.TONE_MAPPER_LINEAR','Environment.TONE_MAPPER_FILMIC'),('environment.tonemap_exposure=.91','''environment.tonemap_exposure=1.19
 environment.tonemap_white=4.
 environment.ssao_enabled=true
 environment.ssao_radius=1.85
 environment.ssao_intensity=3.
 environment.ssao_power=1.55
 environment.glow_enabled=true
 environment.glow_intensity=.42
 environment.glow_bloom=.035
 environment.adjustment_enabled=true
 environment.adjustment_saturation=.86
 environment.adjustment_contrast=1.07
 sun.light_angular_distance=.85'''),('var cloud=[1.,.71,.56,.73,.34][weather]','''var cloud=[1.,.49,.28,.46,.18][weather]
 environment.ssr_enabled=wet and grade==0'''),('Color("c0e1f5")','Color("ecdecc").lerp(Color("acbecd"),1-cloud)'),('Color("2984cf")','Color("528ac4")'),('-.18-daylight*.81,1.03+hour*.03','-.18-daylight*.52,2.1+hour*.03'),('Color("fff2db")','Color("ffdfb6").lerp(Color("d4e5f7"),1-cloud)'),('daylight*.87*cloud','daylight*2.35*cloud'),('=.52-.04*daylight','=.22+.17*daylight'),('[.00096,.002,.0038,.009,.006]','[.0031,.0065,.0085,.015,.012]'),('camera.fov=58+speed*.155','camera.fov=48+speed*.155'),('7.25+speed','9.15+speed'),('2.54+speed','3.29+speed'),('p+dir*5+Vector3.UP*(.64','p+dir*6+Vector3.UP*(.46'),(' grade=0 if high',' environment.ssao_enabled=high\n environment.glow_enabled=not eco\n grade=0 if high'))
edit('scripts/lens.gdshader',('vec3 ndc=vec3(SCREEN_UV,raw)*2.-1.;','vec3 ndc=vec3(SCREEN_UV*2.-1.,raw);'))
edit('scripts/drive.gd',('  m.metallic=[.18,.02,.62][finish]','''  m.metallic=[.48,.02,.72][finish]
  m.clearcoat_enabled=finish!=1
  m.clearcoat=.67
  m.clearcoat_roughness=.21
  if spec.title=="Corsa":
   m.albedo_texture=load("res://art/stains.png")
   m.uv1_triplanar=true
   m.uv1_scale=Vector3(.54,.91,.56)
   m.uv1_offset=Vector3(.5,0,.5)'''),('Color(.13,.24,.32,.85)','Color(.104,.154,.177,.78)\n      copy.roughness=.108\n      copy.metallic=.29'))
from PIL import Image
import numpy as np
a=np.array(Image.open('Source/art/grain.png'))/255.
r=np.clip((a[:,:,0]-.56)*5,0,1)*(.68+a[:,:,1]*.32)
v=np.linspace(0,1,1024)[:,None]
rgb=(1.-(r[:,:,None]*np.array([.31,.54,.67])+.13*a[:,:,1,None])*np.clip(v[:,:,None]*1.6,.15,1))*255
Image.fromarray(rgb.astype('uint8')).save('Source/art/stains.png')
