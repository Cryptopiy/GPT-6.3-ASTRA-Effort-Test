extends Node3D
var hour=16.2
var state=0
var wet=0.0
var daylight=1.0
var env=Environment.new()
var sun=DirectionalLight3D.new()
var sky=ShaderMaterial.new()
var rain=CPUParticles3D.new()
var probe=ReflectionProbe.new()
var last_hour=-3.
var last_state=-1
var water
var world
var lamps=[]
var timer=0.
func setup(w,cam):
	world=w
	var e=WorldEnvironment.new()
	e.environment=env
	add_child(e)
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	sky.shader=preload("res://sky.gdshader")
	w.detail.bind(sky,{"clear_sky":"kloofendal_48d_partly_cloudy_puresky.hdr","sunset":"kloppenheim_06.hdr","cloud_sky":"overcast_soil.hdr"})
	env.sky.sky_material=sky
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.09
	env.tonemap_white=6.2
	env.ssao_enabled=true
	env.ssao_radius=1.46
	env.ssao_intensity=2.15
	env.ssao_light_affect=.35
	env.glow_enabled=true
	env.glow_intensity=.16
	env.glow_bloom=.005
	env.ssr_max_steps=52
	sun.light_angular_distance=.68
	env.sky.radiance_size=Sky.RADIANCE_SIZE_256
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.adjustment_enabled=true
	env.adjustment_contrast=1.043
	env.adjustment_saturation=.93
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=6.
	env.fog_depth_curve=1.13
	probe.size=Vector3(87,38,87)
	probe.max_distance=66.
	probe.cull_mask=1
	probe.intensity=.84
	probe.enable_shadows=false
	add_child(probe)
	env.fog_sky_affect=.21
	env.fog_light_energy=.73
	env.fog_aerial_perspective=.12
	env.fog_sun_scatter=.036
	add_child(sun)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=119
	sun.shadow_bias=.072
	sun.shadow_normal_bias=1.4
	var sea=MeshInstance3D.new()
	sea.mesh=PlaneMesh.new()
	sea.mesh.size=Vector2(9500,9500)
	water=w.detail.shader("surf",{"mask":"breakup.png"})
	sea.material_override=water
	sea.mesh.subdivide_width=310
	sea.mesh.subdivide_depth=310
	sea.cast_shadow=0
	sea.layers=4
	add_child(sea)
	add_child(rain)
	rain.amount=2180
	rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents=Vector3(13,4,13)
	rain.direction=Vector3(-.16,-1,0)
	rain.spread=3
	rain.initial_velocity_min=24
	rain.initial_velocity_max=33
	rain.lifetime=.49
	rain.mesh=BoxMesh.new()
	rain.mesh.size=Vector3(.009,.32,.009)
	var m=StandardMaterial3D.new()
	m.transparency=1
	m.albedo_color=Color(.73,.82,.89,.28)
	rain.mesh.material=m
	for i in 5:
		var light=OmniLight3D.new()
		light.light_color=Color("ffca82")
		light.omni_range=15
		light.light_energy=9
		add_child(light)
		lamps.append(light)
	refresh()
func refresh():
	var a=(hour-6.)*PI/12.
	var dir=Vector3(cos(a),sin(a),-.49).normalized()
	var cloud=[0.,.835,.92,.72,.968][state]
	daylight=smoothstep(-.15,.22,dir.y)
	var dusk=1.-smoothstep(.02,.51,absf(dir.y))
	wet=[0.,.05,.83,.22,1.][state]
	for m in world.mats:m.set_shader_parameter("wet",wet)
	sky.set_shader_parameter("sun",dir)
	sky.set_shader_parameter("day",daylight)
	sky.set_shader_parameter("dusk",dusk)
	sky.set_shader_parameter("overcast",cloud)
	sun.look_at(-dir if dir.y>0 else dir)
	sun.light_energy=.145+daylight*(2.16-cloud*2.14)
	world.detail.surfaces.solid.set_shader_parameter("wet",wet)
	world.detail.surfaces.solid.set_shader_parameter("night",1.-daylight)
	env.ssr_enabled=wet>.45 and sun.shadow_enabled
	sun.light_color=Color("ffe8bd").lerp(Color("ff965b"),dusk).lerp(Color("a4c1fb"),1-daylight)
	env.ambient_light_color=Color("cadafa").lerp(Color("a7b6dc"),1-daylight)
	env.ambient_light_energy=.235+.24*daylight+.14*cloud
	env.fog_light_color=Color("263556").lerp(Color("efe6d9").lerp(Color("adbcc8"),cloud),daylight)
	env.fog_density=.97
	env.fog_depth_end=[610.,375.,204.,97.,152.][state]
	rain.emitting=wet>.5
func tick(dt,p):
	hour=fposmod(hour+dt*.012,24.)
	timer+=dt
	if probe.visible and (probe.position.distance_squared_to(p)>289. or absf(last_hour-hour)>.72 or last_state!=state):
		probe.position=p+Vector3.UP*2.1
		last_hour=hour
		last_state=state
	rain.position=p+Vector3.UP*8
	if timer>.38:
		timer=0
		refresh()
		var i=0
		for lamp in lamps:lamp.visible=false
		if daylight<.7:
			for key in world.batches:
				if not world.batches[key].has("Lamp"):continue
				for t in world.batches[key]["Lamp"]:
					if t.origin.distance_to(p)<68 and i<lamps.size():
						lamps[i].position=t.origin+Vector3.UP*6.7
						lamps[i].visible=true
						i+=1
