from pathlib import Path
src=Path('Source')
def change(name,*pairs):
 p=(Path(name) if '/' in name else src/'code'/name)
 s=p.read_text('utf-8-sig')
 for a,b in pairs:
  if a not in s:print('no match',name,a)
  s=s.replace(a,b)
 p.write_text(s,'utf-8')
change('graphics_upgrade/landscape.py',
 ('if k%3==0:\n  by(k,uni(14,32),\'Crag\',uni(.77,1.78),0,uni(-3,3),-2.8)', """if random.random()<.23:
  x,_,z,a=coords(k,uni(19,63))
  for j in range(random.randint(1,5)):
   add('Crag',x+uni(-7,7),uni(-3.1,-.77),z+uni(-7,7),uni(-pi,pi),uni(.29,1.09),0,uni(-.7,.7),uni(-.9,.9))
 for j in range(13):
  near=uni(1.02,6.6) if j<5 else uni(6.7,37)
  t=-w-near
  x,y,z,a=coords(k,t)
  x+=uni(-.27,.27);z+=uni(-2,2)
  h0=ground(x,z)
  add('Shrub',x,h0-.13,z,a+uni(-pi,pi),min(near*.58,uni(1.25,2.64)))
 for j in range(6):
  x,y,z,a=coords(k,-w-uni(.77,2.93))
  add('Poppy' if j==2 else 'Grass',x,y-.04,z+uni(-1.6,1.6),a+uni(-pi,pi),uni(.73,1.27))"""),
 ("d=-uni(12.5,83.)","d=-uni(16.5,103.)"),
 ("if j<3 else 'Shrub',min(abs(d)*.186,uni(1.2,3.4))","if j<2 else 'Shrub',min(abs(d)*.119,uni(1.2,3.))"),
 ("if key=='Boat' and ground(x,z)>.1:continue","if key=='Boat' and (ground(x,z)>.1 or (z<0 and z>-1350)):continue"),
 ("if key=='Balloon':continue","if key=='Balloon':continue\n if row[5]>17 and key in ['Snow','Mesa']:row[5]*=.49"),
 ("if key=='Banner' and k%3==0:continue","if key=='Banner' and k%3==0:continue"),
 ("if key in ['Palm','Marker','Lamp','Banner','Bloom','Cypress']:continue","if key in ['Palm','Marker','Lamp','Banner','Bloom','Cypress']:continue\n  if key=='Crag' and near>24:continue"),
 ("target=road[idx[mask]]","target=road[idx[mask]]"))
change('graphics_upgrade/flower.py' if False else 'graphics_upgrade/flora.py',
 ('for k in range(8):','for k in range(11):'),
 ('for i in range(14):','for i in range(22):'),
 ('a=tau*i/14','a=tau*i/22'),
 ('r=uni(.82,1.13)*(1-(k/7.)**3*.89)','r=uni(.87,1.12)*(1-(k/10.)**4*.51)*(.92+.141*cos(5*a+.28*k)+.088*sin(9*a))'),
 ('2.71*r*cos(a)+.11*k,-1.7+.824*k+uni(-.39,.38),2.41*r*sin(a)','2.71*r*cos(a)+.076*k,-1.65+.54*k+uni(-.37,.39)+.63*cos(a),2.51*r*sin(a)'),
 ('[v(.81,4.37,0)]*15','[v(.81,3.87,0)]*23'),
 ("'rock',True,False","'rock',True,True"),
 ("'a9b5b9'","'929588'"),
 ("'dfb9a2'","'ca9580'"),
 ("'455b2f','7f8439','667838','657037'","'334938','657046','445937','505d33'"))
change('day.gd',
 ('sun.light_angular_distance=.68','sun.light_angular_distance=.74'),
 ('env.tonemap_exposure=1.05','env.tonemap_exposure=.94'),
 ('env.fog_light_energy=.12+1.02*d','env.fog_light_energy=.09+d*(.86-.22*cl)'),
 ('maxf(w[2]*1.36,.00109+.00208*cl+seaward*.00125)','maxf(w[2],.00082+.00168*cl+seaward*.00056)'),
 ('env.fog_sky_affect=.11','env.fog_sky_affect=.04'),
 ('.098+d*3.1','.085+d*2.88'),
 ('env.ambient_light_energy=.114+d*(.48+.172*cl)','env.ambient_light_energy=.106+d*(.448+.134*cl)'),
 ('cl=maxf(cl,seaward*.38)','cl=maxf(cl,seaward*.29)'),
 ('(1.-cl*.923)','(1.-cl*.965)'),
 ('env.adjustment_saturation=.94','env.adjustment_saturation=.977'),
 ('if key in ["Lamp","Lantern"]','if key in ["Lamp","Lantern"]') if False else ('env.ssao_intensity=2.37','env.ssao_intensity=2.5'))
change('sky.gdshader',('vec3(2.42,2.38,2.24)','vec3(1.78,1.93,2.04)'),('vec3(.79,.84,.91)','vec3(.57,.633,.701)'),('vec3(1.85,1.54,1.28)','vec3(1.5,1.31,1.21)'))
change('sea.gdshader',('float edge=texture(coast,p/4096.+.5).r;', 'float edge=texture(coast,p/4096.+.5).r;'),('vec3(.013,.052,.072)','vec3(.011,.037,.048)'),('vec3(.041,.136,.147)','vec3(.033,.102,.127)'),('SPECULAR=.57','SPECULAR=.32'))
change('basalt.gdshader',('(.5+.67*layer)','(.28+.75*layer)'),('ALBEDO=mix(base,vec3(dot(base,vec3(.33))),.62)','ALBEDO=mix(base,vec3(dot(base,vec3(.33))),.73)'))
change('road.gdshader',('*.11*n.r','*.11*n.r') if False else ('vec2(UV.x/13.4,s/26.)','vec2(UV.x/12.3,s/24.2)'),('(.92-.5*urban)','(1.-.44*urban)'),('line*paint*loss*.89','line*paint*loss*.694'),('(.77-urban*.54)','(.566-urban*.42)'),('1.-shade*.84','1.-shade*.947'),('base*=mix(.53,1.12,patch)','base*=mix(.34,1.07,patch)'),('base+=vec3(.035,.024,.014)','base+=vec3(.056,.035,.019)'))
change('lens.gd',('(.32+car.pitch*4)','(-.193+car.pitch*4)'),('1.91+speed*.79','2.1+speed*.69'),('6.68+car.spec.length','6.91+car.spec.length'))
change('world.gd',('if key in ["Lamp","Lantern"]:r.lamps.append(p+Vector3.UP*7.7)','if key in ["Lamp","Lantern"]:r.lamps.append(p+Vector3.UP*(5.42 if key=="Lantern" else 7.7))'),('water.mesh.size=Vector2(13400,13400)','water.mesh.size=Vector2(1800,1800)\n		water.mesh.subdivide_width=360\n		water.mesh.subdivide_depth=360'),('earth.set_shader_parameter("wet",wet)','water.position=Vector3(snappedf(p.x,5.),0.,snappedf(p.z,5.))\n	earth.set_shader_parameter("wet",wet)'))
change('sea.gdshader',('p=VERTEX.xz;','p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;'))
change('enamel.gdshader',('(.96+.08*b.r)','(.86+.13*b.r)'),('rust*dust*.85','rust*dust*.96'),('(.59*a.g','.59*a.g') if False else ('(.234)', '(.234)') if False else ('dust*.6+.32*runs','dust*.74+.39*runs'))
