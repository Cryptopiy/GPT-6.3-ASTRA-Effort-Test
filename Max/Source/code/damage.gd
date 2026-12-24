extends RefCounted
# Damage is measured in points. The zones are front, rear, driver, passenger and roof.
const FRONT:=0
const REAR:=1
const LEFT:=2
const RIGHT:=3
const ROOF:=4
const NORMALS:=[Vector3.FORWARD,Vector3.BACK,Vector3.LEFT,Vector3.RIGHT,Vector3.UP]
const PAINTED:=["Body","Bonnet","Bumper_Front","Bumper_Back","Mirror_L","Mirror_R","WingTips","Door_L","Door_R"]
const SECTIONS:=[
	["Bumper_Front","Apron_Front"],["Bumper_Back","Apron_Back"],["Mirror_L","Stalk_L"],["Mirror_R","Stalk_R"],
	["Bonnet","Stripe"],["Wing","WingTips"],["Door_L","Handle_L"],["Door_R","Handle_R"]]
const GLASS:=["Windshield","Glass","Window_L","Window_R"]
const CRACK:=["Crack_Front","Crack_Back","Crack_L","Crack_R"]
const SIGNS:=["ПЕРЕД","КОРМА","ЛЕВЫЙ БОРТ","ПРАВЫЙ БОРТ","КРЫША"]
const MAX_DEBRIS:=16
var car:RigidBody3D
var total:=0.
var zones:=PackedFloat32Array([0,0,0,0,0])
var points:=PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
var last_zone:=0
var last_delta:=0.
var elapsed:=99.
var mesh:Dictionary
var rest:Dictionary={}
var lost:Dictionary={}
var pieces:Array=[]
var dirty:=false
var in_cockpit:=false
var serial:=0
var recorded:Array=[]
var incoming:=Vector3.ZERO
var point:=Vector3.ZERO
var flying:=0
var shock:=0.
var grace:=0
var spec:Dictionary
var label:=""
var detached:Node3D
var rolling_parts:=[]
var panels:=[]

func setup(host:RigidBody3D)->void:
	car=host
	if not detached:
		detached=Node3D.new()
		detached.name="CrashFragments"
		detached.top_level=true
		car.add_child(detached)
	mesh=car.mesh
	spec=car.spec
	rest.clear()
	panels.clear()
	rolling_parts.clear()
	for key:String in mesh:
		var elem:MeshInstance3D=mesh[key]
		if key=="Steering":continue
		if key.begins_with("Wheel_") or key.begins_with("Sport_") or key.begins_with("Rim_") or key.begins_with("Disc_"):
			rolling_parts.append(key)
			continue
		panels.append(elem)
		rest[key]=elem.mesh
		if key in GLASS or key in PAINTED or key.begins_with("Crack_"):
			elem.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
		if key.begins_with("Crack_"):
			elem.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			elem.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func clear_pieces()->void:
	for piece in pieces:
		piece[0].queue_free()
	pieces.clear()

func repair()->void:
	clear_pieces()
	serial+=1
	dirty=false
	total=0
	elapsed=99
	last_delta=0
	zones.fill(0)
	points.fill(Vector3.ZERO)
	lost.clear()
	grace=2
	set_friction(false)
	shock=0.
	car.impact=0.
	recorded=[]
	for k in rest:mesh[k].mesh=rest[k]
	refresh()

func set_friction(locked:bool)->void:
	car.physics_material_override.friction=.86 if locked else .29

# Copy mutable zone buffers once per impact. The timeline can reuse that immutable state.
func snapshot()->Array:
	if recorded.is_empty() or recorded[0]!=serial:
		recorded=[serial,total,zones.duplicate(),points.duplicate(),last_zone]
	return recorded

func restore(state:Array)->void:
	if state[0]==serial:return
	clear_pieces()
	serial=state[0]
	total=state[1]
	recorded=state
	zones=state[2].duplicate()
	points=state[3].duplicate()
	last_zone=state[4]
	dirty=false
	car.rpm=0. if total>=100. else 930.
	elapsed=99.
	set_friction(total>=100)
	rebuild(false)

