from pathlib import Path
src=Path('Source')
def change(name,*pairs):
 p=(Path(name) if '/' in name else src/'code'/name)
 s=p.read_text('utf-8-sig')
 for a,b in pairs:
  if a not in s:print('no match',name,a)
  s=s.replace(a,b)
 p.write_text(s,'utf-8')
change('drive.gd',('if kit.has(id):m.mesh=kit[id]','''if kit.has(id):m.mesh=kit[id]
		# Discs in the original GLB are positioned against the old rim face.
		if spec.name=="Astra" and id.begins_with("Disc") and int(cfg.get("style",0))==0:
			m.scale.x=.946'''))
change('graphics_upgrade/streets.py',('point(2823,-23),0.,1.52','point(2822,-22),0.,.986'),
('if j%4==3 or j%9==6:', 'if (j%4==3 or j%9==6) and j%10!=7:'),
('if j%6==2 and abs(k-11)>2','if j%6==2 and abs(k-11)>2'),
('add(\'Church\',point(2822,-22),0.,.986,3.79)',"""add('Church',point(2822,-22),0.,.986,3.79)"""))
change('world.gd',
 ('m.visibility_range_end=670 if cell.x!=100 else 3900','''m.visibility_range_end=670 if cell.x!=100 else 3350
		if key in ["Crag","Mesa","Snow"]:m.visibility_range_end=583 if cell.x!=100 else 1350
		if key=="Boat":m.visibility_range_end=340'''),
 ('if key in ["Pine","Oak","Palm","Bloom","Olive","Cypress"]:m.visibility_range_end=525','if key in ["Pine","Oak","Palm","Bloom","Olive","Cypress"]:m.visibility_range_end=504'),
 ('func _exit_tree():','''func _exit_tree():
	Tour.materials.clear()
	Tour.catalog.clear()'''))
change('graphics_upgrade/flora.py',
 ("save(models,'flora')","""# Ribbed desert cacti and clusters of basal leaves.
m=models['Cactus']
for offset,height,width in [(0,3.17,.166),(-.49,2.4,.11),(.47,2.059,.12)]:
 y0=-.51 if not offset else 1.12
 if offset:m.pole((0,y0,0),(offset,y0+.212,.095),width,'4d5d35','trim',num=9)
 m.pole((offset,y0,.095),(offset,height,.095),width,'485937','trim',width*.82,12)
 m.oval((offset,height,.095),(width*.815,width,width*.815),'627142','trim',10,5)
 for j in range(9):
  x=cos(tau*j/9)*width;z=sin(tau*j/9)*width
  m.pole((offset+x,y0,z+.095),(offset+.82*x,height,.82*z+.095),.012,'778854','trim',num=3)
for j in range(14):
 d=axis(j*2.39)
 a=axis(j*2.39+pi/2)*.083
 o=Y*.094+d*.087
 m.face([o-a,o+a,o+d*uni(.31,.74)+Y*uni(.29,.83)],'778348',None,Y,'trim')
save(models,'flora')"""))
change('graphics_upgrade/landscape.py',
 ("if key=='Balloon':continue","""if key=='Balloon':
  # Keep the festival balloons in the interior, away from the headland.
  if x>1200:continue
 if key=='Boat' and x>1795 and z<300:continue"""),
 ("if key in ['Palm','Marker','Lamp','Banner','Bloom','Cypress']:continue","if key in ['Palm','Marker','Lamp','Banner','Bloom','Cypress']:continue"),
 ("if key=='Banner' and k%3==0:continue","""if k>702 and k<911 and key in ['Palm','Bloom']:row[0]=names.index('Pine')
 if key=='Banner' and k%3==0:continue"""),
 ("# Broken bands", """# Irregular spreads of marram and windswept pines near the summit approach.
for k in range(691,875,2):
 if road[k,10]<25:continue
 for j in range(5):
  sign=pick([-1,1])
  d=sign*(road[k,7]+uni(2.4,18.3))
  x,y,z,a=coords(k,d)
  gh=ground(x,z)
  if gh>1.3:add('Shrub' if j<4 or abs(d)<13 else 'Pine',x,gh-.22,z,uni(-pi,pi),uni(.57,1.44))
# Broken bands"""))
change('graphics_upgrade/capture.gd',
 ('"coast":[660,15,0]','"coast":[660,15,0],"headland":[642,14,1],"old":[8122,12,2],"square":[2810,16,0],"pines":[690,13,1],"strip":[51,16.75,0],"bay":[323,16.3,0]'),
 ('\n	quit()','\n	vp.queue_free()\n	await process_frame\n	await process_frame\n	quit()'))
change('roads.gd',('"headland":610','"headland":642'))
change('day.gd',
 ('env.fog_light_energy=.09+d*(.86-.25*cl)','''env.fog_light_energy=.09+d*(.86-.25*cl)
	env.fog_height=1.5
	env.fog_height_density=seaward*.012*cl'''),
 ('	var top=Vector3(.026,.044,.125).lerp(Vector3(.025,.256,.68),d)','	var top=Vector3(.026,.044,.125).lerp(Vector3(.025,.256,.68),d)'))
p=src/'code/day.gd';s=p.read_text();p.write_text(s[:s.index('	var top=')]+s[s.index('	sky.set_shader_parameter("disc"'):],encoding='utf8')
change('sea.gdshader',('float edge=texture(coast,p/4096.+.5).r;','float edge=texture(coast,p/4096.+.5).r;\n float spray=smoothstep(.43,.88,edge+b.r*.33)*smoothstep(.26,.65,a.r+.34*b.g);'),
 ('float foam=smoothstep(.51,.76,.49*a.r+.31*b.r+.42*edge+.08*wave);','float foam=clamp(smoothstep(.51,.76,.49*a.r+.31*b.r+.52*edge+.08*wave)+spray*.43,0.,1.);'))
change('enamel.gdshader',('vec3(.088,.063,.045)','vec3(.118,.089,.057)'),('dust*.74+.39*runs','dust*.69+.29*runs'))
change('road.gdshader',('vec2(.72,1.73)','vec2(.83,1.92)'),('1.-shade*.947','1.-shade*.951'),('SPECULAR=.29+rain*.28;','SPECULAR=(.29+rain*.28)*(1.-shade*.9);'))
change('lens.gd',('2.1+speed*.69','1.91+speed*.69'),('(-.193+car.pitch*4)','(-.14+car.pitch*4)'))
