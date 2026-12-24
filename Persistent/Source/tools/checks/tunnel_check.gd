extends SceneTree
# Run with graphics, no fixed FPS. First two entries use automatic lights.
# By default a third pass switches off the player lamps for comparison.
const Pilot=preload("res://scripts/systems/road_pilot.gd")
var host: Linefall
var bot: Pilot
var failed:=false
func _initialize() -> void:
	run.call_deferred()
func control() -> void:
	if bot and not bot.pilot(57.):failed=true
func run() -> void:
	host=load("res://scenes/main.tscn").instantiate()
	host.debug_scripted=true
	root.add_child(host)
	host.traffic.set_density(.0)
	host.weather.set_quality(0)
	host.set_render_scale(.75)
	host.weather.cycle=false
	host.weather.weather_auto=false
	host.weather.set_hour(14.3)
	for frame in 5:await process_frame
	assert(host.driver.shell.find_children("*","SpotLight3D",true,false).size()==2)
	physics_frame.connect(control)
	var r:=host.atlas.roads[0]
	for run_id in ([1,2] if OS.get_cmdline_user_args().has("short") else [1,2,3]):
		var start:=8638.
		var pose:=r.at(start,1,0.,.091)
		host.relocate(pose)
		host.driver.teleport(pose,-pose.basis.z*49.5)
		host.driver.lights_mode=0 if run_id<3 else 2
		host.camera.recenter()
		bot=Pilot.new(host.driver,r,start)
		var times:=PackedFloat64Array()
		var show:=false
		var under:=false
		var previous:=Time.get_ticks_usec()
		var peak:=.0
		var where:=.0
		for i in 2000:
			await process_frame
			var now:=Time.get_ticks_usec()
			var dt:=(now-previous)*.001
			previous=now
			if bot.d<8687.:continue
			var changed:=host.driver.shell.headlamps!=show or host.effects.under_cover!=under
			if changed or dt>310. or (bot.d>=8800. and bot.d<8830.):
				print("EVENT pass ",run_id," d ",snappedf(bot.d,.01)," frame ",snappedf(dt,.01)," ms / cabin ",host.effects.under_cover," headlights ",host.driver.shell.headlamps," lamps ",host.routekit.active_lights)
			show=host.driver.shell.headlamps
			under=host.effects.under_cover
			times.append(dt)
			if dt>peak:
				peak=dt
				where=bot.d
			if bot.d>=8982. or failed:break
		if times.is_empty() or bot.d<8982. or host.driver.damage>.01 or not under or show!=(run_id<3):
			failed=true
			break
		times.sort()
		print("PASS ",run_id," frames ",times.size()," median ",times[times.size()/2]," p95 ",times[ceili(times.size()*.95)-1]," peak ",peak," at ",where," damage ",host.driver.damage," d ",bot.d)
		bot=null
		if failed:break
	print("TEST FAILED ",failed)
	host.finish()
