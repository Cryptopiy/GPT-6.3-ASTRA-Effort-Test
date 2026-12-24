extends SceneTree
const Driver = preload("res://scripts/vehicle/driver.gd")
const Rig = preload("res://scripts/vehicle/camera.gd")
var cam: Rig
var car: Driver
var world: Node3D
var dest: String
var warm := true

func _initialize() -> void:
	go.call_deferred()

func pose(pos: Vector3,focus: Vector3,f: float) -> void:
	cam.static_view=true
	cam.position=pos
	cam.look_at(focus)
	cam.fov=f
	car.shell.set_cockpit(false)

func capture(label: String) -> void:
	for j in (4 if warm else 2):
		await process_frame
		await RenderingServer.frame_post_draw
	warm=false
	var image:=root.get_texture().get_image()
	image.save_png(dest+label+".png")
	print("capture / ",label," / ",image.get_size())

func go() -> void:
	Catalog.boot()
	Bindings.install()
	dest=OS.get_environment("BASE")+"/tests/"
	world=Node3D.new()
	root.add_child(world)
	var sky:=Sky.new()
	var sm:=ProceduralSkyMaterial.new()
	sm.sky_top_color=Color("3468a6")
	sm.sky_horizon_color=Color("b5d7e9")
	sm.ground_horizon_color=Color("decfba")
	sm.ground_bottom_color=Color("a2acbc")
	sm.sky_curve=.28
	sky.sky_material=sm
	var we:=WorldEnvironment.new()
	var env:=Environment.new()
	env.sky=sky
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution=.72
	env.ambient_light_color=Color("abbacc")
	env.ambient_light_energy=.55
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.915
	we.environment=env
	world.add_child(we)
	var sun:=DirectionalLight3D.new()
	sun.light_energy=1.24
	world.add_child(sun)
	sun.light_color=Color("ffe5c3")
	sun.rotation_degrees=Vector3(-41,137,0)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=55
	var slab:=StaticBody3D.new()
	world.add_child(slab)
	slab.collision_layer=1
	var box:=BoxShape3D.new()
	box.size=Vector3(480,2,720)
	var hull:=CollisionShape3D.new()
	hull.position=Vector3.DOWN
	hull.shape=box
	slab.add_child(hull)
	for k in [0,1,2,3]:
		var road:=MeshInstance3D.new()
		slab.add_child(road)
		var surface:=PlaneMesh.new()
		surface.size=Vector2((480 if k==0 else (11 if k==1 else .135)),720)
		road.mesh=surface
		road.position=Vector3(([0,0,-3,4.5])[k],-.01+.0045*k,0)
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color((["a19b6e","555962","ece7c8","ede6d4"])[k])
		mat.roughness=.93
		mat.metallic=.01
		road.material_override=mat
	cam=Rig.new()
	world.add_child(cam)
	var args:=OS.get_cmdline_user_args()
	var ids: Array = range(10) if args.has("all") else [3]
	for i: int in ids:
		car=Driver.new()
		world.add_child(car)
		car.initialize(i,Catalog.standard(i))
		car.teleport(Transform3D(Basis.IDENTITY,Vector3.UP*.007))
		cam.mode=0
		cam.attach(car)
		var size:=car.spec.size
		pose(Vector3(-1.17,.578,1.246)*size.z,Vector3.UP*size.y*.491,27.5)
		await capture(car.spec.model+"_outside")
		if not args.has("all"):
			pose(Vector3(1.03,.484,-1.343)*size.z,Vector3.UP*size.y*.47,26.9)
			await capture("nose")
			for n in range(4):
				cam.mode=n
				cam.recenter()
				await capture("cam_"+str(n))
			car.absorb(Vector3(-.632,.56,-2.09),9,Vector3.ZERO)
			pose(Vector3(-4.73,2,-5.6),Vector3.UP*.671,30)
			await capture("damage1")
			car.absorb(Vector3(-.738,.46,-2.146),12,Vector3.ZERO)
			await capture("damage2")
			car.absorb(Vector3(.827,.52,.28),39.0,Vector3.ZERO)
			await capture("damage3")
			car.repair()
		else:
			cam.mode=2
			cam.recenter()
			await capture(car.spec.model+"_inside")
		car.remove_debris()
		car.free()
	world.free()
	quit()
