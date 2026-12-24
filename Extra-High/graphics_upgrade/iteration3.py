from pathlib import Path
src=Path('Source')
def change(name,*pairs):
 p=(Path(name) if '/' in name else src/'code'/name)
 s=p.read_text('utf-8-sig')
 for a,b in pairs:
  if a not in s:print('no match',name,a)
  s=s.replace(a,b)
 p.write_text(s,'utf-8')
for p in (src/'assets/tour').glob('*.import'):
 s=p.read_text('utf8').replace('mipmaps/generate=false','mipmaps/generate=true')
 p.write_text(s,'utf8')
change('main.gd',
 ('		var vp=SubViewport.new()','		for unused in [car,world,day,lens,traffic,events,mixer,ui]:unused.free()\n		var vp=SubViewport.new()'))
change('drive.gd',
 ('wheels.append(m)','''if spec.name=="Astra" and int(cfg.get("style",0))==0:
				m.mesh=preload("res://code/tour.gd").kit("wheels")["HubL" if m.position.x<0 else "HubR"]
			wheels.append(m)'''),
 ('var id=String(m.name).get_slice','m.layers=2\n		var id=String(m.name).get_slice'),
 ('mat.metallic=.48','mat.metallic=.5'),
 ('mat.roughness=.124','mat.roughness=.098'))
change('lens.gd',
 ('wanted=eye+Vector3(cos(clock*.25+.56)*7.65,1.26,sin(clock*.25+.56)*7.65)','''var azimuth=clock*.25+.71
		var distance=maxf(7.84,car.spec.length*1.6)
		wanted=eye+(car.right*(-cos(azimuth))-car.forward*sin(azimuth))*distance+Vector3.UP*1.31'''),
 ('new_fov=49.','new_fov=51.'),
 ('	if reset:blend=1','''	if garage:
		var separation=maxf(1.,wanted.distance_to(eye))
		var ideal=maxf(7.85,car.spec.length*1.61)
		# Preserve the UI framing even when a wall limits the orbit.
		new_fov=clampf(rad_to_deg(2.*atan(tan(deg_to_rad(25.5))*ideal/separation)),45.,97.)
		target=eye+(eye-wanted).normalized().cross(Vector3.UP)*(-.329*ideal)+Vector3.UP*.03
	if reset:blend=1'''))
change('day.gd',
 ('var env:=Environment.new()','''var env:=Environment.new()
var paint_probe:ReflectionProbe
var probe_origin=Vector3(1e6,0.,0.)
var probe_weather=-1
var next_bake=0.'''),
 ('	add_child(sun)','''	add_child(sun)
	if DisplayServer.get_name()!="headless" and RenderingServer.get_current_rendering_method()=="forward_plus":
		paint_probe=ReflectionProbe.new()
		paint_probe.size=Vector3(68,18,68)
		paint_probe.max_distance=66.
		paint_probe.cull_mask=1
		paint_probe.reflection_mask=2
		paint_probe.enable_shadows=false
		paint_probe.update_mode=ReflectionProbe.UPDATE_ONCE
		paint_probe.intensity=.93
		paint_probe.box_projection=true
		add_child(paint_probe)'''),
 ('sun.shadow_enabled=on','''sun.shadow_enabled=on
	if paint_probe:paint_probe.visible=on'''),
 ('env.ssr_enabled=quality and wet>.12','env.ssr_enabled=quality and wet>.12'),
 ('env.ssao_radius=1.28','''env.ssil_enabled=on
		env.ssil_radius=2.6
		env.ssil_intensity=.74
		env.ssao_radius=1.28'''),
 ('var w=opts.weather.values()[weather]','''if paint_probe and quality:
		next_bake-=dt
		if car.xyz.distance_squared_to(probe_origin)>3600. or (next_bake<=0. and (weather!=probe_weather or car.xyz.distance_squared_to(probe_origin)>256. or next_bake< -5.)):
			probe_weather=weather
			probe_origin=car.xyz
			next_bake=.64
			paint_probe.position=probe_origin+Vector3.UP*1.19
			paint_probe.rotation.y+=.0001
	var w=opts.weather.values()[weather]'''),
 ('for l in lamps:l.visible=night','''for l in lamps:
		l.visible=night
		l.light_energy=lerpf(4.7,.54,d)
		l.light_color=Color("ffcc92").lerp(Color("ced8d6"),d)'''),
 ('env.fog_light_energy=.09+d*(.86-.22*cl)','''env.fog_light_energy=.09+d*(.86-.25*cl)
	if weather in [2,4]:
		sun.light_energy*=.38
		env.ambient_light_energy*=.81
		env.adjustment_saturation=.699
		env.fog_density*=1.33
	else:
		env.adjustment_saturation=.97-.114*cl'''),
 ('sun.light_color=Color(1,.924,.835)','sun.light_color=Color(1,.916,.787)'),
 ('sun.look_at(-light if sin(a)>0 else light)','sun.look_at(-light if sin(a)>0 else light)'),
 ('"disc",light*signf(sin(a))','"disc",light if sin(a)>0. else -light'))
