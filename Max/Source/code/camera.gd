extends Camera3D
var mode:=0
var photo:=false
var orbit:=Vector2.ZERO
var photo_rot:=Vector2.ZERO
var last:=Vector3.BACK
var snap:=true
var focused:=false
var yaw_offset:=0.
var showroom:=false
var transition:=0.
var old_t:Transform3D
var freeze_look:=false
var scale_fov:=1.
var shake:=0.
var querying:=PhysicsRayQueryParameters3D.new()
func _ready():
	near=.045
	far=3200
	current=true
	attributes=CameraAttributesPractical.new()
	querying.collision_mask=1
func change(idx:int)->void:
	mode=idx
	orbit=Vector2.ZERO
	old_t=global_transform
	transition=1.
func toggle_photo(on:bool):
	photo=on
	if on:photo_rot=Vector2(rotation.x,rotation.y)
	else:
		snap=true
		attributes.dof_blur_far_enabled=false
		focused=false
func pan(v:Vector2):
	if photo:
		photo_rot.x=clampf(photo_rot.x-v.y*.003,-1.52,1.52)
		photo_rot.y-=v.x*.003
	else:
		orbit.x-=v.x*.0048
		orbit.y=clampf(orbit.y+v.y*.003,-.295,.87)
func toggle_focus(distance:float):
	focused=not focused
	attributes.dof_blur_far_enabled=focused
	attributes.dof_blur_far_distance=distance+2.2
	attributes.dof_blur_far_transition=9.2
	attributes.dof_blur_amount=.21
func follow(dt:float,car,garage:bool)->void:
	dt=minf(dt,.067)
	var stick:=Input.get_vector("lookleft","lookright","lookup","lookdown")
	if photo:
		pan(stick*dt*770)
		rotation=Vector3(photo_rot.x,photo_rot.y,0)
		var dir:=Input.get_vector("left","right","gas","brake")
		position+=(basis*Vector3(dir.x,0,dir.y)+Vector3.UP*Input.get_axis("lower","raise"))*dt*(24 if Input.is_action_pressed("hand") else 6)
		return
	if stick.length()>.06:pan(stick*dt*630)
	elif not Input.is_action_pressed("look"):orbit=orbit.lerp(Vector2.ZERO,dt*5.)
	var t:Transform3D=car.global_transform
	var p:=t.origin
	var d:Dictionary=car.spec
	var speed:=clampf(car.speed/80.,0.,1.1)
	var back:=t.basis.z
	if car.fwd>6.:back=back.lerp(-car.linear_velocity.normalized(),.26)
	if snap:last=back
	last=last.lerp(back,1.-exp(-dt*9.4)).normalized()
	var distance:float=d.length*.5+6.57+speed*.93
	var show_wreck:=smoothstep(.18,2.15,car.damage.elapsed) if car.wrecked and not garage else 0.
	var view_side:float=1. if car.damage.last_zone==3 or (car.damage.last_zone!=2 and car.damage.point.x>0) else -1.
	var v:=last.rotated(Vector3.UP,orbit.x+view_side*show_wreck*1.09+PI*float(Input.is_action_pressed("rear")))
	v.y=v.y*.62
	var pos:Vector3=p+v*distance+Vector3.UP*(2.08+d.height*.88+speed*.321+orbit.y*4.)
	var cliff:=smoothstep(1270.,1480.,p.x)*(1.-smoothstep(-1170.,-960.,p.z))
	pos.y+=cliff*.74
	var aim:Vector3=p+Vector3.UP*(d.belt*.61)-v*6.31
	if show_wreck>0.:
		pos=pos.lerp(p+v*5.6+Vector3.UP*2.04,show_wreck)
		aim=aim.lerp(p+Vector3.UP*.88,show_wreck)
	var angle:float=47.2+16.8*speed+1.6*show_wreck
	if garage:
		yaw_offset+=dt*.213
		var arm:=Vector3(.76,.248,-.88).rotated(Vector3.UP,yaw_offset)
		var pull:float=maxf(6.67,d.length*1.484)
		pos=p+arm*pull+Vector3.UP*.86
		aim=p+Vector3.UP*(d.height*.503)
		aim-=Vector3.UP.cross(arm).normalized()*(pull*.284)
		angle=43.
	elif mode!=0:
		var local:Vector3=[Vector3.ZERO,Vector3(0,d.belt+.24,-d.length*.222),Vector3(-d.width*.198,d.belt+minf(.296,(d.height-d.belt)*.78),d.eye+.044),Vector3(0,.45,-d.length*.55)][mode]
		if d.id==5 and mode==2:local=Vector3(-.414,1.177,-.394)
		if d.id==5 and mode==1:local=Vector3(0,1.131,-1.367)
		pos=t*local
		aim=pos-t.basis.z.rotated(Vector3.UP,orbit.x)*18.-Vector3.UP*(.35+orbit.y*14.)
		angle=[60.,74.,82.,77.][mode]+speed*6
	if mode==0 or garage:
		querying.from=p+Vector3.UP*.81
		querying.to=pos
		var h:=get_world_3d().direct_space_state.intersect_ray(querying)
		if h:pos=h.position+h.normal*.18
	shake=car.impact*.081+speed*speed*.013
	if not garage:pos+=Vector3(randf_range(-shake,shake),randf_range(-shake,shake),0)
	var next:=Transform3D(Basis.looking_at(aim-pos,Vector3.UP),pos)
	if transition>0 and not garage:
		transition=maxf(0,transition-dt*3.63)
		next=next.interpolate_with(old_t,smoothstep(0.,1.,transition))
	global_transform=next
	if snap or garage!=showroom:fov=angle
	else:fov=lerpf(fov,angle,dt*6.)
	showroom=garage
	snap=false
