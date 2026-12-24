extends Node3D
var damage
var world
var car
var spec
var wheels=[]
var enamel
var paint_mat
var tail
var head
var reverse_light
var discs=[]
var cockpit
var steer_wheel
var headlights=SpotLight3D.new()
var dust=CPUParticles3D.new()
var p=Vector2.ZERO
var vel=Vector2.ZERO
var yaw=0.
var steer=0.
var rate=0.
var speed=0.
var slip=0.
var rpm=960.
var gear=1
var surface=0
var n=0
var lift=0.
var vertical=0.
var roll=0.
var pitch=0.
var shock=0.
var braking=false
var throttle=0.
var prev=0.
var spin=0.
var ground_y=0.
var jump_start=Vector2.ZERO
var landing=0.
var assist={"tc":true,"abs":true,"esp":true,"steer":true,"auto":true}
var tuning=[0,0,0,0,0,0,0,0]
var air=false
var hit_timer=0.
var drift=0.
var lamp_mode=false
func setup(w):
	world=w
	add_child(headlights)
	headlights.position=Vector3(0,.81,-2.22)
	headlights.rotation.x=-.095
	headlights.spot_range=65
	headlights.spot_angle=38
	headlights.light_energy=10
	headlights.light_color=Color("f5f4e2")
	add_child(dust)
	dust.position=Vector3(0,.23,1.62)
	dust.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents=Vector3(.94,.04,.12)
	dust.amount=65
	dust.lifetime=.76
	dust.direction=Vector3(0,.55,1)
	dust.initial_velocity_min=1.
	dust.initial_velocity_max=3.2
	dust.gravity=Vector3.UP
	dust.scale_amount_min=.25
	dust.scale_amount_max=1.18
	dust.mesh=QuadMesh.new()
	var m=StandardMaterial3D.new()
	m.transparency=1
	m.billboard_mode=1
	m.vertex_color_use_as_albedo=true
	m.shading_mode=0
	dust.mesh.material=m
	var grad=Gradient.new()
	grad.colors=PackedColorArray([Color(1,1,1,.33),Color(1,1,1,0)])
	dust.color_ramp=grad
	dust.emitting=false
	var shadow=MeshInstance3D.new()
	shadow.mesh=PlaneMesh.new()
	shadow.mesh.size=Vector2(3.8,6.64)
	var sm=ShaderMaterial.new()
	sm.shader=Shader.new()
	sm.shader.code="shader_type spatial;render_mode unshaded,depth_draw_never;void fragment(){ALBEDO=vec3(.003,.004,.006);ALPHA=.74*(1.-smoothstep(.25,.5,length(pow(abs(UV-.5),vec2(2.)))*2.));}"
	shadow.material_override=sm
	shadow.name="Contact"
	add_child(shadow)
func spawn(data,style):
	if is_instance_valid(car):car.free()
	spec=data
	car=load("res://assets/imported/"+data.title+".glb").instantiate()
	add_child(car)
	wheels.clear()
	discs.clear()
	paint_mat=StandardMaterial3D.new()
	if damage:enamel=world.detail.shader("enamel",{"mask":"breakup.png","corrosion":"rusty_metal_02_diff.jpg"})
	for o in car.get_children():
		if damage:o.layers=2
		var key=data.title+"_"+str(o.name)
		if damage and world.detail.models.has(key):
			o.mesh=world.detail.models[key]
		if o.name.begins_with("Reverse"):
			reverse_light=o
			o.visible=false
		if o.name.begins_with("Disc"):discs.append(o)
		if o.name.begins_with("Wheel"):
			wheels.append([o,o.position])
		if o.name.begins_with("Glass"):cockpit=o
		if o.name.begins_with("Steering"):steer_wheel=o
		for i in o.mesh.get_surface_count():
			var m=o.mesh.surface_get_material(i)
			if m.resource_name.begins_with("Paint"):o.set_surface_override_material(i,enamel if damage else paint_mat)
			if o.name.begins_with("Lights"):
				var glow=m.duplicate()
				glow.emission_enabled=true
				glow.emission=glow.albedo_color
				o.set_surface_override_material(i,glow)
				if o.name.begins_with("Lights_R"):tail=glow
				else:head=glow
	style_car(style)
	if damage:damage.reset()
	gear=1
