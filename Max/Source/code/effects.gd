extends Node3D
var g
var wreck_fx
var voices:Dictionary={}
var motor:=-1
var last_gear:=0
var previous_load:=0.
var cooldown:=0.
var marks:Array=[]
var cursor:=0
var emitters:Array=[]
var last_point:=Vector3.ZERO
var smudge:=MeshInstance3D.new()
var road_tint:=Color("292733")
var clock:=0.
func start(game)->void:
	g=game
	if not g.headless:
		wreck_fx=preload("res://code/crash_fx.gd").new()
		add_child(wreck_fx)
		for key in ["crumple","fragments","motor","rubber","wind","rain","stone","horn","gear","thump","blow","biome0","biome1","biome2","biome3"]:
			var a:=AudioStreamPlayer.new()
			add_child(a)
			voices[key]=a
			a.volume_db=-80.
			if key!="motor":
				a.stream=load("res://assets/sound/"+key+".wav")
				if key not in ["gear","thump","blow","crumple","fragments"]:loop(a)
	var rubber:=StandardMaterial3D.new()
	rubber.albedo_color=Color(.024,.016,.028,.54)
	rubber.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var strip:=PlaneMesh.new()
	strip.size=Vector2(.214,1.)
	strip.material=rubber
	for i in 200:
		var mark:=MeshInstance3D.new()
		mark.mesh=strip
		mark.visible=false
		mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marks.append(mark)
		add_child(mark)
	var grad:=GradientTexture2D.new()
	grad.fill=GradientTexture2D.FILL_RADIAL
	grad.fill_from=Vector2(.5,.5)
	grad.fill_to=Vector2(.997,.5)
	grad.gradient=Gradient.new()
	grad.gradient.offsets=PackedFloat32Array([0.,.64,1.])
	grad.gradient.colors=PackedColorArray([Color(0,0,0,.86),Color(0,0,0,.69),Color(0,0,0,0)])
	var mat:=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture=grad
	smudge.mesh=PlaneMesh.new()
	smudge.mesh.material=mat
	smudge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smudge)
	for side in [-1,1]:
		var puff:=GPUParticles3D.new()
		var trail:=ParticleProcessMaterial.new()
		trail.direction=Vector3(0,1,0)
		trail.spread=58
		trail.initial_velocity_min=.66
		trail.initial_velocity_max=1.42
		trail.gravity=Vector3(0,.33,0)
		trail.scale_min=.33
		trail.scale_max=1.33
		var fade:=GradientTexture1D.new()
		fade.gradient=Gradient.new()
		fade.gradient.colors=PackedColorArray([Color(1,1,1,.51),Color(1,1,1,0)])
		trail.color_ramp=fade
		puff.process_material=trail
		puff.amount=36
		puff.lifetime=.91
		puff.draw_pass_1=QuadMesh.new()
		var smoke:=mat.duplicate()
		smoke.albedo_texture=grad
		smoke.vertex_color_use_as_albedo=true
		smoke.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
		smoke.albedo_color=Color(.86,.86,.91,.63)
		var haze:=grad.duplicate(true)
		haze.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.44),Color(1,1,1,0)])
		smoke.albedo_texture=haze
		puff.draw_pass_1.material=smoke
		puff.visibility_aabb=AABB(Vector3(-76,-9,-76),Vector3(152,25,152))
		puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.emitting=false
		add_child(puff)
		emitters.append(puff)
func loop(a:AudioStreamPlayer)->void:
	a.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	a.stream.loop_end=int(a.stream.mix_rate*a.stream.get_length())
	a.play()
func voice(tag:String,volume:float,pitch:=1.)->void:
	voices[tag].volume_db=linear_to_db(clampf(volume,.00005,.82))
	voices[tag].pitch_scale=clampf(pitch,.36,4.9)
