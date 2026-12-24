extends Node3D
# A fixed pool of world-space particles. The debris in this effect is tiny;
# full-size car components are detached by the body damage controller.
const BILLBOARD = preload("res://scripts/crash_fx_billboard.gdshader")
const FIRE_TIME := 6.0
const SHARD := 0
const SPARK := 1
const SMOKE := 2
const FIRE := 3
const BUDGET := [52, 104, 38, 9]
const ENGINE_HEIGHT := [.81,.83,.88,.72,.78,.76,.88,1.06,1.10,.75]

class Fleck:
	var pos:=Vector3.ZERO
	var vel:=Vector3.ZERO
	var spin:=Vector3.ZERO
	var orient:=Basis.IDENTITY
	var tint:=Color.WHITE
	var ground:=0.0
	var size:=0.0
	var age:=0.0
	var lifetime:=1.0
	var seed:=0.0
	var grade:=0.0

var car:RigidBody3D
var flash:=OmniLight3D.new()
var rng:=RandomNumberGenerator.new()
var _batches:Array[MultiMesh]=[]
var _pools:Array=[]
var _heads:=[0,0,0,0]
var _clock:=0.
var _flash:=0.
var _engine:=Vector3.ZERO
var _last_damage:=0.
var _smoke_due:=0.
var _fire_left:=0.
var _ember_due:=0.
var _smoke:ShaderMaterial
var _fire:ShaderMaterial
var _active:=false

func setup(vehicle:RigidBody3D) -> void:
	car=vehicle
	rng.seed=59873+car.index
	# Solis carries its engine behind the cockpit.
	_engine=Vector3(.13,ENGINE_HEIGHT[car.index],car.spec.dimensions.z*(.293 if car.index==5 else -.301))
	_smoke=ShaderMaterial.new()
	_smoke.shader=BILLBOARD
	_fire=ShaderMaterial.new()
	_fire.shader=BILLBOARD
	_fire.set_shader_parameter("burning",true)
	_fire.render_priority=3
	for kind in BUDGET.size():
		var shape:=MultiMeshInstance3D.new()
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_custom_data=kind>=SMOKE
		batch.use_colors=kind<SMOKE
		batch.instance_count=BUDGET[kind]
		batch.visible_instance_count=0
		if kind>=SMOKE:
			var quad:=QuadMesh.new()
			quad.material=_smoke if kind==SMOKE else _fire
			batch.mesh=quad
		else:
			batch.mesh=_shard(kind)
		shape.multimesh=batch
		shape.top_level=true
		shape.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shape.name=["Fragments","Spall","Smoke","Flames"][kind]
		add_child(shape)
		_batches.append(batch)
		var pool:Array[Fleck]=[]
		for i in BUDGET[kind]:
			pool.append(Fleck.new())
		_pools.append(pool)
	flash.top_level=true
	flash.visible=false
	flash.light_color=Color("ff902a")
	flash.omni_range=3.8
	flash.shadow_enabled=false
	add_child(flash)
	clear()

func _shard(kind:int) -> Mesh:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Double-sided facets with irregular silhouettes and a pronounced tip.
	var p:=[Vector3(-.52,-.32,.0),Vector3(.33,-.41,.0),Vector3(.42,.11,.0),Vector3(-.17,.56,.0),Vector3(.0,.0,.19)]
	if kind==SPARK:
		p=[Vector3(-.42,.2,-.5),Vector3(.4,.25,-.5),Vector3(.28,-.5,-.5),Vector3(-.17,-.56,-.5),Vector3(.0,.0,.5)]
	for i in 4:
		for k in [i,(i+1)%4,4]:surface.add_vertex(p[k])
	for k in [2,1,0,0,3,2]:surface.add_vertex(p[k])
	surface.generate_normals()
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if kind==SPARK:
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color=Color(3.5,2.3,.85)
	else:
		m.metallic=.36
		m.roughness=.22
	surface.set_material(m)
	return surface.commit()

