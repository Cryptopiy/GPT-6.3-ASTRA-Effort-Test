extends Node3D
const BOOK=preload("res://data/festival.tres")
const TYPES={"trap":"РАДАР","zone":"СКОРОСТЬ","drift":"ДРИФТ","jump":"ПРЫЖОК","race":"СПРИНТ","trial":"НА ВРЕМЯ","board":"ЩИТ","photo":"ФОТО","find":"НАХОДКА","cross":"КРОСС"}
const SYMBOL={"trap":"V","zone":"»","drift":"D","jump":"J","race":"R","trial":"T","board":"+","photo":"P","find":"?","cross":"X"}
signal notice(title:String, detail:String, record:bool)
var w:Node
var v:RigidBody3D
var traffic:Node
var events:Array[Dictionary]=[]
var active:=-1
var route:=PackedVector3Array()
var gates:=PackedInt32Array()
var marker:Node3D
var gate:=0
var progress:=0
var score:=0.
var time:=0.
var length:=0.
var launch:=Vector3.ZERO
var jumping:=false
var airborne:=false
var best:Dictionary={}
var credits:=0
var cooldown:=0.
var nearby:=-1
var balloons:Array[Node3D]=[]
var timer:=0.
var source:={}
var fabrics:={}
const TINTS={"RW_White":"d2cabc","RW_Pool":"1e7881","RW_Signal":"d4db57","RW_Carbon":"262a32","RW_Gold":"cb7724","RW_Flare":"a93937","RW_Rail":"575451"}

func _finish(mesh:MeshInstance3D,canvas:bool) -> void:
	for slot in mesh.mesh.get_surface_count():
		var old:=mesh.mesh.surface_get_material(slot)
		if not old or not old.resource_name in TINTS:continue
		var key:=old.resource_name+str(canvas)
		if not fabrics.has(key):
			var mat:=StandardMaterial3D.new()
			mat.albedo_color=Color(TINTS[old.resource_name])
			mat.metallic=.05 if canvas else .31
			mat.roughness=.79 if canvas else .42
			mat.normal_enabled=true
			mat.normal_scale=.17 if canvas else .08
			mat.normal_texture=preload("res://assets/surfaces/worn_asphalt_n.jpg")
			mat.uv1_scale=Vector3.ONE*.43
			if old.resource_name in ["RW_Signal","RW_White","RW_Flare","RW_Pool"]:
				mat.emission_enabled=true
				mat.emission=mat.albedo_color
				mat.emission_energy_multiplier=.038 if canvas else .125
			fabrics[key]=mat
		mesh.set_surface_override_material(slot,fabrics[key])
var key_name:=""
var prize_count:=0

func asset(id:String,t:Transform3D,cut:float=400.) -> Node3D:
	if not source.has(id):
		source[id]=load("res://assets/imported/props/"+id+".glb")
	var a:Node3D=source[id].instantiate()
	add_child(a)
	a.transform=t
	for mesh:MeshInstance3D in a.find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_end=cut
		_finish(mesh,id in ["canopy","pavilion","wave","flag","orb0","orb1","flare"])
		if cut>800:
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return a

func roadside(road, i:int, shift:=0.) -> Transform3D:
	var pts:PackedVector3Array=road.points
	var f:Vector3=pts[mini(pts.size()-1,i+1)]-pts[maxi(0,i-1)]
	var axis:Vector3=road.side[i].normalized()
	return Transform3D(Basis.looking_at(f,axis.cross(f).normalized()),pts[i]+axis*shift)

func flag_pair(t:Transform3D,width:float,style:String) -> Node3D:
	var pair:=Node3D.new()
	add_child(pair)
	pair.transform=t
	for s in [-1.,1.]:
		var flag:=asset(style,Transform3D.IDENTITY)
		flag.reparent(pair,false)
		flag.position=Vector3(width*.5*s,-.18,0.)
		if s<0: flag.rotation.y=PI
	return pair

