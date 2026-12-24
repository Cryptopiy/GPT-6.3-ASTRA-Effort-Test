extends Node3D

# Match only exact shared spline samples. A closed route contributes its seam once.
static func junctions(roads: Array) -> Dictionary:
	var seen := {}
	var junction_map := {}
	for r in range(roads.size()):
		var p: PackedVector3Array = roads[r].points
		for i in range(p.size() - int(p[0] == p[-1])):
			var pt := p[i]
			var entry := Vector2i(r, i)
			if not seen.has(pt):
				seen[pt] = entry
			elif seen[pt].x != r:
				if not junction_map.has(pt):
					junction_map[pt] = [seen[pt]]
				junction_map[pt].append(entry)
	for branches in junction_map.values():
		branches.sort_custom(func(a: Vector2i,b: Vector2i) -> bool:
			var va: float = roads[a.x].speed
			var vb: float = roads[b.x].speed
			return va > vb or (va == vb and a.x < b.x))
	return junction_map

# One scheduler manages the entire fleet. Lane decisions run at 10 Hz,
# population at 3.3 Hz and only motion/rigid-body feedback at physics rate.
signal horn(position: Vector3)
const Finish := preload("res://scripts/traffic_finish.gd")
const Driver := preload("res://scripts/traffic_driver.gd")
const Lanes := preload("res://scripts/traffic_lanes.gd")
const Rivals := preload("res://scripts/traffic_rivals.gd")
const FLEET := [0,1,2,3,4,5,0,0,1,5,0,1,2,3,0,5,0,1,0,5,2,0]
const CULL := 485.0
var density := .66
var hour := 13.0
var night := false
var player: RigidBody3D
var cars: Array[Driver] = []
var parked: Array[StaticBody3D] = []
var lanes := Lanes.new()
var rivals := Rivals.new()
var _world
var _rng := RandomNumberGenerator.new()
var _last := Vector3.ZERO
var _refresh := 0.0
var _think := 0.0
var _contacts: Array[Driver] = []
var _camera: Camera3D
var _beams: Array[SpotLight3D] = []
var _light_slots := PackedInt32Array([-1,-1])

func setup(world, vehicle: RigidBody3D) -> void:
	_world = world
	player = vehicle
	_rng.seed = 24114
	lanes.build(world.roads,junctions(world.roads),_rng)
	var models := Finish.library()
	for i in FLEET.size():
		var c := Driver.new()
		c.create(self,i,FLEET[i],models[Finish.variant(FLEET[i],i,false)])
		c.body.body_entered.connect(_contact.bind(c))
		cars.append(c)
	for j in 2:
		var beam := SpotLight3D.new()
		beam.visible = false
		beam.light_color = Color("ffe6ad")
		beam.spot_range = 26.0
		beam.spot_angle = 28.0
		beam.spot_angle_attenuation = 1.8
		beam.spot_attenuation = 1.1
		beam.shadow_enabled = false
		add_child(beam)
		_beams.append(beam)
	if "parking" in world:
		for tr: Transform3D in world.parking:
			_park(tr,models)
	reset()

func _park(tr: Transform3D, models: Array[PackedScene]) -> void:
	var kind: int = [0,5,1,0][parked.size()%4]
	var body := StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 6
	var mesh := models[Finish.variant(kind,parked.size(),true)].instantiate()
	for part: MeshInstance3D in mesh.find_children("*","MeshInstance3D",true,false):
		part.visibility_range_end = 205
		Finish.dress(part,kind,parked.size(),true)
	Finish.contact(mesh,Driver.SIZES[kind])
	body.add_child(mesh)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Driver.SIZES[kind]-Vector3(.08,.32,.1)
	shape.shape = box
	shape.position.y = box.size.y*.5+.2
	body.add_child(shape)
	add_child(body)
	body.global_transform = tr
	parked.append(body)

func reset() -> void:
	for c in cars:
		c.retire()
	_contacts.clear()
	_refresh = .3
	_think = 0
	_last = player.global_position
	_camera = get_viewport().get_camera_3d()
	_balance(true)

func active_count() -> int:
	var count := 0
	for c in cars:
		count += int(c.active)
	return count

func start_race(route: PackedVector3Array) -> void:
	stop_race()
	rivals.start(self,route)

func stop_race() -> void:
	rivals.stop()

func race_progress() -> Array[float]:
	return rivals.progress

func _contact(other: Node, c: Driver) -> void:
	if c.active and not c.broken and (other == player or other is PhysicsBody3D):
		if not _contacts.has(c):
			_contacts.append(c)

