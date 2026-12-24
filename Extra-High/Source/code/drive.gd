extends RigidBody3D
# Longitudinal force and lateral bicycle model. Wheel contacts use vertical
# rays against the resident height field, independent of visual tile LOD.
var road
var spec:Dictionary
var cfg:Dictionary
var aids:Dictionary
var speed:=0.0
var lateral:=0.0
var vertical:=0.0
var yaw:=0.0
var yaw_rate:=0.0
var pitch:=0.0
var roll:=0.0
var slip:=0.0
var steer:=0.0
var throttle:=0.0
var brake:=0.0
var hand:=false
var gear:=1
var rpm:=900.0
var spin:=0.0
var ground:=true
var surface:=0
var wet:=0.0
var impact:=0.0
var wreck=preload("res://code/damage.gd").new()
var damage:float:
	get:return wreck.total
var grip:=1.0
var air_time:=0.0
var shift_time:=0.0
var xyz:=Vector3.ZERO
var locked:=false
var accel:=0.0
var visual:Node3D
var wheels:Array=[]
var steer_wheel:Node3D
var lights:Array=[]
var forward:=Vector3.FORWARD
var right:=Vector3.RIGHT
var launch:=0.0
var rebound:=0.0
var lean:=0.0
var parts:Array
var tuning:Array
var sizes:Array=[]
var shell:CollisionShape3D
var wheelspin:=0.0
var drive_load:=0.0
var speed_kph:float:
	get: return absf(speed)*3.6
func _ready():
	custom_integrator=true
	can_sleep=false
	continuous_cd=true
	contact_monitor=true
	max_contacts_reported=5
	gravity_scale=0
	collision_layer=2
	collision_mask=4
	shell=CollisionShape3D.new()
	shell.shape=BoxShape3D.new()
	add_child(shell)
func equip(data:Dictionary,setup:Dictionary,graphics:=true):
	spec=data
	cfg=setup
	parts=cfg.parts
	tuning=cfg.tune
	gear=1
	rpm=900
	shift_time=0
	if not is_inside_tree():return
	mass=spec.mass*(1.0-parts[4]*.12)
	center_of_mass_mode=CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass=Vector3(0,spec.cg,0)
	shell.shape.size=Vector3(spec.width*.965,spec.roof*.78,spec.length*.983)
	shell.position.y=spec.roof*.56
	if not graphics:return
	if visual:visual.queue_free()
	visual=load("res://assets/imported/"+spec.name+".glb").instantiate()
	add_child(visual)
	wheels.clear()
	sizes.clear()
	lights.clear()
	var kit=preload("res://code/tour.gd").kit("coupe") if spec.name=="Astra" else {}
	for m in visual.get_children():
		m.layers=2
		var id=String(m.name).get_slice("_",0)
		if kit.has(id):m.mesh=kit[id]
		# Discs in the original GLB are positioned against the old rim face.
		if spec.name=="Astra" and id.begins_with("Disc") and int(cfg.get("style",0))==0:
			m.scale.x=.946
		if m.name.begins_with("Wheel"):
			if spec.name=="Astra" and int(cfg.get("style",0))==0:
				m.mesh=preload("res://code/tour.gd").kit("wheels")["HubL" if m.position.x<0 else "HubR"]
			wheels.append(m)
			m.set_meta("home",m.position)
			sizes.append(m.position.y)
			if cfg.get("style",0)==1:
				var rim=load("res://assets/imported/Vortex.glb").instantiate()
				m.add_child(rim)
				rim.scale=Vector3.ONE*spec.wheel
				if m.position.x<0:rim.rotation.y=PI
				var part=rim.get_child(0)
				var coating=part.mesh.surface_get_material(0).duplicate()
				coating.albedo_color=Color(cfg.rim)
				coating.cull_mode=BaseMaterial3D.CULL_DISABLED
				part.set_surface_override_material(0,coating)
		if m.name.begins_with("Stripe"):m.visible=bool(cfg.get("stripe",0))
		if m.name.begins_with("Steering"):steer_wheel=m
		for j in m.mesh.get_surface_count():
			var source=m.mesh.surface_get_material(j)
			var title=source.resource_name
			var mat=source.duplicate()
			if title.begins_with("Paint"):
				mat=preload("res://code/tour.gd").get_material("Paint").duplicate()
				mat.set_shader_parameter("lacquer",Color(cfg.color))
				mat.set_shader_parameter("finish",int(cfg.finish))
				m.set_surface_override_material(j,mat)
				continue
			if not mat is StandardMaterial3D:
				m.set_surface_override_material(j,mat)
				continue
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			if title.begins_with("LED"):lights.append([title,mat])
			if title.begins_with("Rim"):
				mat.albedo_color=Color(cfg.rim)
				mat.metallic=.74
			if title.begins_with("Glass"):
				mat.metallic=.5
				mat.roughness=.098
			m.set_surface_override_material(j,mat)
	wreck.attach(self)
