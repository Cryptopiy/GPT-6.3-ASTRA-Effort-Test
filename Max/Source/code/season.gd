extends Node3D
const settings=preload("res://data/weather.tres")
var env:=Environment.new()
var key:=DirectionalLight3D.new()
var sky:=ShaderMaterial.new()
var hour:=15.65
var weather:=0
var wet:=0.
var dark:=false
var clock:=0.
var locked:=false
var rain:=GPUParticles3D.new()
var birds: Array=[]
var quality:=1
var flash:=0.
var sea:=ShaderMaterial.new()
var reflection:ReflectionProbe
var last_probe:=Vector3(0.,-999.,0.)
var last_hour:=-2.
var last_weather:=-1
const Surfaces=preload("res://code/surfaces.gd")

func start()->void:
	var world:=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.radiance_size=Sky.RADIANCE_SIZE_256
	env.sky.process_mode=Sky.PROCESS_MODE_REALTIME
	sky.shader=preload("res://code/sky.gdshader")
	Surfaces.bind(sky,{"clear_map":"kloofendal_48d_partly_cloudy_puresky_2k.hdr","cloud_map":"overcast_soil_puresky_2k.hdr"})
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution=.28
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=.92 if RenderingServer.get_current_rendering_method()=="gl_compatibility" else 1.02
	env.tonemap_white=5.5
	env.fog_enabled=true
	env.fog_sky_affect=.22
	env.glow_intensity=.294
	env.glow_bloom=.022
	env.adjustment_enabled=true
	env.adjustment_saturation=.94
	env.adjustment_contrast=1.036
	env.ssao_radius=1.61
	env.ssao_intensity=2.28
	key.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.shadow_bias=.039
	key.shadow_normal_bias=.93
	key.shadow_blur=1.36
	key.light_angular_distance=.68
	key.directional_shadow_max_distance=140.
	add_child(key)
	if RenderingServer.get_current_rendering_method()=="forward_plus" and DisplayServer.get_name()!="headless":
		reflection=ReflectionProbe.new()
		reflection.size=Vector3(48,24,48)
		reflection.origin_offset=Vector3(0,-6,0)
		reflection.box_projection=true
		reflection.cull_mask=1
		reflection.max_distance=98.
		reflection.intensity=.79
		reflection.update_mode=ReflectionProbe.UPDATE_ONCE
		add_child(reflection)
	var ocean:=MeshInstance3D.new()
	ocean.mesh=PlaneMesh.new()
	ocean.mesh.size=Vector2(9700,9700)
	ocean.mesh.subdivide_width=320
	ocean.mesh.subdivide_depth=576
	ocean.position.y=.19
	sea.shader=preload("res://code/sea.gdshader")
	Surfaces.bind(sea,{"foam_map":"repairs.png","shore":"shore.png"})
	ocean.material_override=sea
	ocean.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ocean)
	var process:=ParticleProcessMaterial.new()
	process.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents=Vector3(17,5,17)
	process.direction=Vector3(-.13,-1,.036)
	process.spread=6
	process.initial_velocity_min=19
	process.initial_velocity_max=26
	rain.process_material=process
	rain.amount=2500
	rain.lifetime=1.
	rain.visibility_aabb=AABB(Vector3(-35,-32,-35),Vector3(70,50,70))
	rain.draw_pass_1=BoxMesh.new()
	rain.draw_pass_1.size=Vector3(.007,.23,.007)
	var water:=StandardMaterial3D.new()
	water.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color=Color(.71,.831,.92,.27)
	water.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	rain.draw_pass_1.material=water
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.emitting=false
	add_child(rain)
	var silhouette:=ImmediateMesh.new()
	silhouette.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in [-1,1]:
		for v in [Vector3.ZERO,Vector3(f*1.26,.334,.3),Vector3(.31*f,.134,.5)]:
			silhouette.surface_add_vertex(v)
	silhouette.surface_end()
	var feather:=StandardMaterial3D.new()
	feather.albedo_color=Color("2d3546")
	feather.cull_mode=BaseMaterial3D.CULL_DISABLED
	for j in 12:
		var bird:=MeshInstance3D.new()
		bird.mesh=silhouette
		bird.material_override=feather
		birds.append(bird)
		add_child(bird)
	set_quality(quality)
