extends Node3D
const tags=["Mini","Van","Truck","Coach","Tractor","Ute"]
const dims=[Vector3(1.71,1.36,3.75),Vector3(2,2.17,5.16),Vector3(2.37,2.93,7.78),Vector3(2.5,3.21,11.17),Vector3(1.89,2.36,3.92),Vector3(1.94,1.68,4.98)]
var net
var land
var density:=.67
var pool:Array=[]
var rng:=RandomNumberGenerator.new()
var age:=0.
var active:=0
var honk:=0.
var hits:=0
var turns:=0
var crash_cool:=0.
var initial:=true
var last_spawn:=0.
class Civil:
	var body:=RigidBody3D.new()
	var shape:=CollisionShape3D.new()
	var view:=MeshInstance3D.new()
	var brake:=MeshInstance3D.new()
	var road:=0
	var step:=0.
	var dir:=1
	var lane:=0.
	var desired:=0.
	var speed:=0.
	var nose:=MeshInstance3D.new()
	var type:=0
	var goal:Transform3D
	var alive:=false
	var accident:=0.
	var signal_cd:=0.
	var approach:=0.
	var turn_cd:=0.
	var overtake:=0.
	var blocked:=0.
	var prev:Vector3
func start(n,l)->void:
	net=n
	land=l
	rng.seed=431
	for j in 32:
		var a:=Civil.new()
		a.body.freeze_mode=RigidBody3D.FREEZE_MODE_KINEMATIC
		a.body.freeze=true
		a.body.collision_layer=0
		a.body.collision_mask=2
		a.body.contact_monitor=true
		a.body.max_contacts_reported=3
		a.body.gravity_scale=0.
		a.body.can_sleep=false
		a.body.visible=false
		a.body.add_child(a.view)
		a.shape.shape=BoxShape3D.new()
		a.body.add_child(a.shape)
		a.brake.mesh=BoxMesh.new()
		a.brake.mesh.size=Vector3(1.35,.064,.045)
		var mat:=StandardMaterial3D.new()
		mat.emission_enabled=true
		mat.emission=Color("ff2414")
		mat.emission_energy_multiplier=2.3
		mat.albedo_color=Color.RED
		a.brake.material_override=mat
		a.body.add_child(a.brake)
		var headlights:=ImmediateMesh.new()
		headlights.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for s in [-1,1]:
			for v in [Vector2(-.21,-.094),Vector2(.21,-.094),Vector2(.21,.094),Vector2(.21,.094),Vector2(-.21,.094),Vector2(-.21,-.094)]:
				headlights.surface_add_vertex(Vector3(s*.661+v.x,v.y,0.))
		headlights.surface_end()
		a.nose.mesh=headlights
		var bulb:StandardMaterial3D=mat.duplicate()
		bulb.emission=Color("ffefd1")
		bulb.albedo_color=Color("ffefd1")
		bulb.cull_mode=BaseMaterial3D.CULL_DISABLED
		bulb.emission_energy_multiplier=4.
		a.nose.material_override=bulb
		a.nose.visible=false
		a.body.add_child(a.nose)
		add_child(a.body)
		pool.append(a)
func retire(a:Civil)->void:
	a.body.collision_layer=0
	a.body.freeze=true
	a.alive=false
	a.body.visible=false
	a.body.position=Vector3(0,-900,0)
func clear()->void:
	for a in pool:retire(a)
	initial=true