func sync_view(dt:float,night:bool,inside:bool):
	if not visual:return
	visual.rotation=Vector3(pitch+wreck.tilt,0,roll+wreck.lean)
	visual.position.y=-wreck.sag
	steer_wheel.rotation.z=steer*3.9
	wreck.sync(self,inside,dt)
	for l in lights:
		var energy:=.45
		if l[0].begins_with("LEDtail"):energy=4.8 if brake>.1 or hand else (1.25 if night else .46)
		if l[0].begins_with("LEDfront"):energy=5.5 if night else .58
		if l[0].begins_with("LEDreverse"):energy=4.0 if gear<0 else .03
		l[1].emission_energy_multiplier=0. if wreck.dead else energy
func teleport(p:Vector3,angle:float):
	if wreck.effects:wreck.effects.clear_fx()
	launch=0
	accel=0
	wheelspin=0
	rebound=0
	slip=0
	speed=0
	lateral=0
	vertical=0
	yaw=angle
	pitch=0
	roll=0
	xyz=p
	gear=1
	ground=true
	steer=0
	yaw_rate=0
	impact=0
	air_time=0
	orient()
	if is_inside_tree():
		transform=Transform3D(Basis(Vector3.UP,yaw),p)
		linear_velocity=Vector3.ZERO
func orient():
	forward=Vector3(-sin(yaw),0,-cos(yaw))
	right=Vector3(-forward.z,0,forward.x)
func shift(n:int):
	var g=clampi(gear+n,1,spec.ratios.size())
	if g!=gear:
		gear=g
		shift_time=.137
func snapshot()->Array:
	return [xyz,yaw,speed,lateral,vertical,pitch,roll,gear,rpm,wreck.state.duplicate(),steer,spin,yaw_rate,ground,air_time,wheelspin,accel,wreck.last_zone,wreck.last_side]
func restore(s:Array):
	xyz=s[0]
	yaw=s[1]
	speed=s[2]
	lateral=s[3]
	vertical=s[4]
	pitch=s[5]
	roll=s[6]
	gear=s[7]
	rpm=s[8]
	wreck.restore(self,s[9],s[17],s[18])
	steer=s[10]
	spin=s[11]
	yaw_rate=s[12]
	ground=s[13]
	air_time=s[14]
	wheelspin=s[15]
	accel=s[16]
	impact=0.
	orient()
func bump(strength:float,toward:Vector3):
	impact=maxf(impact,minf(1,strength*.05))
	wreck.hit(self,strength,toward)
func rebuild():
	wreck.repair(self)
	gear=1
	rpm=940.
	impact=0.
	drive_load=0.
func _integrate_forces(st:PhysicsDirectBodyState3D):
	if spec.is_empty():return
	if not locked:
		if st.get_contact_count()>0 and not wreck.dead:
			var force:=0.0
			var location:=Vector3.ZERO
			var top:=0.
			var closing:=0.
			for j in st.get_contact_count():
				var kick:=st.get_contact_impulse(j).length()/mass
				force+=kick
				var other=st.get_contact_collider_object(j)
				if other and other.has_meta("cruise"):
					var relative:Vector3=forward*speed+right*lateral-other.get_meta("cruise")
					var normal:=st.get_contact_local_normal(j)
					closing=maxf(closing,absf(relative.dot(normal)))
				if kick>=top:
					top=kick
					location=st.get_contact_local_position(j)-xyz
			if force>.4 or closing>3.8:
				if location.length_squared()<.01:location=forward
				bump(maxf(force,minf(force+closing*.53,closing*.75)),location)
			if force>.4:
				speed=lerpf(speed,st.linear_velocity.dot(forward),.78)
				lateral=lerpf(lateral,st.linear_velocity.dot(right),.78)
				xyz+=st.linear_velocity.limit_length(15)*st.step
		simulate(st.step)
	st.transform=Transform3D(Basis(Vector3.UP,yaw),xyz)
	st.linear_velocity=Vector3.ZERO if locked else forward*speed+right*lateral+Vector3.UP*vertical
	st.angular_velocity=Vector3.ZERO
