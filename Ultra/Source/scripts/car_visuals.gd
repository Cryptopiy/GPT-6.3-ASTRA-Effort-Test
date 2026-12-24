extends Node3D

# The tyre and disc use the same displaced hub as the suspension ray.
# Each wheel mesh retains its original local pivot when wheels are exchanged.
var vehicle: RigidBody3D
var body: Node3D
var wheels: Array[MeshInstance3D] = []
var discs: Array[MeshInstance3D] = []
var base_wheels: Array[Mesh] = []
var base_discs: Array[Mesh] = []
var steering: Node3D
var stripes: MeshInstance3D
var decal:StandardMaterial3D
var tach: Node3D
var needle: Node3D
var shell: StandardMaterial3D
var rim: StandardMaterial3D
var tail: StandardMaterial3D
var head: StandardMaterial3D
var reverse: StandardMaterial3D
var lamps: Array[SpotLight3D] = []
var brake_light := OmniLight3D.new()
var _rim_style := -1
var _radius_scale := 1.0
var _state := -1
var _fx: Node3D
var damage_model := preload("res://scripts/car_damage.gd").new()

func attach(car: RigidBody3D) -> void:
	vehicle = car
	body = load(car.spec.model_path).instantiate()
	add_child(body)
	for corner in car.CORNERS:
		var wheel := body.find_child("Wheel_%s_*"%corner,true,false) as MeshInstance3D
		var disc := body.find_child("Disc_%s_*"%corner,true,false) as MeshInstance3D
		wheels.append(wheel)
		discs.append(disc)
		base_wheels.append(wheel.mesh)
		base_discs.append(disc.mesh)
	steering = body.find_child("Steering_*",true,false)
	tach = body.find_child("NeedleRPM_*",true,false)
	needle = body.find_child("NeedleSpeed_*",true,false)
	stripes = body.find_child("Stripes_*",true,false)
	for mesh: MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
		for j in mesh.mesh.get_surface_count():
			var mat := mesh.get_active_material(j) as StandardMaterial3D
			if not mat:
				continue
			var slot := mat.resource_name.get_slice("_",0)
			match slot:
				"Paint":
					if not shell:
						shell = mat.duplicate()
					mesh.set_surface_override_material(j,shell)
				"Tail":
					if not tail:
						tail = mat.duplicate()
						tail.emission_enabled = true
						tail.emission = Color("ff0719")
					mesh.set_surface_override_material(j,tail)
				"Headlight":
					if not head:
						head = mat.duplicate()
						head.emission_enabled = true
						head.emission = Color("e5f4ff")
					mesh.set_surface_override_material(j,head)
				"Reverse":
					if not reverse:
						reverse = mat.duplicate()
						reverse.emission_enabled = true
						reverse.emission = Color("d9eeff")
					mesh.set_surface_override_material(j,reverse)
				"Rim":
					if not rim:
						rim = mat.duplicate()
	# Shared emitters, toggled by brake and twilight state.
	var size: Vector3 = car.spec.dimensions
	for side in [-1.0,1.0]:
		var lamp := SpotLight3D.new()
		lamp.position = Vector3(size.x*side*0.305,size.y*0.55,-size.z*0.5)
		lamp.rotation.x = -0.11
		lamp.spot_range = 58.0
		lamp.spot_angle = 30.0
		lamp.spot_attenuation = 1.65
		lamp.spot_angle_attenuation = 2.1
		lamp.light_color = Color("fff4df")
		lamp.light_energy = 6.2
		lamp.visible = false
		add_child(lamp)
		lamps.append(lamp)
	brake_light.light_color = Color("ff2421")
	brake_light.omni_range = 2.4
	brake_light.position = Vector3(0,size.y*0.41,size.z*0.5+0.31)
	brake_light.visible = false
	add_child(brake_light)
	_fx = preload("res://scripts/car_effects.gd").new()
	add_child(_fx)
	_fx.attach(vehicle)
	if stripes:
		decal = stripes.mesh.surface_get_material(0).duplicate()
		for band: MeshInstance3D in body.find_children("Stripes*","MeshInstance3D",true,false):
			band.set_surface_override_material(0,decal)
	add_child(damage_model)
	damage_model.setup(self,car)

