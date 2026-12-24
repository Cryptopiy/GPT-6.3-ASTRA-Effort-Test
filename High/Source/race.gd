extends Node3D
# Route coordinates are unwrapped sample indices relative to the last grid slot.
# Each step spans approximately two metres. Only lookup wraps at a lap boundary.
const TRACKS=[
	["Береговой рывок","СПРИНТ",0,415,1,4],
	["Серпантин","ГОРЫ",2450,850,1,8],
	["Красная дуга","КАНЬОН",6700,550,1,5],
	["Пыль Оро","ГРУНТ",23030,750,1,7],
	["Кольцо Альба","КОЛЬЦО",12118,4198,2,22]
]
const LEVELS=["Новичок","Спорт","Эксперт"]
const DRIVERS=["Луна","Матео","Ирис","Кай","Данте"]
const LIVERIES=["10c9cf","ffc316","a36aff","ed284b","eff4ff"]
var g
var w
var p
var selected:=0
var level:=1
var active:=false
var finished:=false
var remaining:=0.
var elapsed:=0.
var progress:=0.
var gates:Array[int]=[]
var checked:=0
var opponents:Array=[]
var position_in_race:=6
var wrong_way:=false
var far_time:=0.
var cue_time:=0.
var cue_pitch:=0.
var notice:=""
var notice_time:=0.
var saved_mark:=Vector2.INF
var record_set:=false
var standings=[]
var decorations:Node3D
var guide:MeshInstance3D
var guide_mesh=ImmediateMesh.new()
var guide_mat=StandardMaterial3D.new()
var guide_at:=-100
var route_start:=0
var finish:=0
var width:=6.
var lap_length:=0
var route_id:=0
var launch_speed:=0.
var solo_limit:=0.
var mesh_cache={}
var race_view=preload("res://race_view.gd").new()
func setup(main):
	g=main
	w=g.world
	p=g.player
	guide=MeshInstance3D.new()
	guide.mesh=guide_mesh
	guide.cast_shadow=0
	add_child(guide)
	guide_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	guide_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	guide_mat.albedo_color=Color("44ffe1")
func key_for_record()->String:
	return "gp_%d_%d_%d"%[selected,level,g.id]
func best_time()->float:
	return float(g.best.get(key_for_record(),0))
func point(i:int)->int:
	return w.advance(route_start,i)
func flat_at(i:int)->Vector2:
	return w.flat(w.road[point(i)])
func label_time(seconds:float)->String:
	var ms=roundi(seconds*1000)
	return "%02d:%02d.%03d"%[ms/60000,(ms/1000)%60,ms%1000]
func cue(hz:float):
	cue_time=.145
	cue_pitch=hz
func announce(s:String,duration=1.2):
	notice=s
	notice_time=duration
func add_landmark(model:String,i:int,side:float,scale_factor:float):
	var n=point(i)
	var t=w.tangent(n)
	var xy=flat_at(i)-t.orthogonal()*side
	var o=MeshInstance3D.new()
	o.mesh=w.props[model]
	o.position=Vector3(xy.x,w.height(xy),xy.y)
	o.rotation.y=atan2(-t.x,-t.y)+(PI if side<0 else 0.)
	o.scale=Vector3.ONE*scale_factor
	o.visibility_range_end=400.
	decorations.add_child(o)
