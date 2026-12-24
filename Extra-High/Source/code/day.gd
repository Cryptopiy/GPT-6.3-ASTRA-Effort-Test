extends Node3D
var env:=Environment.new()
var paint_probe:ReflectionProbe
var probe_origin=Vector3(1e6,0.,0.)
var probe_weather=-1
var next_bake=0.
var sky:=ShaderMaterial.new()
var sun:=DirectionalLight3D.new()
var beams:Array=[]
var lamps:Array=[]
var motes:=GPUParticles3D.new()
var flurry:=GPUParticles3D.new()
var hour:=16.3
var weather:=0
var wet:=0.0
var night:=false
var storm:=0.0
var opts:Dictionary
var time:=0.
var quality:=true
var last:=Vector3(1e5,0,0)
var streaks:Array=[]
var haze:Array=[]
var last_skid:Array=[]
var wheel_trails:Array=[]
var mark_index:=0
var pool:MultiMesh
var spraymat:=ParticleProcessMaterial.new()
func start(options):
	opts=options
	var world=WorldEnvironment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	sky=preload("res://code/tour.gd").shader("sky",{"summer":"summer.hdr","marine":"marine.hdr","honey":"honey.hdr"})
	env.sky.sky_material=sky
	env.sky.radiance_size=Sky.RADIANCE_SIZE_256
	env.sky.process_mode=Sky.PROCESS_MODE_REALTIME
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution=.24
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_white=5.
	env.tonemap_exposure=.94
	env.fog_enabled=true
	env.fog_sky_affect=.04
	env.fog_aerial_perspective=.24
	env.adjustment_enabled=true
	env.adjustment_saturation=.977
	env.adjustment_contrast=1.036
	world.environment=env
	add_child(world)
	add_child(sun)
	if DisplayServer.get_name()!="headless" and RenderingServer.get_current_rendering_method()=="forward_plus":
		paint_probe=ReflectionProbe.new()
		paint_probe.size=Vector3(68,18,68)
		paint_probe.max_distance=66.
		paint_probe.cull_mask=1
		paint_probe.reflection_mask=2
		# Preserve the sky fill while the six sides of the probe are being rendered.
		paint_probe.ambient_mode=ReflectionProbe.AMBIENT_DISABLED
		paint_probe.enable_shadows=false
		paint_probe.update_mode=ReflectionProbe.UPDATE_ONCE
		paint_probe.intensity=.896
		paint_probe.box_projection=true
		add_child(paint_probe)
	sun.directional_shadow_max_distance=116
	sun.shadow_blur=1.32
	sun.light_angular_distance=.74
	sun.shadow_normal_bias=1.07
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	for side in [-1,1]:
		var head=SpotLight3D.new()
		head.spot_range=67
		head.light_color=Color("fff1cf")
		head.light_energy=9.4
		head.spot_angle=32
		head.spot_attenuation=1.1
		head.set_param(Light3D.PARAM_ATTENUATION,.53)
		add_child(head)
		beams.append(head)
		var puff=GPUParticles3D.new()
		puff.amount=37
		puff.lifetime=1.02
		puff.process_material=spraymat
		spraymat.direction=Vector3.UP
		spraymat.spread=63
		spraymat.initial_velocity_min=.64
		spraymat.initial_velocity_max=2.9
		spraymat.gravity=Vector3(0,1,0)
		spraymat.scale_min=.35
		spraymat.scale_max=1.4
		var mesh=QuadMesh.new()
		var m=StandardMaterial3D.new()
		m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo=true
		m.albedo_color=Color(1,1,1,.28)
		var t=GradientTexture2D.new()
		t.gradient=Gradient.new()
		t.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
		t.fill=GradientTexture2D.FILL_RADIAL
		t.fill_from=Vector2(.5,.5)
		t.fill_to=Vector2(1,.5)
		m.albedo_texture=t
		mesh.material=m
		puff.draw_pass_1=mesh
		add_child(puff)
		haze.append(puff)
	for j in 6:
		var l=OmniLight3D.new()
		l.omni_range=18
		l.light_energy=6.5
		l.omni_attenuation=.7
		l.light_color=Color("ffbd77")
		add_child(l)
		lamps.append(l)
	var m=ParticleProcessMaterial.new()
	m.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents=Vector3(21,4,21)
	m.direction=Vector3(-.15,-1,.04)
	m.initial_velocity_min=18
	m.initial_velocity_max=24
	m.spread=3
	motes.amount=2650
	motes.lifetime=.95
	motes.process_material=m
	motes.visibility_aabb=AABB(Vector3(-48,-32,-48),Vector3(96,65,96))
	var drop=BoxMesh.new()
	drop.size=Vector3(.008,.37,.008)
	var dm=StandardMaterial3D.new()
	dm.albedo_color=Color(.71,.81,.9,.26)
	dm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	drop.material=dm
	motes.draw_pass_1=drop
	add_child(motes)
	flurry.process_material=m.duplicate()
	flurry.process_material.emission_box_extents=Vector3(36,9,36)
	flurry.process_material.gravity=Vector3(1.1,-.72,0)
	flurry.process_material.direction=Vector3(.84,-.33,.1)
	flurry.process_material.spread=43.
	flurry.process_material.initial_velocity_min=1.6
	flurry.process_material.initial_velocity_max=5.6
	flurry.amount=1220
	flurry.lifetime=3.5
	flurry.visibility_aabb=motes.visibility_aabb
	var flake=QuadMesh.new()
	flake.size=Vector2(.085,.085)
	flake.material=dm.duplicate()
	flake.material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	flurry.draw_pass_1=flake
	add_child(flurry)
	var inst=MultiMeshInstance3D.new()
	pool=MultiMesh.new()
	pool.transform_format=MultiMesh.TRANSFORM_3D
	pool.mesh=PlaneMesh.new()
	pool.mesh.size=Vector2(.24,1.09)
	var tire=StandardMaterial3D.new()
	tire.albedo_color=Color(.05,.04,.06,.65)
	tire.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	pool.mesh.material=tire
	pool.instance_count=420
	pool.visible_instance_count=0
	inst.multimesh=pool
	add_child(inst)
	set_quality(true)