func _signal(c: Driver) -> void:
	if c.beep_cd<=0:
		c.beep_cd = 5
		horn.emit(c.body.global_position)

func _physics_process(dt: float) -> void:
	if not is_instance_valid(player):
		return
	rivals.advance(dt)
	var pos := player.global_position
	if _last.distance_squared_to(pos)>120.0*120.0:
		reset()
	_last = pos
	for c in _contacts:
		if c.active and not c.broken:
			_signal(c)
			c.collision()
	_contacts.clear()
	_refresh -= dt
	if _refresh<=0:
		_refresh = .30
		_camera = get_viewport().get_camera_3d()
		_balance(false)
	_think -= dt
	var think_now := _think<=0
	if think_now:
		_think = .1
	for c in cars:
		if not c.active:
			continue
		var dist := c.body.global_position.distance_to(pos)
		if not c.broken:
			if think_now:
				_plan(c)
			c.brake = c.desired < c.speed-.7 or c.desired<.5
			var rate := 8.4 if c.desired<c.speed else (2.1 if c.kind in [2,3,4] else 3.5)
			c.speed = move_toward(c.speed,c.desired,dt*rate)
			c.offset = move_toward(c.offset,1 if c.passing>=0 else 0,dt*.65)
			lanes.travel(c,c.speed*dt)
		c.advance(dt,dist,night)
	_lamps(think_now)

func _lamps(refresh: bool) -> void:
	if refresh:
		_light_slots.fill(-1)
		var first := 75.0*75.0
		var second := first
		for c in cars:
			if not c.active or c.broken or (not night and c.beep_cd<4.46):
				continue
			var d := player.global_position.distance_squared_to(c.body.global_position)
			if d<first:
				second = first
				first = d
				_light_slots[1] = _light_slots[0]
				_light_slots[0] = c.slot
			elif d<second:
				second = d
				_light_slots[1] = c.slot
	for i in _beams.size():
		var beam := _beams[i]
		if _light_slots[i]<0:
			beam.visible = false
			continue
		var c := cars[_light_slots[i]]
		var blink := c.beep_cd>4.48 and (c.beep_cd>4.83 or c.beep_cd<4.66)
		beam.visible = c.active and not c.broken and (blink or night)
		if beam.visible:
			var car_size: Vector3 = Driver.SIZES[c.kind]
			beam.global_transform = c.body.global_transform.translated_local(
				Vector3(0,clampf(car_size.y*.46,.65,1.2),-car_size.z*.5-.04)).rotated_local(Vector3.RIGHT,-.135)
			var fade := 1.0-smoothstep(51,75,c.body.global_position.distance_to(player.global_position))
			beam.light_energy = (5.8 if blink else 2.35)*fade

func _population() -> int:
	if density<=0:
		return 0
	var pos := player.global_position
	var multiplier := 1.0
	if pos.z< -550:
		multiplier = .67
	elif pos.z>600 and pos.x<200:
		multiplier = .78
	elif pos.x>1050:
		multiplier = 1.12
	if hour<5.8 or hour>=22:
		multiplier *= .43
	elif (hour>=7 and hour<10) or (hour>=16 and hour<19):
		multiplier *= 1.18
	return clampi(roundi(15*density*multiplier),1,cars.size())

func _outside(pos: Vector3) -> bool:
	if pos.distance_squared_to(player.global_position)>395*395 or not is_instance_valid(_camera):
		return true
	var eye := _camera.global_position
	return -_camera.global_basis.z.dot(eye.direction_to(pos))<.1