func update(dt:float)->void:
	if not g.headless:
		AudioServer.set_bus_mute(0,not g.sound)
	if g.menu!="":return
	var c=g.car
	var loose:bool=c.surface in [2,3,4,5]
	var squeal:=clampf(c.slip*2.5+c.spin+(.86 if c.hand else 0.),0,1)*minf(c.speed/9.,1.)
	clock+=dt
	cooldown-=dt
	if not g.headless:
		if motor!=g.current:
			motor=g.current
			voices.motor.stream=load("res://assets/sound/motor%d.wav"%motor)
			loop(voices.motor)
		voice("motor",0. if c.wrecked else .142+.175*c.engine_load+c.speed*.00083,c.rpm/1800.)
		wreck_fx.update(dt,c)
		voice("wind",c.speed*.0037,.73+c.speed*.005)
		voice("rain",g.climate.wet*.24)
		voice("horn",.28 if Input.is_action_pressed("horn") else (.123 if g.traffic.honk>0 else .0),1. if g.traffic.honk<=0 else .76)
		voice("stone",minf(1,c.speed/22.)*c.surface_data.data.sound[c.surface]*.42,.68+.1*c.surface+c.speed*.017)
		voice("rubber",squeal*(.043 if loose else .198),.74+squeal*.52)
		for i in 4:voice("biome%d"%i,.12 if g.zone_id==i else 0.)
		if last_gear!=c.gear and last_gear>0:
			voice("gear",.17)
			voices.gear.play()
		if previous_load>.7 and c.engine_load<.25 and c.rpm>3630:
			voice("blow",.14)
			voices.blow.play()
		if c.impact>.41 and cooldown<=0:
			voice("thump",c.impact*.39)
			voices.thump.play()
			cooldown=.3
		last_gear=c.gear
		previous_load=c.engine_load
	var skidding:bool=not loose and squeal>.397 and c.grounded>=2 and c.speed>3
	var span:=last_point.distance_to(c.position)
	for j in 2:
		var o:Vector3=c.global_transform*Vector3((j*2-1)*c.spec.width*.427,c.spring[j+2]+.046,c.spec.axle)
		emitters[j].position=o
		emitters[j].emitting=c.grounded>1 and (skidding or ((loose or c.wet>.5) and c.speed>7))
		emitters[j].process_material.color=Color("c18b54") if loose else Color("dfedf6")
		if skidding and span>.4 and span<4:
			var mark:MeshInstance3D=marks[cursor]
			mark.visible=true
			mark.transform=Transform3D(c.basis.scaled_local(Vector3(1,1,span+.32)),o+c.basis.z*span*.5)
			cursor=(cursor+1)%marks.size()
	if span>.4:last_point=c.position
	smudge.visible=c.grounded>1 or (c.wrecked and c.speed<1. and c.basis.y.y>.78)
	var y:float=(c.spring[0]+c.spring[1]+c.spring[2]+c.spring[3])*.25
	if c.wrecked:y=c.spec.height*.174
	smudge.transform=Transform3D(c.basis.scaled_local(Vector3(c.spec.width*.741,1.,c.spec.length*.728)),c.position+c.basis.y*(y+.042))

func burst(at:Vector3,strength:float,count:int)->void:
	if not wreck_fx:return
	wreck_fx.burst(g.car.global_transform,at,strength,count)
	voice("crumple",.13+.56*strength,randf_range(.81,1.18))
	voices.crumple.play()
	if count>0 or strength>.58:
		voice("fragments",.31*strength,randf_range(.77,1.29))
		voices.fragments.play()

func clear_crash()->void:
	if wreck_fx:
		wreck_fx.clear()
		for key in ["crumple","fragments","thump"]:
			voices[key].stop()

func silence()->void:
	for voice0 in voices.values():
		voice0.stream_paused=false
		voice0.stop()
		voice0.stream=null
	voices.clear()
func _exit_tree()->void:
	if not voices.is_empty():
		# A direct SceneTree.quit() bypasses the normal mixer drain in shutdown().
		silence()
		OS.delay_msec(85)
