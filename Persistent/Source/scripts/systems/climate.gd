class_name Climate
extends Node3D

var sunlight: DirectionalLight3D
var diffuse_return:DirectionalLight3D
var open_sky:=1.
var foothills:=0.
var env: Environment
var sky_mat: ShaderMaterial
var coastal_haze:ShaderMaterial
var scattering:MeshInstance3D
var shafts:MeshInstance3D
var low_sun:ShaderMaterial
var optical_layer:CanvasLayer
var lens_response:ShaderMaterial
var wet_targets: Array[ShaderMaterial]=[]
var weather_id:=0
var hour:=16.22
var cycle:=true
var day_rate:=.01667
var weather_auto:=false
var till_front:=206.0
var preset: WeatherSpec
var water:=0.0
var cover:=.204
var mist:=.00054
var sunlight_factor:=1.0
var grip:=1.0
var rain:=0.0
var alpine:=0.0
var canyon:=0.0
var marine:=0.0
var harbour:=0.
var woodland:=0.
var valley:=0.0
var main_street:=0.
var rain_reflections:=false

# Altitude and distance blend continuously, independently of HUD region timers.
func sample_biome(p: Vector3) -> void:
	marine=smoothstep(1160.,1540.,p.x)
	harbour=marine*(1.-smoothstep(-1174.,-934.,p.z))
	woodland=1.-smoothstep(102.,302.,Vector2(p.x-1337.,p.z+849.).length())
	# Dry suspended dust in the inhabited valleys. Dissolve before the
	# higher passes, continuously across the agricultural approach roads.
	var saddle:=Vector2((p.x+33.)/324.,(p.z-66.)/532.).length()
	var hollow:=Vector2((p.x+91.)/295.,(p.z-716.)/371.).length()
	foothills=(1.-smoothstep(.36,.892,hollow))*(1.-smoothstep(74.,118.,p.y))
	main_street=1.-smoothstep(.288,.94,saddle)
	valley=(1.-smoothstep(.35,1.,minf(saddle,hollow)))*(1.-smoothstep(74.,118.,p.y))
	alpine=smoothstep(138.,198.,p.y)*smoothstep(220.,540.,-p.z)*(1.-smoothstep(90.,324.,p.x))
	canyon=smoothstep(280.,578.,-p.x)*smoothstep(236.,561.,p.z)

func dust() -> float:
	return canyon*smoothstep(.283,.657,cover)*(1.-smoothstep(.058,.189,water))*(1.-smoothstep(.0,.05,rain))

func motion_response(speed:float)->void:
	if lens_response and optical_layer.visible:
		lens_response.set_shader_parameter("travel",smoothstep(2.,21.,speed))

func local_grip() -> float:
	return grip*(1.-.125*alpine*rain)

func local_title() -> String:
	if rain>.175 and alpine>.18:
		if alpine<.70:return "Мокрый снег"
		return "Метель" if rain>.849 else "Снег"
	if dust()>.37:return "Пыль"
	return preset.title

var flash:=0.0
var flash_timer:=6.1
var dark:=false
var golden:=0.0
var sun_height:=.8
var quality:=1
var wind:=0.0
var control_update:=.0
var rng:=RandomNumberGenerator.new()
var region:=0
var renderer: String
var time_hold:=false
var cloud_shape:=true
signal thunder
signal changed(id: int)

