extends Node3D
const FLEET=["Comet","Van","Hauler","Bus","Farm","Utility"]
const LENGTH=[3.9,5.,7.5,9.,4.,5.1]
const SPEED=[1.09,.96,.8,.81,.53,1.]
var r
var density:=.72
var pool:Array=[]
var rng:=RandomNumberGenerator.new()
var horn:=0.
var blink:=0.
var count:=0
var timer:=0.
var flash:=0.
var cycle:=0
var collisions:=0
var debug_stop:=0
var overtakes:=0
var debug_turn:=0
var cache:Dictionary={}
func setup(road):
	r=road
	rng.seed=626
	for j in 32:
		var c=RigidBody3D.new()
		c.gravity_scale=0
		c.freeze_mode=RigidBody3D.FREEZE_MODE_KINEMATIC
		c.mass=1450
		c.freeze=true
		c.collision_layer=4
		c.collision_mask=2
		c.can_sleep=false
		c.continuous_cd=true
		c.contact_monitor=true
		c.max_contacts_reported=3
		var shape=CollisionShape3D.new()
		shape.shape=BoxShape3D.new()
		c.add_child(shape)
		add_child(c)
		c.hide()
		shape.disabled=true
		var m=MeshInstance3D.new()
		c.add_child(m)
		var lamps=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=BoxMesh.new()
		mm.mesh.size=Vector3(.336,.138,.091)
		mm.instance_count=4
		lamps.multimesh=mm
		var glow=StandardMaterial3D.new()
		glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color=Color(1,.26,.094)
		lamps.material_override=glow
		c.add_child(lamps)
		pool.append({"body":c,"m":m,"lamp":lamps,"shape":shape,"on":false,"i":0,"dir":1,"v":0.,"s":0.,"k":0,"hit":0.,"wait":0.,"cool":0.,"stuck":0.,"ahead":Vector3.FORWARD,"target":0.,"pos":Vector3.ZERO,"braking":false,"prev":-1,"brake_time":0.,"passing":0.,"offset":0.})
func retire(a):
	a.on=false
	a.body.freeze=true
	a.body.hide()
	a.shape.disabled=true
	a.body.position=Vector3(0,-500,0)
func clear():
	for a in pool:
		if a.on:retire(a)
	count=0
func lane(i:int,dir:int)->Vector3:return r.points[i]+r.sides[i]*(r.width(i)*dir*.45)+Vector3.UP*.058
func spawn(a,car,lens,initial:bool)->bool:
	for j in 22:
		var center=r.nearest(car.xyz)
		var i=center+rng.randi_range(22,127)*(-1 if rng.randf()<.41 else 1)
		if rng.randf()<.27:i=r.nearest(car.xyz+Vector3(rng.randf_range(-450,450),0,rng.randf_range(-450,450)))
		if i<2 or i>=r.total-2 or r.junction(i)<19 or r.kind(i)==3:continue
		var dir=1 if rng.randf()>.48 else -1
		var spot=lane(i,dir)
		var dist=spot.distance_to(car.xyz)
		if dist>570 or dist<68:continue
		if not initial and dist<370 and lens.is_position_in_frustum(spot):continue
		var free=true
		for b in pool:
			if b.on and b.pos.distance_to(spot)<27:free=false
		if not free:continue
		var k=rng.randi_range(0,5)
		if k==4 and r.region(spot)!=0:k=0
		if r.kind(i)>1:k=4 if r.region(spot)==0 else 5
		a.k=k
		a.m.mesh=get_parent().world.meshes[FLEET[k]]
		a.shape.shape.size=Vector3(1.95,1.38,LENGTH[k])
		a.shape.position.y=.85
		a.body.mass=[1050.,1880.,4900.,6200.,2100.,1920.][k]
		for idx in 4:
			a.lamp.multimesh.set_instance_transform(idx,Transform3D(Basis(),Vector3((idx%2-.5)*1.18,.74,(1 if idx<2 else -1)*(LENGTH[k]*.5+.04))))
		a.on=true
		a.i=i
		a.dir=dir
		a.s=0.
		a.hit=0.
		a.cool=0.
		a.wait=0.
		a.passing=0.
		a.offset=0.
		a.stuck=0.
		a.brake_time=0.
		a.v=14.
		a.pos=spot
		a.body.position=spot
		a.ahead=r.dirs[i]*dir
		a.body.rotation.y=r.bearing(i)+(PI if dir<0 else 0.)
		a.body.show()
		return true
	return false