func setup(world:Node, car:RigidBody3D, pool:Node) -> void:
	w=world
	v=car
	traffic=pool
	var road=w.roads[0]
	asset("arch",roadside(road,9))
	for i in range(1,36,4):
		for s in [-1,1]:
			asset("wave" if i%3 else "flag",roadside(road,i,s*8.9))
	for i in range(2,21,3):
		for s in [-1,1]:
			var tr:=roadside(road,i,s*17.)
			tr.origin.y=w.height_at(tr.origin.x,tr.origin.z)-.28
			tr.basis=tr.basis.rotated(Vector3.UP,PI*.5*s)
			asset("canopy" if i%2 else "pavilion",tr)
	for i in 11:
		var tr:=roadside(road,(i*641+45)%road.points.size(),(-1 if i%2 else 1)*randf_range(61,160))
		tr.origin.y+=70+(i*37)%118
		balloons.append(asset("orb%d"%(i%2),tr,1800))
	for spec in BOOK.challenges:
		var e:Dictionary=spec.duplicate()
		var r=w.roads[e.road]
		var start:int=mini(r.km.bsearch(e.start),r.km.size()-2)
		e.i=start
		var tr:=roadside(r,start)
		e.id=str(events.size())
		e.node=null
		if e.kind=="jump":
			var ramp:=asset("ramp",tr)
			var body:=StaticBody3D.new()
			ramp.add_child(body)
			var col:=CollisionShape3D.new()
			col.shape=BoxShape3D.new()
			col.shape.size=Vector3(8,.37,12.37)
			col.position=Vector3(0,1.31,0)
			col.rotation.x=atan(.25)
			body.add_child(col)
		if e.kind in ["board","find"]:
			tr=roadside(r,start,r.width*.5+1.75)
			tr.origin.y=w.height_at(tr.origin.x,tr.origin.z)
			if e.kind=="board":
				e.node=asset("prize",tr)
			else:
				e.node=load("res://assets/imported/cars/9.glb").instantiate()
				add_child(e.node)
				e.node.transform=tr
			e.node.visible=not best.has(e.id)
		elif e.kind=="photo":
			asset("wave",roadside(r,start,r.width*.5+1))
		else:
			flag_pair(tr,r.width+1,"flare" if e.kind in ["drift","jump"] else "wave" if e.kind in ["zone","trap"] else "flag")
		e.pos=tr.origin
		e.tr=tr
		events.append(e)
	marker=flag_pair(Transform3D.IDENTITY,14,"flag")
	marker.visible=false

func cancel() -> void:
	if active!=-1:traffic.stop_race()
	active=-1
	route.clear()
	marker.visible=false
	jumping=false
	cooldown=.8

func _begin(i:int) -> void:
	var e=events[i]
	active=i
	time=0.
	score=0.
	progress=0
	key_name=e.label
	if e.kind=="trap":
		finish(v.speed)
		return
	if e.kind in ["board","photo","find"]:
		if e.node!=null:e.node.hide()
		finish(1.)
		return
	if e.kind=="jump":
		jumping=true
		airborne=false
		launch=e.pos
	else:
		route.clear()
		gates.clear()
		var r=w.roads[e.road]
		var pts:PackedVector3Array=r.points
		length=0.
		var dist:=0.
		var interval:=265. if e.kind=="trial" else (205. if e.kind=="cross" else 114.)
		for k in range(e.i,pts.size()+e.i if e.length<0 else pts.size()):
			var j:int=k%(pts.size()-1) if e.length<0 else k
			var p:Vector3=pts[j]
			if e.kind=="cross":
				var side:float=sin(PI*(r.km[j]-e.start)/92.)*16.
				p+=r.side[j]*side
				if absf(side)>r.width*.5:p.y=w.height_at(p.x,p.z)
			if not route.is_empty(): length+=route[-1].distance_to(p)
			route.append(p)
			if length-dist>interval:
				dist=length
				gates.append(route.size()-1)
			if e.length>0 and length>=e.length:break
		if gates.size()>0 and gates[-1]>route.size()-7:gates.remove_at(gates.size()-1)
		gates.append(route.size()-1)
		gate=0
		_move_gate()
		if e.kind=="race":traffic.start_race(route)
	notice.emit(e.label,"СТАРТ   /   "+TYPES[e.kind],false)