func _balance(warm: bool) -> void:
	var pos := player.global_position
	var wanted := _population()
	var count := active_count()
	for c in cars:
		if not c.active:
			continue
		var p := c.body.global_position
		var outside := _outside(p)
		var clear := wanted==0 or pos.distance_squared_to(p)>CULL*CULL or (outside and count>wanted)
		var expired := (c.crash_age>7 or c.idle_time>18) and outside
		if clear or expired or p.y< -10:
			c.retire()
			count -= 1
	if not warm and wanted>0:
		count = _feed_ahead(wanted,count)
	if count>=wanted:
		return
	# Seed the opening vista before the first frame. Later spawns always take
	# place behind the camera or beyond the visibility range of the meshes.
	if warm:
		var nearest: Dictionary = _world.nearest(pos)
		var r: int = nearest.road
		var anchor: float = lanes.roads[r].km[nearest.index]
		for i in mini(wanted,2):
			var s: float = anchor + [88.0,207.0][i]
			if r==0:
				s = fposmod(s,lanes.roads[r].km[-1])
			if s>lanes.roads[r].km[-1]-24:
				continue
			var way := 1 if i==0 else -1
			if _spawn(cars[i],r,s,way,true):
				count += 1
	if count>=wanted:
		return
	var center := lanes.cell(pos)
	var bucket := []
	for x in range(center.x-3,center.x+4):
		for z in range(center.y-3,center.y+4):
			var key := Vector2i(x,z)
			if lanes.bins.has(key):
				bucket.append_array(lanes.bins[key])
	if bucket.is_empty():
		return
	for attempt in 100:
		if count>=wanted:
			break
		var coord: Vector2i = bucket[_rng.randi_range(0,bucket.size()-1)]
		var rd: Dictionary = lanes.roads[coord.x]
		var pt: Vector3 = rd.points[coord.y]
		var dist := pos.distance_to(pt)
		if dist<68 or dist>456:
			continue
		var c := cars[_rng.randi_range(0,cars.size()-1)]
		if c.active:
			continue
		if c.kind==4 and (night or pt.x>990 or pt.z< -500 or pt.z>570 or rd.speed>100):
			continue
		if c.kind in [2,3] and rd.surface!="asphalt":
			continue
		var s: float = rd.km[coord.y]
		var way := 1 if _rng.randf()<.5 else -1
		# Favor inbound routes in the outer ring, particularly at high speed.
		var direction: Vector3 = rd.side[coord.y].cross(Vector3.UP)
		if dist>365 and _rng.randf()<.77:
			way = 1 if direction.dot(pos-pt)>0 else -1
		if _spawn(c,coord.x,s,way,warm):
			count += 1

# Side roads sometimes dominate the 500 m neighbourhood. Keep a commuter
# coming along the player's own road when the view up it would be empty.
func _feed_ahead(wanted: int, count: int) -> int:
	var pos := player.global_position
	var near: Dictionary = _world.nearest(pos)
	var r: int = near.road
	var rd: Dictionary = lanes.roads[r]
	var j: int = near.index
	if lanes.reserved.has(r) or pos.distance_squared_to(rd.points[j])>40*40:
		return count
	var axis: Vector3 = rd.side[j].cross(Vector3.UP)
	var way := 1 if axis.dot(-player.global_basis.z)>0 else -1
	var road_distance: float = rd.km[j]
	var retiree: Driver
	var behind := -120.0
	for c in cars:
		if not c.active:
			continue
		var forward_depth := (c.body.global_position-pos).dot(axis)*way
		if c.road==r and not c.broken:
			var gap := (c.d-road_distance)*way
			if r==0:
				gap = fposmod(gap,rd.km[-1])
			if gap>0 and gap<290:
				return count
		if forward_depth<behind and _outside(c.body.global_position):
			behind = forward_depth
			retiree = c
	if count>=wanted and retiree==null:
		return count
	var s := -1.0
	# On hairpins 440 m along the lane can be only 150 m as the crow flies.
	# Probe farther along the spline until reaching the edge of the visible ring.
	var offset := _rng.randf_range(408,440)
	for k in 22:
		var candidate := road_distance + way*(offset+29*k)
		if r==0:
			candidate = fposmod(candidate,rd.km[-1])
		if candidate<26 or candidate>rd.km[-1]-26:
			continue
		var i: int = rd.km.bsearch(candidate)
		if rd.apron[i]<24:
			continue
		var p: Vector3 = rd.points[i]
		var d := pos.distance_to(p)
		if d>456 or d<110 or not _outside(p):
			continue
		s = candidate
		break
	if s<0:
		return count
	var start := _rng.randi_range(0,cars.size()-1)
	for n in cars.size():
		var c := cars[(start+n)%cars.size()]
		if c.active or c.kind not in [0,1,5]:
			continue
		var direction := way if _rng.randf()<.33 else -way
		if _spawn(c,r,s,direction,false):
			if count>=wanted:
				retiree.retire()
				return count
			return count+1
		break
	return count

func _spawn(c: Driver,r: int,s: float,way: int,warm: bool) -> bool:
	if lanes.reserved.has(r):
		return false
	var tr := lanes.pose(r,s,way)
	if not warm and not _outside(tr.origin):
		return false
	if tr.origin.distance_squared_to(player.global_position)<53*53:
		return false
	for other in cars:
		if other.active and other.body.global_position.distance_squared_to(tr.origin)<41*41:
			return false
	c.cruise = _rng.randf_range(.74,.998)
	var speed := minf(Driver.LIMIT[c.kind],float(lanes.roads[r].speed)*c.cruise/3.6)
	c.spawn(r,s,way,speed,tr)
	return true

