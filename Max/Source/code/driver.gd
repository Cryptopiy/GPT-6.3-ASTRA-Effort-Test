extends RigidBody3D
signal crashed(point:Vector3,strength:float,destroyed:bool,parts_lost:int)
const Damage=preload("res://code/damage.gd")
var damage:=Damage.new()
var wear:float:
	get:return damage.total
var wrecked:bool:
	get:return damage.total>=100.
const surface_data = preload("res://data/surfaces.tres")
const parts = preload("res://data/upgrades.tres")
const tuning = preload("res://data/tune.tres")
const corners = ["FL","FR","RL","RR"]
var spec: Dictionary
var setup: Dictionary
var assist := {"tc":true,"abs":true,"esc":true,"steer":true,"auto":true,"line":true}
var input := Vector3.ZERO # right, accelerator, brake
var hand := false
var lights := false
var surface := 0
var wet := 0.0
var steer := 0.0
var rpm := 950.0
var gear := 1
var shift_time := 0.0
var grounded := 0
var fwd := 0.0
var speed := 0.0
var slip := 0.0
var spin := 0.0
var grip := 1.0
var impact := 0.0
var brake := 0.0
var nose := 0.0
var lean := 0.0
var engine_load := 0.0
const Surfaces=preload("res://code/surfaces.gd")
var coupe:Dictionary={}
var model: Node3D
var mesh := {}
var spring := [0.,0.,0.,0.]
var rolling := [0.,0.,0.,0.]
var hood: CollisionShape3D
var lamp: SpotLight3D
var pending = null
var previous := Vector3.ZERO
var limiter := 0.0
var effective := {}
var query := PhysicsRayQueryParameters3D.new()

static func factory(d:Dictionary)->Dictionary:
	var t: Array=tuning.data.base.duplicate()
	t[7]=round(d.bias*100)
	return {"paint":d.paint,"finish":0,"rim":0,"metal":"c8d1d9","band":false,"up":[0,0,0,0,0,0],"tune":t}

static func stats(d:Dictionary,kit:Dictionary)->Dictionary:
	var g: Array=parts.data.gain
	var u: Array=kit.up
	var t: Array=kit.tune
	var pressure: float=1.-.093*pow(t[1]-2.15,2)-.009*abs(t[2]+1.5)
	return {"mass":d.mass*(1.-u[4]*g[4]),"hp":d.hp*(1.+g[0]*u[0]),"grip":(1.+g[1]*u[1])*pressure,
		"brakes":10.7*(1.+g[3]*u[3]),"spring":d.spring*(1.+g[2]*u[2])*t[3]*.01,
		"damp":d.damper*(1.+g[2]*u[2]*.66)*t[4]*.01,"down":d.down*(1.+u[5]*g[5])*t[6]*.01,
		"max":d.top*(1.+.096*u[0]-.014*u[5])*100./t[0]}

func _ready()->void:
	name="Pilot"
	collision_layer=2
	collision_mask=1|4
	continuous_cd=true
	max_contacts_reported=8
	can_sleep=false
	linear_damp_mode=DAMP_MODE_REPLACE
	linear_damp=0
	angular_damp_mode=DAMP_MODE_REPLACE
	angular_damp=.56
	center_of_mass_mode=CENTER_OF_MASS_MODE_CUSTOM
	query.collision_mask=1
	physics_material_override=PhysicsMaterial.new()
	physics_material_override.friction=.29
	physics_material_override.bounce=.058
	hood=CollisionShape3D.new()
	hood.shape=BoxShape3D.new()
	add_child(hood)
	lamp=SpotLight3D.new()
	lamp.light_color=Color("ffe6bf")
	lamp.spot_angle=39
	lamp.spot_range=90
	lamp.light_energy=9.6
	lamp.spot_attenuation=.78
	lamp.rotation.x=-.106
	lamp.visible=false
	add_child(lamp)