func take_turn(a):
	var possible=[]
	for other in r.links.get(a.i,[]):
		if r.first[other]==r.first[a.i]:continue
		for direction in [-1,1]:
			if (direction==1 and other>=r.ends[other]) or (direction==-1 and other<=r.first[other]):continue
			var dot=a.ahead.dot(r.dirs[other]*direction)
			if dot>-.69:possible.append([other,direction,dot])
	if not possible.is_empty():
		var turn=possible[rng.randi_range(0,possible.size()-1)]
		a.i=turn[0]
		a.dir=turn[1]
		a.cool=3.2
		debug_turn+=1
	elif a.i+a.dir>r.ends[a.i] or a.i+a.dir<r.first[a.i]:
		a.dir*=-1
		a.cool=2.
func overtake_ok(a,lead,car)->bool:
	if a.k not in [0,1,5] or a.passing>0.0 or r.kind(a.i)!=0 or r.junction(a.i)<178 or a.v<14.0:return false
	if a.v<lead.v+2.0 or lead.ahead.dot(a.ahead)<.98 or lead.passing>0:return false
	var target=a.i+38*a.dir
	if target<r.first[a.i] or target>=r.ends[a.i] or r.dirs[a.i].dot(r.dirs[target])<.93:return false
	var driver=car.xyz-a.pos
	if driver.length()<160 and driver.dot(a.ahead)>-24:return false
	for b in pool:
		if not b.on or b.body==a.body or b.body==lead.body:continue
		var delta=b.pos-a.pos
		if delta.dot(a.ahead)>-18 and delta.length()<165:return false
	return true
func decide(a,car):
	var i=a.i
	var dir=a.dir
	var look=clampi(i+dir*7,r.first[i],r.ends[i])
	var turn=clampf(a.ahead.dot(r.dirs[look]*dir),0,1)
	var v=[28.,20.,14.,12.][r.kind(i)]*SPEED[a.k]*(.52+.48*pow(turn,4))
	if r.junction(i)<36:
		v=minf(v,10.)
		if r.kind(i)>0 and a.cool<=0 and r.junction(i)<10:
			a.wait=.61
			a.cool=4.
			debug_stop+=1
	for b in pool:
		if not b.on or b.body==a.body:continue
		var diff=b.pos-a.pos
		if diff.length_squared()>2500:continue
		var space=diff.dot(a.ahead)
		var cross=abs(diff.dot(r.sides[i]))
		if space>.1 and cross<2.2 and a.ahead.dot(b.ahead)>.18:
			if space>=14 and space<30 and overtake_ok(a,b,car):
				a.passing=4.55
				overtakes+=1
			if a.passing<=0 or space<10:v=minf(v,maxf(0,(space-4.6-LENGTH[b.k]*.6)*.74))
		if r.junction(i)<25 and diff.length()<16 and (r.kind(i)>r.kind(b.i) or r.kind(i)==r.kind(b.i) and a.body.get_index()>b.body.get_index()) and space>0 and a.ahead.dot(b.ahead)<.65:
			v=0.
	var player=car.xyz-a.pos
	var space=player.dot(a.ahead)
	if space>0 and space<52 and abs(player.dot(r.sides[i]))<2.17:
		v=minf(v,maxf(0,(space-7.2)*.68))
		if space<15 and horn<=0:
			horn=2.6
			flash=.34
	if a.passing>0:v=maxf(v,32.0)
	if a.wait>0:v=0.
	a.target=v
