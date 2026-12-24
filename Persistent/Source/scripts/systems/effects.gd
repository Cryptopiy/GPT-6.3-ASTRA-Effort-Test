class_name RoadEffects
extends Node3D

const Bank=preload("res://scripts/systems/particles.gd")
const RUBBER:=Color(.89,.893,.915,.48)
var haze:=Bank.new()
var fire:=Bank.new()
var sparks:=Bank.new()
var glass:=Bank.new()
var rain:=preload("res://scripts/systems/rain.gd").new()
var tracks:=preload("res://scripts/systems/skids.gd").new()
var hot:=OmniLight3D.new()
var host
var car: DriveCar
var rng:=RandomNumberGenerator.new()
var budget:=PackedFloat32Array([.1,.6,.8,.4])
var blow:=.0
var burn:=.0
var engine_heat:=.0
var fresh_spark:=.0
var quality:=1.
var under_cover:=false
var refresh:=.0
var last_time:=.0
var dust_count:=0
var rubber_count:=0
var spray_count:=0
var splinters:=0
var marked:=false

func setup(game) -> void:
	host=game
	rng.seed=93407
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_mode=Node.PROCESS_MODE_ALWAYS
	add_child(rain)
	rain.setup(game)
	add_child(haze)
	add_child(fire)
	add_child(sparks)
	add_child(glass)
	haze.setup(Bank.Kind.HAZE,482)
	fire.setup(Bank.Kind.FLAME,68)
	sparks.setup(Bank.Kind.SPARK,188)
	glass.setup(Bank.Kind.SHARD,132)
	add_child(tracks)
	tracks.setup()
	hot.visible=false
	hot.light_color=Color("ff6420")
	hot.light_specular=.69
	hot.omni_range=5.4
	add_child(hot)
	host.changed_car.connect(attach)
	host.relocated.connect(clear)
	attach(0)

func attach(_id: int) -> void:
	car=host.driver
	car.impact.connect(impact)
	car.repaired.connect(clear)
	car.shell.shattered.connect(shatter)
	clear()

func clear() -> void:
	haze.clear()
	fire.clear()
	sparks.clear()
	glass.clear()
	tracks.clear()
	hot.visible=false
	blow=.0
	burn=.0
	engine_heat=.0
	fresh_spark=.0
	marked=false
	refresh=0.
	budget.fill(0.)

func random_vec(extent:=1.) -> Vector3:
	return Vector3(rng.randf_range(-extent,extent),rng.randf_range(-extent,extent),rng.randf_range(-extent,extent))

func shatter(world_pos: Vector3,extent: Vector3,momentum: Vector3,power: float) -> void:
	var axis:=car.global_basis
	var away:=(world_pos-car.global_position).normalized()
	var number:=clampi(int((14.+power*.8)*quality),9,33)
	var floor_y:=car.global_position.y+.035
	for i in number:
		var start:=world_pos+axis*(random_vec(.47)*extent)
		var launch:=momentum*.614+away*rng.randf_range(1.3,3.4)+random_vec(3.26)+Vector3.UP*1.16
		var stain:=Color("4bafb9").lerp(Color("ecfeff"),rng.randf())
		glass.spawn(start,launch,rng.randf_range(.022,.098),rng.randf_range(.74,1.81),stain,floor_y)
		splinters+=1

func shower(start: Vector3,dir: Vector3,intensity: float,number: int,ground: float) -> void:
	for k in number:
		var offset:=random_vec(.121)
		var shot:=random_vec(.76)+Vector3.UP*rng.randf_range(.04,.91)+dir*.653
		var push:=shot*rng.randf_range(2.5,clampf(intensity*.435+2.8,3.2,13.53))
		var color:=Color("ff5717").lerp(Color("ffca5d"),rng.randf())
		sparks.spawn(start+offset,push+car.linear_velocity*.27,rng.randf_range(.012,.039),rng.randf_range(.127,.59),color,ground)

