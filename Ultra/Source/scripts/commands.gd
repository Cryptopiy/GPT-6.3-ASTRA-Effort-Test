extends RefCounted
const HELP="cars   car 1..10   respawn   tp coast   time 16   weather rain   traffic 0.5   speed   fps   assist abs on   paint ff4040   damage front 35   repair   reset"
static func run(g,cmd:String) -> String:
	var a:=cmd.strip_edges().to_lower().split(" ",false)
	if a.is_empty():return HELP
	var val:=a[1] if a.size()>1 else ""
	match a[0]:
		"help","?":return HELP
		"cars","car":
			var text:=PackedStringArray()
			for i in 10:
				var model:String=g.v.roster[i].title
				if val==str(i+1) or val==model.to_lower():
					g.swap(i)
					return model
				text.append("%d %s"%[i+1,model])
			return "   ".join(text)
		"reset","respawn","repair":
			if a[0]=="repair":g.repair()
			else:g.respawn()
		"damage","wreck":
			if a[0]=="wreck":
				val="front"
				a=PackedStringArray(["damage",val,"100"])
			var zone:=["front","rear","left","right","roof"].find(val)
			if zone<0 or a.size()!=3 or not a[2].is_valid_int() or int(a[2])<1 or int(a[2])>100:
				return "damage   front / rear / left / right / roof   1..100"
			var normal:Vector3=[Vector3.BACK,Vector3.FORWARD,Vector3.RIGHT,Vector3.LEFT,Vector3.DOWN][zone]
			var dim:Vector3=g.v.spec.dimensions
			var pt:=Vector3(0,dim.y*.5,0)-normal*dim*.49
			g.v.apply_hit(pt,normal,int(a[2])*.01,zone)
		"tp":
			if val not in g.world.pois:return "tp   "+"   ".join(g.world.pois.keys())
			g.teleport(val)
		"time":
			if not val.is_valid_float():return "time 0..24"
			g.sky.hour=fposmod(float(val),24.)
			g.sky.refresh()
		"weather":
			if val not in g.sky.climate.ids:return "weather   "+"   ".join(g.sky.climate.ids)
			g.sky.state=val
			g.sky.refresh()
		"traffic":
			if not val.is_valid_float():return "traffic 0..1"
			g.traffic.density=clampf(float(val),0.,1.)
			g.traffic.reset()
		"fps":g.fps=not g.fps
		"speed":g.speedometer=not g.speedometer
		"line":g.nav.assist=not g.nav.assist
		"paint":
			if not Color.html_is_valid(val) and Color.from_string(val,Color.TRANSPARENT)==Color.TRANSPARENT:return "paint ff5522"
			g.v.configure({"paint":Color.from_string(val,Color.WHITE).to_html(false)})
		"assist":
			val={"tcs":"tc","traction":"tc","esc":"stability","gearbox":"auto","steer":"steering"}.get(val,val)
			if a.size()<3 or val not in g.v.assists or not a[2] in ["on","off"]:return "assist  tc / stability / abs / steering / auto   on / off"
			g.v.assists[val]=a[2]=="on"
		_:return HELP
	return "OK   /   "+cmd
