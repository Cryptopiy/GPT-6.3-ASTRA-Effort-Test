extends Node3D
# World-space emitters keep their trail when the wreck slides or rolls.
var haze:CPUParticles3D
var flame:CPUParticles3D
var sparks:CPUParticles3D
var shards:CPUParticles3D
var glow:=OmniLight3D.new()
var clock:=0.
var mist:=false
var burning:=false

func plume(count:int,life:float,colors:Array[Color],smooth:bool,once:bool)->CPUParticles3D:
	var p:=CPUParticles3D.new()
	p.emitting=false
	p.amount=count
	p.lifetime=life
	p.lifetime_randomness=.29
	p.one_shot=once
	p.explosiveness=.96 if once else .0
	p.local_coords=false
	p.direction=Vector3.UP
	p.spread=24.
	p.randomness=.25
	p.gravity=Vector3(.03,1.25,.14)
	p.color_ramp=Gradient.new()
	p.color_ramp.colors=PackedColorArray(colors)
	var stops:=PackedFloat32Array()
	for i in colors.size():stops.append(float(i)/(colors.size()-1))
	p.color_ramp.offsets=stops
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	if smooth:
		var tex:=GradientTexture2D.new()
		tex.width=96
		tex.height=96
		tex.fill=GradientTexture2D.FILL_RADIAL
		tex.fill_from=Vector2(.5,.5)
		tex.fill_to=Vector2(1.,.5)
		tex.gradient=Gradient.new()
		tex.gradient.offsets=PackedFloat32Array([0.,.32,.69,1.])
		tex.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.84),Color(1,1,1,.28),Color(1,1,1,0)])
		m.albedo_texture=tex
		m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale=true
		p.mesh=QuadMesh.new()
	else:
		p.mesh=PrismMesh.new()
	p.mesh.material=m
	add_child(p)
	return p

func _ready()->void:
	haze=plume(39,2.5,[Color(.48,.5,.51,.12),Color(.17,.165,.17,.61),Color(.23,.24,.28,.36),Color(.3,.3,.36,0.)],true,false)
	haze.initial_velocity_min=.73
	haze.initial_velocity_max=1.58
	haze.scale_amount_min=.77
	haze.scale_amount_max=1.5
	haze.scale_amount_curve=Curve.new()
	haze.scale_amount_curve.max_value=3.
	haze.scale_amount_curve.add_point(Vector2(0,.27))
	haze.scale_amount_curve.add_point(Vector2(.45,1.16))
	haze.scale_amount_curve.add_point(Vector2(1.,2.35))
	haze.draw_order=CPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	flame=plume(47,.76,[Color(1,.67,.14,.87),Color(1,.31,.02,.85),Color(1,.095,.009,.73),Color(.55,.03,.02,0)],true,false)
	flame.mesh.size=Vector2(.49,1.19)
	flame.mesh.material.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	flame.gravity=Vector3(.14,3.9,0.)
	flame.initial_velocity_min=.26
	flame.initial_velocity_max=2.44
	flame.scale_amount_min=.68
	flame.scale_amount_max=1.21
	flame.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	flame.emission_box_extents=Vector3(.44,.12,.24)
	flame.scale_amount_curve=Curve.new()
	flame.scale_amount_curve.add_point(Vector2(0,1))
	flame.scale_amount_curve.add_point(Vector2(.48,.75))
	flame.scale_amount_curve.add_point(Vector2(1.,.08))
	sparks=plume(84,.58,[Color(1,1,.8),Color(1,.65,.12),Color(1,.18,.012,0)],false,true)
	sparks.mesh.size=Vector3(.025,.244,.023)
	sparks.particle_flag_align_y=true
	sparks.initial_velocity_min=4.
	sparks.initial_velocity_max=15.
	sparks.gravity=Vector3(0,-17,0)
	sparks.spread=86.
	sparks.scale_amount_min=.43
	sparks.scale_amount_max=1.52
	shards=plume(38,.86,[Color(.44,.67,.79,.91),Color(.84,.91,.96,.9),Color(.27,.4,.53,0)],false,true)
	shards.mesh.size=Vector3(.046,.087,.012)
	shards.spread=71
	shards.gravity=Vector3(0,-13.7,0)
	shards.initial_velocity_min=1.6
	shards.initial_velocity_max=7.6
	shards.angular_velocity_min=-820
	shards.angular_velocity_max=810
	shards.scale_amount_min=.4
	shards.scale_amount_max=1.64
	glow.light_color=Color("ff752a")
	glow.omni_range=5.
	glow.visible=false
	add_child(glow)
	clear()

func clear()->void:
	mist=false
	burning=false
	for node in [haze,flame,shards,sparks]:
		node.emitting=false
		node.visible=false
	glow.visible=false

func burst(t:Transform3D,local:Vector3,strength:float,count:int)->void:
	var origin:=t*local
	origin.y=maxf(origin.y,t.origin.y+.48)
	sparks.position=origin
	sparks.initial_velocity_max=6.+strength*11.
	sparks.scale_amount_max=.55+strength
	sparks.direction=(Vector3.UP*.91-t.basis*Vector3(local.x,0,local.z).normalized()*.4).normalized()
	sparks.visible=true
	sparks.restart()
	if strength>.5 or count>0:
		shards.position=origin+Vector3.UP*.26
		shards.visible=true
		shards.restart()

func update(dt:float,c)->void:
	clock+=dt
	var p:Vector3=c.global_transform*Vector3(.15,c.spec.belt*.81,-c.spec.length*.316)
	var down:bool=c.wrecked
	if down:p.y=maxf(p.y,c.position.y+.91)
	haze.position=p
	flame.position=p
	glow.position=p+Vector3.UP*.28
	var need:bool=c.wear>=52.
	if need and not mist:
		haze.visible=true
		haze.restart()
	if not need:haze.visible=false
	if mist!=need:haze.emitting=need
	if mist!=need or burning!=down:
		haze.color=Color.WHITE if down else Color(1.45,1.5,1.52,.46)
		haze.scale_amount_max=1.5 if down else .87
	mist=need
	if down and not burning:
		flame.visible=true
		flame.restart()
	if not down:flame.visible=false
	if burning!=down:flame.emitting=down
	burning=down
	glow.visible=down
	if down:glow.light_energy=2.8+.41*sin(clock*31.)+.39*sin(clock*17.)