change('world.gd',
 ('view.msaa_3d=Viewport.MSAA_DISABLED','view.msaa_3d=Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED'),
 ('view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if high else Viewport.SCREEN_SPACE_AA_DISABLED','view.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED'),
 ('water.mesh.subdivide_width=360','water.mesh.subdivide_width=240'),('water.mesh.subdivide_depth=360','water.mesh.subdivide_depth=240'),
 ('snappedf(p.x,5.)','snappedf(p.x,7.5)'),('snappedf(p.z,5.)','snappedf(p.z,7.5)'),
 ('if key.begins_with("Block"):m.visibility_range_end=530','''if key.begins_with("Block"):m.visibility_range_end=428
		if key.begins_with("Walker") or key in ["Litter","Cafe"]:m.visibility_range_end=138
		if key.begins_with("Cable"):m.visibility_range_end=296'''))
change('enamel.gdshader',('float vertical=1.-abs(normalize(n).y);','float vertical=(1.-abs(normalize(n).y))*(1.-smoothstep(.59,1.11,p.y)*.87);'),('vec3(.102,.076,.059)','vec3(.088,.063,.045)'),('(.86+.13*b.r)','(.835+.16*b.r)'))
change('tour.gd',('Color("314354c4")','Color("485454a9")'))
change('facade.gdshader',
 ('ROUGHNESS=.163+.075*dust.r;', 'ROUGHNESS=.129+.075*dust.r;'),
 ('ALBEDO*=.53+.47*shade;','''ALBEDO*=.53+.47*shade;
  ALBEDO+=vec3(.058,.052,.044)*step(.4,fract(p.x*.317))*smoothstep(.42,.85,dust.r);
  ALBEDO*=.73+.27*smoothstep(.04,.12,fract(p.y*3.47));'''),
 ('ALBEDO*=ao*(1.-wet*.27);','''if(layer!=14&&layer!=12){
  float grime=smoothstep(.43,.88,dust.g+.24*dust.r)*(.06+.36*(1.-smoothstep(.22,1.35,p.y)));
  ALBEDO*=1.-grime;
 }
 ALBEDO*=ao*(1.-wet*.44);'''))
change('road.gdshader',('float rain=clamp(wet*3.9,0.,1.);','''float rain=clamp(wet*4.68,0.,1.);
 float urbanwear=urban*(1.-village);
 base+=vec3(.019,.016,.012)*urbanwear;
 float sewer=length(vec2(w-(edge-1.6),mod(s,63.4)-9.));
 float stripes=step(.32,fract((UV.x+.24)*1.12))*smoothstep(.86,.8,abs(mod(s,146.)-46.));
 if(urbanwear>.8){
   if(sewer<.354){base*=.32+.103*sin(sewer*113.)+.134*step(.91,sin(47.*UV.x)*cos(s*53.));}
   if(w<edge-.29&&s<399.)base=mix(base,vec3(.55,.51,.4),stripes*smoothstep(.32,.68,n.b+f.b*.17));
 }'''.replace('smoothstep(.86,.8,abs(mod(s,146.)-46.))','(1.-smoothstep(.8,.86,abs(mod(s,146.)-46.)))')),
 ('smoothstep(.405,.565','smoothstep(.425,.522'),('mix(.52,.024,pool)','mix(.47,.012,pool)'),('mix(.69+.19*a.g-.31*rain,.085+.04*n.r,pool)','mix(.69+.19*a.g-.297*rain,.058+.035*n.r,pool)'))
change('graphics_upgrade/landscape.py',
 ('weight=sm((dist-8)/4)','weight=sm((dist-7.5)/1.46)'),
 ("if key=='Boat' and (ground(x,z)>.1 or (z<0 and z>-1350)):continue","if key=='Boat' and (ground(x,z)>.1 or (z<0 and z>-1350)):continue"),
 ("if key=='Balloon':continue","if key=='Balloon':continue"),
 ("if row[5]>17 and key in ['Snow','Mesa']:row[5]*=.49","if row[5]>17 and key in ['Snow','Mesa']:row[5]*=.39"),
 ("if not road[k,8]:\n  u,vb", "if road[k,8]:\n  for sign in [-1,1]:\n   for off in [1.32,2.95,5.62]:\n    by(k,sign*(w+off),'Crag',min(.71*off,1.45),0,uni(-pi,pi),-2.59*min(.71*off,1.45)-.98)\n   by(k,sign*(w+1.86),'Shrub',uni(.61,1.32),0,uni(-pi,pi),-.46)\n if not road[k,8]:\n  u,vb"))