func impact(local: Vector3,strength: float,total: float) -> void:
	# Fired by a contact in the physics integrator, only writes into existing
	# numeric pools. No physics objects are added during collision queries.
	var dims:=car.spec.size
	var pos:=car.global_transform*local.clamp(Vector3(-dims.x*.51,.19,-dims.z*.5),Vector3(dims.x*.51,dims.y,dims.z*.5))
	var outward:=(pos-car.global_position).normalized()
	var pale:=Color("b9af9e")
	pale.a=.322
	var tier:=clampf(strength*.046,0.,1.)
	for k in int((3.+tier*9.)*quality):
		var throw_v:=random_vec(1.985)+outward*1.32+Vector3.UP*1.1
		haze.spawn(pos+random_vec(.227),throw_v,rng.randf_range(.666,1.286),rng.randf_range(.376,.924),pale)
	shower(pos,outward,strength,int((8.+tier*35.)*quality),car.global_position.y+.039)
	blow=.16*tier
	if total>=1.:
		marked=true
		burn=.0
		for k in int(24.*quality):
			var pt:=car.global_transform*Vector3(rng.randf_range(-.867,.867),.541,rng.randf_range(-1.586,1.586))
			fire.spawn(pt,random_vec(2.176)+Vector3.UP*1.871,rng.randf_range(.57,1.14),rng.randf_range(.12,.367),Color(1,1,1,.9))
			shower(pt,(pt-car.global_position).normalized(),strength,3,car.global_position.y+.029)

func motes(dt: float,time: float) -> void:
	var rate:=smoothstep(3.2,32.,car.speed)
	var road_wet:=car.wetness if not under_cover else 0.
	var powder:float=host.weather.alpine*maxf(host.weather.rain,smoothstep(183.,237.,car.global_position.y))
	for k in 4:
		if not car.grounded[k]:continue
		var type: int=car.ground_ids[k]
		var kind: SurfaceSpec=Catalog.surfaces[type]
		var slip:=car.tire_slip[k]
		if k>=2:slip=maxf(slip,car.hand*.86*smoothstep(2.,6.,car.speed))
		var grit:=kind.loose
		var spray:=not grit and road_wet>.153
		var moving:=clampf(rate+.21*smoothstep(2.,11.,car.speed)+slip,0.,1.)
		if not grit and not spray and slip<.142:continue
		if moving<=0:continue
		# Meter the wake by distance. Stagger the pairs so that trailing
		# wheels pass through, and thicken, the mist from the front pair.
		var flow:float=maxf(.01,sqrt(moving)*clampf(12.+car.speed*1.89,20.,89.)*quality*(1. if k>=2 else .729))
		budget[k]+=dt*flow
		var pos:=car.ground_points[k]+car.ground_normals[k]*.077
		var outward:=car.global_basis.x*(-1. if k%2==0 else 1.)
		while budget[k]>=1.:
			budget[k]-=1.
			var momentum:=car.linear_velocity
			var start:=pos+random_vec(.053)-momentum*(budget[k]/flow+(.003 if k%2 else .0))
			var lift:=Vector3.UP*rng.randf_range(.42,1.18)
			var scatter:=outward*rng.randf_range(.114,1.136)+random_vec(.276)
			if grit:
				var col:=kind.dust.darkened(road_wet*.286).lerp(Color("bac8d1"),powder)
				col.a=(.059+.122*moving)*(1.-road_wet*.616)*(1.-powder*.409)
				var eddy:=sin(time*8.01+.917*k+pos.z*.146+pos.x*.291)
				start+=outward*rng.randf_range(-.076,.164)
				var swirl:=scatter*(1.231+.338*eddy)+lift*(.966+.29*eddy)+momentum*.052
				haze.spawn(start,swirl,rng.randf_range(.727,1.49)*(.783+rate*.923),rng.randf_range(.784,1.71),col)
				dust_count+=1
			elif spray:
				var tint:=Color("c8dae6").lerp(Color("e4e6ed"),powder)
				tint.a=.154*road_wet*(.184+rate*.94)
				haze.spawn(start,scatter+lift*rate*1.63+momentum*.105,rng.randf_range(.863,1.461),rng.randf_range(.376,.833),tint)
				spray_count+=1
			if slip>.147:
				var col:=RUBBER
				col.a=(.069+.269*slip)*(1.-road_wet*.741)*(.22 if grit else 1.)
				haze.spawn(start,lift+scatter+momentum*.057,rng.randf_range(.89,1.68),rng.randf_range(.88,1.73),col)
				rubber_count+=1
	tracks.step(car,time)

