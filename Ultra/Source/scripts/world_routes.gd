extends RefCounted

# Control points are survey marks in metres (x, elevation, z). Shared marks
# have a level apron and identical positions on every connecting road.
var roads: Array = []
var junctions: Dictionary = {}
var pois: Dictionary[String,Vector3] = {}
var grid: Dictionary = {}
var length := 0.0

func build() -> void:
	_add("Кольцо горизонта",13,"asphalt",98,[
		Vector3(-1450,46,90),Vector3(-740,36,90),Vector3(-540,26,90),Vector3(-150,26,95),
		Vector3(120,36,270),Vector3(290,44,540),Vector3(670,27,550),Vector3(890,35,770),
		Vector3(650,28,930),Vector3(90,48,845),Vector3(-300,60,770),Vector3(-840,65,700),
		Vector3(-1420,37,640),Vector3(-1750,19,980),Vector3(-1560,24,1450),Vector3(-1250,33,1370),
		Vector3(-1150,52,1070),Vector3(-710,42,1060),Vector3(-340,29,1270),Vector3(-630,15,1560),
		Vector3(-870,22,1700),Vector3(-340,33,1810),Vector3(320,26,1680),Vector3(910,32,1450),
		Vector3(1380,17,1680),Vector3(1610,7,1450),Vector3(1520,10,1080),Vector3(1480,20,650),
		Vector3(1650,12,250),Vector3(1600,12,-150),Vector3(1590,17,-540),Vector3(1480,47,-1050),
		Vector3(1720,26,-1480),Vector3(1490,47,-1800),Vector3(870,99,-1680),Vector3(880,110,-1300),
		Vector3(1220,97,-1170),Vector3(1150,92,-900),Vector3(900,76,-810),Vector3(640,98,-1040),
		Vector3(260,126,-1260),Vector3(420,153,-1600),Vector3(110,180,-1840),Vector3(-600,201,-1740),
		Vector3(-1300,215,-1840),Vector3(-1710,193,-1510),Vector3(-1410,163,-1250),Vector3(-1060,161,-1480),
		Vector3(-770,177,-1330),Vector3(-1040,150,-1180),Vector3(-1650,128,-850),Vector3(-1310,99,-580),
		Vector3(-770,123,-870),Vector3(-540,104,-650),Vector3(-970,78,-440),Vector3(-1500,61,-300),
		Vector3(-1800,53,-10),])
	_add("Речной экспресс",15,"asphalt",116,[
		Vector3(-970,78,-440),Vector3(-310,54,-230),Vector3(205,47,-270),Vector3(710,30,-330),
		Vector3(1110,31,-290),Vector3(1590,17,-540),])
	_add("Старый тракт",10,"asphalt",68,[
		Vector3(-740,36,90),Vector3(-970,78,-440),])
	_add("Серпантин",9,"gravel",48,[
		Vector3(-150,26,95),Vector3(-310,54,-230),Vector3(-220,88,-570),Vector3(40,103,-900),
		Vector3(260,126,-1260),])
	_add("Волчий гребень",9,"dirt",52,[
		Vector3(-540,104,-650),Vector3(-270,126,-870),Vector3(-324,154,-1170),Vector3(-550,169,-1410),
		Vector3(-600,201,-1740),])
	_add("Сады",12,"asphalt",84,[
		Vector3(670,27,550),Vector3(550,32,180),Vector3(710,30,-330),Vector3(900,76,-810),
])
	_add("Марина",11,"asphalt",78,[
		Vector3(670,27,550),Vector3(1120,17,485),Vector3(1480,20,650),])
	_add("Акведук",10,"gravel",62,[
		Vector3(1380,17,1680),Vector3(1250,28,1110),Vector3(890,35,770),])
	_add("Горячий ключ",9,"dirt",55,[
		Vector3(320,26,1680),Vector3(145,23,1320),Vector3(90,48,845),])
	_add("Медная петля",10,"gravel",46,[
		Vector3(-340,29,1270),Vector3(-165,42,1110),Vector3(-300,60,770),])
	_add("Бархатные поля",11,"asphalt",70,[
		Vector3(-840,65,700),Vector3(-700,49,405),Vector3(-960,41,285),Vector3(-740,36,90),
])
	_add("Овраг",10,"gravel",56,[
		Vector3(-1420,37,640),Vector3(-1780,62,350),Vector3(-1800,53,-10),])
	_add("Фата-моргана",9,"dirt",52,[
		Vector3(-1250,33,1370),Vector3(-1320,31,1650),Vector3(-1600,53,1800),Vector3(-1880,41,1530),
		Vector3(-1910,25,1130),Vector3(-1750,19,980),])
	_add("Бухта",11,"asphalt",70,[
		Vector3(1480,47,-1050),Vector3(1740,13,-840),Vector3(1590,17,-540),])
	_add("Эхо",10,"gravel",48,[
		Vector3(-1410,163,-1250),Vector3(-1630,148,-1170),Vector3(-1870,131,-1090),Vector3(-1650,128,-850),
])
	_add("Северный склон",9,"dirt",45,[
		Vector3(880,110,-1300),Vector3(643,135,-1360),Vector3(610,161,-1830),Vector3(380,177,-1940),
		Vector3(110,180,-1840),])
	_add("Брод",9,"gravel",44,[
		Vector3(-540,26,90),Vector3(-585,37,-160),Vector3(-310,54,-230),])
	_add("Сады Росы",10,"dirt",52,[
		Vector3(290,44,540),Vector3(-10,58,510),Vector3(-260,42,430),Vector3(-700,49,405),
])
	var seen := {}
	for road in roads:
		for p in road.anchors:
			if seen.has(p):
				junctions[p] = true
			seen[p] = true
	for r in roads.size():
		_sample(r)
	var main: Array = roads[0].anchors
	var lookup := {"festival":0, "farm":1, "mountain":44, "coast":26, "desert":17, "village":5, "harbor":25, "diner":8, "gas":13, "castle":47, "wind":21, "lighthouse":27, "bridge":28, "tunnel":43, "valley":3, "canyon":16, "pass":50}
	for key in lookup:
		pois[key] = main[lookup[key]]
	pois["cliffs"] = roads[0].points[roads[0].sections.find(32)-17]
	pois["highway"] = roads[1].anchors[0]
	pois["tunnel"] = roads[0].points[roads[0].flags.find(2)-19]