change('graphics_upgrade/avenue.py',
 ("for y,t,e in [(3.38", """for side in [-1,1]:
  for iz in [-2.,-4.6,-7.2,-9.6]:
   for fl in range(floors):
    m.box(side*(w*.5+.019),fl*3.23+1.97,iz,.124,1.85,1.32,shade,'trim')
    m.box(side*(w*.5+.092),fl*3.23+1.97,iz,.054,1.622,1.061,'374247','glass')
    m.box(side*(w*.5+.135),fl*3.23+2.32,iz,.057,.058,1.148,trim,'trim')
    m.box(side*(w*.5+.088),fl*3.23+1.019,iz,.24,.135,1.448,trim,'trim')
  m.pole((side*w*.5,.13,-.72),(side*w*.5,h,-.72),.078,'59544a','metal')
 for y,t,e in [(3.38"""),
 ('1.809,1.967','2.066,1.967'),('2.309,1.147','2.559,1.147'),('2.318,1.153','2.568,1.153'),('1.903,','2.153,'),
 ("if j%3!=1:","if j%3!=1:"),
 ("for j in range(5):\n m=models['Walker'","for j in range(8):\n m=models['Walker'"),
 ("shirt=pick(['ba7444','9a432f','ded3b6','62788b','526251','576873'])","shirt=['a55e45','6c3740','e5d5b9','527485','48544f','504951','704839','c98555'][j]"),
 ("m.oval((0,1.71,.003)", """for side in [-1,1]:
  m.oval((side*.048,1.639,-.135),(.019,.01,.011),'39271e','trim',5,4)
  m.oval((side*.108,1.626,.002),(.026,.039,.024),skin,'trim',5,4)
 m.oval((0,1.609,-.146),(.024,.024,.021),skin,'trim',6,4)
 if j%3==0:m.oval((0,1.626,.068),(.134,.194,.11),hair,'trim',7,5)
 m.oval((0,1.71,.003)"""))
change('graphics_upgrade/streets.py',
 ("str(j%5)","str(random.randrange(8))"),
 ("p(uni(1.67,2.38),.232)","p(uni(1.29,1.97),.232)"),
 ("if j%6==2 and k!=11","if j%6==2 and abs(k-11)>2"),
 ("point(2811,-22),0.,1.16","point(2823,-23),0.,1.52"),
 ("m.box(0,h+.031,.199,1.26,.062,1.09,color,'metal')","""m.oval((0,h+.002,.18),(.659,.077,.599),color,'metal',16,6,.45)
 m.box(0,.954,1.536,1.446,.054,.534,color,'metal')
 for dx in [-.54,.54]:
  m.box(dx,.667,z0+.033,.438,.189,.067,'34211c','trim')
  m.box(dx,.685,z0+.073,.386,.092,.032,'b72d1e','glass')
  m.box(dx,.615,z0+.073,.381,.032,.014,'976639','metal')
 m.box(0,.549,z0+.056,1.572,.022,.035,'b6b5b4','metal')
 m.box(0,.479,z0+.098,.431,.129,.034,'dfceaa','trim')
 m.box(0,.601,-z0-.071,.831,.224,.036,'191b1d','trim')
 for g in range(4):m.box(0,.528+.047*g,-z0-.095,.789,.016,.033,'999794','metal')"""),
 ("m.box(0,.355,s*z0,1.693,.163,.148,'30302e','trim')","""m.box(0,.347,s*z0,1.693,.152,.148,'30302e','trim')
  m.box(0,.391,s*(z0+.077),1.667,.018,.019,'aeaca6','metal')
  m.box(s*.907,.811,.034,.018,.033,2.22,'303336','trim')
  for p0 in [-.079,.748]:m.box(s*.917,.759,p0,.026,.038,.181,'aea99c','metal')"""),
 ("m.box(signx*.59,.647,s*(z0+.028),.379,.144,.069,'9e3024' if s==1 else 'bbcac8','metal')","if s==-1:m.oval((signx*.611,.624,-z0-.05),(.201,.09,.04),'d4d7cf','metal',8,4,.42)"),
 ('(.711*signx,.339,z),(.936*signx,.339,z)','(.701*signx,.339,z),(.939*signx,.339,z)'),
 ("s*.639,h+.013","s*.641,h-.013"),
 ("s*.804,.864,bot),.074 if top>.7 else .044","s*.792,.861,bot),.071 if top>.7 else .037"))