func start():
	if active:cleanup()
	else:saved_mark=g.mark
	active=true
	finished=false
	g.toggle("")
	g.mark=Vector2.INF
	g.nav.update_route(p.p,g.mark)
	var track=TRACKS[selected]
	route_start=track[2]
	route_id=w.rid[route_start]
	lap_length=track[3]
	finish=lap_length*track[4]
	width=w.W[route_id]
	g.go(route_start)
	g.region=w.region(p.p)
	g.timer=0.
	p.teleport(route_start,1.86)
	p.hit_timer=0.
	p.shock=0.
	p.slip=0.
	p.landing=0.
	p.rpm=940.
	p.dust.emitting=false
	p.car.rotation=Vector3.ZERO
	p.car.position=Vector3.ZERO
	p.throttle=0.
	p.surface=w.surface(p.p,p.n)
	g.traffic.honk=0.
	checked=0
	progress=0.
	remaining=3.
	elapsed=0.
	position_in_race=6
	wrong_way=false
	far_time=0.
	notice_time=0.
	record_set=false
	standings.clear()
	gates.clear()
	decorations=Node3D.new()
	add_child(decorations)
	for lap in track[4]:
		for i in range(1,track[5]+1):
			var marker=lap*lap_length+roundi(float(lap_length)*i/track[5])
			gates.append(marker)
			if lap==0:
				for side in [-1,1]:add_landmark("Flag",marker,side*(width+.54),1.09)
	# The first sprint ends at a permanent arch.
	if selected!=0:add_landmark("Gate",finish,0.,width/6.1)
	var chosen=[5,4,6,3,2,0,1,7,8,9]
	if selected==3:chosen=[7,8,6,1,4,0,3,2,5,9]
	elif selected==1:chosen=[4,1,9,2,3,0,5,6,7,8]
	elif selected==2:chosen=[3,0,8,5,9,2,4,1,7,6]
	chosen.erase(g.id)
	for j in 5:
		var spec=g.list[chosen[j]]
		var node=preload("res://driver.gd").new()
		add_child(node)
		node.setup(w)
		node.spawn(spec,[LIVERIES[j],0,[0,0,0,0,0,0,0,0]])
		batch_body(node)
		var side=1.86 if j%2 else -1.86
		var bot={"node":node,"name":DRIVERS[j],"car":spec.title,"color":Color(LIVERIES[j]),
			"s":float(12-j*2)-.5,"lane":side,"aim":side,"v":0.,"time":0.,
			"factor":[.94,.98,.915,1.,.97][j],"delay":[.25,.36,.18,.13,.31][j],
			"spin":0.,"index":j,"cool":0.}
		opponents.append(bot)
		pose(bot,0.)
	launch_speed=minf(p.spec.traction*8.96*{"AWD":1.,"RWD":.82,"FWD":.68}[p.spec.layout],p.spec.power*735.5*.74/(p.spec.mass*16.))
	solo_limit=p.max_kph()/3.6
	guide_at=-100
	draw_guide()
	cue(510)
	g.follow(.016)
# Keep moving wheels and emissive lamps independent, merge stationary trim.
func batch_body(driver):
	var key=driver.spec.title+driver.paint_mat.albedo_color.to_html()
	var pieces=[]
	for o in driver.car.get_children():
		if o.name.begins_with("Lights") or o.name.begins_with("Wheel") or o.name.begins_with("Reverse"):continue
		o.visible=false
		if o.name.begins_with("Disc"):continue
		pieces.append(o)
	if not mesh_cache.has(key):
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		var verts=PackedVector3Array()
		var norms=PackedVector3Array()
		var indices=PackedInt32Array()
		var colors=PackedColorArray()
		for o in pieces:
			for i in o.mesh.get_surface_count():
				var data=o.mesh.surface_get_arrays(i)
				var c=o.get_active_material(i).albedo_color
				var offset=verts.size()
				for j in data[Mesh.ARRAY_INDEX]:indices.append(offset+j)
				for v in data[Mesh.ARRAY_VERTEX]:
					verts.append(o.transform*v)
					colors.append(c)
				norms.append_array(data[Mesh.ARRAY_NORMAL])
		arrays[Mesh.ARRAY_VERTEX]=verts
		arrays[Mesh.ARRAY_NORMAL]=norms
		arrays[Mesh.ARRAY_INDEX]=indices
		arrays[Mesh.ARRAY_COLOR]=colors
		var body=ArrayMesh.new()
		body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		body.surface_set_material(0,w.mat_flat)
		mesh_cache[key]=body
		for wheel in driver.wheels:
			mesh_cache[key+str(wheel[0].name)]=w.combine(wheel[0])
	var merged=MeshInstance3D.new()
	merged.mesh=mesh_cache[key]
	driver.car.add_child(merged)
	for wheel in driver.wheels:
		var o=wheel[0]
		for i in o.mesh.get_surface_count():o.set_surface_override_material(i,null)
		o.mesh=mesh_cache[key+str(o.name)]