func _add(title:String, width:float, surface:String, speed:float, anchors:Array) -> void:
	roads.append({"name":title, "width":width, "surface":surface, "speed":speed, "anchors":anchors})

func _tangent(a:Vector3,b:Vector3,c:Vector3,distance:float) -> Vector3:
	var v := ((b-a).normalized() + (c-b).normalized()).normalized()
	v.y = 0
	return v.normalized() * minf(distance*1.3, minf(a.distance_to(b), b.distance_to(c))*1.35)

func _sample(r:int) -> void:
	var road: Dictionary = roads[r]
	var pts: Array = road.anchors
	var p := PackedVector3Array()
	var km := PackedFloat32Array()
	var sections := PackedInt32Array()
	var dist := 0.0
	var last := pts.size() - 1
	for i in range(last + int(r==0)):
		var b: Vector3 = pts[i]
		var c: Vector3 = pts[(i+1)%pts.size()]
		var a: Vector3 = pts[i-1] if i or not r else b*2-c
		var d: Vector3 = pts[(i+2)%pts.size()] if i+2<=last or not r else c*2-b
		var span := b.distance_to(c)
		var start := _tangent(a,b,c,span)
		var end := _tangent(b,c,d,span)
		var count := ceili(span / 3.65)
		var apron_a := 26.0/span if junctions.has(b) else 0.0
		var apron_b := 26.0/span if junctions.has(c) else 0.0
		for j in count:
			var t := j/float(count)
			var f := smoothstep(0,1,t)
			var pos := b.lerp(c,f) + t*(1-t)*((1-t)*start - t*end)
			pos.y = lerpf(b.y,c.y,smoothstep(apron_a, 1-apron_b,t))
			if not p.is_empty():
				dist += p[-1].distance_to(pos)
			p.append(pos)
			km.append(dist)
			sections.append(i)
	dist += p[-1].distance_to(pts[0] if r==0 else pts[-1])
	length += dist
	km.append(dist)
	p.append(pts[0] if r==0 else pts[-1])
	sections.append(sections[-1])
	var side := PackedVector3Array()
	var apron := PackedFloat32Array()
	var flags := PackedByteArray() # bridge, tunnel, open road
	last = p.size()-1
	for i in p.size():
		var k := p[i]
		var forward := p[i+1] if i<last else (p[1] if r==0 else p[last]*2-p[last-1])
		var back := p[i-1] if i>0 else (p[last-1] if r==0 else p[0]*2-p[1])
		var right := (forward-back).cross(Vector3.UP).normalized()
		var distance := 100.0
		for junction:Vector3 in junctions:
			distance = minf(distance,k.distance_to(junction))
		var bend := ((forward-k).normalized()-(k-back).normalized()).dot(right)
		right.y = -clampf(bend*1.05,-0.062,0.062)*smoothstep(19.0,45.0,distance)
		side.append(right)
		apron.append(distance)
		var bridge := (r==0 and ((k.x>1510 and k.z>-270 and k.z<385) or (k.x>-434 and k.x< -283 and k.z<180 and k.z>10))) or (r==1 and k.x> -498 and k.x< -362)
		var tunnel := r==0 and k.z< -1650 and k.x < -68 and k.x> -528
		flags.append(1 if bridge else (2 if tunnel else 0))
		var cell := Vector2i(floori(k.x/48.0),floori(k.z/48.0))
		if not grid.has(cell):
			grid[cell] = []
		grid[cell].append(Vector2i(r,i))
	road.points = p
	road.km = km
	road.sections = sections
	road.side = side
	road.apron = apron
	road.flags = flags

