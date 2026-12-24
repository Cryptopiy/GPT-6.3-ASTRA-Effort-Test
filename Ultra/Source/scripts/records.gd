extends RefCounted

const PATH="user://profile.json"

static func read() -> Dictionary:
	for file in [PATH, PATH+".bak"]:
		if not FileAccess.file_exists(file):continue
		var data=JSON.parse_string(FileAccess.get_file_as_string(file))
		if data is Dictionary and data.get("v",0)==1:return data
	return {}

static func save(g) -> void:
	var p:Vector3=g.v.position
	if not p.is_finite():return
	g.styles[str(g.v.index)]=g.v.custom.duplicate()
	var data:Dictionary={
		"v":1,"purchases":g.purchases,"car":g.v.index,"styles":g.styles,"position":[p.x,p.y,p.z],"yaw":g.v.rotation.y,
		"time":g.sky.hour,"weather":g.sky.state,"dynamic":g.sky.dynamic,"freeze":g.sky.frozen,
		"quality":g.sky.high,"volume":g.audio.volume,"mph":g.mph,"assist":g.v.assists,
		"line":g.nav.assist,"traffic":g.traffic.density,"records":g.events.best,"credits":g.events.credits,
		"camera":g.cam.mode,"telemetry":g.telemetry,"fps":g.fps,"speed":g.speedometer
	}
	var f:=FileAccess.open(PATH+".new",FileAccess.WRITE)
	if f==null:return
	f.store_string(JSON.stringify(data,"  "))
	f.close()
	var dir:=DirAccess.open("user://")
	if dir.file_exists("profile.json"):dir.rename("profile.json","profile.json.bak")
	dir.rename("profile.json.new","profile.json")

static func apply(g,d:Dictionary) -> void:
	g.sky.hour=fposmod(float(d.get("time",15.65)),24.)
	g.sky.state=d.get("weather","clear")
	if not g.sky.state in g.sky.climate.ids:g.sky.state="clear"
	g.sky.dynamic=d.get("dynamic",false)
	g.sky.frozen=d.get("freeze",false)
	g.sky.quality(d.get("quality",true))
	g.sky.refresh()
	g.purchases=d.get("purchases",{})
	g.styles=d.get("styles",{})
	g.v.select(clampi(d.get("car",5),0,9),g.styles.get(str(int(d.get("car",5))),{}))
	for key in g.v.assists:
		g.v.assists[key]=bool(d.get("assist",{}).get(key,true))
	g.nav.assist=d.get("line",false)
	g.traffic.density=clampf(d.get("traffic",.65),0.,1.)
	g.events.best=d.get("records",{})
	g.events.credits=int(d.get("credits",0))
	g.cam.mode=clampi(d.get("camera",0),0,3)
	g.audio.volume=clampf(d.get("volume",.78),0,1)
	g.mph=d.get("mph",false)
	g.telemetry=d.get("telemetry",false)
	g.fps=d.get("fps",false)
	g.speedometer=d.get("speed",true)
	var tr:Transform3D=g.road_spawn(0,0)
	if d.has("position") and d.position is Array and d.position.size()==3:
		var p:=Vector3(d.position[0],d.position[1],d.position[2])
		if absf(p.x)<1997 and absf(p.z)<1997 and p.y>1.:
			var hit=g.world.nearest(p)
			var road=g.world.roads[hit.road]
			var pt:Vector3=road.points[hit.index]
			if p.distance_to(pt)<road.width*.52:
				tr=g.road_spawn(hit.road,hit.index)
				tr.origin=pt+road.side[hit.index]*(p-pt).dot(road.side[hit.index])
			else:
				tr.origin=Vector3(p.x,g.world.height_at(p.x,p.z),p.z)
			tr.basis=Basis(Vector3.UP,d.get("yaw",0.))
	g.v.reset_at(tr)
