extends Node3D
const events=preload("res://data/events.tres")
const codes={"country":"КРОСС","trap":"СКОРОСТЬ","zone":"СРЕДНЯЯ СКОРОСТЬ","drift":"ДРИФТ","jump":"ПРЫЖОК","race":"СПРИНТ","lap":"КРУГ","collect":"ТАЛИСМАН","photo":"ФОТО"}
const icons={"country":"X","trap":"S","zone":"V","drift":"D","jump":"J","race":"R","lap":"L","collect":"★","photo":"P"}
const colors={"country":"76e795","trap":"ffbd35","zone":"ff8542","drift":"db83ff","jump":"fd5a78","race":"29dfdb","lap":"9fea48","collect":"fff08b","photo":"84cdff"}
var g
var items:Array=events.data.items
var points:Array[Vector3]=[]
var field:Array[Vector3]=[]
var hidden_car:Node3D
var pearl:=false
var active:=-1
var timer:=0.
var score:=0.
var progress:=0.
var wrong:=0.
var check:=0
var last:={}
var best:={}
var money:=0
var bonus:=false
var launch:=Vector3.ZERO
var airborne:=false
var rings:Dictionary
var clock:=0.
var closest:=-1
var rival:MeshInstance3D
var rival_m:=0.
var rival_end:=0.
var checkpoint:Node3D
var track:MeshInstance3D
var route:Array=[]
var waypoint:=Vector2i(-1,-1)
var way_left:=0.
var gps_timer:=0.
var route_ptr:=0
var missed:=0.
var last_pos:Vector3
var nav_time:=0.
func start(game)->void:
	g=game
	for pt in [Vector2(-230,1226),Vector2(-128,1181),Vector2(-64,1075),Vector2(-146,951),Vector2(-247,856),Vector2(-303,744),Vector2(-226,620),Vector2(-130,519)]:
		field.append(Vector3(pt.x,g.net.ground(pt.x,pt.y)+.17,pt.y))
	for i in items.size():
		var e:Array=items[i]
		var tag:String=e[0]
		var d:Vector3=g.net.at(e[2],e[3],float(e[5]) if e.size()>5 else 0.)
		if tag=="collect":
			d.y=g.net.ground(d.x,d.z)
			if i==13:
				hidden_car=load("res://assets/imported/Mistral.glb").instantiate()
				add_child(hidden_car)
				hidden_car.position=d+Vector3(2.7,.04,.9)
				hidden_car.rotation.y=1.02
				hidden_car.visible=not bonus
				for part in hidden_car.get_children():
					var paint:StandardMaterial3D=part.mesh.surface_get_material(0).duplicate()
					paint.vertex_color_use_as_albedo=true
					if String(part.name).trim_prefix("Mistral_") in game.car.Damage.PAINTED:paint.albedo_color=Color("ff911d")
					part.material_override=paint
					part.visible=not ("Sport_" in str(part.name) or "Crack_" in str(part.name) or "Stripe" in str(part.name))
		points.append(d)
		if tag=="collect":
			rings[i]=prop("Ring",Transform3D(Basis(),d))
			rings[i].visible=not best.has(e[1])
			continue
		if tag=="jump":ramp(e)
		if tag in ["country","race"]:prop("Gate",g.net.pose(e[2],e[3],0.))
		for s in [-1,1]:
			var margin:float=g.net.roads[e[2]].width+.96
			prop("Banner",g.net.pose(e[2],e[3],s*margin))
			if tag in ["zone","drift","race"]:prop("Banner",g.net.pose(e[2],e[4],s*margin))
		var label:=Label3D.new()
		label.font=preload("res://assets/fonts/OpenSans-ExtraBoldItalic.ttf")
		label.text=codes[tag]+"   /   "+str(e[1]).to_upper()
		label.modulate=Color(colors[tag])
		label.outline_modulate=Color("101c35")
		label.font_size=66
		label.outline_size=19
		label.pixel_size=.02
		label.position=d+Vector3.UP*(9.7 if tag in ["race","lap"] else 5.91)
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.visibility_range_end=186
		add_child(label)
	checkpoint=Node3D.new()
	add_child(checkpoint)
	for s in [-1,1]:
		var f:=prop("Banner",Transform3D(Basis(),Vector3(s*7.,0,0)))
		f.reparent(checkpoint,false)
	checkpoint.visible=false
	rival=prop("Ute",Transform3D.IDENTITY)
	rival.visible=false
	track=MeshInstance3D.new()
	track.mesh=ImmediateMesh.new()
	track.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(track)
	var m:=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	track.material_override=m
func prop(tag:String,t:Transform3D)->MeshInstance3D:
	var obj:=MeshInstance3D.new()
	obj.mesh=g.land.get_asset(tag)
	obj.transform=t
	add_child(obj)
	obj.visibility_range_end=479
	return obj