func mount(d:Dictionary,kit:Dictionary)->void:
	spec=d
	setup=kit
	if model: model.free()
	mesh.clear()
	model=load("res://assets/imported/"+d.title+".glb").instantiate()
	add_child(model)
	if d.id==5 and coupe.is_empty():coupe=Surfaces.unpack("coupe")
	for c in model.get_children():
		var key:String=String(c.name).trim_prefix(d.title+"_")
		mesh[key]=c
		c.layers=2
		var m: StandardMaterial3D=c.mesh.surface_get_material(0).duplicate()
		if d.id==5 and coupe.has(key):
			c.mesh=coupe[key]
			m=StandardMaterial3D.new()
			m.cull_mode=BaseMaterial3D.CULL_DISABLED
			m.roughness=.38
			m.metallic=.24
			if key in ["Glass","Window_L","Window_R"]:
				m.roughness=.193
				m.metallic=.105
				m.clearcoat_enabled=true
				m.clearcoat=.21
				m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
				m.albedo_color=Color(1.,1.,1.,.61)
			if key.begins_with("Apron") or key.begins_with("Stalk"):
				m.metallic=.64
				m.roughness=.271
			if key.begins_with("Lights"):m.roughness=.19
		if key.begins_with("Wheel"):
			m.albedo_color=Color("85868b")
			m.roughness=.84
		if key.begins_with("Sport") or key.begins_with("Rim"):
			m.metallic=.88
			m.roughness=.24
		c.material_override=m
		m.vertex_color_use_as_albedo=true
		if key.begins_with("Lights"):
			m.emission_enabled=true
			m.emission=Color("ff1828") if key=="Lights_Rear" else Color("fff4ed")
		if key=="Windshield":
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color=Color(1,1,1,.29)
			m.metallic=.042
			m.roughness=.18
			m.cull_mode=BaseMaterial3D.CULL_DISABLED
		if key=="Glass": m.cull_mode=BaseMaterial3D.CULL_DISABLED
	hood.shape.size=Vector3(d.width*.92,d.height*.582,d.length*.974)
	hood.position.y=d.height*.465
	lamp.position=Vector3(0,d.belt*.93,-d.length*.53)
	damage.setup(self)
	repair()
	apply_kit()

func apply_kit()->void:
	effective=stats(spec,setup)
	mass=effective.mass
	center_of_mass=Vector3(0,spec.com,0)
	inertia=Vector3(mass*1.62,mass*1.83,mass*.51)
	var paint: StandardMaterial3D=mesh.Body.material_override
	paint.albedo_color=Color(setup.paint)
	if spec.id==5:paint.albedo_texture=preload("res://assets/coast/coachwork.png")
	paint.roughness=[.284,.83,.205,.155][int(setup.finish)]
	paint.metallic=[.506,.035,.74,.49][int(setup.finish)]
	paint.clearcoat_enabled=setup.finish!=1
	paint.clearcoat=.63
	paint.rim_enabled=int(setup.finish)==3
	paint.rim=.77
	paint.rim_tint=.28
	damage.paint(paint)
	for tag in corners:
		for style in ["Rim_","Sport_"]:
			var n:MeshInstance3D=mesh[style+tag]
			n.material_override.albedo_color=Color(setup.metal)
	limiter=effective.max/3.6

func _physics_process(dt:float)->void:
	if model:damage.tick(dt)

func repair()->void:
	damage.repair()
	rpm=930.
	engine_load=0.
	gear=1
	shift_time=0.
	lean=0.
	nose=0.
	spin=0.
	slip=0.
	brake=0.
	input=Vector3.ZERO
	hand=false
	spring.fill(0.)

func shift(dir:int)->void:
	if wrecked:return
	gear=clampi(gear+dir,1,spec.gears.size())
	shift_time=.135

func place(t:Transform3D,v:=Vector3.ZERO)->void:
	pending=[t,v]
	global_transform=t
	linear_velocity=v
	angular_velocity=Vector3.ZERO
	previous=v
	damage.grace=2
	steer=0.
	reset_physics_interpolation()