func setup(ground: Landscape,road: Roadworks) -> void:
	renderer=RenderingServer.get_current_rendering_method()
	rng.seed=17725
	if ground.material:
		wet_targets=[ground.material,ground.sea_material,road.material,ground.headlands.rock,ground.headlands.mineral,ground.yards,ground.farmyards,ground.headlands.spray,ground.distance_material,ground.headlands.scarp]
		if ground.headlands.briar:wet_targets.append(ground.headlands.briar)
		for mat in road.structure_materials:wet_targets.append(mat)
		if DisplayServer.get_name()!="headless":build_haze()
	var world:=WorldEnvironment.new()
	env=Environment.new()
	world.environment=env
	add_child(world)
	env.background_mode=Environment.BG_SKY
	var sky:=Sky.new()
	sky_mat=ShaderMaterial.new()
	sky_mat.shader=preload("res://shaders/vault.gdshader")
	preload("res://scripts/world/finishes.gd").bind(sky_mat)
	sky.sky_material=sky_mat
	sky.radiance_size=Sky.RADIANCE_SIZE_256
	sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution=.68
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_AGX if renderer=="forward_plus" else Environment.TONE_MAPPER_REINHARDT
	env.tonemap_exposure=1.071
	env.tonemap_white=5.25
	env.fog_enabled=true
	env.fog_density=.00042
	env.fog_sky_affect=.27
	env.fog_aerial_perspective=.612
	env.fog_sun_scatter=.24
	env.adjustment_enabled=true
	env.adjustment_saturation=.986
	env.adjustment_contrast=1.137
	sunlight=DirectionalLight3D.new()
	add_child(sunlight)
	# Broad, matte return from warm masonry. Its direction is opposite
	# to the key. It never adds a second solar disc or a specular lobe.
	diffuse_return=DirectionalLight3D.new()
	diffuse_return.name="Diffuse return"
	diffuse_return.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	diffuse_return.light_specular=.0
	diffuse_return.shadow_enabled=false
	add_child(diffuse_return)
	sunlight.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sunlight.directional_shadow_split_1=.074
	sunlight.directional_shadow_split_2=.201
	sunlight.directional_shadow_split_3=.492
	sunlight.directional_shadow_blend_splits=true
	sunlight.directional_shadow_fade_start=.782
	sunlight.shadow_bias=.028
	sunlight.shadow_normal_bias=.914
	sunlight.light_angular_distance=.28
	sunlight.light_specular=.592
	sunlight.directional_shadow_max_distance=143.0
	sunlight.shadow_opacity=.817
	set_quality(1)
	change_weather(0,true)
	apply()

func build_haze()->void:
	# Limit this receiver to the main eye, outside probes and planar mirrors.
	coastal_haze=preload("res://scripts/world/finishes.gd").create(preload("res://shaders/coastal_haze.gdshader"))
	coastal_haze.render_priority=-104
	low_sun=ShaderMaterial.new()
	low_sun.shader=preload("res://shaders/solar_shaft.gdshader")
	low_sun.render_priority=-102
	scattering=depth_plane(coastal_haze)
	shafts=depth_plane(low_sun)
	build_response()

func depth_plane(mat:ShaderMaterial)->MeshInstance3D:
	var plane:=QuadMesh.new()
	plane.size=Vector2(2.,2.)
	var shape:=MeshInstance3D.new()
	shape.layers=64
	shape.mesh=plane
	shape.material_override=mat
	shape.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shape.custom_aabb=AABB(Vector3(-4000.,-1800.,-4000.),Vector3(8000.,4200.,8000.))
	shape.ignore_occlusion_culling=true
	shape.visible=false
	add_child(shape)
	return shape

func build_response()->void:
	# This canvas precedes the water beads and dashboard. Sharpen only
	# the 3D colour buffer and leave lettering and telemetry intact.
	optical_layer=CanvasLayer.new()
	optical_layer.layer=0
	add_child(optical_layer)
	var display:=ColorRect.new()
	optical_layer.add_child(display)
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	display.mouse_filter=Control.MOUSE_FILTER_IGNORE
	lens_response=ShaderMaterial.new()
	lens_response.shader=preload("res://shaders/camera_response.gdshader")
	display.material=lens_response

func set_quality(level: int) -> void:
	quality=clampi(level,0,2)
	var advanced:=renderer=="forward_plus"
	sunlight.shadow_enabled=quality>0
	sunlight.directional_shadow_max_distance=216. if quality==2 else 132.
	sunlight.light_angular_distance=.447 if quality==2 else (.268 if quality==1 else 0.)
	if advanced:
		env.ssao_enabled=quality>0
		env.ssao_radius=1.17
		env.ssao_intensity=2.14
		env.ssao_power=1.41
		env.ssao_detail=.74
		env.ssao_light_affect=.32
		env.ssao_sharpness=.865
		env.ssil_enabled=quality==2
		env.ssil_radius=4.2
		env.ssil_intensity=.67
		env.ssr_enabled=quality==2 or (quality==1 and water>.28)
		env.ssr_max_steps=76 if quality==2 else 42
		env.ssr_depth_tolerance=.357
		env.ssr_fade_in=.12
		env.ssr_fade_out=1.74
		env.volumetric_fog_enabled=quality==2
		env.volumetric_fog_length=184
		env.volumetric_fog_density=.00029
		env.volumetric_fog_sky_affect=.129
		env.volumetric_fog_anisotropy=.451
		env.glow_enabled=quality>0
		env.glow_intensity=.397
		env.glow_strength=.844
		env.glow_bloom=.009
		env.glow_hdr_threshold=1.482
		get_viewport().screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if level==0 else Viewport.SCREEN_SPACE_AA_DISABLED
		get_viewport().use_debanding=quality>0
		get_viewport().use_taa=quality>0
		get_viewport().texture_mipmap_bias=-.27 if quality>0 else .0
		get_viewport().msaa_3d=Viewport.MSAA_DISABLED
	elif renderer=="gl_compatibility":
		get_viewport().msaa_3d=Viewport.MSAA_2X if level>0 else Viewport.MSAA_DISABLED
	apply()


