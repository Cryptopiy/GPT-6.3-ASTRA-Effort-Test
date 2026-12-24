extends RefCounted
# Local +X points right and -Z points toward the nose. Each row in the
# condition map has a left and a right cell. Index 6 stores chassis fatigue.
const CLEAN := [0.,0.,0.,0.,0.,0.,0.]
const CORNERS := {"FL":0, "FR":1, "RL":4, "RR":5}
const AREAS := ["Переднее левое крыло","Переднее правое крыло","Левый борт","Правый борт","Заднее левое крыло","Заднее правое крыло"]
var state:=PackedFloat32Array(CLEAN)
var total:float:
	get: return state[6]
var dead:bool:
	get: return total>=1.
var cooldown:=0.
var pending:=false
var nodes:Dictionary={}
var originals:Dictionary={}
var missing:Dictionary={}
var last_zone:=0
var last_text:=""
var flash:=0.
var crashed:=0.
var last_power:=0.
var effects
var width:=1.
var length:=2.
var belt:=1.
var lean:=0.
var sag:=0.
var toe:=0.
var front:=0.
var rear:=0.
var axle:=0.
var tilt:=0.
var detail:=0.
var last_side:=-1.
func attach(car):
	clear_transients()
	nodes.clear()
	originals.clear()
	missing.clear()
	width=car.spec.width*.5
	length=car.spec.length*.5
	belt=car.spec.belt
	if not effects:
		effects=preload("res://code/crash_fx.gd").new()
		effects.top_level=true
		car.add_child(effects)
	for m in car.visual.get_children():
		var k:String=m.name.get_slice("_",0)
		if k=="Wheel":k+=m.name.get_slice("_",1)
		nodes[k]=m
		originals[k]=m.mesh
	last_zone=car.cfg.get("zone",0)
	last_side=car.cfg.get("side",-1.)
	set_state(car,car.cfg.get("wear",PackedFloat32Array(CLEAN)))
	if dead:
		car.speed=0.
		car.lateral=0.
		car.rpm=0.
	refresh(car)
func clear_transients():
	if effects:effects.clear_fx()
	cooldown=0.
	flash=0.
	crashed=0.
	pending=false
	last_power=0.
func set_state(car,s:PackedFloat32Array):
	state=s.duplicate()
	car.cfg.wear=state.duplicate()
	car.cfg.zone=last_zone
	car.cfg.side=last_side
	front=maxf(state[0],state[1])
	rear=maxf(state[4],state[5])
	axle=maxf(maxf(front,rear),maxf(state[2],state[3])*.76)
	# Losing a wheel drops the chassis toward its hub and pulls the steering.
	toe=(state[0]-state[1]+(state[2]-state[3])*.55)*.038
	lean=(state[0]-state[1]+state[4]-state[5])*.046
	sag=.035*axle+.064*smoothstep(.68,1.,axle)+(.066 if dead else 0.)
	tilt=(rear-front)*.045
	if dead:
		lean+=.062
		tilt-=.044
	detail=smoothstep(.5,1.,total)
func restore(car,s:PackedFloat32Array,zone:int,side:float):
	if state==s:return
	last_zone=zone
	last_side=side
	clear_transients()
	set_state(car,s)
	refresh(car)
func repair(car):
	clear_transients()
	set_state(car,PackedFloat32Array(CLEAN))
	refresh(car)
func tick(dt:float):
	cooldown=maxf(0.,cooldown-dt)
	flash=maxf(0.,flash-dt)
	if dead:crashed+=dt