func _integrate_forces(st:PhysicsDirectBodyState3D)->void:
	if spec.is_empty():return
	if pending!=null:
		st.transform=pending[0]
		st.linear_velocity=pending[1]
		st.angular_velocity=Vector3.ZERO
		pending=null
	var dt:=st.step
	var b:=st.transform.basis.orthonormalized()
	var up:=b.y
	var vel:=st.linear_velocity
	var w:=st.angular_velocity
	fwd=-vel.dot(b.z)
	var vf:=absf(fwd)
	speed=vel.length()
	impact=maxf(0,impact-dt*2.97)
	damage.capture(st,previous,vel)
	previous=vel
	if wrecked:
		input=Vector3.ZERO
		hand=false
		brake=0.
		grounded=0
		rpm=0.
		engine_load=0.
		spin=0.
		slip=0.
		st.apply_central_force(-vel*mass*.27)
		st.angular_velocity=st.angular_velocity.limit_length(5.8)
		return
	shift_time=maxf(shift_time-dt,0.)
	var throttle:=input.y
	brake=input.z
	var reverse:=brake>.03 and fwd<.46
	if reverse:
		throttle=-brake
		brake=0.
	elif fwd<-.64 and throttle>.01:
		brake=throttle
		throttle=0
	var ratios: Array=spec.gears
	var pct:float=vf*ratios[gear-1]/limiter
	if assist.auto and shift_time<=0:
		if pct>.958 and gear<ratios.size():shift(1)
		elif gear>1 and vf*ratios[gear-2]/limiter<.82:shift(-1)
	var rev:float=clampf(vf*ratios[gear-1]/limiter,0,1.04)
	rpm=lerpf(rpm,maxf(920,rev*spec.rpm+abs(throttle)*450+spin*1380),minf(1,dt*14.))
	engine_load=absf(throttle)
	var torque:Array=spec.torque
	var cur:=minf(rev*4.,3.999)
	var coeff:=lerpf(torque[int(cur)],torque[int(cur)+1],fmod(cur,1.))
	var power:float=effective.hp*735.5*coeff*(1.-smoothstep(10.,100.,wear)*.58)
	var thrust:float=power/maxf(vf,limiter*.57/ratios[gear-1])*throttle
	if rev>1.006 or (reverse and vf>14.2):thrust=0
	if shift_time>0:thrust*=.25
	var limit:=deg_to_rad(spec.lock)/(1.+pow(vf/13.5,1.66))
	var target:=limit*input.x
	if wear>25:
		target*=1.-.18*smoothstep(25.,82.,wear)
		target+=limit*clampf((damage.zones[3]-damage.zones[2])*.0016,-.095,.095)*minf(1.,vf*.16)
	if assist.steer:
		target-=clampf(vel.dot(b.x)*.006,-.071,.071)*clampf(fwd/8.,0,1)
	steer=move_toward(steer,target,dt*(1.9 if absf(target)>absf(steer) else 2.7)/(1.+vf*.052))
	slip=absf(vel.dot(b.x))/maxf(4.,vf)
	grip=spec.grip[surface]*effective.grip*(1.-wet*(.075 if surface==6 else .185))
	var front_share:float={"FWD":1.,"RWD":0.,"AWD":.431}[spec.drive]
	var bias:float=setup.tune[7]*.01
	var drive_spin:=0.
	grounded=0
	for j in range(4):
		var front:=j<2
		var side:=1 if j%2==1 else -1
		var rel:Vector3=b*Vector3(side*(spec.width*.5-.111),0,spec.axle*(-1 if front else 1))
		query.from=st.transform.origin+rel+up*.76
		query.to=st.transform.origin+rel-up*.34
		var h:=st.get_space_state().intersect_ray(query)
		if h.is_empty() or h.normal.dot(up)<.36:
			spring[j]=-.157
			continue
		var n:Vector3=h.normal
		var dy:float=(h.position-st.transform.origin-rel).dot(up)
		spring[j]=clampf(dy,-.17,.139)
		var point:=rel+up*dy
		var v:=vel+w.cross(point-b.y*spec.com)
		var load_force:float=mass*2.4525+dy*effective.spring-v.dot(n)*effective.damp
		load_force+=clampf((dy-spring[j^1])*mass*5.*setup.tune[5]*.01,-mass,mass)
		load_force=clampf(load_force,0,mass*15.)
		if load_force<.1:continue
		grounded+=1
		var dir:=(-b.z).rotated(up,-steer if front else 0.).slide(n).normalized()
		var right:=dir.cross(n)
		var lateral:=v.dot(right)
		var along:=v.dot(dir)
		var clutch:=front_share if front else 1.-front_share
		var fx:=thrust*clutch*.5
		var cap:=load_force*grip
		var lock_wheel:=hand and not front
		var ratio:=absf(fx)/maxf(1,cap)
		drive_spin=maxf(drive_spin,clampf(ratio-1.,0.,1.))
		if ratio>1. and not assist.tc:cap*=.786
		var stop:float=brake*effective.brakes*mass*.5*(bias if front else 1.-bias)
		var drag:float=mass*.25*(surface_data.data.drag[surface]+(.46 if absf(throttle)<.01 else 0.))
		fx-=signf(along)*minf((cap*1.22 if lock_wheel else stop)+drag,absf(along)*mass*10.)
		if not assist.abs and stop>cap:cap*=.74
		var loss:=.24 if lock_wheel else (1. if assist.abs or stop<cap else .31)
		if not front and not assist.esc:loss*=.89
		var fy:float=-tanh(lateral*1.66)*cap*loss
		if absf(throttle)<.01 and vf<1.: fx+=n.dot(Vector3.UP)*dir.y*mass*2.45
		var tire:=Vector2(fx,fy).limit_length(cap)
		st.apply_force(n*load_force,point)
		st.apply_force(dir*tire.x+right*tire.y,point+up*spec.com*.54)
		rolling[j]-=(0. if lock_wheel else along+spin*clutch*6.)*dt/spec.radius
	spin=lerpf(spin,drive_spin*(.13 if assist.tc else 1.),dt*9.)
	st.apply_central_force(-vel*speed*(.35+effective.down*.17))
	if grounded>1:
		st.apply_central_force(-up*vf*vf*effective.down)
		var yaw_goal:float=-fwd*tan(steer)/(2.*spec.axle)
		var ceiling:float=grip*10.8/maxf(vf,5.)
		yaw_goal=clampf(yaw_goal,-ceiling,ceiling)
		var correction:=clampf(yaw_goal-w.dot(up),-1.5,1.5)
		if assist.esc and not hand:st.apply_torque(up*correction*mass*5.2)
		if vf<.55 and input.length()<.05 and speed<.61:
			st.linear_velocity=vel.lerp(Vector3.ZERO,dt*41.)
	else:
		st.apply_torque((up.cross(Vector3.UP)*3.1-w*.81)*mass)
	st.angular_velocity=st.angular_velocity.limit_length(5.4)