func cleanup():
	for bot in opponents:
		bot.node.free()
	opponents.clear()
	if is_instance_valid(decorations):decorations.free()
	guide_mesh.clear_surfaces()
func leave():
	cleanup()
	active=false
	finished=false
	cue_time=0.
	g.mark=saved_mark
	g.toggle("")
	g.go(point(clampi(roundi(progress)+3,0,finish+3)))
	g.timer=0.
	if g.test=="":g.save_profile()
func recover():
	# Rejoin on the most recently passed gate or at the grid.
	progress=float(gates[checked-1]) if checked>0 else 0.
	p.teleport(point(int(progress)),0.)
	p.landing=0.
	far_time=0.
	wrong_way=false
	p.hit_timer=.75
	g.cam_snap=true
	announce("Возврат на трассу")
func pose(b:Dictionary,dt:float):
	var car=b.node
	var i=floori(b.s)
	var fraction=b.s-i
	var center=flat_at(i).lerp(flat_at(i+1),fraction)
	var d=(flat_at(i+3)-flat_at(i-2)).normalized()
	var xy=center-d.orthogonal()*b.lane
	car.p=xy
	car.visible=p.p.distance_squared_to(xy)<165000
	if not car.visible:return
	var grade=(w.road[point(i+2)].y-w.road[point(i-2)].y)/8.
	var bank=(w.height(xy-d.orthogonal())-w.height(xy+d.orthogonal()))*.5
	car.position=Vector3(xy.x,w.height(xy)+.025,xy.y)
	car.rotation=Vector3(atan(grade),atan2(-d.x,-d.y)-clampf((b.aim-b.lane)*.041,-.075,.075),atan(bank))
	b.spin=fmod(b.spin-b.v*dt/car.wheels[0][1].y,TAU)
	for j in car.wheels.size():
		car.wheels[j][0].rotation.x=b.spin
		car.discs[j].rotation.x=b.spin
	car.head.emission_energy_multiplier=1.4 if g.weather.daylight<.5 else .26