func hit(car,strength:float,toward:Vector3):
	if dead or strength<=3.8 or (cooldown>0 and strength<maxf(last_power*1.8,47.8)):return
	if effects:effects.incoming=car.forward*car.speed+car.right*car.lateral
	# 'toward' is the world-space vector from the chassis to contact.
	var x:=toward.dot(car.right)
	var f:=toward.dot(car.forward)
	var row:=0 if f>=0 else 4
	var side:=0 if x<0 else 1
	var load:=clampf((strength-3.8)/44.,0.,1.)
	var severity:=.40*load+.60*load*load
	var crush:=.075+load*1.32
	var direct:=absf(f)>absf(x)*1.08
	last_side=signf(x) if absf(x)>.08 else -1.
	if direct:
		var off:=clampf(absf(x)/maxf(.001,absf(f)) * 2.25,0.,1.)
		last_zone=row+side
		add(last_zone,crush)
		add(row+1-side,crush*(.94-.80*off))
		add(2+side,crush*off*.36)
		if off<.14:last_side=-1.
	else:
		last_zone=2+side
		add(last_zone,crush*1.26)
		add(row+side,crush*(.28+.69*minf(1.,absf(f)/maxf(.01,absf(x)))))
		add(4-row+side,crush*.18)
	state[6]=minf(1.,state[6]+severity)
	if dead:
		# Final collapse shears the mountings even away from the contact.
		for j in 6:state[j]=maxf(state[j],.60 if j in [2,3] else .69)
		state[last_zone]=1.
		if last_zone in [2,3]:state[side]=1.
		car.rpm=0.
		car.drive_load=0.
		car.wheelspin=0.
		car.launch=0.
		car.gear=1
	set_state(car,state)
	last_power=strength
	flash=3.25
	cooldown=.17
	last_text=AREAS[last_zone]
	pending=true
func add(i:int,amount:float):
	state[i]=minf(1.,state[i]+amount)
func wheel_damage(i:int)->float:
	return clampf(state[i]+state[2+i%2]*.26,0.,1.)
func broken(k:String)->bool:
	match k:
		"LampFL","LampFR","LampRL","LampRR":return state[CORNERS[k.right(2)]]>=.31
		"WheelFL","WheelFR","WheelRL","WheelRR":return wheel_damage(CORNERS[k.right(2)])>=.965 and (total>=.52 or dead)
		"BumperF":return front>=.42
		"BumperR":return rear>=.42
		"GrilleF":return front>=.55
		"GrilleR":return rear>=.55
		"PanelF":return front>=.79 or dead
		"PanelR":return rear>=.79 or dead
		"Hood","StripeHood":return front>=.86 or dead
		"Plate":return rear>=.26
		"Wing","Spare":return rear>=.51
		"SillL":return state[2]>.55
		"SillR":return state[3]>.55
		"MirrorL":return state[2]>.21 or state[0]>.71
		"MirrorR":return state[3]>.21 or state[1]>.71
		"GlassFront":return front>.64 or dead
		"GlassBack":return rear>.62 or dead
		"GlassL":return state[2]>.4 or state[0]>.87 or state[4]>.87
		"GlassR":return state[3]>.4 or state[1]>.87 or state[5]>.87
	return false
func refresh(car):
	if nodes.is_empty():return
	var old=missing
	missing={}
	var caption:=""
	for k in nodes:
		var m:MeshInstance3D=nodes[k]
		var enabled:bool=not k.begins_with("Stripe") or bool(car.cfg.get("stripe",0))
		if broken(k):
			missing[k]=true
			if pending and not old.has(k) and enabled and k!="StripeHood":
				if k.begins_with("Glass"):
					effects.shatter(m.global_transform*m.get_aabb().get_center(),car)
					caption="Стекло разбито"
				else:
					effects.detach(m,car,k)
					if k.begins_with("Bumper"):caption="Сорван бампер"
					elif k.begins_with("Mirror"):caption="Сбито зеркало"
					elif k.begins_with("Lamp"):caption="Разбита фара" if k[4]=="F" else "Разбит фонарь"
					elif k=="Wing":caption="Оторвано антикрыло"
					elif k=="Hood":caption="Сорван капот"
					elif k.begins_with("Wheel"):caption="Оторвано колесо"
			m.hide()
			continue
		m.visible=enabled
		if k.begins_with("Wheel") or k.begins_with("Disc") or k=="Steering":continue
		# Always start from the pristine GLB. Rewind never accumulates distortion.
		var base:Mesh=originals[k]
		var replacements=[]
		for j in base.get_surface_count():replacements.append(m.get_surface_override_material(j))
		m.mesh=reshape(base) if total>0. else base
		for j in replacements.size():
			var mat=replacements[j]
			if mat is StandardMaterial3D:
				mat.vertex_color_use_as_albedo=total>0. or mat.vertex_color_is_srgb
			m.set_surface_override_material(j,mat)
	if pending:
		if caption!="":last_text=caption
		effects.burst(car,last_zone,last_power)
		pending=false