func style_car(style):
	paint_mat.albedo_color=Color(style[0])
	paint_mat.metallic=[.22,.04,.68][int(style[1])]
	paint_mat.roughness=[.19,.82,.3][int(style[1])]
	if enamel:
		enamel.set_shader_parameter("tint",paint_mat.albedo_color)
		enamel.set_shader_parameter("metalness",[.57,.14,.84][int(style[1])])
		enamel.set_shader_parameter("sheen",[.263,.77,.17][int(style[1])])
	tuning=style[2]
func forward()->Vector2:return Vector2(-sin(yaw),-cos(yaw))
func teleport(i:int,side=2.55):
	n=i
	var d=world.tangent(n)
	yaw=atan2(-d.x,-d.y)
	p=world.flat(world.road[n])-d.orthogonal()*side
	clear()
func clear():
	vel=Vector2.ZERO
	speed=0.
	steer=0.
	rate=0.
	air=false
	vertical=0.
	ground_y=world.height(p)
	gear=1
	pitch=0.
	roll=0.
	position=Vector3(p.x,ground_y,p.y)
	rotation=Vector3(0,yaw,0)
func max_kph():return spec.vmax*(1.+tuning[0]*.036+tuning[6]*.035)
func impact(normal:Vector2,force:float,other=Vector2.ZERO):
	if hit_timer>0 or (damage and damage.wreck):return
	if damage:
		damage.strike(normal,(other-vel).dot(normal))
		if damage.wreck:return
	vel=vel.bounce(normal)*.34+normal*force
	shock=.8
	hit_timer=.28