func change_weather(idx: int,instant:=true) -> void:
	weather_id=clampi(idx,0,4)
	preset=Catalog.weather[weather_id]
	if instant:
		water=preset.wet
		cover=preset.cloud
		mist=preset.haze
		sunlight_factor=preset.light
		grip=preset.grip
		rain=preset.rain
		flash=0
		apply()
	changed.emit(weather_id)

func set_hour(t: float) -> void:
	hour = fposmod(t,24.)
	apply()

func clock_text() -> String:
	return "%02d:%02d"%[int(hour),int(fmod(hour,1)*60)]

func _process(delta: float) -> void:
	if time_hold:
		return
	var dt:=minf(delta,.174)
	if cycle:
		hour=fposmod(hour+dt*day_rate,24.)
	wind+=dt*(.00082+.00266*cover)
	if weather_auto:
		till_front-=dt
		if till_front<=0:
			till_front=rng.randf_range(143.,272.)
			change_weather((weather_id+rng.randi_range(1,4))%5,false)
	var k:=1.-exp(-dt*.281)
	water=lerpf(water,preset.wet,k*.65)
	cover=lerpf(cover,preset.cloud,k)
	mist=lerpf(mist,preset.haze,k)
	sunlight_factor=lerpf(sunlight_factor,preset.light,k)
	grip=lerpf(grip,preset.grip,k)
	rain=lerpf(rain,preset.rain,k)
	if weather_id==4:
		flash_timer-=dt
		if flash_timer<0:
			flash_timer=rng.randf_range(5.11,14.51)
			flash=.83
			thunder.emit()
	control_update-=dt
	if control_update<=0 or flash>0:
		control_update=.131
		apply()
	flash=maxf(0,flash-dt*5.72)