var steering_input:=0.0
func simulate(dt:float):
	wreck.tick(dt)
	if wreck.dead:
		throttle=0.
		brake=0.
		hand=false
		steering_input=0.
		rpm=0.
		drive_load=0.
		impact=move_toward(impact,0.,dt*2.1)
		speed=move_toward(clampf(speed,-11.,11.),0.,dt*18.)
		lateral=move_toward(clampf(lateral,-6.,6.),0.,dt*14.)
		var floor_y:float=road.height(xyz)
		xyz+=(forward*speed+right*lateral)*dt
		vertical=minf(0.,vertical)-dt*16.
		xyz.y=maxf(floor_y,xyz.y+vertical*dt)
		if xyz.y<=floor_y:
			vertical=0.
			ground=true
		if road.has_method("contact") and absf(speed)+absf(lateral)>.01:road.contact(self)
		return
	var v:=absf(speed)
	var surf:int=road.surface_at(xyz)
	surface=6 if surf==0 and wet>.28 else surf
	var speedfactor:float=spec.vmax*(1.0+.065*parts[0]-.07*tuning[0]-.026*tuning[6])
	var rpm_max:float=spec.redline
	var current:=0.0
	shift_time=maxf(0,shift_time-dt)
	impact=move_toward(impact,0,dt*2.8)
	rebound=move_toward(rebound,0,dt*13)
	if gear<0 and throttle>0 and speed>-.35:gear=1
	if brake>.1 and speed<.32 and throttle<=0 and (aids.auto or gear==1):gear=-1
	if gear>0:
		current=speed_kph/(speedfactor*spec.ratios[gear-1])
		if aids.auto and shift_time<=0:
			if current>.96:shift(1)
			elif gear>1 and current<.52:shift(-1)
	else:current=v/16.0
	drive_load=brake if gear<0 else throttle
	var stop:float=throttle if gear<0 else brake
	rpm=lerpf(rpm,clampf(940+drive_load*1100+wheelspin*2100,940,rpm_max) if current<.18 else clampf(current*rpm_max+wheelspin*1500,930,rpm_max),minf(1,dt*14))
	var pressure:float=1.0-.06*absf(tuning[1])-.065*tuning[1]*(1 if surf>=2 else -.4)
	var grip_factor:float=lerpf(spec.traction[surf],spec.traction[6] if surf==0 else spec.traction[surf]*.77,wet)
	var aero:float=spec.aero*(1.0+.38*parts[5]+tuning[6]*.25)
	grip=spec.grip*grip_factor*(1+.125*parts[1])*pressure*(1-.15*damage-.22*pow(wreck.axle,2))
	var grip_acc:float=grip*(10.6+v*v*aero*.42)
	var ratio:float=spec.kw*(1+.23*parts[0])*1000.0/(spec.mass*(1-.12*parts[4]))
	var frac:=clampf(rpm/rpm_max*3.99,0,3.99)
	var torque:=lerpf(spec.torque[int(frac)],spec.torque[int(frac)+1],fmod(frac,1))
	var pull:float=ratio*torque/maxf(v,9.0)*(1+.1*tuning[0])*(.22 if shift_time>0 else 1.0)*drive_load*(1-.37*damage-.27*pow(wreck.front,2))
	var transfer:float=clampf(accel*spec.cg/(spec.wb*20.0),-.1,.1)
	var diff:float=1 if spec.drive=="AWD" else (.68-transfer if spec.drive=="FWD" else .78+transfer)
	var capacity:=grip_acc*diff
	wheelspin=lerpf(wheelspin,clampf((pull-capacity)/capacity,0,1)*(.16 if aids.tcs else 1.0),dt*10)
	pull=minf(pull,capacity)*(1-.16*wheelspin)
	if current>1.015:pull=0
	var rolling:=.17+(.012 if surf<2 else (.06 if surf<4 else .16))*v
	var drag:float=ratio*.83/pow(speedfactor/3.6,3)*v*v+rolling
	var bias:float=spec.bias+tuning[7]*.15
	var brakes:float=stop*grip_acc*(1.13+.19*parts[3])*(1.0-absf(bias-.595)*.72)
	if not aids.abs and stop>.8:brakes*=.78
	var nx:=speed
	if ground:
		nx+=dt*(pull*signf(float(gear))-9.81*sin(pitch))
		nx=move_toward(nx,0,dt*(drag+brakes+(3.75 if hand else 0.0)+minf(4.5,absf(lateral)*.19)))
		if drive_load<.05 and v<.27 and stop==0:nx=0
	accel=lerpf(accel,(nx-speed)/dt,dt*6)
	speed=nx
	var limit:float=deg_to_rad(spec.lock)/(1.0+.0027*v*v)
	var request:float=steering_input*limit+wreck.toe*minf(1.,v/7.)
	if aids.steer:request=clampf(request,-atan(1.45*grip_acc*spec.wb/maxf(v*v,1)),atan(1.45*grip_acc*spec.wb/maxf(v*v,1)))
	steer=move_toward(steer,request,dt*(2.9 if v<12 else maxf(.41,limit*4.7)))
	var slide:float=(.69 if hand else 0.0)+wheelspin*(.53 if spec.drive=="RWD" else .05)
	var rate:float=speed*tan(steer)/spec.wb*(1+slide*1.44+.07*tuning[2])
	if not aids.abs and stop>.8:rate*=.45
	if spec.drive=="FWD":rate*=1-.31*wheelspin
	if aids.esc and not hand:rate-=lateral*.029
	yaw_rate=lerpf(yaw_rate,clampf(rate,-1.93,1.93) if ground else yaw_rate*.965,dt*(7.8+parts[2]*1.4+tuning[5]))
	yaw+=yaw_rate*dt
	orient()
	var side_acc:=yaw_rate*speed
	lateral+=side_acc*dt
	if ground:
		var adhesion:float=grip_acc*maxf(.17,1-slide)*(.87 if stop>.8 else 1.0)*(1+.043*tuning[2])
		lateral=move_toward(lateral,0,dt*adhesion)
		lateral*=exp(-dt*(2.8 if aids.esc and not hand else .91))
	lateral=clampf(lateral,-v*.84,v*.84)
	slip=absf(atan2(lateral,v+2))
	spin=wrapf(spin-dt*(speed+wheelspin*22)/spec.wheel,-PI,PI)
	var offset_f:Vector3=forward*spec.wb*.5
	var offset_s:Vector3=right*spec.width*.395
	var fl:float=road.height(xyz+offset_f-offset_s)
	var fr:float=road.height(xyz+offset_f+offset_s)
	var rl:float=road.height(xyz-offset_f-offset_s)
	var rr:float=road.height(xyz-offset_f+offset_s)
	var floor_h:float=(fl+fr+rl+rr)*.25
	var pitch0:=atan2((fl+fr-rl-rr)*.5,spec.wb)
	var bank:=atan2((fr+rr-fl-rl)*.5,spec.width*.79)
	var spring:float=spec.spring*(1.0+.21*parts[2]+tuning[3]*.2)
	var damp:float=spec.damper*(1+.25*tuning[4])
	var dy:=floor_h-xyz.y
	var floor_speed:float=clampf(speed*sin(pitch0)+lateral*sin(bank),-19,19)
	if launch>0:
		vertical=launch
		launch=0
		ground=false
		xyz.y+=.18
	elif dy>=-.135 and (ground or vertical<floor_speed):
		if not ground and vertical<floor_speed-2.8:
			rebound=minf(10,floor_speed-vertical)
			impact=maxf(impact,rebound*.052)
		ground=true
		air_time=0
		vertical+=clampf(dy*spring*spring*3.2+3.6*damp*spring*(floor_speed-vertical),-15-v*v*aero,110)*dt
		xyz.y=maxf(xyz.y,floor_h-.035)
		vertical=maxf(vertical,floor_speed-1.5)
	else:
		ground=false
		air_time+=dt
		vertical-=dt*(12.6+v*v*aero*.18)
	var target:=pitch0 if ground else atan2(vertical,v+1)*.59
	pitch=lerpf(pitch,target+accel*spec.cg*.006,dt*spring)
	roll=lerpf(roll,bank+clampf(-side_acc*spec.cg*.009/(1+.33*tuning[5]),-.155,.155),dt*spring*.75)
	xyz+=(forward*speed+right*lateral+Vector3.UP*vertical)*dt
	if road.has_method("contact"):road.contact(self)
