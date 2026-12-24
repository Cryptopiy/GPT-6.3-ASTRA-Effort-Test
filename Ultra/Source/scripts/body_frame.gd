extends RefCounted

# The same lattice provides the skin, suspension pick-ups and Jolt hulls.
const DATA := preload("res://data/body_sections.json")
const COUNT := 195
const SLICE := 15
const HEADER := 6
var rest := PackedVector3Array()
var pos := PackedVector3Array()
var links := PackedInt32Array()
var strain := PackedFloat32Array()
var profile := PackedFloat32Array()
var floor_y := 0.0
var revision := 0
var tears := 0
var yielded := 0
var peak := 0.0
var work := 0.0
var moving := false
var shapes: Array[ConvexPolygonShape3D] = []
var _indices: Array[PackedInt32Array] = []
var _last := PackedVector3Array()
var _solver
var _dimensions: Vector3
var _saved := PackedFloat32Array()
var _quiet := 0.0
var _dirty := false
var _weight := 0.0

func setup(v: RigidBody3D) -> void:
	if not _solver:
		_solver = ClassDB.instantiate(&"RidgeLattice")
		assert(_solver!=null,"RidgeLattice extension missing")
	_dimensions = v.spec.dimensions
	floor_y = v.spec.radius*.49
	profile = PackedFloat32Array(DATA.data[v.index])
	_weight = v.spec.mass
	var args := PackedFloat32Array([_weight,_dimensions.x,_dimensions.z,floor_y])
	args.append_array(profile)
	var ids: PackedFloat32Array = _solver.run(0,args)
	links = PackedInt32Array(Array(ids))
	_read(_solver.run(5,PackedFloat32Array()))
	rest = pos
	if shapes.is_empty():
		# Two stations per longitudinal block. Four separate lanes retain
		# the notch made by a narrow pole in the middle of the bumper.
		for z in range(0,12,2):
			for x in 4:
				var ids_here := PackedInt32Array()
				for k in 3:
					for y in 3:
						for j in 2:
							ids_here.append(x+j+5*y+(z+k)*SLICE)
				_indices.append(ids_here)
				var shape := ConvexPolygonShape3D.new()
				shape.margin = .016
				shapes.append(shape)
				var owner := CollisionShape3D.new()
				owner.name = "Cell_%d_%d"%[z,x]
				owner.shape = shape
				v.add_child(owner)
	flush(true)

func set_weight(value: float) -> void:
	if not _solver or is_equal_approx(_weight,value):return
	_solver.run(7,PackedFloat32Array([value]))
	_weight = value

func reset() -> void:
	if not _solver: return
	_read(_solver.run(6,PackedFloat32Array()))
	moving = false
	_quiet = 0.
	flush(true)

func strike(p: Vector3,n: Vector3,speed: float,zone: int,span: Vector2) -> void:
	_solver.run(2,PackedFloat32Array([p.x,p.y,p.z,n.x,n.y,n.z,speed,zone,span.x,span.y]))
	_saved = PackedFloat32Array()
	_quiet = 0.
	moving = true

func advance(dt: float, accel: Vector3, alpha: Vector3) -> void:
	# Idle/straight cruising can sleep. Driving loads excite elastic motion
	# without changing beam rest lengths until their yield stress is reached.
	if not moving and accel.length_squared()<49. and alpha.length_squared()<16.:
		return
	var data: PackedFloat32Array = _solver.run(1,PackedFloat32Array([dt,accel.x,accel.y,accel.z,alpha.x,alpha.y,alpha.z]))
	_read(data)
	if data[4]<.035 and data[5]==0 and accel.length_squared()<49. and alpha.length_squared()<16.:
		_quiet += dt
	else:_quiet = 0.
	moving = _quiet<.09

func _read(data: PackedFloat32Array) -> void:
	assert(data.size()==HEADER+COUNT*3+links.size()/2)
	peak=data[0]
	tears=int(data[1])
	yielded=int(data[2])
	work=data[3]
	pos=data.slice(HEADER,HEADER+COUNT*3).to_byte_array().to_vector3_array()
	strain=data.slice(HEADER+COUNT*3)
	_dirty=true
	_saved=PackedFloat32Array()
	revision+=1

func snapshot() -> PackedFloat32Array:
	if _saved.is_empty():
		_saved=_solver.run(3,PackedFloat32Array())
	return _saved

func restore(data: PackedFloat32Array) -> void:
	if data.is_empty() or data==_saved:return
	var result: PackedFloat32Array = _solver.run(4,data)
	_read(result)
	_saved=data
	_quiet=0.
	moving=result[4]>.015 or result[5]>0
	flush(true)

func flush(force:=false) -> void:
	# Called outside _integrate_forces. No changes to the scene tree or
	# Jolt shape registry while the solver is iterating the old manifold.
	if not _dirty and not force:return
	if _last.size()!=pos.size():
		_last=pos.duplicate()
		force=true
	var delta:=.004 if moving else .0006
	for i in shapes.size():
		var changed:=force
		if not changed:
			for j in _indices[i]:
				if _last[j].distance_squared_to(pos[j])>delta*delta:
					changed=true
					break
		if changed:
			var points:=PackedVector3Array()
			for j in _indices[i]:
				points.append(pos[j])
			shapes[i].points=points
	# Only advance reference positions used by updated sections. A shared
	# boundary may drift by at most the same tolerance between two rebuilds.
	for j in pos.size():
		if force or _last[j].distance_squared_to(pos[j])>delta*delta:_last[j]=pos[j]
	_dirty=false

func _row(i: int,wx: float,wy: float) -> Vector3:
	return (pos[i]-rest[i]).lerp(pos[i+1]-rest[i+1],wx).lerp(
		(pos[i+5]-rest[i+5]).lerp(pos[i+6]-rest[i+6],wx),wy)

func sample(p: Vector3) -> Vector3:
	var x:=clampf(2.+p.x/(.24*_dimensions.x),0.,4.)
	var z:=clampf(6.+p.z*12./(.95*_dimensions.z),0.,12.)
	var iz:=mini(11,int(z))
	var ix:=mini(3,int(x))
	var wz:=z-iz
	var top:=lerpf(profile[iz],profile[iz+1],wz)
	var y:=clampf(2.*(p.y-floor_y)/(top-floor_y),0.,2.)
	var iy:=mini(1,int(y))
	var i:=ix+5*iy+iz*SLICE
	return _row(i,x-ix,y-iy).lerp(_row(i+SLICE,x-ix,y-iy),wz)