func clear() -> void:
	_flash=0.
	_fire_left=0.
	_smoke_due=0.
	_ember_due=0.
	_active=false
	flash.visible=false
	_last_damage=car.damage if is_instance_valid(car) else 0.
	for kind in _batches.size():
		_batches[kind].visible_instance_count=0
		for particle:Fleck in _pools[kind]:particle.age=INF

func _next(kind:int,position_world:Vector3) -> Fleck:
	var f:Fleck=_pools[kind][_heads[kind]]
	_heads[kind]=(_heads[kind]+1)%BUDGET[kind]
	f.pos=position_world
	f.age=0.
	f.seed=rng.randf()
	f.ground=car.global_position.y+.025
	return f

func hit(point:Vector3,normal:Vector3,severity:float,zone:int) -> void:
	if not is_instance_valid(car):return
	var power:=clampf(severity,.015,1.)
	var origin:=car.global_transform*point
	var axis:=(car.global_basis*normal).normalized()
	var tangent:=axis.cross(Vector3.UP).normalized()
	if tangent.length_squared()<.1:tangent=car.global_basis.x
	var drift:=car.linear_velocity.limit_length(28.)*.44
	for k in [SPARK,SHARD]:
		var count:=roundi((6+74*sqrt(power)) if k==SPARK else (1+45*power))
		for i in count:
			var f:=_next(k,origin+tangent*rng.randf_range(-.22,.22)+axis*.06)
			var aim:=tangent*rng.randf_range(-1.,1.)+axis*rng.randf_range(.05,.94)+Vector3.UP*rng.randf_range(.12,1.)
			var speed:=rng.randf_range(2.3,8.+6.*power)
			f.vel=aim.normalized()*speed+drift
			if k==SPARK:
				f.vel*=1.35
				f.size=rng.randf_range(.012,.031)
				f.tint=Color(1.,rng.randf_range(.34,.92),rng.randf_range(.06,.48))
				f.lifetime=rng.randf_range(.13,.44)+power*.11
			else:
				f.spin=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-1.,1.),rng.randf_range(-1.,1.)).normalized()
				f.orient=Basis(f.spin,f.seed*TAU)
				f.size=rng.randf_range(.02,.085+power*.08)
				f.vel*=.67
				f.tint=Color("b9e8f1") if i%3==0 or zone==4 else (Color("354252") if i%2==0 else Color(car.custom.paint))
				f.lifetime=rng.randf_range(.65,1.55)
	flash.global_position=origin+axis*.21+Vector3.UP*.25
	_flash=maxf(_flash,.04+.105*power)
	if car.damage>=1. and _last_damage<1.:_fire_left=FIRE_TIME
	_last_damage=car.damage
	_active=true

func _smoulder(dt:float,source:Vector3,grade:float) -> void:
	_smoke_due-=dt
	if _smoke_due<=0.:
		_smoke_due=lerpf(.151,.062,grade)
		var f:=_next(SMOKE,source+Vector3(rng.randf_range(-.19,.19),.11,rng.randf_range(-.15,.15)))
		f.size=rng.randf_range(.66,1.15)*(1.+.98*grade)
		f.vel=Vector3(.31+rng.randf_range(-.21,.26),rng.randf_range(.86,1.35)+grade,.23)+car.linear_velocity*.085
		f.grade=grade
		f.lifetime=rng.randf_range(1.47,2.18)

