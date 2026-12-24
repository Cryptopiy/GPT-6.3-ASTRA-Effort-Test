extends RefCounted
var graph:Dictionary
var raw:PackedFloat32Array
var land:PackedFloat32Array
var ids:PackedByteArray
var points:=PackedVector3Array()
var dirs:=PackedVector3Array()
var sides:=PackedVector3Array()
var ends:=PackedInt32Array()
var first:=PackedInt32Array()
var links:Dictionary={}
var router:=AStar3D.new()
var total:=0
var loop_end:=0
var objects:Dictionary={}
var lamps:=PackedVector3Array()
var places={"coast":11,"bay":305,"pass":820,"tunnel":1920,"summit":1700,"valley":2850,"desert":3560,"wind":4050,"highway":5400,"farm":6450,"rally":9670,"gravel":8940,"jump":6680,"headland":642,"bourg":2798,"mill":8100,"central":305,"palm":36}
var labels=["Лазурный берег","Порт Лира","Серпантин","Тоннель","Вершина","Долина Аро","Каньон Сол","Ветряки","Автострада","Ферма","Ралли","Гравий","Трамплин","Морской обрыв","Бельрив","Старая мельница","Главная улица","Пальмовый бульвар"]
var regions=["Долина Аро","Хребет Неве","Каньон Сол","Лазурный берег"]
var near_index:=0
var ramp_index:=6750
var states:Dictionary={}
func _init():
	land=FileAccess.get_file_as_bytes("res://data/land.bin").to_float32_array()
	ids=FileAccess.get_file_as_bytes("res://data/index.bin")
	raw=FileAccess.get_file_as_bytes("res://data/road.bin").to_float32_array()
	graph=JSON.parse_string(FileAccess.get_file_as_string("res://data/graph.json"))
	for j in graph.roads.size():
		var n=int(graph.roads[j][2])
		var base=total
		for k in n:
			var i=base+k
			var r=i*11
			var p=Vector3(raw[r],raw[r+1]+.085,raw[r+2])
			points.append(p)
			dirs.append(Vector3(raw[r+3],0,raw[r+4]))
			sides.append(Vector3(-raw[r+4],raw[r+5],raw[r+3]))
			first.append(base)
			ends.append(base+n-1)
			router.add_point(i,p)
			if k>0:router.connect_points(i-1,i)
		total+=n
		if j+1==int(graph.loop):loop_end=total
	for key in graph.links:
		var a=int(key)
		links[a]=[]
		for item in graph.links[key]:
			var b=int(item)
			links[a].append(b)
			if not router.are_points_connected(a,b):router.connect_points(a,b)
func kind(i:int)->int:return int(raw[i*11+6])
func width(i:int)->float:return raw[i*11+7]
func bridge(i:int)->bool:return raw[i*11+8]>.5
func tunnel(i:int)->bool:return raw[i*11+9]>.5
func junction(i:int)->float:return raw[i*11+10]
func bearing(i:int)->float:return atan2(-dirs[i].x,-dirs[i].z)
func region(p:Vector3)->int:
	if p.x>1230:return 3
	if p.z< -870:return 1
	if p.z>810 and p.x<850:return 2
	return 0
func nearest(p:Vector3)->int:
	return ids.decode_u16(2*(clampi(roundi(p.z*.5+1024),0,2048)*2049+clampi(roundi(p.x*.5+1024),0,2048)))
func base_height(p:Vector3)->float:
	var u=clampf(p.x*.5+1024,0,2047.99)
	var v=clampf(p.z*.5+1024,0,2047.99)
	var ix=int(v)*2049+int(u)
	var dx=u-int(u)
	return lerpf(lerpf(land[ix],land[ix+1],dx),lerpf(land[ix+2049],land[ix+2050],dx),v-int(v))
func lane_height(p:Vector3,i:int)->float:
	var off=p-points[i]
	var span=off.dot(dirs[i])
	var next=clampi(i+signi(signf(span)),first[i],ends[i])
	var slope=(points[next].y-points[i].y)*minf(1,absf(span)*.25)
	var side=sides[i]
	return points[i].y+slope+(off.x*side.x+off.z*side.z)*side.y