func ramp(e:Array)->void:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m:=StandardMaterial3D.new()
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo=true
	surface.set_material(m)
	for j in 6:
		var k:int=e[3]+j
		var lift:=.129*j*j
		var next:=.129*(j+1)*(j+1)
		var v:Vector3=Vector3.UP*lift
		var w:Vector3=Vector3.UP*next
		var pts:Array=[g.net.at(e[2],k,.08)+v,g.net.at(e[2],k,5.33)+v,g.net.at(e[2],k+1,.08)+w,g.net.at(e[2],k+1,5.33)+w]
		for idx in [0,2,1,1,2,3]:
			surface.set_color(Color("fd6230" if j%2 else "292a3a"))
			surface.add_vertex(pts[idx]+Vector3.UP*.086)
		for side in [0,1]:
			for vtx in [pts[side],pts[side+2],pts[side]-v,pts[side+2],pts[side]-v,pts[side+2]-w]:
				surface.set_color(Color("323542"))
				surface.add_vertex(vtx)
	surface.generate_normals()
	var obj:=MeshInstance3D.new()
	obj.mesh=surface.commit()
	add_child(obj)
	obj.create_trimesh_collision()
func clear()->void:
	active=-1
	checkpoint.visible=false
	rival.visible=false
	airborne=false
	wrong=0.
	timer=0.
	progress=0.
	track.mesh.clear_surfaces()
func reset_nav()->void:
	route.clear()
	waypoint=Vector2i(-1,-1)
	way_left=0
	track.mesh.clear_surfaces()
func navigate(pair:Vector2i)->void:
	waypoint=pair
	route=g.net.route(g.pair,pair)
	route_ptr=0
	way_left=route.size()*4.
	gps_timer=0
func win(i:int,result:float,units:String,lower:=false)->void:
	var name0:String=items[i][1]
	var record:bool=not best.has(name0) or (result<best[name0] if lower else result>best[name0])
	if record:best[name0]=result
	money+=300 if record else 75
	var message:="%.1f %s"%[result,units]
	if items[i][0] in ["collect","photo"]:message="ОТКРЫТО"
	if i==13:
		bonus=true
		hidden_car.visible=false
		message="MISTRAL  /  янтарная окраска"
	g.tell(name0+"   •   "+message,("РЕКОРД     +300 CR" if record else "ЛУЧШИЙ   %.1f     +75 CR"%best[name0]))
	g.save_game()
	if active==i:clear()
func snap()->void:
	for i in items.size():
		if items[i][0]=="photo" and g.car.position.distance_to(points[i])<62 and not best.has(items[i][1]):win(i,1.,"")
func begin(i:int)->void:
	clear()
	active=i
	score=0.
	var e:Array=items[i]
	check=mini(int(e[3])+62,int(e[4]))
	launch=g.car.position
	rival_m=e[3]+2.
	rival_end=0.
	if e[0]=="race":rival.visible=true
	if e[0]=="country":check=0
	g.tell(e[1],codes[e[0]])