func _change_rims(style: int) -> void:
	if style == _rim_style:
		return
	_rim_style = style
	var donor: Node3D
	if style:
		var alternate: Resource = vehicle.roster[[3,2,4,9,2,6,5,8,7,0][vehicle.index]]
		if ResourceLoader.exists(alternate.model_path):
			donor = load(alternate.model_path).instantiate()
			_radius_scale = vehicle.spec.radius/alternate.radius
	if not donor:
		_radius_scale = 1.0
	for i in wheels.size():
		var wheel := wheels[i]
		if donor:
			var corner: String = vehicle.CORNERS[i]
			wheel.mesh = donor.find_child("Wheel_%s_*"%corner,true,false).mesh
			discs[i].mesh = donor.find_child("Disc_%s_*"%corner,true,false).mesh
		else:
			wheel.mesh = base_wheels[i]
			discs[i].mesh = base_discs[i]
		for j in wheel.mesh.get_surface_count():
			var mat := wheel.mesh.surface_get_material(j)
			wheel.set_surface_override_material(j,rim if mat and mat.resource_name.begins_with("Rim") else null)
	if donor:
		donor.free()

func paint() -> void:
	var options: Dictionary = vehicle.custom
	if shell:
		shell.albedo_color = Color(options.paint)
		shell.roughness = [0.24,0.74,0.22][options.finish]
		shell.metallic = [0.46,0.10,0.79][options.finish]
		shell.clearcoat_enabled = options.finish!=1
		shell.clearcoat = 0.73
		shell.clearcoat_roughness = 0.14
	if rim:
		rim.albedo_color = Color(options.rim_color)
	if decal:
		decal.albedo_color = Color(options.decal)
		damage_model.stripes()
		damage_model.sync_paint()
	_change_rims(options.rims)
	refresh()

func reset_fx() -> void:
	_fx.clear()
	damage_model.clear_effects()

func _process(_dt: float) -> void:
	refresh()

func refresh() -> void:
	var size := Vector3(1,_radius_scale,_radius_scale)
	for i in wheels.size():
		var car_height: float = vehicle.spec.radius
		var travel := clampf(vehicle.offsets[i],-vehicle.axles.travel[i],car_height * 0.23)
		var steer: float = vehicle.axles.yaw(i,vehicle.steering)
		var camber: float = vehicle.axles.camber[i]+(1 if i%2==0 else -1)*float(vehicle.custom.alignment)*0.046
		var axle := Basis(Vector3.UP,steer)*Basis(Vector3.BACK,camber)
		wheels[i].basis = axle*Basis(Vector3.RIGHT,vehicle.spin[i])*Basis.from_scale(size)
		discs[i].basis = axle*Basis.from_scale(size)
		var hub: Vector3 = vehicle._anchors[i]+vehicle.axles.shift[i]+Vector3.UP*(car_height+travel)
		wheels[i].position = hub
		discs[i].position = hub
	if tach and needle:
		tach.rotation.z = lerpf(2.206,-2.206,clampf(vehicle.rpm/vehicle.redline,0,1))
		needle.rotation.z = lerpf(2.206,-2.206,clampf(vehicle.speed/vehicle.spec.top_speed,0,1))
	if steering:
		steering.rotation.z = -vehicle.steering*4.2
	var stop: bool = vehicle.brake>0.12 or vehicle.handbrake
	var on: bool = vehicle.night and not vehicle.wrecked
	var back: bool = vehicle.gear<0
	var state := int(stop)+2*int(on)+4*int(back)
	if state==_state:
		return
	_state = state
	for i in lamps.size():
		lamps[i].visible = on and not damage_model.missing("LampFL" if i==0 else "LampFR")
	if head:
		head.emission_energy_multiplier = 4.0 if on else 0.12
	if tail:
		tail.emission_energy_multiplier = 5.5 if stop else (1.7 if on else 0.014)
	if reverse:
		reverse.emission_energy_multiplier = 4.5 if back else 0.0
	brake_light.visible = on and (stop or back) and not (damage_model.missing("LampRL") and damage_model.missing("LampRR"))
	brake_light.light_color = Color("fbfeff") if back else Color("ff241b")
	brake_light.light_energy = 2.1 if stop else 1.6
	damage_model.sync_paint()