func capture(st:PhysicsDirectBodyState3D,previous:Vector3,now:Vector3)->void:
	elapsed+=st.step
	if grace>0:
		grace-=1
		return
	if total>=100:return
	var impulse:=now-previous
	var bump:=impulse.length()
	# Movement of the suspension and normal braking are much weaker than a crash.
	if bump<3.05 or elapsed<.115:return
	var inv:=st.transform.basis.transposed()
	var outward:=-(inv*impulse)/bump
	var side:=FRONT
	if absf(outward.x)>absf(outward.z):side=LEFT if outward.x<0 else RIGHT
	elif outward.z>0:side=REAR
	if absf(outward.y)>maxf(absf(outward.x),absf(outward.z)):
		if outward.y>0:side=ROOF
		else:
			# Ignore wheel touchdowns. Hard underbody impacts can still crumple an end.
			bump=(bump-6.5)*.68
			if bump<3.05:return
			side=FRONT if car.fwd>=0 else REAR
	var width:float=spec.width*.5
	var half:float=spec.length*.5
	var local:Vector3=Vector3(outward.x*width,spec.belt*.68,outward.z*half)
	var contact:=Vector3.ZERO
	var count:=0
	for i in st.get_contact_count():
		var pos:=inv*(st.get_contact_local_position(i)-st.transform.origin)
		if pos.length_squared()>24.0 or pos.dot(NORMALS[side])<.18:continue
		contact+=pos
		count+=1
	if count>0:local=contact/count
	local=local.clamp(Vector3(-width,.12,-half),Vector3(width,spec.height,half))
	if side<2:local.z=half*NORMALS[side].z
	elif side<4:local.x=width*NORMALS[side].x
	else:local.y=spec.height
	# Loss of normal speed dominates. Grazing contacts do far less harm than a head-on stop.
	var points_lost:float=clampf((bump-2.7)*(1.41+.011*bump),1.,100.)
	if side in [LEFT,RIGHT]:points_lost*=1.17
	if side==ROOF:points_lost*=1.27
	incoming=previous
	strike(side,local,points_lost)

func strike(side:int,local:Vector3,amount:float)->void:
	if total>=100. or amount<=0.:return
	last_delta=minf(100.-total,amount)
	total=minf(100.,total+last_delta)
	last_zone=side
	# Keep a weighted crush centre when the same side is hit again.
	points[side]=points[side].lerp(local,last_delta/(zones[side]+last_delta))
	zones[side]+=last_delta
	point=local
	serial+=1
	elapsed=0.
	shock=clampf(.12+amount/54.,.23,1.)
	car.impact=shock
	dirty=true

func tick(dt:float)->void:
	for n in range(pieces.size()-1,-1,-1):
		var item:Array=pieces[n]
		item[1]-=dt
		var body:RigidBody3D=item[0]
		if item[1]<=0. or body.position.distance_squared_to(car.position)>270.0*270.0:
			body.queue_free()
			pieces.remove_at(n)
		elif item[1]<.58:
			for obj in body.get_children():
				if obj is MeshInstance3D:obj.transparency=1.-item[1]/.58
	if not dirty:return
	dirty=false
	rebuild(true)
	set_friction(total>=100)
	car.crashed.emit(point,shock,total>=100.,flying)

func paint(m:StandardMaterial3D)->void:
	for k in PAINTED:
		if mesh.has(k):mesh[k].material_override=m
	refresh()

func refresh()->void:
	var broken:=total>=100.
	var seen:Dictionary={}
	for k in rest:seen[k]=true
	seen.Stripe=car.setup.band
	seen.RoofStripe=car.setup.band
	var f:float=zones[FRONT]
	var r:float=zones[REAR]
	var left:float=zones[LEFT]
	var right:float=zones[RIGHT]
	var roof:float=zones[ROOF]
	var states:=[f>=19,r>=19,left>=8 or f>=51,right>=8 or f>=51,f>=39 or total>=90,r>=26 or total>=79,left>=31,right>=31]
	for i in states.size():
		if states[i] or broken:
			for k in SECTIONS[i]:seen[k]=false
	for i in 4:
		var stress:float=maxf(zones[i],total*.27)+roof*.5
		var gone:bool=broken or stress>=(49. if i<2 else 30.) or total>89
		seen[GLASS[i]]=not gone
		seen[CRACK[i]]=not gone and stress>=13.5
	seen.Lights_Front=f<28. and not broken
	seen.Lights_Rear=r<28. and not broken
	seen.Lights_Reverse=r<19. and not broken
	for key in rolling_parts:
		seen[key]=not broken
		if key.begins_with("Rim_"):seen[key]=not broken and int(car.setup.rim)==0
		if key.begins_with("Sport_"):seen[key]=not broken and int(car.setup.rim)==1
	seen.Steering=not broken
	lost.clear()
	for k in mesh:
		if not seen.get(k,true):lost[k]=true
		mesh[k].visible=not lost.has(k) and not (in_cockpit and k in GLASS)

