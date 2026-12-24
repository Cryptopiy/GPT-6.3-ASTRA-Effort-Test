extends SceneTree
# A real roadside poplar, with the same input, damage, event and camera paths used in-game.
var g
var c
var failure:=false
var record:=false
var frame:=0
var hits:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	failure=failure or not ok
func wait_time(n:int):
	for i in n:
		await process_frame
		if record:frame+=1
func collision(p:Vector3,k:float,final:bool,detached:int):
	print("COLLISION ",p," at ",c.position," damage ",c.wear," total ",final," pieces ",detached," force ",k," frame ",frame)
	hits+=1
func begin(speed:float):
	var start=g.net.pose(0,33,-1.86)
	var target:=Vector3(-7.91,30.33,1462.82)
	var f:Vector3=(target-start.origin).normalized()
	start.basis=Basis.looking_at(f,Vector3.UP)
	c.place(start,speed*f)
	g.cam.snap=true
	g.delay=0.
	g.hud_time=18.
func run():
	record="--record" in OS.get_cmdline_user_args()
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	c=g.car
	c.crashed.connect(collision)
	g.command("traffic 0")
	g.climate.locked=true
	g.climate.hour=16.75
	await wait_time(3)
	if record:
		g.teleport(Vector2i(0,33))
		begin(30.)
		await wait_time(24)
		Input.action_press("look")
		for step in 39:
			g.cam.orbit.x=-2.05*smoothstep(0.,37.,step)
			g.cam.orbit.y=.13*smoothstep(0.,37.,step)
			await wait_time(1)
		await wait_time(13)
		Input.action_release("look")
		g.cam.orbit=Vector2.ZERO
	g.teleport(Vector2i(0,33))
	begin(68.)
	if not record:g.events.begin(12)
	await wait_time(25)
	check(c.wrecked and hits>0 and g.events.active<0,"roadside impact stops the event")
	check(not c.mesh.Wheel_FL.visible and not c.mesh.Door_L.visible and c.damage.pieces.size()>=11,"body and wheel detachment")
	Input.action_press("gas")
	await wait_time(41)
	check(c.wrecked and c.rpm==0 and c.engine_load==0,"engine cannot restart with throttle")
	Input.action_release("gas")
	if not record:
		Input.action_press("rewind")
		await wait_time(2)
		Input.action_release("rewind")
		check(not c.wrecked and c.wear==0 and c.mesh.Wheel_FL.visible and c.damage.pieces.is_empty(),"Z restores pre-crash geometry and wheel assemblies")
		g.teleport(Vector2i(0,33))
		begin(30.)
		await wait_time(55)
		check(c.wear>10 and c.wear<100 and not c.mesh.Bumper_Front.visible,"same obstacle at lower speed is survivable")
		g.command("paint #acec66")
		check(not c.mesh.Bumper_Front.visible and c.mesh.Door_R.material_override.albedo_color.is_equal_approx(Color("acec66")),"paint preserves damage")
		g.teleport(Vector2i(0,33))
		begin(68.)
		await wait_time(22)
	var ev:=InputEventKey.new()
	ev.keycode=KEY_R
	ev.physical_keycode=KEY_R
	ev.pressed=true
	g._input(ev)
	await wait_time(13)
	check(c.wear==0 and c.rpm>0 and c.grounded==4 and c.mesh.Bonnet.visible and c.mesh.Lights_Front.visible and c.damage.pieces.is_empty(),"R restores all parts and contacts")
	print("END failed=",failure)
	if record:g.shutdown()
	else:quit(int(failure))
