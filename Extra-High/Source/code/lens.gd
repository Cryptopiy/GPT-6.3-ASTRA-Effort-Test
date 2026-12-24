extends Camera3D
var mode:=0
var angle:=0.
var lift:=0.
var dir:=0.
var reset:=true
var photo:=false
var focus:=0.
var clock:=0.
var zoom:=63.
var follow:=Vector3.ZERO
var blend:=1.
func _ready():
	near=.06
	far=5100
	attributes=CameraAttributesPractical.new()
func change():
	mode=(mode+1)%4
	blend=0
func studio(on:bool):
	photo=on
	reset=true
	zoom=fov
	if not on:attributes.dof_blur_far_enabled=false
func move_lens(event):
	if event is InputEventMouseMotion and (photo or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		if photo:
			rotation.y-=event.relative.x*.0032
			rotation.x=clampf(rotation.x-event.relative.y*.0032,-1.52,1.52)
		else:
			angle-=event.relative.x*.006
			lift=clampf(lift+event.relative.y*.004,-.22,.65)
	if event is InputEventMouseButton and photo:
		if event.button_index==4:zoom=maxf(15,zoom-2)
		if event.button_index==5:zoom=minf(110,zoom+2)
func cycle(dt:float,car,road,garage:bool):
	if photo:
		var input=Vector3(Input.get_axis("left","right"),Input.get_axis("downgear","upgear"),Input.get_axis("gas","brake"))
		position+=basis*input*dt*(22 if Input.is_action_pressed("fast") else 6)
		fov=zoom
		attributes.dof_blur_far_enabled=focus>0
		attributes.dof_blur_far_distance=focus
		attributes.dof_blur_amount=.025
		attributes.dof_blur_far_transition=18.
		return
	clock+=dt
	var ax=Input.get_axis("look_left","look_right")
	if abs(ax)>.05:angle-=ax*dt*3
	elif not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		angle=lerp_angle(angle,PI if Input.is_action_pressed("backview") else 0.,minf(1,dt*6))
		lift=lerpf(lift,0,minf(1,dt*4))
	var speed:float=minf(1,car.speed_kph/290)
	var start:Vector3=car.xyz
	var flat:Vector3=car.forward
	dir=car.yaw if reset else lerp_angle(dir,car.yaw,minf(1,dt*9))
	var axis=Vector3(-sin(dir+angle),0,-cos(dir+angle))
	var eye=start+Vector3.UP*(car.spec.roof*.62)
	var view_y=1.91+speed*.69+car.spec.roof*.32
	var dist:float=6.91+car.spec.length*.352+speed*1.02
	var wanted=eye-axis*dist+Vector3.UP*(view_y+lift*6-sin(car.pitch)*dist)
	var target=eye+axis*(4.85+4*speed)+Vector3.UP*(-.14+car.pitch*4)
	var new_fov=47.+speed*22.
	if car.wreck.dead and not garage:
		# Arc around to the damaged side. Keep RMB / right stick orbit available.
		var progress:=smoothstep(.05,1.25,car.wreck.crashed)
		var arc:float=car.wreck.last_side*(2.18 if car.wreck.last_zone<2 else 1.02)
		var orbit:Vector3=Basis(Vector3.UP,car.yaw+angle+arc*progress)*Vector3.BACK
		wanted=eye+orbit*lerpf(dist,car.spec.length*1.13,progress)+Vector3.UP*(lerpf(view_y,1.46,progress)+lift*4.5)
		target=target.lerp(eye-Vector3.UP*.11,progress)
		new_fov=lerpf(47.,49.,progress)
	elif garage:
		var azimuth=clock*.25+.71
		var distance=maxf(7.84,car.spec.length*1.6)
		wanted=eye+(car.right*(-cos(azimuth))-car.forward*sin(azimuth))*distance+Vector3.UP*1.31
		target=eye+(eye-wanted).normalized().cross(Vector3.UP)*-2.64
		new_fov=51.
	elif mode>0:
		var turn=Basis.from_euler(Vector3(car.pitch,car.yaw,car.roll))
		var offsets=[Vector3.ZERO,Vector3(0,car.spec.belt+.23,-car.spec.ct-.54),Vector3(-.425,minf(car.spec.roof-.144,car.spec.belt+.285),-car.spec.ct+.294),Vector3(0,.55,-car.spec.length*.5-.14)]
		wanted=start+turn*offsets[mode]
		target=wanted+turn*Basis(Vector3.UP,angle)*Vector3(0,-.068-lift,-1)*15
		new_fov=(81 if mode==2 else 68)+speed*12
	if mode==0 or garage or car.wreck.dead:
		for j in range(2,13):
			var check=eye.lerp(wanted,j/12.)
			var i=road.nearest(check)
			if check.y<road.height(check)+.26 or (road.tunnel(i) and (abs(road.across(check,i))>6.2 or check.y>road.points[i].y+5.54)):
				wanted=eye.lerp(wanted,(j-1)/12.)
				break
			if road.objects.has(road.cell(check)):
				for o in road.objects[road.cell(check)]:
					if check.y<o.y+6 and Vector2(check.x-o.x,check.z-o.z).length()<o.w+.08:
						wanted=eye.lerp(wanted,(j-1)/12.)
						break
	if garage:
		var separation=maxf(1.,wanted.distance_to(eye))
		var ideal=maxf(7.85,car.spec.length*1.61)
		# Preserve the UI framing even when a wall limits the orbit.
		new_fov=clampf(rad_to_deg(2.*atan(tan(deg_to_rad(25.5))*ideal/separation)),45.,97.)
		target=eye+(eye-wanted).normalized().cross(Vector3.UP)*(-.329*ideal)+Vector3.UP*.03
	if reset:blend=1
	blend=minf(1,blend+dt*3)
	var shake=(car.impact*.09+speed*speed*.009)
	position=position.lerp(wanted,blend)+Vector3(sin(clock*119),cos(clock*134),0)*shake
	if position.distance_to(target)>.001:look_at(target)
	fov=lerpf(fov,new_fov,1 if reset else minf(1,dt*6))
	reset=false