func apply() -> void:
	if not preset or not env:
		return
	var az:=(hour-6.)*PI/12.
	# Summer sun travels along the palm boulevard at dawn. The higher
	# midday arc keeps streets and roofs illuminated across all districts.
	var rise:=sin(az)
	# Retain the original clock thresholds for headlights and traffic.
	sun_height=Vector3(cos(az),rise*.813,.479*rise+.29).normalized().y
	var solar_noon:=smoothstep(.178,.537,rise)
	var south:=lerpf(.983,-1.034,smoothstep(.269,.927,rise))
	var slope:=lerpf(1.021+2.146*solar_noon,1.286,smoothstep(.245,.321,rise))
	var elevation:=atan2(rise*slope,Vector2(cos(az),.983).length())
	elevation+=deg_to_rad(21.15)*smoothstep(.731,1.,rise)
	# Narrow valleys receive oblique sun without changing the daylight
	# thresholds that the AI, headlights and civil clock use.
	var arc:=smoothstep(.378,.565,rise)*(1.-smoothstep(.577,.784,rise))
	elevation+=deg_to_rad(7.716)*arc
	south+=.211*arc
	# Clear the east ridge just before the sun shines down the avenues.
	# Hold the same sun in all districts and interpolate in solar time.
	var morning:=smoothstep(.74,.889,cos(az))*smoothstep(.0,.239,rise)*(1.-smoothstep(.357,.455,rise))
	var ascent:=deg_to_rad(18.41*smoothstep(-.048,.302,rise)+6.425*rise)
	elevation=lerpf(elevation,ascent,morning)
	var bearing:=Vector3(cos(az),.0,south).normalized().rotated(Vector3.UP,deg_to_rad(-7.614)*morning)
	var path:=bearing*cos(elevation)+Vector3.UP*sin(elevation)
	if rise<0.:
		var night_path:=Vector3(cos(az),rise*.813,.479*rise+.29).normalized()
		path=path.slerp(night_path,smoothstep(.0,.63,-rise))
	var day:=smoothstep(-.184,.173,sun_height)
	dark=day<.671 or cover>.85
	golden=1.-smoothstep(.024,.45,absf(sun_height))
	var source:=path if sun_height>=0 else -path
	source.y=maxf(source.y,.139)
	sunlight.look_at(sunlight.global_position-source.normalized(),Vector3.UP)
	var clouds:=smoothstep(.261,.89,cover)
	var gold:=Color("ffad50")
	var noon:=Color("fff0d6") if region!=1 else Color("fff5ed")
	var late:=maxf(golden,.512*(1.-smoothstep(.36,.961,rise)))
	var direct:=noon.lerp(gold,late*.902).lerp(Color("f0f3ff"),clouds*.82)
	# Plaster walls and sunlit brick warm up the north-facing side of
	# the street. Let the skylight take over again in cold wet weather.
	var bounce:=valley*(1.-clouds)*day*(1.-rain)
	direct=direct.lerp(Color("ffce87"),bounce*.453)
	sunlight.light_color=Color("a7c3fd").lerp(direct,day)
	var stone:=foothills*(1.-clouds)*day*(1.-rain)
	var fill:=(.179*day*(1.-.473*clouds)+.214*bounce+.034*stone)*open_sky
	diffuse_return.visible=fill>.004
	if diffuse_return.visible:
		var azimuth:=Vector3(-source.x,.0,-source.z).normalized()
		var returned:=azimuth-Vector3.UP*.096
		diffuse_return.look_at(diffuse_return.global_position-returned,Vector3.UP)
		diffuse_return.light_color=Color("ffe5cd").lerp(Color("ffca91"),maxf(golden,stone))
		diffuse_return.light_energy=fill*(.52 if renderer=="gl_compatibility" else 1.)
	# Moonlight and skylight are metered separately. Clouds reduce direct
	# moonlight, but the road still sees scattered light under the cloud deck.
	var valley_light:=valley*(1.-clouds)*day
	var power:=lerpf(.121*(1.-.69*clouds),(4.107-.487*golden)*sunlight_factor*(1.-.786*clouds),day)
	if renderer=="gl_compatibility":power*=lerpf(.796,.481,day)
	sunlight.light_energy=power*(1.+.117*valley_light+.064*stone)+flash*1.82
	var low_cloud:=marine*smoothstep(.384,.746,clouds)*(1.-smoothstep(.064,.258,water))
	var diffuse_sky:=low_cloud*day
	# A broad patch of cloud replaces the sharp solar disc at the coast.
	# Its wider penumbra is accompanied by a weaker specular reflection.
	var angle:=.447 if quality==2 else .336
	# At grazing incidence the hazy horizon contributes to penumbrae.
	# Keep the hard contact patch at the wheels and widen only the light
	# source. The sea path has a longer column of low suspended spray.
	var oblique:=day*(1.-smoothstep(.213,.533,sun_height))*(1.-smoothstep(.284,.591,clouds))
	# The sheltered waterfront is away from the heavy surf. In the
	# clear morning air keep the silhouettes of poles and palms readable.
	angle+=oblique*(.158+.928*marine-1.128*harbour)
	sunlight.light_angular_distance=angle+2.863*diffuse_sky if quality>0 else 0.
	sunlight.light_specular=.592*(1.-.642*diffuse_sky)
	sunlight.shadow_opacity=clampf(.954-.401*clouds-.232*diffuse_sky-.032*oblique+.061*oblique*harbour,.379,.983)
	sunlight.shadow_blur=1.19+clouds*2.35+1.06*diffuse_sky+.219*oblique-.438*oblique*harbour
	# The camera opens up under a rain deck. Hold midnight and the cold
	# uplands separately to keep the headlamps and snow below clipping.
	var shower:=rain*(1.-.569*alpine)*(1.-.369*smoothstep(.71,.987,rain))
	env.tonemap_exposure=lerpf(1.263,1.163-.09*clouds+.154*shower,day)+.187*stone
	env.adjustment_contrast=lerpf(1.033,1.137-.023*shower,day)-.015*stone
	env.ambient_light_sky_contribution=lerpf(.441,.68,day)-.258*bounce
	env.ambient_light_color=Color("7286a5").lerp(Color("c2d5f1").lerp(Color("eed4b3"),late*.757).lerp(Color("dae2ed"),clouds*.7),day)
	env.ambient_light_color=env.ambient_light_color.lerp(Color("ffdcaf"),.675*bounce)
	env.ambient_light_energy=lerpf(.593,.498+.036*clouds+.174*shower,day)+flash*.853+.064*valley_light+.14*stone
	if renderer=="gl_compatibility":
		# The compatibility path shades directly into the display colour
		# space. Balance skylight separately for deep shadow and cloud.
		env.tonemap_exposure=lerpf(1.718,1.331+.123*clouds,day)
		env.tonemap_white=lerpf(2.794,1.517,day)
		env.adjustment_contrast=lerpf(.904,.997,day)
		env.adjustment_saturation=lerpf(.863,.835,day)
		env.ambient_light_sky_contribution=lerpf(.263,.483,day)
		env.ambient_light_energy=lerpf(.727,.641+.135*clouds,day)+flash*.815
		sunlight.shadow_opacity=clampf(.897-.383*clouds-.214*diffuse_sky,.361,.897)
	var grit:=dust()
	var flurry:=alpine*rain
	var haze:=mist*(1.39+.474*golden)+.00294*grit+.0022*flurry+marine*(.00036+.00178*clouds)
	haze+=.001246*valley_light
	# Let the nearby hill show through the drizzle. The heavy storm
	# and standalone fog still roll right across the old shopfronts.
	var drizzle:=woodland*smoothstep(.193,.569,rain)*(1.-smoothstep(.74,.97,rain))
	haze*=1.-.276*drizzle
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_density=minf(.995,.878+haze*10.4)
	# In the dry layer below a low coastal deck, leave the foreground
	# clear and let contrast fall more rapidly over the distant headlands.
	# A dry layer above the shopping street silhouettes the foothills
	# while keeping the ground floor and the intersection in clear air.
	var backlight:=main_street*bounce*(1.-smoothstep(.039,.29,water))
	# In clear weather on the sun-facing slope, distant villages
	# retain some colour under a thin layer of sunlit dust.
	var sunward:=stone*(1.-smoothstep(.039,.29,water))
	env.fog_depth_curve=1.31+1.872*low_cloud+.821*backlight+.174*sunward
	env.fog_depth_begin=clampf(.029/haze,3.,26.)
	env.fog_depth_end=clampf((1.87+.331*clouds*marine*(1.-smoothstep(.107,.468,water))-.478*low_cloud)/haze,127.,2900.)*(1.-.322*backlight+.316*sunward)
	var tint:=preset.tint.lerp(Color("ffcea0"),late*(.657-.42*clouds))
	tint=tint.lerp(Color("ffc591"),grit*.7).lerp(Color("c9dcf5"),flurry*.684)
	tint=tint.lerp(Color("ffe5b9"),bounce*.417).lerp(Color("b2d2ef"),.421*backlight)
	env.fog_light_color=Color("4b6176").lerp(tint.lerp(Color("c5d0ca"),.243*drizzle),day)
	env.fog_light_energy=lerpf(.308,1.135-.266*clouds,day)+flash
	env.fog_sun_scatter=.123+.18*golden-.116*clouds
	if renderer=="forward_plus":
		env.glow_intensity=lerpf(.575,.397,day)
		env.glow_hdr_threshold=lerpf(1.063,1.482,day)
		if quality==1:
			var now:=water>(.231 if rain_reflections else .28)
			if now!=env.ssr_enabled:env.ssr_enabled=now
			rain_reflections=now
		if quality==2:
			env.volumetric_fog_density=haze*.244
			env.volumetric_fog_albedo=env.fog_light_color
	env.fog_sky_affect=.26*(1.-marine)
	var mass:=smoothstep(.246,.696,cover)
	var air:=Vector3(1.137,1.413,1.707).lerp(Vector3(.498,.621,.744),mass)
	air=air.lerp(Vector3(1.781,1.014,.626),golden*(1.-mass*.687))
	air*=1.-smoothstep(.738,.994,cover)*(.679-.314*shower)
	air=Vector3(.021,.036,.055).lerp(air,day)+Vector3(.52,.63,.94)*flash
	var band:=Vector4(air.x,air.y,air.z,mass)
	if optical_layer:
		optical_layer.visible=quality>0
		var sharp:=(.931 if renderer=="forward_plus" else .287)*(1.-.164*drizzle)
		# Broaden the kernel in the warm low sun and mist. Midday texture
		# keeps a tighter footprint. Leave more headroom on the SDR path.
		var diffusion:=clampf(maxf(oblique,drizzle*.89),.0,1.)*day
		var response:=Vector4(.805,1.938,.45,.044).lerp(Vector4(.69,2.486,.57,.147),diffusion)
		response=response.lerp(Vector4(.804,2.107,.436,.068),marine*mass*(1.-drizzle))
		if renderer!="forward_plus":response=Vector4(.96,1.636,.27,.013)
		lens_response.set_shader_parameter("curve",response)
		lens_response.set_shader_parameter("bounce",bounce)
		lens_response.set_shader_parameter("controls",Vector4(sharp,day*(1.-clouds),day,marine*mass))
	if shafts:
		var brightness:=(1.-smoothstep(.231,.705,cover))*smoothstep(.023,.132,path.y)*day
		shafts.visible=quality>0 and brightness>.005
		if shafts.visible:
			var scatter_colour:=Vector3(1.,.794,.525).lerp(Vector3(1.,.465,.17),golden)
			low_sun.set_shader_parameter("direction",path)
			low_sun.set_shader_parameter("sun_haze",maxf(stone*(1.-.558*sunward),morning))
			low_sun.set_shader_parameter("daybreak",morning)
			low_sun.set_shader_parameter("flux",Vector4(scatter_colour.x,scatter_colour.y,scatter_colour.z,brightness*(1.-.104*sunward)*(.756 if renderer=="gl_compatibility" else .786)))
	if scattering:
		var strength:=marine*(1.-smoothstep(.41,.89,alpine))
		var mantle:=smoothstep(.00368,.00728,mist)
		var vapour:=(.00203*rain+.00412*mantle)*(1.-.618*alpine)
		vapour*=1.-.363*drizzle
		scattering.visible=quality>0 and (strength>.01 or vapour>.00001)
		if scattering.visible:
			var density:=(.000246+.00191*mass)*(.765+.32*day)+.00071*rain
			# Mist condenses on the slopes on the landward side of the mill.
			# Reduce the uniform sea haze there to avoid counting both layers.
			density*=1.-.769*drizzle
			coastal_haze.set_shader_parameter("upslope",drizzle)
			coastal_haze.set_shader_parameter("air_controls",Vector3(density,rain,strength))
			var hue:=Vector3(.026,.037,.059).lerp(Vector3(.471,.551,.554),day)
			hue*=1.-.393*smoothstep(.733,.986,rain)
			hue*=Vector3.ONE.lerp(Vector3(1.038,1.047,1.084),drizzle*day)
			hue+=Vector3(.52,.63,.94)*flash
			coastal_haze.set_shader_parameter("hill_fog",Vector4(hue.x,hue.y,hue.z,vapour))
	for target in [sky_mat,wet_targets[1] if wet_targets.size()>=2 else null,coastal_haze]:
		if target:
			target.set_shader_parameter("air_sea",band)
			target.set_shader_parameter("air_time",wind)
			target.set_shader_parameter("air_sun",path)
	if wet_targets.size()>=2:wet_targets[1].set_shader_parameter("mist_length",clampf(1.926/haze,121.,1664.))
	sky_mat.set_shader_parameter("marine",marine)
	sky_mat.set_shader_parameter("uplift",stone)
	sky_mat.set_shader_parameter("sun_path",path)
	sky_mat.set_shader_parameter("day",day)
	sky_mat.set_shader_parameter("twilight",golden)
	sky_mat.set_shader_parameter("overcast",cover)
	sky_mat.set_shader_parameter("wind",wind)
	sky_mat.set_shader_parameter("lightning",flash)
	for mat in wet_targets:
		mat.set_shader_parameter("wet",water)
	if wet_targets.size()>=3:
		wet_targets[0].set_shader_parameter("precipitation",rain)
		wet_targets[2].set_shader_parameter("precipitation",rain)
		wet_targets[2].set_shader_parameter("sky_level",lerpf(.017,1.,day)+flash)
	if wet_targets.size()>=8:
		wet_targets[7].set_shader_parameter("light_level",lerpf(.061,1.215-.396*clouds,day)+flash)
		for i:int in [5,6]:wet_targets[i].set_shader_parameter("precipitation",rain)
