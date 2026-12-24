extends SceneTree

var failed := 0
var checks := 0
var g
func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failed += 1
		push_error(label)

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i in count:await process_frame

func run() -> void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await frames(10)
	g.traffic.density=0.
	g.traffic.reset()
	var car=g.v
	for i in 10:
		g.swap(i)
		car.configure({"stripes":true,"rims":1})
		var model=car._model
		var damage=model.damage_model
		var clean=damage.state
		var initial=damage.parts.Body.get_active_material(0)
		check(damage.parts.has("Hood") and damage.parts.has("LampFL") and damage.parts.has("BumperR"),"Separate panels %d"%i)
		car.apply_hit(Vector3(-.72,.61,-1.92),Vector3.BACK,.152,0)
		await frames(2)
		check(damage.missing("LampFL") and not damage.missing("LampFR") and damage.debris.size()==1,"Near lamp only %d"%i)
		damage.sync_frame()
		var skin=damage.parts.Body.get_active_material(0)
		var delta:Vector3=car.frame.sample(Vector3(-.72,.61,-car.spec.dimensions.z*.475))
		check(skin is ShaderMaterial and skin.get_shader_parameter("frame_field") is ImageTexture and delta.z>.005,"Bent front frame %d"%i)
		var light=damage.state
		g.Commands.run(g,"damage rear 45")
		await frames(2)
		check(damage.missing("BumperR") and damage.parts.Hood.visible and model.stripes.visible,"Rear panel %d"%i)
		check(not damage.missing("Deck") or not damage.parts.StripesRear.visible,"Removed decal %d"%i)
		var before=int(damage.debris.size())
		g.Commands.run(g,"damage left 12")
		await frames(2)
		check(damage.missing("MirrorL") and not damage.missing("MirrorR") and damage.missing("Glass"),"Mirror and glass %d"%i)
		car.configure({"paint":"ffff00"})
		check(damage.skins[model.shell].get_shader_parameter("tint")==Color.YELLOW,"Repaint %d"%i)
		g.Commands.run(g,"wreck")
		await frames(3)
		check(car.wrecked and model.wheels.filter(func(w):return not w.visible).size()>=2 and car.rpm==0,"Wreck %d"%i)
		check(damage.debris.size()>before and damage.debris.size()<=20 and damage.debris[0].top_level,"Independent rigid bodies %d"%i)
		check(not model.stripes.visible and not damage.parts.Hood.visible and not damage.parts.Glass.visible,"Panel visibility %d"%i)
		damage.clear_effects()
		damage.restore(light)
		check(not car.wrecked and damage.parts.Glass.visible and not damage.parts.LampFL.visible and car.lost_wheels==0,"Partial restore %d"%i)
		damage.restore(clean)
		check(car.damage==0 and damage.parts.LampFL.visible and model.stripes.visible and damage.parts.Body.get_active_material(0)==initial,"Original materials %d"%i)
		g.Commands.run(g,"wreck")
		await frames(2)
		g.repair()
		await frames(2)
		check(not car.wrecked and damage.debris.is_empty() and car.rpm>0 and model.wheels[0].visible,"Repaired %d"%i)
		print("Model ",car.spec.title," complete")
	g.swap(5)
	await frames(35)
	var tr:Transform3D=car.global_transform
	var wall:=StaticBody3D.new()
	var col:=CollisionShape3D.new()
	col.shape=BoxShape3D.new()
	col.shape.size=Vector3(6.,3.,1.)
	wall.add_child(col)
	root.add_child(wall)
	wall.global_transform=tr.translated_local(Vector3(0,.6,-5.7))
	car.linear_velocity=-tr.basis.z*47.
	await frames(15)
	check(car.wrecked and car._model.damage_model.debris.size()>8,"Live Jolt hit and breakup")
	check(car._model.damage_model.fx._fire_left>0.0,"Post-crash fire")
	wall.queue_free()
	var total=car._model.damage_model
	var history_size:int=g.history.size()
	g.menu("photo")
	var remaining:float=total.fx._fire_left
	await frames(6)
	check(total.fx._fire_left==remaining and g.free_cam.current,"Photo freezes fire")
	g.menu("")
	Input.action_press("accelerate")
	await create_timer(6.3).timeout
	check(car.rpm==0 and car.gear==0 and car.speed<1.0,"Held throttle on wreck")
	check(total.fx._fire_left<=0. and total.fx._batches[total.fx.SMOKE].visible_instance_count>0,"Smoke after fire expires")
	check(total.debris.size()>0,"Panels remain after fire")
	Input.action_release("accelerate")
	await create_timer(6.1).timeout
	check(car.wrecked and total.debris.is_empty(),"Debris expires, damage remains")
	check(g.history.size()==history_size and history_size>2,"Long inspection retains history")
	Input.action_press("rewind")
	await frames(9)
	Input.action_release("rewind")
	await frames(5)
	check(not g.backwards and not car.wrecked and car.lost_wheels==0 and car._model.damage_model.parts.Hood.visible,"Live rewind past wreck")
	g.Commands.run(g,"wreck")
	await frames(4)
	g.respawn()
	await frames(5)
	check(car.damage==0 and car._model.damage_model.debris.is_empty() and car._model.damage_model.fx._fire_left==0.,"R clears effects")
	print("Crash visuals: ",checks-failed,"/",checks)
	quit(1 if failed else 0)