func drive(dt:float,gas:float,brake:float,turn:float,hand:bool,wet:float):
	if damage and damage.wreck:return
	n=world.closest(p)
	surface=world.surface(p,n)
	var f=forward()
	var right=-f.orthogonal()
	speed=vel.dot(f)
	var side=vel.dot(right)
	var abs_v=absf(speed)
	throttle=gas
	hit_timer-=dt
	shock=move_toward(shock,0,dt*2.9)
	var grip=spec.traction*spec.surfaces[surface]*(1.-.285*wet)*(1.+tuning[1]*.079)
	if surface>=2:grip*=spec.loose
	var health=1.
	if damage:
		health=1.-.005*damage.severity-.0025*damage.zones[0]
		grip*=1.-.0035*maxf(damage.zones[2],damage.zones[3])
	var maxv=max_kph()/3.6*sqrt(health)
	var wheel=spec.gears
	if assist.auto:
		if gear<6 and abs_v>maxv*.967*wheel[5]/wheel[gear-1]:gear+=1
		if gear>1 and abs_v<maxv*.666*wheel[5]/wheel[gear-2]:gear-=1
	rpm=lerpf(rpm,clampf(830.+abs_v/maxv*wheel[gear-1]/wheel[5]*6940.+gas*320.,875,8120),dt*11)
	var load=spec.torque[clampi(int(rpm/2050.),0,3)]
	var acc=spec.power*735.5*load*(1.+tuning[0]*.123)/(spec.mass*(1.-tuning[4]*.063)*maxf(16,abs_v))
	var traction=grip*8.96*({"FWD":.68,"RWD":.82,"AWD":1.}[spec.layout])
	if not assist.tc and acc>traction:
		traction*=.79
		side+=gas*turn*dt*2.
	var force=gas*minf(acc,traction)*health
	braking=brake>.01 and speed>.5
	if brake>0:
		force-=brake*((11.74+tuning[3]*1.42)*grip*(1. if assist.abs else .78) if speed>0 else (4.6 if speed> -13. else 0.))
	if rpm>8010:force=minf(force,0.)
	var drag=.29+(.00021+spec.aero)*abs_v*abs_v
	if speed>maxv:force=minf(force,-1.5)
	if hand:force-=signf(speed)*minf(abs_v/dt,5.55*grip)
	steer=move_toward(steer,turn,dt*(3.2 if turn else 5.4))
	var max_rate=minf(minf(abs_v*tan(deg_to_rad(spec.lock))/2.72,1.68),grip*(15.+abs_v*.11)/maxf(abs_v,1.))
	var target=-signf(speed)*steer*max_rate*(1. if assist.steer else 1.38)
	if hand:target*=1.72
	if spec.layout=="RWD" and gas>.5:target*=1.074
	rate=lerpf(rate,target,dt*(5.8 if assist.esp else 4.4))
	if not air:
		speed+=force*dt
		speed=move_toward(speed,0,dt*(drag+(.45 if surface>=2 else 0.)+(3.2 if surface>=4 else 0.)))
		var lat=grip*(14.8+spec.aero*abs_v*abs_v*4.5+tuning[5]*1.3)
		if hand:lat*=.22
		if not assist.abs and braking:lat*=.47
		side=move_toward(side,0,lat*dt)
		if assist.esp and not hand:side=move_toward(side,0,absf(side)*dt*3.3)
		if abs_v<1:side=move_toward(side,0,dt*4.)
		vel=f*speed+right*side
		yaw+=rate*dt
		if assist.steer and not hand:vel=vel.rotated(-rate*dt*.51)
	else:yaw+=dt*rate*.2
	slip=atan2(absf(side),maxf(3,abs_v))
	drift=move_toward(drift,1. if hand else 0.,dt*2.)
	p+=vel*dt
	var correction=world.contact(p)
	if damage and correction==Vector2.ZERO:
		var probe=f*(damage.extent.z-1.)
		correction=world.contact(p+probe)
		if correction==Vector2.ZERO:correction=world.contact(p-probe)
	if correction!=Vector2.ZERO:
		p+=correction
		if correction.dot(vel)<0:impact(correction.normalized(),2.)
	if absf(p.x)>2026 or absf(p.y)>2026 or ground_y< -.35:
		teleport(n)
		return
	var lateral=world.lateral(n,p)
	if (n>477 and n<654) or (n>6290 and n<6371):
		if absf(lateral)>5.36 and absf(lateral)<8:
			var push=signf(lateral)*world.tangent(n).orthogonal()
			p+=push*(absf(lateral)-5.32)
			impact(push,1.)
	if damage and damage.wreck:
		position=Vector3(p.x,ground_y,p.y)
		return
	var y=world.height(p)
	var ramp=world.flat(world.road[7750])
	var rel=p-ramp
	var axis=world.tangent(7750)
	if absf(rel.dot(axis))<5 and absf(axis.cross(rel)-2.9)<2.92:
		y+=.188*(rel.dot(axis)+5.)
	var slope=(y-ground_y)/dt
	if not air and (vertical-slope>2.65 and abs_v>8 and y<=ground_y+.12):
		air=true
		jump_start=p
	if air:
		vertical-=18.*dt
		ground_y+=dt*vertical
		if ground_y<=y:
			shock=clampf(-vertical*.042,0,1)
			air=false
			ground_y=y
			vertical=0
			landing=jump_start.distance_to(p)
	else:
		vertical=clampf(lerpf(vertical,slope,dt*38),-11,14)
		ground_y=y
	var front=f*1.29
	var axle=right*.8
	var fl=world.height(p+front-axle)
	var fr=world.height(p+front+axle)
	var rl=world.height(p-front-axle)
	var rr=world.height(p-front+axle)
	var spring=spec.suspension+tuning[2]*2
	var slope_a=atan((fl+fr-rl-rr)/5.16)
	var bank=atan((fr+rr-fl-rl)/3.2)
	if not air:
		pitch=lerpf(pitch,slope_a,dt*24.)
		roll=lerpf(roll,bank,dt*22.)
	else:pitch=lerpf(pitch,clampf(vertical*.022,-.22,.22),dt*5.)
	position=Vector3(p.x,ground_y+.021,p.y)
	rotation=Vector3(pitch,yaw,roll)
	car.rotation.z=lerpf(car.rotation.z,clampf(-rate*speed*.048/spring,-.115,.115),dt*spring)
	car.rotation.x=lerpf(car.rotation.x,clampf(force*.034/spring,-.07,.07),dt*spring)
	car.position.y=-shock*.062
	$Contact.visible=not air
	spin=fposmod(spin-speed*dt/wheels[0][1].y,TAU)
	for a in wheels:
		a[0].rotation=Vector3(spin,-steer*.43 if a[1].z<0 else 0.,0)
		a[0].position.y=a[1].y-car.position.y+car.rotation.x*a[1].z-car.rotation.z*a[1].x
	for i in discs.size():
		discs[i].rotation=wheels[i][0].rotation
		discs[i].position=wheels[i][0].position
	reverse_light.visible=speed<-.3 and (not damage or damage.zones[1]<30.)
	steer_wheel.rotation.z=-steer*1.92
	headlights.visible=lamp_mode and (not damage or damage.zones[0]<31.)
	tail.emission_energy_multiplier=2.1 if braking or hand else (.52 if lamp_mode else .109)
	head.emission_energy_multiplier=1.3 if lamp_mode else .25
	dust.emitting=not air and abs_v>7 and (surface>1 or hand or slip>.19)
	dust.color=Color("daba85") if surface>1 else Color("d8e5ee")