func advance_bot(b:Dictionary,dt:float):
	if elapsed<b.delay:return
	if b.time>0.:
		b.v=move_toward(b.v,0.,dt*7.5)
		b.s+=dt*b.v*.5
		pose(b,dt)
		if b.s>finish+28 or b.v<1.:b.node.visible=false
		return
	var i=int(b.s)
	# Look ahead in both directions of curvature, slowing before an apex.
	var tangent=w.tangent(point(i))
	var next=w.tangent(point(i+14))
	var turn=tangent.angle_to(next)
	var bend=maxf(absf(turn),absf(next.angle_to(w.tangent(point(i+29)))))
	var dirt=route_id>=5
	var factor=b.factor*[.78,1.,1.18][level]
	var limit=minf(solo_limit*.91,59.)*factor
	var corner=sqrt(28.*11.8/maxf(.028,bend))*factor
	var target_speed=minf(limit,corner)*(1.-g.weather.wet*.17)*(.81 if dirt else 1.)
	var accel=clampf(launch_speed,4.1,11.3)*factor*(.7 if dirt else 1.)*(1.-g.weather.wet*.17)
	accel*=clampf(29./maxf(10.,b.v),.48,1.)
	b.cool-=dt
	var lanes=minf(2.44,width-1.1)
	var blocked=INF
	var leader_speed=0.
	var alternate=-lanes if b.lane>0 else lanes
	var clear=true
	for other in opponents:
		if b==other or other.time>0:continue
		var gap=(other.s-b.s)*2.
		if gap>0 and gap<blocked and absf(b.lane-other.lane)<2.24:
			blocked=gap
			leader_speed=other.v
		if gap> -6. and gap<13 and absf(other.lane-alternate)<2.25:clear=false
	var player_gap=(progress-b.s)*2.
	var side=w.lateral(point(roundi(progress)),p.p)
	if absf(player_gap)<35 and p.p.distance_to(b.node.p)<40:
		if player_gap>0 and player_gap<blocked and absf(side-b.lane)<2.3 and (absf(side)>.45 or p.speed>2.):
			blocked=player_gap
			leader_speed=maxf(0.,p.speed)
		if player_gap> -6. and player_gap<13 and absf(side-alternate)<2.35:clear=false
	if blocked<16 and target_speed>leader_speed+1 and clear and b.cool<=0:
		b.aim=alternate
		b.cool=2.
	elif b.cool<=0 and blocked>22 and clear and absf(turn)>.14:
		b.aim=-signf(turn)*lanes
		b.cool=1.6
	if blocked<13.:
		target_speed=minf(target_speed,maxf(0.,leader_speed+(blocked-5.2)*1.14))
	var new_lane=move_toward(b.lane,b.aim,dt*3.9)
	for other in opponents:
		if other!=b and absf(other.s-b.s)<2.52 and absf(new_lane-other.lane)<2.17:
			new_lane=b.lane
			break
	b.lane=new_lane
	b.node.tail.emission_energy_multiplier=1.9 if b.v>target_speed+1. else .27
	b.v=move_toward(b.v,target_speed,dt*(accel if target_speed>b.v else 12.8))
	b.s+=dt*b.v*.5
	if b.s>=finish:
		b.time=elapsed-(b.s-finish)*2./maxf(b.v,.1)
	pose(b,dt)
	if p.hit_timer<=0. and not p.air and absf(player_gap)<4.25 and absf(side-b.lane)<2.01 and p.p.distance_to(b.node.p)<4.6:
		var normal=-tangent.orthogonal()*signf(side-b.lane+.001)
		var contact=(p.p-b.node.p).normalized() if absf(player_gap)>1.15 else normal
		p.damage.strike(contact,(tangent*b.v-p.vel).dot(contact)*.78)
		if p.damage.wreck:return
		if player_gap< -1.8 and p.speed>b.v:
			p.vel=p.vel.lerp(tangent*b.v,.65)
		p.vel+=normal*2.2
		p.shock=.27
		p.hit_timer=.21
		b.v*=.91
		b.aim=-lanes if side>b.lane else lanes
		b.cool=1.3
func locate():
	var best=INF
	var found=progress
	# Limit projection to the current section even at crossing roads.
	var prior=floori(progress)
	for j in range(maxi(-30,prior-6),mini(finish+5,prior+7)):
		var a=flat_at(j)
		var delta=flat_at(j+1)-a
		var t=clampf((p.p-a).dot(delta)/maxf(delta.length_squared(),.0001),0.,1.)
		var d=p.p.distance_squared_to(a+t*delta)
		if d<best:
			best=d
			found=j+t
	progress=found
	wrong_way=p.vel.dot(w.tangent(point(prior)))< -3.5
	return sqrt(best)
func countdown(dt:float):
	var old=ceili(remaining)
	remaining=maxf(0.,remaining-dt)
	if ceili(remaining)!=old:
		cue(1010 if remaining==0 else 510)
		if remaining==0:announce("СТАРТ!",.82)
func tick(dt:float):
	if not active or finished:return
	elapsed+=dt
	notice_time=maxf(0.,notice_time-dt)
	var distance=locate()
	far_time=far_time+dt if distance>width+5 else 0.
	if far_time>2.5 or distance>45 or progress<= -25:recover()
	var marker=gates[checked]
	if progress>=marker:
		if distance<=width+.54:
			checked+=1
			if marker!=finish:
				cue(860)
				announce(("КРУГ 2 / 2" if marker==lap_length else "ТОЧКА   %d / %d"%[checked,gates.size()]),.83)
		elif progress>marker+2:
			recover()
			announce("Пропущены ворота",1.65)
	position_in_race=1
	for b in opponents:
		advance_bot(b,dt)
		if p.damage.wreck:return
		if b.time>0 or b.s>progress:position_in_race+=1
	if checked==gates.size():complete()
	else:draw_guide()