func update(dt:float)->void:
	clock+=dt
	var car=g.car
	var p:Vector3=car.position
	var nearest:=120.
	closest=-1
	for i in items.size():
		var e:Array=items[i]
		var dist:=p.distance_to(points[i])
		var tag:String=e[0]
		if tag=="collect":
			if best.has(e[1]):continue
			if dist<79:rings[i].rotation.y+=dt*1.67
			if dist<3.6:
				rings[i].visible=false
				win(i,1.,"")
			continue
		if dist<nearest and i!=active:nearest=dist;closest=i
		if dist>=9 or clock-last.get(i,-10.)<5.:continue
		if tag=="photo":
			if not best.has(e[1]):g.tell(e[1],"P   ФОТОРЕЖИМ     /     F12   СНИМОК")
			last[i]=clock
		elif tag=="trap" and car.speed>3:
			win(i,car.speed*3.6,"км/ч")
			last[i]=clock
		elif active<0 and car.speed>2 and car.linear_velocity.dot(g.net.heading(e[2],e[3]))>1.2:
			last[i]=clock
			begin(i)
	if active<0:return
	var e:Array=items[active]
	var tag:String=e[0]
	timer+=dt
	if tag=="country":
		checkpoint.visible=true
		checkpoint.position=field[check]
		var toward:Vector3=field[check]-p
		if toward.length()>1.:checkpoint.basis=Basis.looking_at(toward.normalized(),Vector3.UP)
		if toward.length()<13.:
			check+=1
			progress=check
			if check==field.size():
				win(active,timer,"с",true)
				return
		if timer>160. or toward.length()>435.:
			clear()
			g.tell("Кросс прерван","ВЕРНИТЕСЬ К СТАРТУ")
		return
	if tag=="jump":
		if not airborne and car.grounded==0:launch=p;airborne=true
		if airborne:
			score=Vector2(launch.x,launch.z).distance_to(Vector2(p.x,p.z))
			if car.grounded>1 and score>1:win(active,score,"м")
		if timer>16:clear()
		return
	var id:int=e[2]
	var off:int=g.pair.y
	if tag=="lap" and off<e[3]+3 and progress>4000:off+=g.net.roads[0].pos.size()-1
	var on_line:bool=g.pair.x==id and p.distance_to(g.net.at(id,off))<24
	if on_line and off-e[3]<progress+26 and off-e[3]>progress-52:
		progress=maxf(progress,off-e[3])
		wrong=maxf(wrong-dt*3,0)
	else:wrong+=dt
	if wrong>5:
		g.tell("Заезд прерван","ВЕРНИТЕСЬ К СТАРТУ")
		clear()
		return
	if tag=="race" and rival_end==0:
		var d:float=g.net.heading(id,int(rival_m)).dot(g.net.heading(id,int(rival_m)+11))
		rival_m+=dt*(7.82-3.93*clampf(1-d,0.,1.))
		var k:=int(rival_m)
		rival.transform=g.net.pose(id,k,-2.31).interpolate_with(g.net.pose(id,k+1,-2.31),rival_m-k)
		if rival_m>e[4]:rival_end=timer;rival.visible=false
	if tag=="zone":score=progress*14.4/maxf(timer,.1)
	if tag=="drift" and on_line and car.speed>6 and car.grounded>1:
		score+=maxf(0.,minf(car.slip,1.5)-.089)*car.speed*dt*39.
	if tag in ["race","lap"]:
		checkpoint.visible=true
		checkpoint.transform=g.net.pose(id,check,0)
		if p.distance_to(checkpoint.position)<12:
			if check==int(e[4]):win(active,timer,"с" if tag=="lap" else ("с • 1/2" if rival_end==0 else "с • 2/2"),true)
			else:check=mini(check+62,int(e[4]))
		elif off>check+8 and on_line:wrong+=.1
	elif progress>=e[4]-e[3]-1:
		win(active,score,"км/ч" if tag=="zone" else "очк.")
func draw_route(dt:float)->void:
	gps_timer-=dt
	if gps_timer>0:return
	gps_timer=.19
	var mesh:ImmediateMesh=track.mesh
	mesh.clear_surfaces()
	var points_path:=[]
	if active>=0 and items[active][0]=="country":
		var source:Vector3=g.car.position
		var target:Vector3=field[check]
		var f:Vector3=(target-source).normalized()
		var side:=f.cross(Vector3.UP)
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in range(1,16):
			var p:Vector3=source.lerp(target,j/16.)
			p.y=g.net.ground(p.x,p.z)+.57
			mesh.surface_set_color(Color("b0fa38"))
			for vertex in [p-side,p+f*2.,p+side]:mesh.surface_add_vertex(vertex)
		mesh.surface_end()
		return
	if not route.is_empty():
		var dist:=INF
		for j in range(maxi(0,route_ptr-4),mini(route.size(),route_ptr+54)):
			var pair:Vector2i=route[j]
			var d:float=g.car.position.distance_to(g.net.at(pair.x,pair.y))
			if d<dist:dist=d;route_ptr=j
		if dist>42 and clock-nav_time>2.:
			nav_time=clock
			navigate(waypoint)
		way_left=(route.size()-route_ptr)*4.
		if way_left<13 and dist<10:
			reset_nav()
			g.tell("Вы на месте","GPS")
			return
		points_path=route.slice(route_ptr,route_ptr+70)
	elif active>=0 and items[active][0]!="jump":
		var e:Array=items[active]
		for j in range(0,mini(65,e[4]-int(progress)-int(e[3]))):points_path.append(Vector2i(e[2],e[3]+progress+j))
	if points_path.size()<3:return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,points_path.size()-2,2):
		var u:Vector2i=points_path[i]
		var v:Vector2i=points_path[i+2]
		var s:float=signf(v.y-u.y) if v.x==u.x else 1.
		var c:Vector3=g.net.at(u.x,u.y,s*2.45)+Vector3.UP*.091
		var f:Vector3=g.net.heading(u.x,u.y)*s
		var side:Vector3=f.cross(Vector3.UP)*.65
		var corner:float=f.dot(g.net.heading(u.x,u.y+int(s*14))*s)
		var warn:bool=g.car.assist.line and g.car.speed>24 and (1.-corner)*g.car.speed>1.4
		mesh.surface_set_color(Color("ff4023" if warn else "24efe8"))
		for sign0 in [-1,1]:
			for a in [c+side*sign0,c+f*1.45,c+f*.781]:mesh.surface_add_vertex(a)
	mesh.surface_end()
