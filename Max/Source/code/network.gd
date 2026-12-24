extends RefCounted
var roads: Array
var bins: Dictionary
var props: Dictionary
var heights:PackedFloat32Array
var poi := {"valley":[0,42],"alps":[0,2265],"dunes":[0,1180],"coast":[0,3780],"tunnel":[0,2452],"bridge":[0,3785],"port":[0,4075],"castle":[0,2686],"highway":[2,145],"loop":[0,4],"gravel":[4,44],"farm":[0,88],"fuel":[0,201],"pass":[10,31],"dirt":[3,24],"cliffs":[0,3430],"palms":[0,4130],"main":[0,130],"village":[0,3133],"mill":[0,674]}
const regions=["ЗОЛОТАЯ ДОЛИНА","СНЕЖНЫЙ ХРЕБЕТ","МЕДНЫЙ КАНЬОН","ЛАЗУРНЫЙ БЕРЕГ"]
func _init():
	roads=JSON.parse_string(FileAccess.get_file_as_string("res://data/routes.json"))
	props=JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json"))
	heights=FileAccess.get_file_as_bytes("res://data/elevation.bin").to_float32_array()
	for id in roads.size():
		var road:Dictionary=roads[id]
		road.links_i={}
		for k in road.links:road.links_i[int(k)]=Vector2i(int(road.links[k][0]),int(road.links[k][1]))
		if id==0 and road.links_i.has(road.nodes.size()-1):road.links_i[0]=road.links_i[road.nodes.size()-1]
		road.pos=PackedVector3Array()
		road.right=PackedVector3Array()
		for i in road.nodes.size():
			var n:Array=road.nodes[i]
			var v:=Vector3(n[0],n[1],n[2])
			road.pos.append(v)
			road.right.append(Vector3(-n[4],n[5],n[3]))
			var cell:=grid(v)
			if not bins.has(cell):bins[cell]=[]
			bins[cell].append(Vector2i(id,i))

func grid(p:Vector3)->Vector2i:return Vector2i(floori(p.x/64),floori(p.z/64))
func chunk(p:Vector3)->Vector2i:return Vector2i(floori(p.x/256)+8,floori(p.z/256)+8)
func idx(id:int,i:int)->int:
	var end:int=roads[id].pos.size()-1
	return posmod(i,end) if id==0 else clampi(i,0,end)
func at(id:int,i:int,offset:=0.)->Vector3:
	var k:=idx(id,i)
	return roads[id].pos[k]+roads[id].right[k]*offset
func heading(id:int,i:int)->Vector3:
	var a:=at(id,i+1)-at(id,i-1)
	return a.normalized()
func pose(id:int,i:int,offset:=2.68,sign_dir:=1,raise:=.087)->Transform3D:
	var f:=heading(id,i)*sign_dir
	var n:Vector3=roads[id].right[idx(id,i)].cross(heading(id,i)).normalized()
	return Transform3D(Basis.looking_at(f,n),at(id,i,offset)+Vector3.UP*raise)
func ground(x:float,z:float)->float:
	var a:=clampf(1024+x*.5,0,2047.999)
	var b:=clampf(1024+z*.5,0,2047.999)
	var k:=floori(a)+floori(b)*2049
	return lerpf(lerpf(heights[k],heights[k+1],a-floorf(a)),lerpf(heights[k+2049],heights[k+2050],a-floorf(a)),b-floorf(b))
func near(p:Vector3)->Vector2i:
	var center:=grid(p)
	var best:=INF
	var result:=Vector2i.ZERO
	for j in range(-1,2):
		for k in range(-1,2):
			for pair in bins.get(center+Vector2i(k,j),[]):
				var r:Vector3=roads[pair.x].pos[pair.y]
				var d:float=(r.x-p.x)**2+(r.z-p.z)**2
				if d<best:best=d;result=pair
	if best>3600:
		for id in roads.size():
			for i in range(0,roads[id].pos.size(),8):
				var d:=p.distance_squared_to(roads[id].pos[i])
				if d<best:best=d;result=Vector2i(id,i)
	return result
func surface(p:Vector3,pair:Vector2i,wet:float)->int:
	var r:Dictionary=roads[pair.x]
	var s:Vector3=p-r.pos[pair.y]
	if absf(s.dot(r.right[pair.y]))<r.width+.56 and s.length_squared()<pow(r.width+2,2):
		if r.nodes[pair.y][6]>0:return 1
		return 6 if r.surface==0 and wet>.4 else int(r.surface)
	return 5 if region(p)==2 or p.x>1640 else 4
func region(p:Vector3)->int:
	if p.x>1090:return 3
	if p.z< -590:return 1
	if p.x< -648 and p.z> -244:return 2
	return 0
# Shortest path along both directions of the road graph, including branch links.
func route(source:Vector2i,dest:Vector2i)->Array:
	var prev:={source:null}
	var frontier:=[source]
	var ptr:=0
	while ptr<frontier.size():
		var u:Vector2i=frontier[ptr]
		ptr+=1
		if u==dest:break
		var edges:=[Vector2i(u.x,idx(u.x,u.y-1)),Vector2i(u.x,idx(u.x,u.y+1))]
		if roads[u.x].links_i.has(u.y):edges.append(roads[u.x].links_i[u.y])
		for v in edges:
			if prev.has(v):continue
			prev[v]=u
			frontier.append(v)
	var path:=[]
	var key=dest
	while key!=null and prev.has(key):
		path.append(key)
		key=prev[key]
	path.reverse()
	return path