func deform(p:Vector3)->Vector3:
	var side:=clampf(.5+.57*p.x/width,0.,1.)
	var z:=absf(p.z)/length
	var edge:=absf(p.x)/width
	var r:=0 if p.z<0. else 4
	var end:=lerpf(state[r],state[r+1],side)
	var panel:=lerpf(state[2],state[3],side)
	var compression:=end*smoothstep(.30,1.09,z)
	var flank:=panel*(1.-smoothstep(.2,.84,z))*smoothstep(.14,.91,edge)
	var upper:=smoothstep(belt*.68,belt*1.23,p.y)
	var ridge:=sin(p.z*17.+p.x*3.)*.61+sin(p.z*9.7-p.y*7.)*.39
	var pressure:=compression+flank
	var delta:=Vector3.ZERO
	delta.z=-signf(p.z)*compression*length*(.326+.072*ridge+.054*detail)
	delta.x=-signf(p.x)*(flank*(.34+.10*ridge)+compression*edge*(.116+.085*ridge))
	# Accordion folds lift the hood edges, side doors cave in, roof crumples.
	delta.y=pressure*(.096*ridge+.078*sin(p.x*9.3+p.z*6.))
	delta.y+=compression*(.095+.17*sin(z*8.-4.))*smoothstep(belt*.34,belt*.78,p.y)
	delta.y-=upper*(detail*.23+panel*.15+end*.10*z)*(1.+.16*sin(p.x*7.+p.z*4.))
	delta.x+=upper*detail*(.09+.085*sin(p.z*5.))
	return p+delta
func reshape(base:Mesh)->ArrayMesh:
	var out:=ArrayMesh.new()
	for i in base.get_surface_count():
		var arrays:=base.surface_get_arrays(i)
		var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var colors:=PackedColorArray()
		colors.resize(points.size())
		for j in points.size():
			var p:=points[j]
			var q:=deform(p)
			var wear:=clampf(p.distance_to(q)*1.47+detail*.42,0.,1.)
			var tint:=1.-wear*(.71+.20*sin(p.y*29.+p.x*31.+p.z*18.))
			var original=arrays[Mesh.ARRAY_COLOR]
			colors[j]=Color(tint,tint,tint,1.)*(original[j] if original!=null else Color.WHITE)
			points[j]=q
		arrays[Mesh.ARRAY_VERTEX]=points
		arrays[Mesh.ARRAY_COLOR]=colors
		var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		if arrays[Mesh.ARRAY_INDEX]!=null:
			var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
			for j in range(0,indices.size(),3):
				var a:=indices[j]
				var b:=indices[j+1]
				var c:=indices[j+2]
				var n:=(points[c]-points[a]).cross(points[b]-points[a]).normalized()
				if n.length_squared()>.25:
					normals[a]=n
					normals[b]=n
					normals[c]=n
		arrays[Mesh.ARRAY_NORMAL]=normals
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		out.surface_set_material(i,base.surface_get_material(i))
	return out
func sync(car,inside:bool,dt:float):
	if pending:refresh(car)
	for k in ["GlassL","GlassR","GlassFront","GlassBack"]:
		if nodes.has(k):nodes[k].visible=not inside and not missing.has(k)
	for i in car.wheels.size():
		var m=car.wheels[i]
		var id:String=m.name.get_slice("_",1)
		var zone:int=CORNERS[id]
		var bend:=wheel_damage(zone)
		var wheel_slope:=signf(m.position.x)*smoothstep(.21,1.,bend)*.47
		# The hubs stay on the frame even if the wheel has been shed.
		var home:Vector3=m.get_meta("home")
		var offset:=deform(home)-home if total>0. else Vector3.ZERO
		var drop:=clampf(-car.roll*home.x+car.rebound*.004,-.052,.05)
		var sink:=sag+tilt*home.z-lean*home.x
		offset.y=drop+sink*(.91 if m.visible else .11)
		offset.z*=.93
		m.position=home+offset
		m.rotation=Vector3(car.spin+(sin(car.spin)*bend*.045),car.steer if id[0]=="F" else 0.,wheel_slope)
		var disc=nodes["Disc"+id]
		disc.position=offset
		if not m.visible:disc.position.x-=signf(home.x)*.185
	if not car.locked:effects.step(dt,car)
