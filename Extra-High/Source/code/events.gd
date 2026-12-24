extends Node3D
const TYPES=["Радар","Скоростная зона","Дрифт","Прыжок","Шоссе","Круг на время","Ралли","Кросс-кантри","Жетон","Фототочка","Тайник"]
const COLORS=["ffd044","ffb638","ff6c36","ff425c","4de9eb","ffe14a","dda678","91d852","ffdc4e","df9bff","fc8dd4"]
const UNIT=[" км/ч"," км/ч"," очк."," м"," с"," с"," с"," с"," шт."," шт."," шт."]
var game
var r
var list:Array=[]
var active:Dictionary={}
var best:Dictionary={}
var credits:=25000
var gates:Array=[]
var index:=0
var time:=0.
var score:=0.
var start_jump:=Vector3.ZERO
var cooldown:Dictionary={}
var waypoint:=-1
var route:=PackedInt64Array()
var path_progress:=0
var refresh:=0.
var gps:=MeshInstance3D.new()
var next_gate:=MeshInstance3D.new()
var rival:=MeshInstance3D.new()
var rival_dist:=0.
var rival_time:=0.
var opponent_path:Array=[]
var current_photo:=""
var ribbon:=ImmediateMesh.new()
var tint:=StandardMaterial3D.new()
var gate_text:=Label3D.new()
var gps_enabled:=true
var near_title:=""
var near_dist:=0.
var elapsed:=0.
func begin(main):
	game=main
	r=game.road
	add_child(gps)
	add_child(next_gate)
	add_child(gate_text)
	add_child(rival)
	gps.mesh=ribbon
	tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.vertex_color_use_as_albedo=true
	tint.albedo_color=Color(1.,1.,1.,.9)
	tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.cull_mode=BaseMaterial3D.CULL_DISABLED
	next_gate.mesh=game.world.meshes.Gate
	gate_text.text="КОНТРОЛЬ"
	gate_text.pixel_size=.014
	gate_text.font_size=56
	gate_text.outline_size=13
	gate_text.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	rival.mesh=game.world.meshes.Comet
	next_gate.hide()
	gate_text.hide()
	rival.hide()
	var data=load("res://data/events.tres").values
	for row in data.list:
		var e={"type":int(row[0]),"title":row[1],"a":int(row[2]),"b":int(row[3])}
		var i=e.a
		e.pos=r.points[i]
		if e.type in [8,9,10]:
			e.pos+=r.sides[i]*(r.width(i)+2.45)
			e.pos.y=r.height(e.pos)
		var name="Gate"
		if e.type==3:
			name="Ramp"
			e.pos+=r.sides[i]*3
		if e.type==8:name="Token"
		if e.type==9:name="Banner"
		if e.type==10:name="Utility"
		var m=MeshInstance3D.new()
		m.mesh=game.world.meshes[name]
		m.position=e.pos
		m.rotation=Vector3(atan2(r.points[i+1].y-r.points[i-1].y,8),r.bearing(i),r.sides[i].y)
		m.visibility_range_end=500
		add_child(m)
		if e.type==10:
			m.mesh=null
			var found=load("res://assets/imported/Luna.glb").instantiate()
			m.add_child(found)
			for part in found.get_children():
				part.visibility_range_end=255
				for slot in part.mesh.get_surface_count():
					var base=part.mesh.surface_get_material(slot).duplicate()
					base.cull_mode=BaseMaterial3D.CULL_DISABLED
					if base.resource_name.begins_with("Paint"):base.albedo_color=Color("f72c83")
					part.set_surface_override_material(slot,base)
		e.node=m
		var title=Label3D.new()
		title.text=TYPES[e.type].to_upper()+"   /   "+e.title.to_upper()
		title.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		title.font_size=56
		title.outline_size=14
		title.pixel_size=.017
		title.modulate=Color(COLORS[e.type])
		title.position=Vector3.UP*(4. if e.type>=8 else 8.73)
		title.visibility_range_end=196
		m.add_child(title)
		if e.type in [8,10] and best.has(e.title):m.hide()
		list.append(e)
