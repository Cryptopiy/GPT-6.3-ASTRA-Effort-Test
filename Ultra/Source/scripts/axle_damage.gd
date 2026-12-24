extends RefCounted

# Four independent front/rear suspension pick-up groups, indexed FL FR RL RR.
# The beam grid and the original wheel centres use the same body coordinates.
# Pose and function are derived from the current grid, including elastic motion
# and rewind. No damage percentage is used here.
var shift := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var toe := PackedFloat32Array([0,0,0,0])
var camber := PackedFloat32Array([0,0,0,0])
var health := PackedFloat32Array([1,1,1,1])
var rub := PackedFloat32Array([0,0,0,0])
var travel := PackedFloat32Array([0,0,0,0])
var _revision := -1
var _hubs := PackedVector3Array()
var _reach := 0.0
var _lever := 0.0
var _height := 0.0

func setup(car: RigidBody3D) -> void:
	_revision = -1
	var radius: float = car.spec.radius
	_reach = car.spec.dimensions.x*.207
	_lever = radius*.88
	_height = radius*1.10
	_hubs.clear()
	for i in 4:
		_hubs.append(car._anchors[i]+Vector3.UP*radius)
		shift[i] = Vector3.ZERO
		toe[i] = 0.0
		camber[i] = 0.0
		health[i] = 1.0
		rub[i] = 0.0
		travel[i] = car.spec.travel

func update(car: RigidBody3D) -> void:
	var frame = car.frame
	if _revision == frame.revision:
		return
	_revision = frame.revision
	var r: float = car.spec.radius
	for i in 4:
		var h := _hubs[i]
		var side := signf(h.x)
		var inside := Vector3.LEFT*side
		var arm := h+inside*(_reach*.55)-Vector3.UP*(r*.14)
		var leading: Vector3 = frame.sample(arm+Vector3.FORWARD*_lever)
		var trailing: Vector3 = frame.sample(arm+Vector3.BACK*_lever)
		var pivot := (leading+trailing)*.5
		var tower: Vector3 = frame.sample(arm+Vector3.UP*_height)
		var knuckle: Vector3 = frame.sample(h)
		var inboard: Vector3 = frame.sample(h+inside*_reach)
		var crossmember := knuckle-inboard
		var strut := tower-pivot
		var wishbone := trailing-leading

		# Approximate the local rotational component of the displacement
		# gradient from two perpendicular baselines. Translation alone can
		# shift a complete axle without introducing spurious toe or camber.
		var track := maxf(_reach*.38,_reach+side*crossmember.x)
		var sweep := atan2(wishbone.x,maxf(_lever*.55,2.*_lever+wishbone.z))
		var yaw_lateral := atan2(-side*crossmember.z,track)
		var bank := atan2(-strut.x,maxf(_height*.38,_height+strut.y))
		var bank_lateral := atan2(side*crossmember.y,track)
		var local_yaw := .39*sweep+.61*yaw_lateral
		camber[i] = clampf(.69*bank+.31*bank_lateral,-.40,.40)
		var hub := knuckle*.5+pivot*.32+tower*.18
		# The tie rod maintains its length between the rack (or rear toe
		# link) and a short trailing steering arm on the wheel carrier.
		# A transverse error at the rack becomes steering at the upright.
		var lever := .48*r
		var rack: Vector3 = frame.sample(h+inside*_reach+Vector3.BACK*lever)
		var delta := rack-hub
		var projection := sqrt(maxf(.01,_reach*_reach-delta.z*delta.z-delta.y*delta.y))
		var link_yaw := atan2(delta.x+side*(projection-_reach),lever)
		toe[i] = clampf(lerpf(local_yaw,link_yaw,.68),-.38,.38)
		shift[i] = hub.clamp(Vector3(-.42,-r*.45,-.55), Vector3(.42,r*.68,.55))

		# Strain in the arm, tower and crossmember drives bushing and damper
		# losses. Use length change to distinguish bending from rigid rotation.
		var arm_strain := absf((Vector3.BACK*2.*_lever+wishbone).length()/(2.*_lever)-1.)
		var strut_strain := absf((Vector3.UP*_height+strut).length()/_height-1.)
		var lateral_strain := absf((Vector3.RIGHT*side*_reach+crossmember).length()/_reach-1.)
		var shear := absf(sweep-yaw_lateral)+absf(bank-bank_lateral)
		var strain := maxf(arm_strain,maxf(strut_strain,lateral_strain))+.27*shear
		health[i] = 1.-smoothstep(.016,.44,strain)

		# Arch clearances in metres. A pushed-in lip first drags on the tyre,
		# then binds the wheel even with no brake input.
		var arch := h+Vector3.UP*(r*.25)
		var gap := .09 if car.index in [7,8] else .053
		var f: Vector3 = frame.sample(arch+Vector3.FORWARD*(r+gap))
		var b: Vector3 = frame.sample(arch+Vector3.BACK*(r+gap))
		var top: Vector3 = frame.sample(h+Vector3.UP*(r+gap))
		var interference := maxf(maxf(f.z-hub.z,hub.z-b.z),hub.y-top.y)-gap
		rub[i] = smoothstep(0.,r*.5,interference)
		travel[i] = car.spec.travel*(.36+.64*health[i])*(1.-rub[i]*.28)

	# Round-off accumulates in the elastic grid under symmetric loads.
	# Preserve the measured track and toe, cancelling only the common
	# steering bias of an intact, mirror-symmetric pair of wheel mounts.
	if car.damage==0. and frame.yielded==0:
		var reflect:=Vector3(-1,1,1)
		for j in [0,2]:
			var right:int=j+1
			if shift[j].distance_to(shift[right]*reflect)>.000025:continue
			if absf(toe[j]+toe[right])>.00004 or absf(camber[j]+camber[right])>.00004:continue
			shift[j]=(shift[j]+shift[right]*reflect)*.5
			shift[right]=shift[j]*reflect
			toe[j]=(toe[j]-toe[right])*.5
			toe[right]=-toe[j]
			camber[j]=(camber[j]-camber[right])*.5
			camber[right]=-camber[j]

func yaw(i: int, input: float) -> float:
	if i>=2:
		return toe[i]
	var response := (.42+.58*health[i])*(1.-rub[i]*.68)
	return toe[i]-input*response
