from pathlib import Path
def edit(path,*pairs):
 p=Path(path)
 a=p.read_text()
 for old,new in pairs:
  assert old in a,old
  a=a.replace(old,new)
 p.write_text(a)
edit("Source/scripts/art.gd",("   var idx=",'''   mat.vertex_color_use_as_albedo=true
   var idx='''),("var label_font",""),("   if i%3==0:","   if i%3==0:"),("if i%6==3 and kind!=2","if i%6==3 and kind!=2 and i%13!=2"),("if i%13==2:","if i%13==2 and i%6!=0:"),('var base=a+side*10.47','var base=a+side*(10.47+.24*sin(i*7.31))'),('kind*3+i/9%3','kind*3+(i/9+signum)%3'),('if i%9==0:', 'if i%9==0:'),('label.position=base-side*.58+up*3.23','label.position=base-side*.66+up*3.54'),('label.pixel_size=.012','label.pixel_size=.009'),('w.add_prop("Spire",w.point(0,225)-w.side(0,225)*21,1.,0.)','w.add_prop("Spire",w.point(0,229)-w.side(0,229)*17,1.27,0.)'),('rng.randf_range(5.1,8.5)','rng.randf_range(4.5,7.6)'),('if not coast and i%3!=0','if not coast and i%3!=0'),('   if kind==3 or i%7==0:', '   if kind==3 or i%7==0:'))
edit('Source/scripts/main.gd',('environment.fog_sky_affect=.14','environment.fog_sky_affect=.055\n environment.fog_light_energy=.62'),('environment.tonemap_exposure=1.19','environment.tonemap_exposure=1.045'),('environment.adjustment_contrast=1.07','environment.adjustment_contrast=1.15'),('environment.adjustment_saturation=.86','environment.adjustment_saturation=.98'),('=.22+.17*daylight','=.19+.135*daylight'),('[.0031,.0065,.0085,.015,.012]','[.00185,.0046,.0051,.014,.009]'),('Color("ecdecc")','Color("c2d7ea")'),('Color("ffdfb6")','Color("ffe5c4")'),('2.35*cloud','2.62*cloud'),('var a=cam_yaw+orbit','var a=cam_yaw+orbit'),('9.15+speed','9.72+speed'),('3.29+speed','3.52+speed'),('p+dir*6+Vector3.UP*(.46','p+dir*6+Vector3.UP*(.29'))
edit('Source/scripts/paving.gdshader',('1.76,1.77,1.8','1.41,1.55,1.77'),('n.x*.17,1.,n.y*.17','n.x*.084,1.,n.y*.084'),('smoothstep(.45,.55','smoothstep(.445,.536'),('.36-.303*pool','.32-.276*pool'),('road*=1.-.84','road*=1.-.96'))
edit('Source/scripts/drive.gd',('Color(.104,.154,.177,.78)','Color(.086,.136,.167,.925)'),('copy.metallic=.29','copy.metallic=.52'))
edit('Source/scripts/world.gd',('   if barrier(r,i) and r!=0:', '   if barrier(r,i) and r!=0:'))
a=Path('Source/scripts/world.gd')
s=a.read_text()
s=s[:s.index('   if barrier(r,i) and r!=0:')]+s[s.index('   if bridge or tunnel:'):]
a.write_text(s)
p=Path('graphics_upgrade/capture.gd')
s=p.read_text().replace('["start","port","village","rain","cliff","garage","night"]','["start","port","village","rain","cliff","garage","night","main","shore"]').replace('{"start":0','{"shore":29,"main":141,"start":0').replace('  g.cam_yaw','  if tag=="shore":\n   g.car.yaw+=PI\n   g.car.rotation.y=g.car.yaw\n   g.weather=1\n  g.cam_yaw')
p.write_text(s)