func navigate(dest:int):
	waypoint=dest
	refresh=0
	path_progress=0
	route.clear()
	ribbon.clear_surfaces()
	if dest>=0:
		route=r.route(r.nearest(game.car.xyz),dest)
		line()
func line():
	ribbon.clear_surfaces()
	if not gps_enabled or route.size()<2 or path_progress>=route.size()-2:return
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES,tint)
	for n in range(path_progress,mini(route.size()-1,path_progress+100)):
		var i=route[n]
		var j=route[n+1]
		var dir=signi(j-i)
		if abs(j-i)>1:continue
		var s=r.sides[i]
		var j2=route[mini(route.size()-1,n+7)]
		var curve=r.dirs[i].angle_to(r.dirs[j2])/28.
		var cap=sqrt(11.*game.car.grip/maxf(.001,curve))
		var required=maxf(0,(game.car.speed*game.car.speed-cap*cap)/21)
		var danger=game.assists.line and required>(n-path_progress)*4.0
		ribbon.surface_set_color(Color("ff4537") if danger else Color("39ffec"))
		var start=r.points[i]+s*dir*r.width(i)*.42+Vector3.UP*.154
		var v=(r.points[j]-r.points[i])
		var end=start+v*.81
		for p in [start-s*.105,start+s*.105,end+s*.105,start-s*.105,end+s*.105,end-s*.105]:
			ribbon.surface_add_vertex(p)
		if n%4==0:
			for p in [end-s*.61-v*.22,end+s*.61-v*.22,end+v*.13]:ribbon.surface_add_vertex(p)
	ribbon.surface_end()
func cancel():
	active={}
	next_gate.hide()
	gate_text.hide()
	rival.hide()
	gates.clear()
	navigate(-1)
func record(e:Dictionary,value:float):
	var lower=e.type in [4,5,6,7]
	var pb=not best.has(e.title) or (value<best[e.title] if lower else value>best[e.title])
	if pb:best[e.title]=value
	var award=1200 if pb else 250
	if e.type>=8:award=2500
	if e.type==10:
		game.setups[9].color="f72c83"
		game.setups[9].style=1
		game.select_car(9)
	var victory=e.type in [4,6] and (rival_time==0 or time<rival_time)
	if victory:award+=1600
	credits+=award
	var prefix="ПОБЕДА   " if victory else ("РЕКОРД   " if pb else "")
	game.notice(prefix+e.title+"   ·   "+("%.1f"%value)+UNIT[e.type]+"   +%d CR"%award,3.7)
	cooldown[e.title]=elapsed+6
	if e.type in [8,10]:e.node.hide()
	if active==e:cancel()
	game.save_state()
func gate_at(p:Vector3):
	next_gate.show()
	next_gate.position=p
	next_gate.rotation.y=r.bearing(r.nearest(p))
	gate_text.show()
	gate_text.position=p+Vector3.UP*8.5
	gate_text.text=("ФИНИШ" if index==gates.size()-1 else "ВОРОТА %d / %d"%[index+1,gates.size()])
	if active.type not in [7,3]:navigate(r.nearest(p))