func cockpit(on:bool)->void:
	if on==in_cockpit:return
	in_cockpit=on
	for k in GLASS:
		if mesh.has(k):mesh[k].visible=not on and not lost.has(k)

func rebuild(eject:bool)->void:
	var old:=lost.duplicate()
	refresh()
	flying=0
	label=SIGNS[last_zone]
	if eject:
		for group in SECTIONS:
			if not mesh.has(group[0]) or old.has(group[0]) or not lost.has(group[0]):continue
			scatter(group,old,false)
			if group[0]=="Bonnet":label="КАПОТ СОРВАН"
			if group[0].begins_with("Door_"):label="ДВЕРЬ СОРВАНА"
			if group[0].begins_with("Bumper_"):label="БАМПЕР СОРВАН"
			if group[0]=="Wing":label="АНТИКРЫЛО СОРВАНО"
		if total>=100.:
			for tag in car.corners:
				scatter(["Wheel_"+tag,"Rim_"+tag,"Disc_"+tag,"Sport_"+tag],old,true)
	for k in rest:
		var node:MeshInstance3D=mesh[k]
		if total==0. or lost.has(k):
			node.mesh=rest[k]
		else:
			node.mesh=deform(rest[k])

# All pieces of a panel share a rigid body and rotate about its actual centre, not the car origin.
func scatter(group:Array,old:Dictionary,wheel:bool)->void:
	var base:MeshInstance3D=mesh[group[0]]
	var bounds:AABB=base.transform*base.get_aabb()
	var objects:=[]
	for k in group:
		if old.has(k) or not mesh.has(k):continue
		var original:MeshInstance3D=mesh[k]
		bounds=bounds.merge(original.transform*original.get_aabb())
		objects.append(original)
	var middle:=bounds.get_center()
	var body:=RigidBody3D.new()
	body.collision_layer=0
	body.collision_mask=1
	body.continuous_cd=true
	body.mass=17. if wheel else clampf(bounds.size.length()*4.,.85,15.)
	body.angular_damp=.22
	body.physics_material_override=PhysicsMaterial.new()
	body.physics_material_override.bounce=.39 if wheel else .23
	body.physics_material_override.friction=.71
	var shape:=CollisionShape3D.new()
	if wheel:
		var cylinder:=CylinderShape3D.new()
		cylinder.height=bounds.size.x
		cylinder.radius=spec.radius
		shape.shape=cylinder
		shape.rotation.z=PI*.5
	else:
		var box:=BoxShape3D.new()
		box.size=(bounds.size*.86).max(Vector3.ONE*.057)
		shape.shape=box
	body.add_child(shape)
	for original in objects:
		var elem:=MeshInstance3D.new()
		elem.mesh=original.mesh
		elem.material_override=original.material_override.duplicate()
		elem.transform=original.transform
		elem.position-=middle
		body.add_child(elem)
	var spin:=Vector3(randf_range(-1.,1.),randf_range(-1.,1.),randf_range(-1.,1.)).normalized()
	var vector:=Vector3(middle.x,.05,middle.z*.43).normalized()
	if group[0]=="Bonnet":vector=Vector3(.38,1.,.82)
	var outward:Vector3=car.basis*vector
	var v:=incoming.limit_length(46.)*.175+car.linear_velocity*.45
	var up:=Vector3.UP*(2.4+shock*3.6+randf_range(-.7,1.6))
	# Eject on the car side of the contact plane. An apron spawned inside a wall would stick.
	var direction:Vector3=NORMALS[last_zone]
	var plane:Vector3=car.basis*direction
	var extent:=bounds.size.dot(direction.abs())*.5
	var shift:=maxf(0.,(middle-point).dot(direction)+extent+.37)
	var location:Vector3=car.global_transform*middle+outward*.12+Vector3.UP*.12-plane*shift
	body.transform=Transform3D(car.basis,location)
	var kick:Vector3=v+up+outward*(2.9+shock*3.3)
	kick-=plane*(maxf(0.,kick.dot(plane))+shock*2.6)
	body.linear_velocity=kick
	body.angular_velocity=spin*(5.+shock*8.)
	if wheel:body.angular_velocity+=car.basis.x*11.
	detached.add_child(body)
	body.reset_physics_interpolation()
	if pieces.size()>=MAX_DEBRIS:pieces.pop_front()[0].queue_free()
	pieces.append([body,8.+randf_range(0.,1.5)])
	flying+=1