# Road ribbons overlap at level crossings. Use the same priority as
# the asphalt shader so a dirt approach cannot change grip mid-highway.
func paved_branch(pos:Vector3,chosen:Vector2i) -> Vector2i:
	var road:Dictionary = roads[chosen.x]
	if chosen.x==0 or road.apron[chosen.y]>36.0:
		return chosen
	var cell := Vector2i(floori(pos.x/48.0),floori(pos.z/48.0))
	for x in range(cell.x-1,cell.x+2):
		for z in range(cell.y-1,cell.y+2):
			for code:Vector2i in grid.get(Vector2i(x,z),[]):
				if code.x>=chosen.x:
					continue
				var branch:Dictionary = roads[code.x]
				var delta:Vector3 = pos-branch.points[code.y]
				var edge:float = branch.width*0.5
				if delta.length_squared()<edge*edge+5.0 and absf(delta.dot(branch.side[code.y]))<edge:
					chosen=code
	return chosen

func closest(pos:Vector3) -> Vector2i:
	var cell := Vector2i(floori(pos.x/48.0),floori(pos.z/48.0))
	var found := Vector2i.ZERO
	var d := 1e18
	for n in 44:
		for x in range(cell.x-n,cell.x+n+1):
			for z in range(cell.y-n,cell.y+n+1):
				if absi(x-cell.x)!=n and absi(z-cell.y)!=n:
					continue
				var id := Vector2i(x,z)
				if grid.has(id):
					for code:Vector2i in grid[id]:
						var pt: Vector3 = roads[code.x].points[code.y]
						var dist := (pos.x-pt.x)*(pos.x-pt.x)+(pos.z-pt.z)*(pos.z-pt.z)
						if dist<d:
							d = dist
							found = code
		if d < n*n*2304:
			break
	return found