func across(p:Vector3,i:int)->float:
	var t=sides[i]
	return (p.x-points[i].x)*t.x+(p.z-points[i].z)*t.z
func height(p:Vector3)->float:
	var i=nearest(p)
	var d=absf(across(p,i))
	var dist=p-points[i]
	var extra=absf(dist.dot(dirs[i]))
	if extra>5:d=maxf(d,extra)
	var limit=width(i)+.94
	if d>limit+1.3:return base_height(p)
	var y=lane_height(p,i)
	if abs(i-ramp_index)<4:
		var s=p-points[ramp_index]
		var u=s.dot(dirs[ramp_index])
		if absf(across(p,ramp_index)-3)<3.02 and absf(u)<=5:y+=(u+5)*.21
	if d<=limit:return y
	return lerpf(y,base_height(p),smoothstep(limit,limit+1.3,d))
func surface_at(p:Vector3)->int:
	var i=nearest(p)
	var u=absf(across(p,i))
	if absf((p-points[i]).dot(dirs[i]))<5 and u<width(i)+.72:
		if bridge(i) or tunnel(i):return 1
		if u>width(i):return 3
		return 0 if kind(i)<2 else kind(i)
	return 5 if region(p)==2 or p.x>1690 else 4
func home(i:int)->Vector3:return points[i]+sides[i]*width(i)*.43+Vector3.UP*.03
func cell(p:Vector3)->Vector2i:return Vector2i(floori(p.x/40),floori(p.z/40))
func obstacle(p:Vector3,r:float):
	var key=cell(p)
	if not objects.has(key):objects[key]=[]
	objects[key].append(Vector4(p.x,p.y,p.z,r))
func contact(car):
	var p:Vector3=car.xyz
	var i=nearest(p)
	near_index=i
	var u=across(p,i)
	if p.y<.16 or abs(p.x)>2044 or abs(p.z)>2044:
		car.teleport(home(i),bearing(i))
		return
	var rail=(i>=387 and i<705 and u>0) or bridge(i) or tunnel(i) or (region(p)==1 and kind(i)<2 and u>0 and i%68<46 and junction(i)>22)
	var half_l:float=car.spec.length*.49
	var half_w:float=car.spec.width*.49
	var extent:=half_w*absf(sides[i].dot(car.right))+half_l*absf(sides[i].dot(car.forward))
	if rail and abs(u)>width(i)-extent and abs(u)<width(i)+1.68:
		var normal:Vector3=-sides[i]*signf(u)
		var along:float=car.forward.dot(-normal)
		var contact_point:Vector3=-normal*half_w+car.forward*clampf(along*3.,-1.,1.)*half_l
		wall(car,normal,abs(u)-width(i)+extent,contact_point)
	for x in [-1,0,1]:
		for z in [-1,0,1]:
			var key=cell(p)+Vector2i(x,z)
			if not objects.has(key):continue
			for item in objects[key]:
				var delta:=Vector3(item.x-car.xyz.x,0,item.z-car.xyz.z)
				if delta.length_squared()>pow(item.w+half_l+half_w,2.) or p.y>item.y+8:continue
				# Closest point on the oriented chassis rectangle to each obstacle.
				var hit:Vector3=car.right*clampf(delta.dot(car.right),-half_w,half_w)+car.forward*clampf(delta.dot(car.forward),-half_l,half_l)
				var diff:=hit-delta
				var d:=diff.length()
				if d<item.w:
					var n:=diff/d if d>.001 else -delta.normalized()
					if n==Vector3.ZERO:n=-car.forward
					wall(car,n,item.w-d,hit)
func wall(car,n:Vector3,dist:float,point:Vector3):
	n.y=0
	n=n.normalized()
	var velocity:Vector3=car.forward*car.speed+car.right*car.lateral
	car.xyz+=n*dist
	if velocity.dot(n)<0:
		car.bump(-velocity.dot(n),point)
		velocity-=n*velocity.dot(n)*1.34
		car.speed=velocity.dot(car.forward)*.94
		car.lateral=velocity.dot(car.right)
func route(a:int,b:int)->PackedInt64Array:return router.get_id_path(a,b)