func _burn(source:Vector3,heat:float) -> void:
	_fire.set_shader_parameter("seconds",_clock)
	var batch:=_batches[FIRE]
	for i in BUDGET[FIRE]:
		var t:=_clock*8.3+i*5.29
		var length:=heat*(1.12+sin(t)*.21+cos(t*1.53)*.22+.13*(i%3))
		var offset:=Vector3((i%3-1)*.26+.06*cos(t),length*.36,(floorf(i/3.)-1.)*.23+.048*sin(t*.55))
		var axis:=Basis.from_scale(Vector3(.85*heat,length,1.))
		batch.set_instance_transform(i,Transform3D(axis,source+offset))
		batch.set_instance_custom_data(i,Color(0.,i*.112,.94,0.))
	batch.visible_instance_count=BUDGET[FIRE]
	if _ember_due<=0.:
		_ember_due=.061
		var ember:=_next(SPARK,source+Vector3(rng.randf_range(-.32,.32),.5,rng.randf_range(-.3,.3)))
		ember.vel=Vector3(rng.randf_range(-1.1,1.1),rng.randf_range(3.,4.8),rng.randf_range(-.9,.9))
		ember.size=.018*heat
		ember.tint=Color(1.,.48,.08)
		ember.lifetime=.56

func _step(kind:int,dt:float) -> bool:
	var batch:=_batches[kind]
	var count:=0
	for f:Fleck in _pools[kind]:
		f.age+=dt
		if f.age>=f.lifetime:continue
		var phase:=f.age/f.lifetime
		f.pos+=f.vel*dt
		var basis:Basis
		if kind==SMOKE:
			var scale_factor:=f.size*(.32+phase*1.19)
			basis=Basis.from_scale(Vector3(scale_factor,scale_factor,1.))
			var alpha:float=(.25+.47*f.grade)*smoothstep(.0,.18,phase)*(1.-smoothstep(.43,1.,phase))
			batch.set_instance_custom_data(count,Color(phase,f.seed,alpha,f.grade))
		else:
			f.vel.y-=dt*(12.0 if kind==SPARK else 9.8)
			if f.pos.y<f.ground and f.vel.y<0.:
				f.pos.y=f.ground
				f.vel=Vector3(f.vel.x*.58,-f.vel.y*.31,f.vel.z*.58)
			var s:=f.size*(1.-smoothstep(.48,1.,phase))
			if kind==SPARK:
				var speed:=f.vel.length()
				var axis:=f.vel.normalized()
				if speed<.01:continue
				basis=Basis.looking_at(axis,Vector3.RIGHT if absf(axis.y)>.97 else Vector3.UP)
				basis*=Basis.from_scale(Vector3(s,s,maxf(.028,speed*.021)*s/f.size))
			else:
				f.orient=Basis(f.spin,dt*(7.+f.seed*17.))*f.orient
				basis=f.orient*Basis.from_scale(Vector3.ONE*s)
			batch.set_instance_color(count,f.tint)
		batch.set_instance_transform(count,Transform3D(basis,f.pos))
		count+=1
	batch.visible_instance_count=count
	return count>0

func _process(dt:float) -> void:
	if not is_instance_valid(car):return
	var amount:float=car.damage
	if amount>=1. and _last_damage<1.:_fire_left=FIRE_TIME
	_last_damage=amount
	if amount<1.:_fire_left=0.
	if not _active and amount<.47:return
	_clock+=dt
	_ember_due-=dt
	_fire_left=maxf(0.,_fire_left-dt)
	_flash=maxf(0.,_flash-dt)
	var source:=car.global_transform*_engine
	var grade:=smoothstep(.44,1.,amount)
	if amount>=.47:
		_smoke.set_shader_parameter("dusk",car.night)
		_smoulder(dt,source,grade)
	var heat:=smoothstep(.0,1.6,_fire_left)
	if heat>.01:
		_burn(source,heat)
	else:_batches[FIRE].visible_instance_count=0
	flash.visible=_flash>.0 or heat>.01
	if _flash>.0:
		flash.light_energy=88.*_flash
	elif heat>.01:
		flash.global_position=source+Vector3.UP*.41
		flash.light_energy=heat*(3.8+sin(_clock*21.)*.51+sin(_clock*33.3)*.47)
	_active=false
	for k in [SPARK,SHARD,SMOKE]:
		if _step(k,dt):_active=true