func spawn(a:Civil,player,near:Vector2i,cam:Camera3D)->bool:
	for attempt in 9:
		var id:=near.x
		var j:=near.y
		if not initial and rng.randf()<.37:
			var cells:Array=net.bins.get(net.grid(player.position)+Vector2i(rng.randi_range(-4,4),rng.randi_range(-4,4)),[])
			if cells.is_empty():continue
			var pt:Vector2i=cells[rng.randi_range(0,cells.size()-1)]
			id=pt.x
			j=pt.y
		else:
			var gap:=rng.randi_range(12,96) if initial else rng.randi_range(54,105)
			if initial and active==0:gap=14
			j=net.idx(id,j+gap*(1 if rng.randf()>.4 or active==0 else -1))
		var r:Dictionary=net.roads[id]
		if j<4 or j>r.pos.size()-6:continue
		var point:Vector3=r.pos[j]
		var dist:float=point.distance_to(player.position)
		if dist<44 or dist>446 or (not initial and dist<338 and cam.is_position_in_frustum(point)):continue
		var free:=true
		for b in pool:
			if b.alive and b.body.position.distance_to(point)<28:free=false;break
		if not free:continue
		a.alive=true
		a.type=rng.randi_range(0,5)
		if a.type==4 and (net.region(point)!=0 or r.limit>118):a.type=5
		if r.surface>0 and a.type in [2,3]:a.type=5
		a.view.mesh=land.get_asset(tags[a.type])
		var size:Vector3=dims[a.type]
		a.shape.shape.size=size
		a.shape.position=Vector3.UP*(size.y*.51+.1)
		a.brake.position=Vector3(0,.874,size.z*.51)
		a.nose.position=Vector3(0,.78 if a.type in [0,5] else .937,-size.z*.512)
		a.nose.scale.x=size.x*.51
		a.road=id
		a.dir=-1 if rng.randf()<.5 or active==0 else 1
		a.step=j
		a.lane=r.width*.49*a.dir
		a.goal=net.pose(id,j,a.lane,a.dir,.028)
		a.body.transform=a.goal
		a.body.visible=true
		a.body.freeze=true
		a.body.mass=900.+size.z*size.y*128
		a.body.linear_velocity=Vector3.ZERO
		a.body.angular_velocity=Vector3.ZERO
		a.body.reset_physics_interpolation()
		a.desired=rng.randf_range(.74,.98)
		a.speed=r.limit*.192
		a.signal_cd=0.
		a.accident=0.
		a.approach=0.
		a.turn_cd=0.
		a.overtake=0.
		a.blocked=0.
		return true
	return false

func update(dt:float,car,pair:Vector2i,cam:Camera3D,dark:bool)->void:
	age+=dt
	last_spawn-=dt
	honk=maxf(honk-dt,0.)
	var region:int=net.region(car.position)
	var budget:=ceili(density*[26,16,18,24][region]*(.54 if dark else 1.))
	active=0
	for a in pool:
		if not a.alive:continue
		if active>=budget or a.body.position.distance_squared_to(car.position)>510*510:
			retire(a)
			continue
		active+=1
		a.nose.visible=dark or a.signal_cd>4.66
		run(a,car,dt)
	if active<budget and last_spawn<=0.:
		for a in pool:
			if not a.alive and spawn(a,car,pair,cam):
				active+=1
				if active>=budget or not initial:break
		last_spawn=.19
	initial=false

