extends SceneTree
# End-to-end test. Reuses a normal DriveCar in the real main scene. Controls
# are gas, steering and brake only after the initial start-line placement.
var host: Linefall
var car: DriveCar
var r: RoadAtlas.Road
var d: float
var km: int
var started:=0
var finished:=0
var gate_count:=0
var expected:=0
var current:=0
var fastest:=0.
var deviation:=0.
var jump:=0.
var height:=0.
var failures:=0
var tick:=0
var mems: Array[float]=[]
var times:=PackedFloat32Array()
var tile_gap:=0
var worst_spike:=0
var reports: Array[Dictionary]=[]
var highest:=0.
var slow:=0
var stamp:=0
var start_clock:=0
var attempt:=0
var graphical:=false
var capture_route:=false
var last_frame:=0
var intervals:=PackedFloat64Array()
var render_peak:=0
var peak_calls:=0
var most_expensive:=0.
var worst_km:=0.
var shots_saved:=0

func sample_frame() -> void:
	var now:=Time.get_ticks_usec()
	if last_frame:
		var duration:=(now-last_frame)*.001
		intervals.append(duration)
		if duration>most_expensive:
			most_expensive=duration
			worst_km=d*.001
	last_frame=now
	render_peak=maxi(render_peak,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	peak_calls=maxi(peak_calls,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

func screenshot(kilometre: int) -> void:
	await RenderingServer.frame_post_draw
	var photo:=root.get_texture().get_image()
	var name:="user://checks/lap-%02d.png"%kilometre
	inspect(photo!=null and not photo.is_empty() and photo.save_png(name)==OK,"capture "+name)
	shots_saved+=1

func frame_report() -> void:
	process_frame.disconnect(sample_frame)
	inspect(not intervals.is_empty(),"rendered frames")
	if intervals.is_empty():return
	var elapsed:=0.
	var over_budget:=0
	for duration in intervals:
		elapsed+=duration
		if duration>1000./30.:over_budget+=1
	intervals.sort()
	var n:=intervals.size()
	print("DISPLAY ",RenderingServer.get_video_adapter_name()," / ",root.size," scale ",root.scaling_3d_scale," quality ",host.weather.quality," stills ",shots_saved)
	print("FULL RENDER frames %d FPS %.3f median %.2f ms p95 %.2f ms p99 %.2f ms max %.2f ms at %.3f km over_33ms %d peak_draws %d peak_primitives %d"%[n,1000.*n/elapsed,intervals[n/2],intervals[ceili(n*.95)-1],intervals[ceili(n*.99)-1],most_expensive,worst_km,over_budget,peak_calls,render_peak])

func _initialize() -> void:test.call_deferred()
func inspect(ok: bool,issue: String) -> void:
	if not ok:
		failures+=1
		if failures<8:print("FAIL ",issue," near ",snappedf(d,.1))

func launch(key: String) -> void:
	print("START ",key," tick ",tick)
	if key=="crown":
		started+=1
		current=0
func complete(k: String,value: float,record: bool) -> void:
	if k=="lap":
		finished+=1
		print("FINISH ",RoadEvents.stopwatch(value)," seconds ",snappedf(value,.01)," gates ",current," best ",record," credits ",host.profile.credits)
		inspect(current==expected and expected>80 and value>240. and value<900.,"result")
func crossed(i: int,total: int) -> void:
	if not host.events.active or host.events.active.key!="crown":return
	inspect(i==current+1,"checkpoint sequence")
	current=i
	expected=total
	gate_count+=1
func memory() -> float:
	return snappedf(Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.,.01)
func stream_sanity() -> void:
	var land:=host.ground
	inspect(land.full_mesh.size()<=25 and land.waiting.size()<=4,"tile capacity")
	var pos:=car.position
	var key:=Vector2i(floori((pos.x+2000.)*.005),floori((pos.z+2000.)*.005))
	if not land.full_mesh.has(key):
		tile_gap+=1
		inspect(land.far_mesh[key].visible,"terrain hole")
	var ids: Dictionary={}
	for k: Vector2i in land.full_mesh:
		var node: MeshInstance3D=land.full_mesh[k]
		inspect(is_instance_valid(node) and node.visible and not land.far_mesh[k].visible and not ids.has(node.get_instance_id()),"duplicate tile")
		ids[node.get_instance_id()]=1
	inspect(host.groves.active_count<1160 and host.groves.solids.size()<365,"foliage capacity")
	inspect(host.tape.frames.size()<=300,"history capacity")
func pilot(limit: float) -> bool:
	var diff:=car.position-r.at(d).origin
	d+=clampf(diff.dot(-r.at(d).basis.z),-1.7,3.)
	var frame:=r.at(d)
	var err:=(car.position-frame.origin).dot(frame.basis.x)
	var vertical:=car.position.y-frame.origin.y
	var i:=r.sample_index(d)
	deviation=maxf(deviation,absf(err))
	jump=maxf(jump,car.air_time)
	height=maxf(height,absf(vertical))
	if absf(err)>r.widths[i]-.215 or absf(vertical)>1.5 or car.disabled or car.position.y<0:
		print("DEPART ",car.position," err ",err," delta ",vertical," velocity ",car.speed," at ",d)
		return false
	var speed:=car.speed
	if speed<.94:slow+=1
	else:slow=0
	if slow>400:return false
	fastest=maxf(fastest,speed)
	var lead:=clampf(speed*.19,2.8,13.5)
	var future:=r.at(d+lead)
	var wheel_max:=deg_to_rad(car.spec.lock_deg)/(1.+.043*speed+.00171*speed*speed)
	var v:=maxf(speed,6.)
	var side:=car.linear_velocity.dot(frame.basis.x)
	var curve:=-future.basis.z.dot(frame.basis.x)/lead
	var need:=clampf(v*v*curve-err*5.4-side*3.16,-9.5,9.5)
	var spin:=-car.angular_velocity.dot(car.basis.y)
	var yaw:=need/v
	var beta:=atan2(car.lateral_speed,v)
	var steer:=atan2(car.spec.wheelbase*yaw,v)+.101*(yaw-spin)+need*.00075-beta*.317
	car.wheel_input=clampf(steer/wheel_max,-1.,1.)
	var cap:=limit
	for n in range(0,115,4):
		var j: int=(i+n)%(r.num-1)
		var radius:=7.4/maxf(.0001,absf(r.curve[j]))
		cap=minf(cap,sqrt(radius+12.34*maxf(.0,n*4.-speed*.448)))
	car.accelerator=clampf((cap-speed)*.257,0,1)
	car.brake_key=clampf((speed-cap)*.408,0,1)
	return true
func test() -> void:
	host=load("res://scenes/main.tscn").instantiate()
	host.debug_scripted=true
	root.add_child(host)
	host.weather.weather_auto=false
	host.weather.cycle=true
	host.traffic.set_density(.0)
	r=host.atlas.roads[0]
	car=host.driver
	host.events.started.connect(launch)
	host.events.result.connect(complete)
	host.events.check.connect(crossed)
	var args:=OS.get_cmdline_user_args()
	var repeats:=2 if args.has("twice") else 1
	graphical=DisplayServer.get_name()!="headless"
	if graphical:
		capture_route=args.has("shots")
		if capture_route:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://checks"))
		if args.has("low"):host.weather.set_quality(0)
		if args.has("reduced"):host.set_render_scale(.75)
		host.weather.set_hour(10.8)
	d=-107.
	host.relocate(r.at(d,1,0.,.069))
	for k in 112:await physics_frame
	host.hud.hint_time=0.
	var before:=memory()
	var nodes:=host.get_child_count()
	var child_count:=host.ground.get_child_count()
	print("WARM / memory MiB ",before," ground nodes ",child_count," initial pose ",car.position)
	if graphical:process_frame.connect(sample_frame)
	start_clock=Time.get_ticks_msec()
	stamp=Time.get_ticks_usec()
	while d<r.length*repeats+88. and tick<80000*repeats:
		await physics_frame
		tick+=1
		var now:=Time.get_ticks_usec()
		var ms:=(now-stamp)*.001
		stamp=now
		times.append(ms)
		if ms>highest:
			highest=ms
			worst_spike=tick
		if not pilot(78.):
			inspect(false,"left course")
			break
		if tick%30==0:stream_sanity()
		if d>=r.length*(attempt+1)+88. and attempt+1<repeats:
			# Start and finish share a gate. Leave the cooldown intact and
			# line up for a separate run-up once past the finish.
			print("REPEAT memory MiB ",memory()," gates ",gate_count)
			attempt+=1
			d=r.length*attempt-107.
			car.wheel_input=0.
			car.accelerator=0.
			car.brake_key=0.
			host.relocate(r.at(d,1,0.,.069))
			for k in 112:await physics_frame
			stamp=Time.get_ticks_usec()
			continue
		var index:=floori((d-37.)/1000.)
		if index>km or (d>=36.7 and mems.is_empty()):
			km=index
			var used:=memory()
			var item:={"km":km,"t":snappedf(tick*.01,.01),"gates":gate_count,"mem_MiB":used,"kmh":snappedf(car.speed*3.6,.1),"groups":host.groves.active_count,"tile":host.ground.full_mesh.size(),"nodes":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))}
			reports.append(item)
			print("SAMPLE ",JSON.stringify(item))
			mems.append(used)
			if capture_route and km>=0:screenshot(km)
		if tick>500 and d>r.length*attempt+148. and not host.events.active and (d<r.length*(attempt+1)+36.):
			inspect(false,"missed active lap")
			break
	inspect(finished==repeats and started==repeats and host.profile.best.has("crown"),"full crossing")
	await process_frame
	await process_frame
	var land:=host.ground
	inspect(host.get_child_count()==nodes and land.get_child_count()==land.far_mesh.size()+land.full_mesh.size()+3,"no orphans")
	inspect(car.damage<.001,"no impacts")
	times.sort()
	var dur:=Time.get_ticks_msec()-start_clock
	print("GAME LAP meters ",snappedf(d+107+195*attempt,.01)," / completed ",finished," / gates ",gate_count," / damage ",car.damage," max kmh ",snappedf(fastest*3.6,.1)," deviation ",snappedf(deviation,.001),"m height err ",snappedf(height,.001)," air ",snappedf(jump,.01))
	print("TILES built ",host.ground.built," max ",host.ground.max_tiles," gap samples ",tile_gap," nodes at finish ",host.ground.get_child_count()," RAM start ",before," min ",mems.min()," max ",mems.max()," finish ",memory())
	if graphical:frame_report()
	print("PHYSICS STEPS " if graphical else "NON-RENDERING ticks ",tick," wall_s ",dur*.001," ms median ",times[times.size()/2]," p95 ",times[floori(times.size()*.95)]," p99 ",times[floori(times.size()*.99)]," max ",highest," at tick ",worst_spike)
	print("FULL LAP FAILURES ",failures)
	FileAccess.open("user://lap_graphics.json" if graphical else "user://lap_samples.json",FileAccess.WRITE).store_string(JSON.stringify(reports))
	quit(1 if failures else 0)

