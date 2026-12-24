extends SceneTree
var g
var failures:=[]
func _initialize():go.call_deferred()
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failures.append(label)
func wait_frames(n):
	for j in n:await process_frame
func go():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.free_input=false
	var tr=g.traffic
	var e=g.events
	var car=g.car
	await wait_frames(24)
	var at=g.net.pose(0,42,2.68)
	g.command("traffic 0")
	await wait_frames(2)
	var a=tr.pool[0]
	tr.density=.02
	tr.initial=true
	tr.last_spawn=0.
	await wait_frames(5)
	car.place(g.net.pose(0,42,-3.31,-1))
	await wait_frames(169)
	print("leading car speed ",a.speed," distance ",car.position.distance_to(a.body.position)," active ",a.alive)
	check(a.speed<5 and a.alive,"AI brakes")
	car.place(g.net.pose(0,53,-3.31),-g.net.heading(0,53)*35.)
	await wait_frames(29)
	print("hits ",tr.hits," impact ",car.impact," wear ",car.wear)
	check(tr.hits>0,"dynamic contact")
	tr.density=1
	g.teleport(Vector2i(0,737))
	tr.clear()
	await wait_frames(635)
	g.teleport(Vector2i(2,407))
	await wait_frames(597)
	print("traffic turns ",tr.turns," active ",tr.active)
	check(tr.turns>0,"intersection")
	g.command("traffic 0")
	g.teleport(Vector2i(0,88))
	await wait_frames(10)
	car.input=Vector3(0,1,0)
	await wait_frames(93)
	var p=car.position
	var t=g.history.size()
	Input.action_press("rewind")
	await wait_frames(11)
	Input.action_release("rewind")
	check(g.history.size()<t and p.distance_to(car.position)>4,"rewind position")
	car.input=Vector3.ZERO
	g.teleport(Vector2i(9,191))
	await wait_frames(5)
	car.speed=29
	car.linear_velocity=g.net.heading(9,191)*29
	e.update(.1)
	for pt in e.field:
		car.position=pt
		e.update(.1)
	check(e.best.has("Через луга"),"country gates")
	var before=e.money
	g.hud.pearl()
	check(before>=300 and e.money==before-300 and e.pearl and car.setup.finish==3,"credits and coat")
	g.teleport(Vector2i(0,42))
	await wait_frames(5)
	g.open("garage")
	g.hud.set_tab(1)
	g.hud.row=4
	g.hud.adjust(1)
	g.open("")
	g.save_game()
	await wait_frames(4)
	var game2=load("res://main.tscn").instantiate()
	game2.savename=g.savename
	game2.garage=g.garage
	for item in g.garage:game2.kits.append(g.Driver.factory(item))
	game2.load_game(true)
	check(game2.events.pearl and game2.kits[g.current].band and game2.events.best.has("Через луга"),"fresh profile read")
	for node in [game2.climate.rain,game2.climate.key,game2.car,game2.cam,game2.land,game2.traffic,game2.climate,game2.events]:node.free()
	game2.free()
	print("FAILURES ",failures)
	quit(1 if failures else 0)
