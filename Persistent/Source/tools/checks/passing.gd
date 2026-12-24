extends SceneTree
var host:Linefall
var flow:TrafficFlow
var r:RoadAtlas.Road
var ran:=0
var fail:=0

func _initialize()->void:run.call_deferred()
func check(ok:bool,what:String)->void:
	ran+=1
	if not ok:
		fail+=1
		print("FAIL ",what)
func run()->void:
	host=load("res://scenes/main.tscn").instantiate()
	host.debug_scripted=true
	root.add_child(host)
	flow=host.traffic
	host.weather.cycle=false
	host.weather.weather_auto=false
	r=host.atlas.roads[1]
	for dir:int in [1,-1]:
		await pass_test(dir)
	print("PASSING ",ran," failures ",fail)
	quit(1 if fail else 0)
func pass_test(dir:int)->void:
	var s:=3148. if dir==1 else 3908.
	host.relocate(r.at(s-57.*dir,dir,2.21,.06))
	flow.clear()
	flow.spawn_timer=300.
	var fast:Civilian=flow.pool[0]
	var slow:Civilian=flow.pool[6]
	var guard:Civilian=flow.pool[7]
	fast.wake(1,r,s,dir,flow.rng)
	fast.outer=true
	fast.velocity=30.
	fast.goal=30.
	fast.cruise=1.
	fast.target=r.at(s,dir,r.lane(s,true),.021)
	fast.global_transform=fast.target
	slow.wake(1,r,s+53.*dir,dir,flow.rng)
	slow.cruise=.81
	slow.velocity=17.4
	var arrival:=r.at(s-81.*dir,dir,2.21,.06)
	host.driver.teleport(arrival,-arrival.basis.z*69.)
	flow.passing_lane(fast,r)
	check(fast.lane_time<=0.,"fast player behind")
	host.driver.teleport(r.at(s-42.*dir,dir,2.21,.037))
	guard.wake(1,r,s-7.*dir,dir,flow.rng)
	guard.outer=false
	flow.passing_lane(fast,r)
	check(fast.lane_time<=0.,"occupied lane")
	guard.park()
	var before:=flow.passes
	var merged:=flow.returns
	var best:=INF
	var max_lateral:=.0
	var middle:=false
	var switched:=false
	var last:=r.lane(s,true)
	for i in 1410:
		await physics_frame
		var axis:=r.at(fast.s,dir)
		var offset:float=(fast.target.origin-axis.origin).dot(axis.basis.x)
		var arc:float=(fast.s-slow.s)*dir
		if fast.passing and arc>0.:switched=true
		if absf(arc)<7.:
			best=minf(best,fast.position.distance_to(slow.position))
			middle=true
		max_lateral=maxf(max_lateral,absf(offset-last))
		last=offset
		if i>500 and switched and fast.lane_time<=0. and fast.outer:break
	print("PASS DIR ",dir," closest ",snappedf(best,.01)," lateral step ",snappedf(max_lateral,.001)," passed ",flow.passes-before," returns ",flow.returns-merged," final gap ",snappedf((fast.s-slow.s)*dir,.1))
	check(flow.passes==before+1 and switched and middle,"pass")
	check(flow.returns==merged+1 and fast.outer and fast.lane_time<=0.,"return")
	check(not slow.crashed and not fast.crashed and best>3.55 and fast.running and slow.running,"clearance")
	check(max_lateral<.21,"lane interpolation")