func animate(dt:float,night:bool)->void:
	if spec.is_empty():return
	lean=lerpf(lean,clampf(steer*fwd*.009,-.066,.066),dt*5.)
	nose=lerpf(nose,clampf((input.y*.018-brake*.047)*minf(1.,speed),-.055,.025),dt*6.)
	for elem in damage.panels:
		elem.rotation=Vector3(nose,0,lean)
	for i in range(4):
		for n in ["Wheel_","Rim_","Sport_","Disc_"]:
			var obj:Node3D=mesh[n+corners[i]]
			obj.position.y=spec.radius+spring[i]
			obj.rotation=Vector3(rolling[i] if n!="Disc_" else 0.,-steer if i<2 else 0.,deg_to_rad(setup.tune[2])*(1 if i%2==0 else -1))
	mesh.Steering.rotation.z=-steer*3.1
	lamp.visible=(night or lights) and mesh.Lights_Front.visible
	mesh.Lights_Rear.material_override.emission_energy_multiplier=3.7 if brake>.01 or hand else (.52 if lamp.visible else .031)
	mesh.Lights_Front.material_override.emission_energy_multiplier=2.6 if lamp.visible else .085
	mesh.Lights_Reverse.material_override.emission_energy_multiplier=1.6 if fwd<-.2 else 0.