func complete():
	finished=true
	g.toggle("podium")
	cue(1220)
	var key=key_for_record()
	record_set=best_time()==0 or elapsed<best_time()
	if record_set:g.best[key]=elapsed
	g.best[key+"_rank"]=mini(position_in_race,int(g.best.get(key+"_rank",7)))
	var rows=opponents.duplicate()
	rows.sort_custom(func(a,b):
		if a.time>0 and b.time>0:return a.time<b.time
		if a.time>0 or b.time>0:return a.time>0
		return a.s>b.s)
	for b in rows:
		standings.append([b.name,b.car,b.color,label_time(b.time) if b.time>0 else "ещё %d м"%maxi(1,ceili((finish-b.s)*2.))])
	standings.insert(position_in_race-1,["ВЫ",p.spec.title,p.paint_mat.albedo_color,label_time(elapsed)])
	if g.test=="":g.save_profile()
func draw_guide():
	var index=roundi(progress)
	if absi(index-guide_at)<4:return
	guide_at=index
	guide_mesh.clear_surfaces()
	if int((index+3)/5)*5>=finish:return
	guide_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,guide_mat)
	for i in range(int((index+3)/5)*5,mini(index+86,finish),5):
		var tangent=w.tangent(point(i))
		var center=flat_at(i)
		for side in [-1,1]:
			for uv in [Vector2(0,0),Vector2(1.12,side*.84),Vector2(.75,side*.84),Vector2(0,0),Vector2(.4,0),Vector2(1.12,side*.84)]:
				var q=center-tangent*uv.x+tangent.orthogonal()*uv.y
				guide_mesh.surface_add_vertex(Vector3(q.x,w.height(q)+.117,q.y))
	guide_mesh.surface_end()

func handle(e)->bool:
	var pad=e is InputEventJoypadButton
	var back=e.is_action_pressed("menu") or (pad and e.button_index==JOY_BUTTON_B)
	var open=e.is_action_pressed("race")
	var accept=e.is_action_pressed("accept") or (pad and e.button_index==JOY_BUTTON_A)
	if e is InputEventKey and e.physical_keycode in [KEY_F4,KEY_F11,KEY_F12]:return false
	if g.mode=="races":
		if back or open:g.toggle("")
		elif accept:start()
		elif e.is_action_pressed("ui_up") or e.is_action_pressed("gas"):selected=posmod(selected-1,TRACKS.size())
		elif e.is_action_pressed("ui_down") or e.is_action_pressed("brake"):selected=(selected+1)%TRACKS.size()
		elif e.is_action_pressed("ui_left") or e.is_action_pressed("left"):level=posmod(level-1,3)
		elif e.is_action_pressed("ui_right") or e.is_action_pressed("right"):level=(level+1)%3
		elif not pad and e.physical_keycode>=KEY_1 and e.physical_keycode<=KEY_5:selected=e.physical_keycode-KEY_1
		return true
	if not active:
		if (open or (pad and e.button_index==JOY_BUTTON_B)) and g.mode=="":
			g.toggle("races")
			return true
		return false
	if p.damage.wreck:
		if back:leave()
		elif accept or e.is_action_pressed("reset"):start()
		return true
	if finished:
		if back:leave()
		elif accept:start()
		elif open or e.is_action_pressed("garage"):
			leave()
			g.toggle("races")
		return true
	if g.mode=="race_pause":
		if back:g.toggle("")
		elif accept:start()
		elif open or e.is_action_pressed("garage"):leave()
		return true
	if back or open:g.toggle("race_pause")
	elif e.is_action_pressed("reset"):
		if remaining<=0:recover()
	elif e.is_action_pressed("cam") or e.is_action_pressed("units") or e.is_action_pressed("upshift") or e.is_action_pressed("downshift"):return false
	return true