func set_quality(q:int)->void:
	quality=q
	key.shadow_enabled=q>0
	env.ssao_enabled=q>0 and RenderingServer.get_current_rendering_method()=="forward_plus"
	env.glow_enabled=q>0
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED if q<2 else Viewport.MSAA_2X
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":get_viewport().screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		get_viewport().scaling_3d_scale=.745 if q==0 else 1.
		env.ssil_enabled=q==2
		env.volumetric_fog_enabled=q==2
		env.volumetric_fog_density=.00068
		env.volumetric_fog_length=105.
		env.volumetric_fog_sky_affect=.16
func update(dt:float,car,land,tunnel:bool)->void:
	clock+=dt
	if reflection:
		reflection.visible=quality>0
		if quality>0 and (car.position.distance_squared_to(last_probe)>15.*15. or absf(last_hour-hour)>.52 or weather!=last_weather):
			last_probe=car.position
			last_hour=hour
			last_weather=weather
			reflection.position=car.position+Vector3.UP*7.7-car.basis.z*5.
			reflection.update_mode=ReflectionProbe.UPDATE_ONCE
	if not locked:hour=fposmod(hour+dt/83.,24.)
	var a:float=(hour-6)*PI/12.
	var daylight:=smoothstep(-.158,.245,sin(a))
	var low:=1.-smoothstep(0.,.49,absf(sin(a)))
	var s:Dictionary=settings.data
	var marine:=smoothstep(1250.,1480.,car.position.x)*(1.-smoothstep(-1170.,-960.,car.position.z))
	var strength:float=s.sun[weather]*(1.-.56*marine)
	var overcast:=smoothstep(.38,.83,s.cloud[weather])
	wet=s.wet[weather]
	dark=daylight<.6 or weather==4
	var source:=Vector3(-cos(a),sin(a)*1.12,-.78).normalized()
	if source.y<.041:source=Vector3(.41,.67,.36).normalized()
	key.look_at_from_position(source*100.,Vector3.ZERO)
	key.light_color=Color("789ad5").lerp(Color("ffefd9").lerp(Color("ffab65"),maxf(low,.51*smoothstep(.45,1.,absf(cos(a))))),daylight)
	flash=3.4 if weather==4 and fmod(clock,12.8)>.0 and fmod(clock,12.8)<.164 else move_toward(flash,0.,dt*15.)
	key.light_energy=lerpf(.31,2.38*strength*(1.-overcast*.54),daylight)+flash
	key.shadow_opacity=1.-overcast*.29
	env.ssr_enabled=wet>.45 and quality>0 and RenderingServer.get_current_rendering_method()=="forward_plus"
	env.ssr_max_steps=48
	env.ambient_light_color=Color("7184a6").lerp(Color("c8d6ea"),daylight)
	env.ambient_light_energy=lerpf(.586,.631,daylight)*(.924+.14*strength)
	env.fog_density=(s.fog[weather]*1.06+marine*.00108)*(.99+.4*low)*(1.57 if quality==0 else 1.)
	var horizon:=Color("132449").lerp(Color("e5ecf2").lerp(Color("ffb879"),low),daylight)
	horizon=horizon.lerp(Color("afbbc5"),(1.-strength)*daylight)
	env.fog_light_color=horizon
	env.fog_light_energy=.46+.58*daylight
	env.fog_sky_affect=.07+marine*.19
	env.fog_sun_scatter=.13*(1.-overcast)
	sky.set_shader_parameter("horizon",horizon)
	sky.set_shader_parameter("dusk",low)
	sky.set_shader_parameter("cloudiness",minf(1.,s.cloud[weather]+marine*.265))
	sky.set_shader_parameter("sun_dir",source)
	sky.set_shader_parameter("stars",1.-daylight)
	land.streets.set_shader_parameter("lamps",1.-daylight)
	for m in [land.earth,land.road,land.streets]:m.set_shader_parameter("wet",wet)
	for m in [land.earth,land.road]:
		m.set_shader_parameter("vehicle",car.global_transform.affine_inverse())
		m.set_shader_parameter("footprint",Vector3(car.spec.width*.5,car.spec.length*.5,car.spec.axle))
	sea.set_shader_parameter("daylight",daylight)
	land.illumination(dt,car.position,dark)
	rain.emitting=weather in [2,4] and not tunnel
	rain.position=car.position+Vector3.UP*11.+car.linear_velocity*.27
	for j in birds.size():
		var angle:=clock*.135+j*.061
		var bird:Node3D=birds[j]
		bird.position=car.position+Vector3(17+cos(angle)*(62+j*2),42+sin(angle+2*j)*5,-69+sin(angle)*(53+j*3))
		bird.rotation=Vector3(0,-angle,-.24+.17*sin(angle*12))
		bird.visible=not dark