func start(e:Dictionary):
	active=e
	time=0
	index=0
	score=0
	gates=[]
	opponent_path.clear()
	rival_dist=0
	rival_time=0
	if e.type==3:
		start_jump=game.car.xyz
		game.car.launch=clampf(game.car.speed*.29,4.2,22.)
	elif e.type==7:
		for p in [Vector3(308,0,487),Vector3(132,0,696),Vector3(-142,0,883),Vector3(-344,0,736),r.points[e.b]]:
			p.y=r.height(p)
			gates.append(p)
	elif e.type==5:
		for n in range(68,r.loop_end,68):
			gates.append(r.points[(e.a+n)%r.loop_end])
		gates.append(r.points[e.a])
	elif e.type in [1,2,4,6]:
		var step=32 if e.type in [4,6] else 46
		for n in range(e.a+step,e.b-10,step):gates.append(r.points[n])
		gates.append(r.points[e.b])
		if e.type in [4,6]:
			for i in range(e.a,e.b+1):
				opponent_path.append(r.points[i]-r.sides[i]*2.22+Vector3.UP*.06)
			rival.show()
	if not gates.is_empty():gate_at(gates[0])
	game.notice(TYPES[e.type].to_upper()+"   /   "+e.title)
func photo_taken():
	if current_photo!="":
		for e in list:
			if e.title==current_photo and not best.has(current_photo):record(e,1.)
func update(dt:float):
	elapsed+=dt
	var car=game.car
	var p=car.xyz
	var nearest=r.nearest(p)
	near_title=""
	near_dist=196
	current_photo=""
	if car.wreck.dead:
		if not active.is_empty():cancel()
		return
	for e in list:
		if not e.node.visible:continue
		var d=p.distance_to(e.pos)
		if d<near_dist:
			near_title=TYPES[e.type].to_upper()+"  /  "+e.title
			near_dist=d
		if e.type==9 and d<42:
			current_photo=e.title
			near_title="ФОТОТОЧКА   /   P   →   F12"
		if d>12 or cooldown.get(e.title,0)>elapsed:continue
		var u=(p-e.pos).dot(r.dirs[e.a])
		if e.type>=8:
			if e.type in [8,10] and d<3.74:record(e,1)
		elif e.type==0:
			if absf(u)<1.9 and car.speed_kph>4:record(e,car.speed_kph)
		elif active.is_empty() and car.speed>1 and car.forward.dot(r.dirs[e.a])>.34:
			if e.type==3:
				if u>3.73 and u<5.12 and abs(r.across(p,e.a)-3)<3.1:start(e)
			elif absf(u)<1.72 and d<8.3:start(e)
	if not active.is_empty():
		time+=dt
		var t=active.type
		if t==3:
			score=Vector2(p.x-start_jump.x,p.z-start_jump.z).length()
			if time>.29 and car.ground:record(active,score)
		else:
			if t==1:score=maxf(0,(nearest-active.a)*4*3.6/time)
			if t==2 and car.ground and car.speed_kph>25 and car.slip>.075:score+=car.slip*car.speed_kph*dt*7.8
			if t in [4,6] and rival_time==0.:
				rival_dist+=dt*(7.68 if t==4 else 6.1)*minf(1,(time+2)/4)
				var j=mini(int(rival_dist),opponent_path.size()-2)
				rival.position=opponent_path[j].lerp(opponent_path[j+1],fmod(rival_dist,1))
				rival.look_at(opponent_path[j+1]+r.dirs[active.a+j])
				if rival_dist>=opponent_path.size()-1:rival_time=time
			var dist=p.distance_to(gates[index])
			if dist<(18 if t==7 else 9.4):
				index+=1
				if index>=gates.size():record(active,time if t>=4 else score)
				else:gate_at(gates[index])
			elif dist>660 or (t in [1,2] and (r.first[nearest]!=r.first[active.a] or absf(r.across(p,nearest))>r.width(nearest)+7)):
				game.notice("Заезд прерван")
				cancel()
	if waypoint>=0:
		refresh-=dt
		if refresh<=0:
			refresh=.36
			if p.distance_to(r.points[waypoint])<11 and active.is_empty():
				navigate(-1)
				game.notice("Вы на месте")
			elif not route.is_empty():
				var d=INF
				for i in range(path_progress,mini(path_progress+84,route.size())):
					var dd=p.distance_to(r.points[route[i]])
					if dd<d:
						path_progress=i
						d=dd
				if d>26:navigate(waypoint)
				else:line()