func update(dt:float,car,lens,day,initial:=false):
	timer-=dt
	horn=maxf(0,horn-dt)
	flash=maxf(0,flash-dt)
	cycle+=1
	var area=r.region(car.xyz)
	var quota=roundi([24,16,17,25][area]*density*(.64 if day.hour<6 or day.hour>21 else 1.))
	count=0
	for a in pool:
		if not a.on:continue
		var dist=a.body.position.distance_to(car.xyz)
		if dist>680 or density==0 or (count>quota and dist>155 and not lens.is_position_in_frustum(a.pos)):
			retire(a)
			continue
		count+=1
		var body=a.body
		if a.hit>0:
			a.hit-=dt
			body.linear_velocity*=exp(-2.2*dt)
			body.angular_velocity*=exp(-2.4*dt)
			body.position.y=r.height(body.position)+.07
			if a.hit<=0:retire(a)
			continue
		if dist<68 and body.freeze:
			body.freeze=false
			a.shape.disabled=false
		if dist>82 and not body.freeze:
			body.freeze=true
			a.shape.disabled=true
		if not body.freeze and body.get_contact_count()>0:
			collisions+=1
			a.hit=4.
			horn=2.6
			# Jolt normally supplies the contact point. Fall back to lane velocity
			# when a newly unfrozen body has no previous solver impulse.
			var delta:Vector3=body.position-car.xyz
			var relative:Vector3=car.forward*car.speed+car.right*car.lateral-a.ahead*a.v
			car.bump(maxf(0.,relative.dot(delta.normalized()))*.67,delta)
			body.remove_meta("cruise")
			body.linear_velocity=car.forward*car.speed*.38+car.right*2.3
			body.angular_velocity=Vector3.UP*1.7
			continue
		a.passing=maxf(0.,a.passing-dt)
		a.offset=move_toward(a.offset,-5.8 if a.passing>0 else 0.,dt*4.5)
		a.cool=maxf(0,a.cool-dt)
		a.wait=maxf(0,a.wait-dt)
		if cycle%6==body.get_index()%6 or initial:decide(a,car)
		a.braking=a.target<a.v-1 or a.v<.8
		a.v=move_toward(a.v,a.target,dt*(8.4 if a.braking else 3.25))
		a.stuck=a.stuck+dt if a.v<1 else 0.
		if a.stuck>14 and not lens.is_position_in_frustum(a.pos):
			retire(a)
			continue
		a.s+=a.v*dt
		if a.s>=4:
			a.s-=4.
			a.i=clampi(a.i+a.dir,r.first[a.i],r.ends[a.i])
			if a.i==r.ends[a.i] or a.i==r.first[a.i] or (a.cool<=0 and r.links.has(a.i) and rng.randf()<.29):take_turn(a)
		var j=clampi(a.i+a.dir,r.first[a.i],r.ends[a.i])
		var pos=lane(a.i,a.dir).lerp(lane(j,a.dir),a.s*.25)
		pos+=r.sides[a.i]*a.dir*a.offset
		a.ahead=a.ahead.lerp(r.dirs[a.i]*a.dir,minf(1,dt*5)).normalized()
		a.pos=a.pos.move_toward(pos,dt*(a.v+3.))
		var yaw=atan2(-a.ahead.x,-a.ahead.z)
		var rot=Vector3(atan2(r.points[j].y-r.points[a.i].y,4),yaw,r.sides[a.i].y*a.dir)
		if body.freeze:
			if cycle%4==body.get_index()%4 or initial:
				body.position=a.pos
				body.rotation=rot
		else:
			body.set_meta("cruise",a.ahead*a.v)
			body.linear_velocity=(a.pos-body.position)*10+a.ahead*a.v
			body.angular_velocity=Vector3.ZERO
			body.rotation=rot
		a.lamp.visible=day.night or a.braking or flash>0
		if a.lamp.visible:a.lamp.material_override.albedo_color=Color(2.,.15,.02) if a.braking else Color(1.84,1.51,.87)
	if timer<=0 or initial:
		timer=.22
		for a in pool:
			if count>=quota:break
			if not a.on and spawn(a,car,lens,initial):
				count+=1
				if not initial:break