func run(a:Civil,car,dt:float)->void:
	var p:=a.body.position
	var close:bool=p.distance_squared_to(car.position)<54*54
	if a.accident>0:
		a.accident-=dt
		a.body.linear_velocity*=exp(-dt*1.42)
		a.body.angular_velocity*=exp(-dt*2.1)
		if a.accident<=0:retire(a)
		return
	if close and a.body.get_contact_count()>0:
		honk=.49
		hits+=1
		a.accident=4.
		a.brake.visible=true
		a.body.linear_velocity+=car.linear_velocity*.22
		return
	var r:Dictionary=net.roads[a.road]
	var i:=int(a.step)
	var f:Vector3=net.heading(a.road,i)*a.dir
	var future:Vector3=net.heading(a.road,i+12*a.dir)*a.dir
	var target:float=r.limit*.27778*a.desired
	target/=1.+4.*(1.-clampf(f.dot(future),0,1))
	if a.type==4:target=minf(target,10.5)
	elif a.type==3 or a.type==2:target*=.81
	a.signal_cd=maxf(0,a.signal_cd-dt)
	a.turn_cd=maxf(0,a.turn_cd-dt)
	var merging:bool=r.nodes[i][7]>.17 and a.turn_cd==0
	if merging:target=minf(target,13.)
	var obstacle:=false
	var safe_pass:=true
	var player_delta:Vector3=car.position-p
	var gap:=f.dot(player_delta)
	if gap>0 and gap<maxf(14.,a.speed*a.speed/11.+12.) and player_delta.slide(f).length()<2.52:
		target=minf(target,maxf(0,minf((gap-7)*.57,sqrt(10.7*maxf(0,gap-8.)))))
		obstacle=true
		if gap<15 and a.signal_cd<=0:
			honk=.316
			a.signal_cd=5
	if car.position.distance_to(p)<47:safe_pass=false
	for b in pool:
		if not b.alive or a==b:continue
		var delta:Vector3=b.body.position-p
		if delta.length_squared()>9801:continue
		var along:=delta.dot(f)
		if along<0:continue
		if b.road==a.road and b.dir!=a.dir:safe_pass=false
		if delta.slide(f).length()<2.54:
			var safe:float=5.+(dims[a.type].z+dims[b.type].z)*.5
			if along<safe+maxf(7.,a.speed*a.speed/11.):
				target=minf(target,maxf(0.,(along-safe)*.78))
				obstacle=true
		if merging and b.road<a.road and delta.length_squared()<29*29:
			target=minf(target,maxf(0.,(along-9)*.65))
			a.approach+=dt
			if a.approach>2.8:a.turn_cd=2.5
	a.blocked=a.blocked+dt if obstacle else 0.
	if a.blocked>1.7 and safe_pass and not merging and r.width>7.1 and a.type in [0,5] and a.overtake<=0:a.overtake=3.1
	a.overtake=maxf(0,a.overtake-dt)
	var lane:float=r.width*.49*a.dir
	if a.overtake>0 and safe_pass:
		lane=-lane*.48
		target=r.limit*.263
	a.lane=move_toward(a.lane,lane,dt*3.9)
	a.brake.visible=target<a.speed-1.3 or a.speed<1.
	a.speed=move_toward(a.speed,target,dt*(7.4 if target<a.speed else 2.85))
	a.step+=a.speed*dt*.25*a.dir
	var end:int=r.pos.size()-1
	if a.road==0:a.step=fposmod(a.step,end)
	if a.step>=end or a.step<0:
		var exit_id:=end if a.step>=end else 0
		if r.links_i.has(exit_id):branch(a,r.links_i[exit_id],f)
		else:retire(a)
		return
	if int(a.step)!=i and r.links_i.has(int(a.step)) and a.turn_cd==0 and rng.randf()<.27:
		branch(a,r.links_i[int(a.step)],f)
		return
	var u:=int(a.step)
	var next:Transform3D=net.pose(a.road,u,a.lane,a.dir,.017).interpolate_with(net.pose(a.road,u+1,a.lane,a.dir,.017),a.step-u)
	a.goal=next
	if close:
		if a.body.freeze:
			a.body.freeze=false
			a.body.collision_layer=4
		a.body.linear_velocity=(next.origin-p).limit_length(maxf(7.,a.speed*1.25)*dt)/maxf(dt,.008)
		a.body.angular_velocity=Vector3.ZERO
		a.body.basis=a.body.basis.slerp(next.basis,clampf(dt*10.,0,1))
	else:
		a.body.freeze=true
		a.body.collision_layer=0
		a.body.transform=a.body.transform.interpolate_with(next,clampf(dt*22.,0,1))
func branch(a:Civil,to:Vector2i,dir:Vector3)->void:
	a.road=to.x
	a.step=to.y
	a.dir=1 if dir.dot(net.heading(to.x,to.y))>0 else -1
	if to.y<3:a.dir=1
	if to.y>net.roads[to.x].pos.size()-4:a.dir=-1
	a.turn_cd=4.
	a.speed=minf(a.speed,9.)
	a.approach=0.
	turns+=1