func damaged(dt: float,time: float) -> void:
	var fault:=smoothstep(.365,.928,car.damage)
	hot.visible=car.disabled or blow>.0
	var dir:=1. if car.spec.model=="Mirra" else -1.
	var powerplant:=car.global_transform*Vector3(-.038,car.spec.size.y*.465,dir*car.spec.wheelbase*.485)
	if hot.visible:
		hot.position=powerplant+Vector3.UP*.517
		hot.light_energy=.85+.79*sin(time*26.77)*sin(time*16.379)+1.44*blow*10.+1.13*float(car.disabled)
	if fault<=0.:return
	engine_heat+=dt*(3.5+fault*17.1)*quality
	while engine_heat>=1.:
		engine_heat-=1.
		var shade:=Color("beccd1").lerp(Color("25282b"),fault)
		shade.a=.197+.485*fault
		var plume:=random_vec(.427)+Vector3(.274,1.164+1.713*fault,.197)
		haze.spawn(powerplant+random_vec(.26)+Vector3.UP*.336,plume+car.linear_velocity*.317,rng.randf_range(.753,1.36)*(.665+.694*fault),rng.randf_range(1.095,2.369)+fault*.833,shade,-999.,.292 if car.disabled else .0)
	if not car.disabled:return
	burn+=dt
	fresh_spark+=dt
	while fresh_spark>.044/quality:
		fresh_spark-=.044/quality
		var pt:=powerplant+random_vec( .273)+Vector3.UP*.135
		var col:=Color(1.,.84,.47,.889)
		var scale:=1.-.366*smoothstep(5.,13.,burn)
		fire.spawn(pt,Vector3(.066,2.041,.139)+random_vec(.584),scale*rng.randf_range(.527,.839),rng.randf_range(.26,.54),col)
		if rng.randf()<.39:shower(pt,Vector3.UP,3.86,1,car.global_position.y)
		if burn<1.5 or rng.randf()<.268:
			fire.spawn(car.global_transform*Vector3(-.42,.39,dir*.11)+random_vec(.234),Vector3.UP*2.145+random_vec(.59),rng.randf_range(.36,.736)*scale,.37,col)
		if car.speed>3. and car.contacts>0:
			shower(car.position+Vector3.UP*.179+random_vec(.167),-car.linear_velocity.normalized(),car.speed,6,car.global_position.y+.168)

func _process(delta: float) -> void:
	if not host.loaded:return
	if get_tree().paused:
		rain.step(0.,under_cover)
		if host.camera.photo:
			for batch: Bank in [haze,fire,sparks,glass]:
				batch.step(0.,last_time,host.camera.global_basis,smoothstep(-.14,.27,host.weather.sun_height))
		return
	if host.tape.running:
		if not marked or tracks.count>0 or haze.count>0 or hot.visible:clear()
		marked=true
		return
	var dt:=minf(.096,delta)
	var clock: float=host.session_time
	quality=[.647,1.,1.22][host.weather.quality]
	refresh-=dt
	if refresh<=0.:
		refresh=.149
		var index: Vector2i=host.atlas.near(car.position,true)
		var road=host.atlas.drives[index.x]
		under_cover=road.structure[index.y]==2 and road.points[index.y].distance_squared_to(car.position)<81.
	rain.step(dt,under_cover)
	if not car.disabled:motes(dt,clock)
	else:tracks.step(car,clock)
	blow=maxf(0.,blow-dt)
	damaged(dt,clock)
	var cam:=get_viewport().get_camera_3d()
	var facing:=cam.global_basis if cam else Basis.IDENTITY
	var day:=smoothstep(-.14,.27,host.weather.sun_height)
	haze.light(host.weather.sunlight)
	for batch: Bank in [haze,fire,sparks,glass]:
		batch.step(dt,clock,facing,day)
	last_time=clock

