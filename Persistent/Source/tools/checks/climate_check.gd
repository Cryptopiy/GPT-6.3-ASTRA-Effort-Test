extends SceneTree

var game: Linefall
var count:=0
var mistakes:=0

func _initialize() -> void:
	drive.call_deferred()

func check(ok: bool,label: String) -> void:
	count+=1
	if not ok:
		print("FAIL ",label)
		mistakes+=1

func steps() -> void:
	for k in 24:await physics_frame

func log_skies(id: String) -> void:
	var sky:=game.weather
	print("%s / %s / height %.1f / alpine %.3f / dust %.3f / grip %.4f / haze %.5f"%[
		id,sky.local_title(),game.driver.position.y,sky.alpine,sky.dust(),game.driver.grip_weather,sky.env.fog_density])

func drive() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	game.debug_scripted=true
	root.add_child(game)
	var sky:=game.weather
	var curtain=game.effects.rain
	sky.cycle=false
	sky.weather_auto=false
	sky.set_hour(12.)
	game.traffic.set_density(0.)
	game.jump_to("valley")
	sky.change_weather(2)
	await steps()
	var warm:=game.driver.grip_weather
	var haze:=sky.env.fog_density
	log_skies("valley")
	check(sky.local_title()=="Дождь" and sky.alpine==0.,"warm")
	check(curtain.active and is_equal_approx(warm,sky.grip),"rain")
	game.jump_to("mountain")
	await steps()
	log_skies("mountain")
	check(sky.local_title()=="Мокрый снег" and sky.alpine>.2 and sky.alpine<.7,"sleet")
	var middle:=game.driver.grip_weather
	check(middle<warm and sky.env.fog_density>haze,"foothills")
	game.jump_to("vista")
	await steps()
	log_skies("vista")
	check(sky.local_title()=="Снег" and sky.alpine>.99,"snow")
	check(curtain.active and is_equal_approx(curtain.drops.get_shader_parameter("snow"),1.),"flakes")
	check(game.driver.grip_weather<middle and is_equal_approx(game.driver.grip_weather,warm*(1.-.125*.694)),"slush")
	sky.change_weather(4)
	game.camera.mode=2
	await steps()
	log_skies("storm")
	check(sky.local_title()=="Метель" and is_equal_approx(game.driver.grip_weather,.761*.875),"blizzard")
	check(curtain.lens.visible and curtain.active,"snow on glass")
	game.relocate(game.atlas.roads[0].at(9022.,1,1.45,.065))
	await steps()
	check(game.effects.under_cover and not curtain.active and not curtain.lens.visible,"dry tunnel")
	sky.change_weather(0)
	game.jump_to("canyon")
	await steps()
	check(sky.local_title()=="Ясно" and not curtain.active,"clear canyon")
	sky.change_weather(1)
	await steps()
	log_skies("canyon")
	check(sky.local_title()=="Пыль" and sky.dust()>.99,"dust")
	check(curtain.active and not curtain.lens.visible and sky.env.fog_density>haze,"dust not rain")
	check(is_equal_approx(game.driver.grip_weather,sky.grip),"dry grip")
	game.hud.change("garage")
	await process_frame
	await process_frame
	check(not curtain.active,"indoor")
	game.hud.change("drive")
	sky.change_weather(3)
	await steps()
	check(sky.local_title()=="Туман" and not curtain.active and sky.dust()==0.,"fog")
	sky.change_weather(2)
	await steps()
	log_skies("wet canyon")
	check(sky.dust()==0. and curtain.lens.visible,"rain washes out dust")
	game.jump_to("coast")
	await steps()
	log_skies("coast")
	check(is_equal_approx(game.driver.grip_weather,warm) and sky.alpine==0. and sky.canyon==0.,"coast")
	var last:=warm
	for i in 120:
		sky.sample_biome(Vector3(-450.,106.+i,-1400.))
		var grip:=sky.local_grip()
		check(grip<=last and last-grip<.003,"continuous "+str(i))
		last=grip
	print("CLIMATE ",count," FAILURES ",mistakes)
	game.finish()