func set_quality(on:bool):
	quality=on
	if get_parent().world.r:get_parent().world.quality(on)
	sun.shadow_enabled=on
	if paint_probe:paint_probe.visible=on
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		env.glow_enabled=on
		env.glow_intensity=.29
		env.glow_bloom=.038
		env.ssao_enabled=on
		env.ssil_enabled=on
		env.ssil_radius=2.6
		env.ssil_intensity=.74
		env.ssao_radius=1.28
		env.ssao_intensity=2.5
func update(dt:float,car,road,freeze:bool):
	if not freeze:
		hour=fposmod(hour+dt*.01334,24)
		time+=dt
	if paint_probe and quality:
		next_bake-=dt
		if car.xyz.distance_squared_to(probe_origin)>3600. or (next_bake<=0. and (weather!=probe_weather or car.xyz.distance_squared_to(probe_origin)>256. or next_bake< -5.)):
			probe_weather=weather
			probe_origin=car.xyz
			next_bake=.64
			paint_probe.position=probe_origin+Vector3.UP*1.19
			paint_probe.rotation.y=wrapf(paint_probe.rotation.y+.0001,-PI,PI)
	var w=opts.weather.values()[weather]
	var cl:float=w[0]
	wet=1.-w[3]
	car.wet=wet/.3
	var a=(hour-6)*PI/12
	var seaward=smoothstep(1470.,1650.,car.xyz.x)*smoothstep(70.,270.,-car.xyz.z)*smoothstep(-1430.,-1180.,car.xyz.z)
	cl=maxf(cl,seaward*.29)
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		env.ssr_enabled=quality and wet>.12
		env.ssr_max_steps=60
		env.ssr_depth_tolerance=.25
	var d=smoothstep(-.22,.26,sin(a))
	var sunset=1.-smoothstep(0,.51,absf(sin(a)))
	var light=Vector3(-cos(a),sin(a),-.43).normalized().rotated(Vector3.UP,.68)
	night=d<.45 or road.tunnel(road.nearest(car.xyz)) or weather in [2,4]
	sun.look_at(-light if sin(a)>0 else light)
	sun.light_energy=(.085+d*2.88)*(1.-cl*.965)
	sun.light_color=Color(1,.896,.748).lerp(Color(1,.658,.398),sunset).lerp(Color(.52,.65,1),1-d)
	env.ambient_light_color=Color(.49,.61,.92).lerp(Color(.76,.842,.965).lerp(Color(.84,.898,.974),cl),d)
	env.ambient_light_energy=.106+d*(.448+.134*cl)
	var biome=road.region(car.xyz)
	sky.set_shader_parameter("disc",light if sin(a)>0. else -light)
	sky.set_shader_parameter("clock",time)
	sky.set_shader_parameter("coverage",.14+cl*.9)
	sky.set_shader_parameter("daylight",d)
	env.fog_density=maxf(w[2],.00082+.00168*cl+seaward*.00056)
	for k in ["sign","glass","bulb","walk"]:
		if preload("res://code/tour.gd").materials.has(k):
			var mat=preload("res://code/tour.gd").materials[k]
			mat.set_shader_parameter("night",1.-d)
			mat.set_shader_parameter("wet",wet)
	env.fog_light_color=Color(.31,.39,.59).lerp(Color(.8,.856,.945),d).lerp(Color(1,.657,.43),sunset*.76)
	env.fog_light_energy=.09+d*(.86-.25*cl)
	env.fog_height=1.5
	env.fog_height_density=seaward*.005*cl
	if weather in [2,4]:
		sun.light_energy*=.38
		env.ambient_light_energy*=.81
		env.adjustment_saturation=.699
		env.fog_density*=1.33
	else:
		env.adjustment_saturation=.962-.104*cl
	if weather==4 and fposmod(time,8.13)<.13:
		sun.light_energy=5
		storm=1
	else:storm=move_toward(storm,0,dt*1.5)
	motes.emitting=weather in [2,4] and not road.tunnel(road.nearest(car.xyz))
	motes.position=car.xyz+Vector3.UP*12+car.forward*car.speed*.43
	var snow=biome==1 and car.xyz.y>134 and weather in [1,2,3,4]
	var dust=biome==2 and weather in [0,1]
	flurry.emitting=(dust or snow) and not road.tunnel(road.nearest(car.xyz))
	flurry.position=car.xyz+Vector3.UP*6+car.forward*15
	flurry.draw_pass_1.material.albedo_color=Color(1,.79,.42,.43) if dust else Color(1,1,1,.93)
	if snow:motes.emitting=false
	var sliding=car.speed_kph>17 and car.ground and (car.hand or car.slip>.089 or car.wheelspin>.43)
	spraymat.color=Color("c69765") if car.surface in [2,3,4,5] else Color("e2ebff")
	for side in 2:
		var head=beams[side]
		head.visible=night and not car.wreck.broken("LampFL" if side==0 else "LampFR")
		head.position=car.xyz+Vector3.UP*(car.spec.belt-.12)+car.forward*2+car.right*(side*1.36-.68)
		head.rotation=Vector3(car.pitch-.129,car.yaw,0)
		var puff=haze[side]
		puff.emitting=not freeze and car.ground and (sliding or car.speed_kph>32 and car.surface>=2)
		puff.position=car.xyz-car.forward*1.36+car.right*(side*1.6-.8)+Vector3.UP*.2
	if sliding and (last_skid.is_empty() or last_skid[0].distance_to(car.xyz)>.72):
		last_skid=[car.xyz]
		for side in [-1,1]:
			var p=car.xyz-car.forward*1.3+car.right*side*.81
			p.y=road.height(p)+.076
			pool.set_instance_transform(mark_index,Transform3D(Basis.from_euler(Vector3(car.pitch,car.yaw,car.roll)),p))
			mark_index=(mark_index+1)%420
			pool.visible_instance_count=maxi(pool.visible_instance_count,mark_index)
	for l in lamps:
		l.visible=night
		l.light_energy=lerpf(4.7,.54,d)
		l.light_color=Color("ffcc92").lerp(Color("ced8d6"),d)
	if last.distance_to(car.xyz)>13:
		last=car.xyz
		var nearby=[]
		for p in road.lamps:
			if p.distance_squared_to(last)<18000:nearby.append(p)
		nearby.sort_custom(func(x,y):return x.distance_squared_to(last)<y.distance_squared_to(last))
		for j in lamps.size():
			lamps[j].position=nearby[j] if j<nearby.size() else Vector3(0,-900,0)
