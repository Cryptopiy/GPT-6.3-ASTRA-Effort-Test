extends SceneTree
var g
var c
var index:=0
var tick:=0
var incidents:=0
var max_error:=0.
var max_speed:=0.
var last_tick:=0
var peak_nodes:=0
var memories:=[]
var end:=0
var started:=0
var info:=0
var air:=0
var longest:=0
var delta_sum:=0.
var errors:=0
func _initialize():go.call_deferred()
func go():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.traffic.density=0.
	g.free_input=false
	c=g.car
	g.teleport(Vector2i(0,1),0.)
	g.climate.locked=true
	end=g.net.roads[0].pos.size()+24
	started=Time.get_ticks_msec()
func _physics_process(dt):
	if not c:return false
	tick+=1
	if tick<21:return false
	var n=g.net
	var nearest:=INF
	var closest:=index
	for k in range(index-4,index+10):
		var d:float=c.position.distance_to(n.at(0,k))
		if d<nearest:nearest=d;closest=k
	if closest>index:
		index=closest
		last_tick=tick
	max_error=maxf(max_error,nearest)
	max_speed=maxf(max_speed,c.speed)
	if c.grounded==0:air+=1
	else:air=0
	longest=maxi(longest,air)
	if nearest>13 or tick-last_tick>371:
		print("RECOVER ",index," err=",nearest," pos=",c.position," speed=",c.speed," tick=",tick)
		g.teleport(Vector2i(0,index+2),0.)
		last_tick=tick
		incidents+=1
		if incidents>22:return true
	var v:float=c.speed
	var goal:float=95.
	var curve:=0.
	for j in range(0,52,3):
		var d1:Vector3=n.heading(0,index+j)
		var d2:Vector3=n.heading(0,index+j+6)
		d1.y=0
		d2.y=0
		var turn:=absf(d1.angle_to(d2))/24.
		curve=maxf(curve,turn)
		goal=minf(goal,sqrt(8.3/maxf(.0001,turn)+2.*7.1*maxf(0,j*4.-15.)))
	var ahead:float=clampf(4.8+v*.407,6,44)*.25
	var t:Vector3=n.at(0,index+int(ahead)).lerp(n.at(0,index+int(ahead)+1),fmod(ahead,1.))
	var local:Vector3=c.to_local(t)
	var angle:float=atan2(local.x,-local.z)
	var steer:float=atan(5.75*sin(angle)/maxf(2.,local.length()))
	var lock:float=deg_to_rad(c.spec.lock)/(1.+pow(v/13.5,1.66))
	var turn_input:=clampf(steer/lock,-1.,1.)
	c.input=Vector3(turn_input,clampf((goal-v)*.58,0.,1.),clampf((v-goal)*.45,0.,1.))
	if tick%500==0:
		var mem:=int(Performance.get_monitor(Performance.MEMORY_STATIC))/1048576
		peak_nodes=maxi(peak_nodes,get_node_count())
		memories.append(mem)
		if tick%3000==0:print("active ",g.events.active," progress ",g.events.progress," next ",g.events.check)
		if tick%3000==0:print("km %.2f  km/h %.1f  err %.2f  max %.1f  chunks %d   MB %d   t %d"%[index*.004,v*3.6,nearest,max_error,g.land.live.size(),mem,Time.get_ticks_msec()])
	if index>=end or tick>109000:
		print("FINAL index=%d/%d tick=%d corrections=%d max_center=%.3f kmh=%.1f airborne=%.2f peak_nodes=%d elapsed_ms=%d memory=%s best=%s"%[index,end,tick,incidents,max_error,max_speed*3.6,longest*.01,peak_nodes,Time.get_ticks_msec()-started,memories,g.events.best])
		return true
	return false