# Generate one private dented mesh on impact only. Rebuild from the immutable Blender export.
func deform(source:Mesh)->Mesh:
	var a:=source.surface_get_arrays(0)
	var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var colours:PackedColorArray=a[Mesh.ARRAY_COLOR]
	var touched:=false
	var half:float=spec.length*.5
	var wide:float=spec.width*.5
	var belt:float=spec.belt
	var collapse:=smoothstep(69.,100.,total)
	var crushing:=total>=100.
	var factors:=[]
	for side in 5:
		if zones[side]<=0.:continue
		factors.append([side,points[side],minf(1.,pow(zones[side]/75.,.77))])
	for i in vertices.size():
		var p:=vertices[i]
		var q:=p
		var stain:=0.
		for h in factors:
			var side:int=h[0]
			var centre:Vector3=h[1]
			var amount:float=h[2]
			var inward:Vector3=-NORMALS[side]
			var depth:float=(p-centre).dot(inward)
			var reach:=.57+amount*.94
			if side>=2:reach*=.74
			if depth>=reach:continue
			var transverse:float=p.x-centre.x if side<2 else p.z-centre.z
			var across:=absf(transverse)/(1.51 if side<2 else 1.62)
			var spread:=1.-.73*smoothstep(.07,1.04,across)
			var near:=1.-smoothstep(-.09,reach,depth)
			var force:=amount*near*spread
			var fold:=sin(14.*depth+3.6*transverse+1.4*p.y)*cos(8.2*transverse-p.y*3.)
			if side<2:
				q+=inward*(minf(.48,half*.204)*force*(1.+fold*.21))
				q.y+=force*(.12+fold*.235)*smoothstep(.12,belt,p.y)
				q.x+=force*.092*sin(p.z*8.2+p.y*5.3)
			elif side<4:
				q+=inward*force*(wide*.34+.09*fold)
				q.y+=force*.128*fold
				q.z+=force*.094*sin(p.x*9.7+p.y*4.)
			else:
				q.y-=force*.32
			stain=maxf(stain,force)
		if collapse>0.:
			q.x*=1.-collapse*(.054+.054*sin(p.z*6.))
			q.z*=1.-collapse*.14*smoothstep(.24,1.,absf(p.z)/half)
			q.y-=collapse*(maxf(p.y-belt*.85,0.)*.62+.082*cos(p.z*5.+p.x*2.8))
			if crushing:q.y+=.06*sin(7.4*p.z+3.6*p.x)
		if collapse==0. and stain<.001:continue
		touched=true
		vertices[i]=q
		if colours.size()>i:
			var charred:float=clampf(stain*(.91+.4*sin(p.x*37.+p.z*22.))+collapse*.63,0.,.97)
			colours[i]=colours[i].lerp(Color(.055,.05,.047,colours[i].a),charred)
	if not touched:return source
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_COLOR]=colours
	# Recompute lighting across the folds with the original UV and hard-edge splits.
	var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	if ix.size()>0:
		var normals:=PackedVector3Array()
		normals.resize(vertices.size())
		for j in range(0,ix.size(),3):
			var u:=ix[j]
			var v:=ix[j+1]
			var w:=ix[j+2]
			var n:=(vertices[w]-vertices[u]).cross(vertices[v]-vertices[u])
			normals[u]+=n
			normals[v]+=n
			normals[w]+=n
		for j in normals.size():
			normals[j]=normals[j].normalized() if normals[j].length_squared()>1e-18 else a[Mesh.ARRAY_NORMAL][j]
		a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_TANGENT]=null
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return result