func _plan(c: Driver) -> void:
	lanes.prepare_turn(c)
	c.desired = lanes.limit(c)
	c.yielding = false
	if not c.approach.is_empty():
		if c.approach.turn:
			c.desired = minf(c.desired,sqrt(56+9.4*maxf(0,c.approach.remaining-14)))
		if c.approach.yield_to!=c.road and c.approach.remaining>12:
			var wait := _give_way(c)
			c.yielding = wait
			var hold := sqrt(11*maxf(0,c.approach.remaining-16.0))
			c.desired = minf(c.desired,hold if wait else maxf(5.4,hold))
	if not c.crossing.is_empty():
		c.desired = 7.8
	var origin := c.target.origin
	var forward := -c.target.basis.z
	if c.passing>=0:
		var passed := cars[c.passing]
		if not passed.active or (passed.target.origin-origin).dot(forward)< -11.0 or not c.approach.is_empty():
			c.passing = -1
	_obstacle(c,player.global_position-origin,player.linear_velocity,2.5)
	for other in cars:
		if not other.active or other==c:
			continue
		var gap := other.body.global_position-origin
		if gap.length_squared()>90.0*90.0:
			continue
		if other.slot==c.passing and not other.broken:
			continue
		var ahead := gap.dot(forward)
		if ahead<.5:
			continue
		if ahead<33 and ahead>17 and other.road==c.road and c.sign_dir==other.sign_dir and c.desired>other.speed+5 and absf(gap.dot(c.target.basis.x))<2:
			if _can_pass(c,other):
				c.passing = other.slot
				continue
		var v := Vector3.ZERO if other.broken else -other.target.basis.z*other.speed
		_obstacle(c,gap,v,Driver.SIZES[other.kind].z*.5)

func _give_way(c: Driver) -> bool:
	var pt: Vector3 = c.approach.point
	var pp := player.global_position
	var pv := player.linear_velocity
	if pt.distance_to(pp)<11 or (pv.dot(pt-pp)>0 and pt.distance_to(pp)<pv.length()*2.1+7):
		return true
	for other in cars:
		if c==other or not other.active:
			continue
		var delta := pt-other.body.global_position
		if delta.length_squared()<11*11:
			return true
		if other.road==c.approach.yield_to and delta.length()<other.speed*2.3+7 and delta.dot(other.target.basis.z)<0:
			return true
	return false

func _obstacle(c: Driver, gap: Vector3, v: Vector3, half: float) -> void:
	var along := gap.dot(-c.target.basis.z)
	if along<.4 or along>90 or absf(gap.dot(c.target.basis.x))>2.53 or absf(gap.y)>6:
		return
	var lead_speed := maxf(0,v.dot(-c.target.basis.z))
	var clear := maxf(0.0,along-half-Driver.SIZES[c.kind].z*.5-2.7)
	var safe := minf(sqrt(lead_speed*lead_speed+13.2*clear),lead_speed*.42+clear*.7)
	if clear<.35:
		safe = 0
	c.desired = minf(c.desired,safe)
	if along<19 and lead_speed<1 and player.global_position.distance_to(c.target.origin)<22:
		_signal(c)

func _can_pass(c: Driver, leader: Driver) -> bool:
	if c.passing>=0 or c.offset>.0 or c.kind in [2,3,4] or leader.passing>=0:
		return false
	if not c.approach.is_empty() or not c.crossing.is_empty():
		return false
	if lanes.roads[c.road].width<11 or leader.speed>c.desired*.64:
		return false
	# Require clear pavement for the entire maneuver including a safety margin
	# for a car approaching at the posted speed.
	var pos := c.target.origin
	var span := c.desired*6.0
	var forward := -c.target.basis.z
	for link: Dictionary in lanes.links[c.road]:
		if pos.distance_to(link.p)<span+20:
			return false
	var probe := lanes.pose(c.road,c.d+span*c.sign_dir,c.sign_dir)
	if forward.dot(-probe.basis.z)<.982 or absf((probe.origin-pos).dot(c.target.basis.x))>14:
		return false
	if player.global_position.distance_to(pos)<span*1.8 and forward.dot(player.global_position-pos)> -20:
		return false
	for other in cars:
		if not other.active or other==c or other==leader:
			continue
		var ahead := (other.target.origin-pos).dot(forward)
		if ahead> -15 and ahead<span*(2 if c.sign_dir!=other.sign_dir else 1) and other.road==c.road:
			return false
	return true
