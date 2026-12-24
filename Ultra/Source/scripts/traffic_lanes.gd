extends RefCounted
const Driver := preload("res://scripts/traffic_driver.gd")
const CORNER := 11.5
const CELL := 160.0
var roads: Array = []
var links: Array = []
var bins: Dictionary = {}
var reserved: Dictionary = {}
var rng: RandomNumberGenerator

func build(network: Array, nodes: Dictionary, random: RandomNumberGenerator) -> void:
	rng = random
	roads = network
	# Stunt ramps occupy both lanes. Their dirt trail stays free of commuters.
	for activity in preload("res://data/festival.tres").challenges:
		if activity.kind=="jump":
			reserved[activity.road] = true
	for r in roads.size():
		var entries := []
		var p: PackedVector3Array = roads[r].points
		for i in p.size():
			if nodes.has(p[i]):
				entries.append({s=roads[r].km[i], branches=nodes[p[i]], p=p[i]})
			if i%4==0 and roads[r].apron[i]>25 and not reserved.has(r):
				var bin := cell(p[i])
				if not bins.has(bin):
					bins[bin] = []
				bins[bin].append(Vector2i(r,i))
		links.append(entries)

static func cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.z/CELL))

# The same forward vector and banked right vector used by the road strip.
func pose(r: int, d: float, way: int, pass_fraction: float = 0) -> Transform3D:
	var rd: Dictionary = roads[r]
	var p: PackedVector3Array = rd.points
	var lengths: PackedFloat32Array = rd.km
	var sides: PackedVector3Array = rd.side
	var s := fposmod(d,lengths[-1]) if r==0 else clampf(d,0,lengths[-1])
	var i := clampi(lengths.bsearch(s)-1,0,p.size()-2)
	var t := inverse_lerp(lengths[i],lengths[i+1],s)
	var side := sides[i].lerp(sides[i+1],t).normalized()*way
	var dir := p[i].direction_to(p[i+1])*way
	var up := side.cross(dir).normalized()
	var center := p[i].lerp(p[i+1],t)
	var pos := center+side*(float(rd.width)*.23*(1.0-pass_fraction*1.92))
	return Transform3D(Basis.looking_at(dir,up),pos+up*.026)

func prepare_turn(c: Driver) -> void:
	if not c.approach.is_empty() or not c.crossing.is_empty():
		return
	var nearest := 64.0
	var next := {}
	for link: Dictionary in links[c.road]:
		var span := (float(link.s)-c.d)*c.sign_dir
		if c.road==0 and span<0:
			span += roads[0].km[-1]
		if span<nearest and span>0:
			next = link
			nearest = span
	if next.is_empty():
		return
	var entry := {
		remaining=nearest, point=next.p, yield_to=next.branches[0].x,
		turn=false, road=c.road, way=c.sign_dir}
	# Side roads end at a shared sample. Exits back into the same link are
	# excluded, as are artificial U-turns where another branch is available.
	var moves := []
	var forward := -pose(c.road,next.s,c.sign_dir).basis.z
	for branch: Vector2i in next.branches:
		if reserved.has(branch.x):
			continue
		var rd: Dictionary = roads[branch.x]
		for way in [-1,1]:
			if (branch.y==0 and way<0 or branch.y==rd.points.size()-1 and way>0) and branch.x!=0:
				continue
			if branch.x==c.road and way!=c.sign_dir:
				continue
			var s: float = rd.km[branch.y]
			var exit := pose(branch.x,s+way*CORNER,way)
			moves.append({road=branch.x,way=way,s=s,exit=exit,alignment=forward.dot(-exit.basis.z)})
	moves.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.alignment>b.alignment)
	if not moves.is_empty():
		var choice: Dictionary = moves.front()
		if rng.randf() < .27:
			var legal := moves.filter(func(m: Dictionary) -> bool: return m.alignment > -.71)
			if legal.size()>1:
				choice = legal[rng.randi_range(1,legal.size()-1)]
		if choice.road!=c.road:
			entry.turn = true
			entry.road = choice.road
			entry.way = choice.way
			entry.to = choice.exit
			entry.out_s = choice.s + choice.way*CORNER
	c.approach = entry

func travel(c: Driver, ds: float) -> void:
	if not c.approach.is_empty():
		c.approach.remaining -= ds
		if c.approach.turn and c.approach.remaining<CORNER:
			# Fit a cubic between offset lane centres on the level junction apron.
			var a: Vector3 = c.target.origin
			var b: Vector3 = c.approach.to.origin
			var ta := a-c.target.basis.z*CORNER*.62
			var tb: Vector3 = b+c.approach.to.basis.z*CORNER*.62
			c.crossing = {a=a, b=b, ta=ta, tb=tb, t=0.0,
				length=maxf(7.0,a.distance_to(b)*1.09), road=c.approach.road,
				way=c.approach.way, s=c.approach.out_s}
			c.approach.clear()
		elif c.approach.remaining<0:
			c.approach.clear()
	if not c.crossing.is_empty():
		var crossroad := c.crossing
		crossroad.t = minf(1.0,float(crossroad.t)+ds/crossroad.length)
		var a: Vector3 = crossroad.a
		var pos := a.bezier_interpolate(crossroad.ta,crossroad.tb,crossroad.b,crossroad.t)
		var tangent := a.bezier_derivative(crossroad.ta,crossroad.tb,crossroad.b,crossroad.t)
		if tangent.length_squared()>.001:
			c.target = Transform3D(Basis.looking_at(tangent.normalized(),Vector3.UP),pos)
		if crossroad.t>=1.0:
			c.road = crossroad.road
			c.sign_dir = crossroad.way
			c.d = crossroad.s
			c.crossing.clear()
		return
	c.d += ds*c.sign_dir
	if c.road==0:
		c.d = fposmod(c.d,roads[0].km[-1])
	c.target = pose(c.road,c.d,c.sign_dir,c.offset)

func limit(c: Driver) -> float:
	var max_v := minf(c.LIMIT[c.kind],roads[c.road].speed/3.6*c.cruise)
	var len := clampf(c.speed*1.85+7.0,13,70)
	var ahead := pose(c.road,c.d+len*c.sign_dir,c.sign_dir)
	var angle := c.target.basis.z.angle_to(ahead.basis.z)
	return minf(max_v, sqrt(4.7*len/maxf(.01,angle)))