func _move_gate() -> void:
	var j:=gates[gate]
	marker.transform=Transform3D(Basis.looking_at(route[j]-route[j-1]),route[j])
	marker.show()

func place() -> int:
	var rank:=1
	if active>=0 and events[active].kind=="race":
		for p in traffic.race_progress():
			if p>float(progress)/maxi(1,route.size()-1) or p>=1:rank+=1
	return rank

func result(e:Dictionary,value:float) -> String:
	match e.kind:
		"race","trial","cross":return "%02d:%05.2f" % [int(value/60.),fmod(value,60)]
		"jump":return "%.1f м"%value
		"drift":return "%d оч."%value
		"board","photo","find":return "Найдено"
	return "%.1f км/ч"%value

func finish(value:float) -> void:
	var e=events[active]
	var low:bool=e.kind in ["trial","race","cross"]
	var record:=not best.has(e.id) or (value<float(best[e.id]) if low else value>float(best[e.id]))
	if record:best[e.id]=value
	var amount:=500 if record else 100
	if e.kind=="drift" and value<=0.:amount=0
	credits+=amount
	var msg:=result(e,value)
	if e.kind=="race":msg+="   /   %d из 3"%place()
	if e.kind=="find":msg+="   /   F1 · Классика Mira"
	if record:msg+="   /   РЕКОРД"
	else:msg+="   /   Лучшее "+result(e,best[e.id])
	notice.emit(e.label,msg+"   +%d CR"%amount,record)
	cancel()
	cooldown=3.

func snap() -> void:
	if nearby!=-1 and events[nearby].kind=="photo" and not best.has(events[nearby].id):
		_begin(nearby)

func run(dt:float) -> void:
	timer+=dt
	cooldown-=dt
	for j in balloons.size():
		balloons[j].position.y+=cos(timer*.25+j)*dt*.85
	var pos:=v.global_position
	if active<0:
		nearby=-1
		var closest:=190.
		for i in events.size():
			var e=events[i]
			if e.kind in ["board","find","photo"] and best.has(e.id):continue
			var d:=pos.distance_to(e.pos)
			if d<closest:
				nearby=i
				closest=d
			if cooldown>0 or e.kind=="photo":continue
			if e.kind in ["board","find"]:
				if d<3.5:
					_begin(i)
					return
			elif d<9. and v.speed>8.:
				var local:Vector3=e.tr.affine_inverse()*pos
				if absf(local.z)<maxf(1.6,v.speed*dt/3.6) and absf(local.x)<float(w.roads[e.road].width)*.55+1. and (e.kind=="trap" or v.linear_velocity.dot(-e.tr.basis.z)>2.):
					_begin(i)
					return
		return
	time+=dt
	var item=events[active]
	if jumping:
		if not v.grounded and not airborne:
			launch=pos
			airborne=true
		if airborne and time>.33 and v.grounded and pos.distance_to(item.pos)>9.:
			finish(Vector2(launch.x,launch.z).distance_to(Vector2(pos.x,pos.z)))
		elif time>10.:cancel()
		return
	var best_d:=INF
	for k in range(maxi(0,progress-12),mini(progress+28,route.size())):
		var d:=pos.distance_squared_to(route[k])
		if d<best_d:
			best_d=d
			progress=k
	if best_d>80*80 or progress>gates[gate]+9 or time>1800.:
		notice.emit("Попытка завершена","Пропущены ворота",false)
		cancel()
		return
	if item.kind=="drift" and v.grounded and v.drift_angle>9. and v.drift_angle<82. and v.speed>28. and best_d<12.*12.:
		score+=v.speed*v.drift_angle*.011*dt
	if pos.distance_to(route[gates[gate]])<9.5:
		gate+=1
		if gate>=gates.size():
			finish(length/time*3.6 if item.kind=="zone" else (score if item.kind=="drift" else time))
		else:_move_gate()
