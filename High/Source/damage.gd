extends Node3D
# Player only. Mesh coordinates are local to the car, +Z aft. Rebuild from
# pristine vertices on impact so small contacts never accumulate mesh drift.
var p
var parts={}
var original={}
var pieces=[]
var lost={}
var severity=0.
var zones=[0.,0.,0.,0.]
var wreck=false
var age=0.
var flash=0.
var target=0.
var latest=""
var caption_time=0.
var smoke=CPUParticles3D.new()
var sparks=CPUParticles3D.new()
var extent=Vector3.ONE
var rng=RandomNumberGenerator.new()
const BREAK={"Bumper_F":[0,18],"Hood":[0,44],"Scoop":[0,34],"Bumper_R":[1,16],"Wing":[1,25],"Exhaust":[1,34],"Spare":[1,25],"Mirror_L":[2,7],"Mirror_R":[3,7]}
func setup(driver):
	p=driver
	add_child(smoke)
	smoke.emitting=false
	smoke.mesh=QuadMesh.new()
	var m=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""shader_type spatial;
render_mode unshaded,depth_draw_never,cull_disabled;
void vertex(){
 float scale=length(MODEL_MATRIX[0].xyz);
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*scale,INV_VIEW_MATRIX[1]*scale,INV_VIEW_MATRIX[2]*scale,MODEL_MATRIX[3]);
}
void fragment(){
 vec2 a=UV-.5;
 float r=length(a)+.021*sin(22.*a.x)*sin(23.*a.y);
 ALBEDO=COLOR.rgb;
 ALPHA=COLOR.a*(1.-smoothstep(.16,.5,r));
}"""
	smoke.mesh.material=m
	smoke.amount=56
	smoke.lifetime=2.
	smoke.direction=Vector3.UP
	smoke.preprocess=.32
	smoke.spread=22.
	smoke.initial_velocity_min=1.1
	smoke.initial_velocity_max=2.2
	smoke.gravity=Vector3(.43,.8,.15)
	smoke.scale_amount_min=.73
	smoke.scale_amount_max=1.73
	smoke.scale_amount_curve=Curve.new()
	smoke.scale_amount_curve.add_point(Vector2(0,.22))
	smoke.scale_amount_curve.add_point(Vector2(1,1))
	var fade=Gradient.new()
	fade.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	smoke.color_ramp=fade
	add_child(sparks)
	sparks.emitting=false
	sparks.mesh=BoxMesh.new()
	sparks.mesh.size=Vector3(.014,.102,.014)
	sparks.particle_flag_align_y=true
	var hot=StandardMaterial3D.new()
	hot.shading_mode=0
	hot.vertex_color_use_as_albedo=true
	sparks.mesh.material=hot
	sparks.amount=52
	sparks.lifetime=.48
	sparks.one_shot=true
	sparks.explosiveness=.98
	sparks.direction=Vector3.UP
	sparks.spread=80.
	sparks.initial_velocity_min=3.
	sparks.initial_velocity_max=10.
	sparks.gravity=Vector3.DOWN*16.
	sparks.color_ramp=Gradient.new()
	sparks.color_ramp.colors=PackedColorArray([Color("ffffac"),Color("ff9320"),Color("fa4115")])
func reset():
	severity=0.
	wreck=false
	flash=0.
	age=0.
	zones.fill(0.)
	caption_time=0.
	for a in pieces:a.node.free()
	pieces.clear()
	parts.clear()
	original.clear()
	lost.clear()
	for fx in [smoke,sparks]:
		fx.restart()
		fx.emitting=false
		fx.visible=false
	for o in p.car.get_children():
		var label=str(o.name).get_slice(".",0)
		if label.get_slice("_",label.get_slice_count("_")-1).is_valid_int():label=label.left(label.rfind("_"))
		parts[label]=o
		original[label]=o.mesh
	extent=parts.Shell.mesh.get_aabb().size*.5
	p.hit_timer=0.
	p.shock=0.
	p.paint_mat.vertex_color_use_as_albedo=true
func strike(normal:Vector2,closing:float):
	if wreck or closing<3.:return
	var dir=Vector2(normal.dot(p.forward().orthogonal()),normal.dot(p.forward()))
	var loss=clampf(pow((closing-2.)/48.,1.48)*100.,.65,100.)
	severity=minf(100.,severity+loss)
	var weights=[maxf(0,-dir.y),maxf(0,dir.y),maxf(0,-dir.x),maxf(0,dir.x)]
	for i in 4:zones[i]=minf(100.,zones[i]+weights[i]*loss)
	flash=minf(1.,loss*.043)
	wreck=severity>=100.
	target=atan2(dir.x,dir.y)+(1.09 if dir.x<0 else -1.09)
	if wreck:
		# Prefer a clear line of sight around the prop that stopped us.
		var best=-1
		for angle in [1.09,-1.09,1.64,-1.64,2.36,-2.36,PI]:
			var test=atan2(dir.x,dir.y)+angle
			var clear=0
			for step in range(1,7):
				var eye=p.p+Vector2(sin(p.yaw+test),cos(p.yaw+test))*step
				if p.world.contact(eye)!=Vector2.ZERO:break
				clear+=1
			if clear>best:
				best=clear
				target=test
			if best==6:break
	var point=Vector3(dir.x*extent.x,.53,dir.y*extent.z)
	if loss>3:
		sparks.position=p.to_global(point)
		sparks.visible=true
		sparks.restart()
		sparks.emitting=true
		shards(point,mini(22,3+int(loss*.4)))
	for label in BREAK:
		var limit=BREAK[label]
		if wreck or zones[limit[0]]>=limit[1]:detach(label)
	if maxf(zones[2],zones[3])>=32.:
		detach("Bumper_F" if dir.y<0 else "Bumper_R")
	if severity>=58. and zones[0]>=23.:detach("Hood")
	if zones[0]>31 or wreck:parts.Lights_F.hide()
	if zones[1]>30 or wreck:parts.Lights_R.hide()
	if wreck:
		for side in ["FL","FR","RL","RR"]:
			detach("Wheel_"+side)
			parts["Disc_"+side].hide()
		parts.Steering.hide()
		parts.Interior.hide()
		parts.Glass.hide()
		parts.Reverse.hide()
		p.dust.emitting=false
		p.headlights.hide()
		p.speed=0.
		p.vel=Vector2.ZERO
		p.rpm=0.
		p.throttle=0.
		p.rate=0.
		p.slip=0.
		p.drift=0.
	if severity>=43:
		smoke.visible=true
		smoke.color=Color(.07,.06,.055,.68) if wreck else Color(.32,.33,.35,.23+severity*.002)
		smoke.emitting=true
	for label in parts:
		if label.begins_with("Wheel") or label.begins_with("Disc") or label=="Steering" or lost.has(label):continue
		if label=="Interior" and severity<58:continue
		crush(label)
func crush(label):
	var node=parts[label]
	var src=original[label]
	var dst=ArrayMesh.new()
	var xforce=Vector2(zones[2],zones[3])/62.
	var zforce=Vector2(zones[0],zones[1])/65.
	for surface in src.get_surface_count():
		var arrays=src.surface_get_arrays(surface)
		var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var col=PackedColorArray()
		col.resize(v.size())
		for i in v.size():
			var a=v[i]
			var x=a.x/extent.x
			var z=a.z/extent.z
			var sx=minf(1.,xforce.x if x<0 else xforce.y)*smoothstep(.08,1.,absf(x))*(1.-smoothstep(.46,1.,absf(z))*.63)
			var sz=minf(1.,zforce.x if z<0 else zforce.y)*smoothstep(.21,1.04,absf(z))
			var weight=minf(1.,sx+sz)
			var wave=sin(a.z*16.+a.x*3.)*.68+sin(a.x*12.-a.y*6.+a.z*8.)*.32
			a.x-=signf(x)*sx*(.46+.095*wave)
			a.z-=signf(z)*sz*extent.z*(.335+.048*wave)
			a.y+=weight*(.098+.214*wave)*smoothstep(.15,.65,a.y)
			if wreck:
				a.x*=.94+.06*wave
				a.y=.14+(a.y-.14)*(.51+.18*wave)
				a.z*=.88
			v[i]=a
			var scuff=clampf(weight*(.56+.54*wave)+(0.47 if wreck else 0.),0.,.94)
			col[i]=Color.WHITE.lerp(Color(.06,.05,.045),scuff)
		arrays[Mesh.ARRAY_COLOR]=col
		arrays[Mesh.ARRAY_VERTEX]=v
		var norms=PackedVector3Array()
		norms.resize(v.size())
		var idx=arrays[Mesh.ARRAY_INDEX]
		for i in range(0,idx.size(),3):
			var a=idx[i]
			var b=idx[i+1]
			var c=idx[i+2]
			var n=(v[c]-v[a]).cross(v[b]-v[a]).normalized()
			norms[a]+=n
			norms[b]+=n
			norms[c]+=n
		for i in norms.size():norms[i]=norms[i].normalized()
		arrays[Mesh.ARRAY_NORMAL]=norms
		dst.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		dst.surface_set_material(surface,src.surface_get_material(surface))
	node.mesh=dst
func detach(label):
	if not parts.has(label) or lost.has(label):return
	var src=parts[label]
	lost[label]=true
	latest={"Mirror_L":"Левое зеркало","Mirror_R":"Правое зеркало","Wing":"Антикрыло","Hood":"Капот","Bumper_F":"Передний бампер","Bumper_R":"Задний бампер","Exhaust":"Выхлоп","Spare":"Запасное колесо","Scoop":"Воздухозаборник"}.get(label,"Колесо")
	caption_time=2.8
	var copy=MeshInstance3D.new()
	copy.mesh=src.mesh
	for i in copy.mesh.get_surface_count():copy.set_surface_override_material(i,src.get_surface_override_material(i))
	var offset=src.mesh.get_aabb().get_center()
	var pivot=Node3D.new()
	add_child(pivot)
	pivot.transform=src.global_transform.translated_local(offset)
	pivot.add_child(copy)
	copy.position=-offset
	src.hide()
	var dir=pivot.position-p.position
	dir.y=0.
	var v=dir.normalized()*rng.randf_range(2.,5.)+Vector3(rng.randf_range(-2.5,2.5),rng.randf_range(2.,5.),rng.randf_range(-1.,1.))
	if label=="Hood":v.y+=2.
	launch(pivot,v,10.,.28 if label.begins_with("Wheel") else .105)
func launch(node,v,life,radius):
	var spin=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-1.,1.),rng.randf_range(-1.,1.)).normalized()
	pieces.append({"node":node,"v":v,"spin":spin,"rate":rng.randf_range(5.,13.),"time":life,"r":radius,"still":false})
func shards(point,count):
	for i in count:
		var chip=MeshInstance3D.new()
		chip.mesh=BoxMesh.new()
		chip.mesh.size=Vector3(.055,.024,rng.randf_range(.12,.28))
		chip.material_override=p.paint_mat if i%3==0 else parts.Glass.get_active_material(0)
		add_child(chip)
		chip.position=p.to_global(point+Vector3(rng.randf_range(-.44,.44),.1,rng.randf_range(-.37,.37)))
		launch(chip,Vector3(rng.randf_range(-5.,5.),rng.randf_range(1.,6.),rng.randf_range(-5.,5.)),3.,.045)
func tick(dt):
	flash=maxf(0.,flash-dt*2.65)
	caption_time=maxf(0.,caption_time-dt)
	if wreck:
		age+=dt
		p.car.position.y=move_toward(p.car.position.y,-.115,dt*.55)
		p.shock=move_toward(p.shock,0.,dt*3.)
	if smoke.emitting:smoke.position=p.to_global(Vector3(.26,.69,-extent.z*.48))
	for i in range(pieces.size()-1,-1,-1):
		var a=pieces[i]
		a.time-=dt
		if a.time<=0.:
			a.node.free()
			pieces.remove_at(i)
			continue
		if a.still:continue
		a.v.y-=dt*12.
		var o=a.node
		o.position+=a.v*dt
		o.rotate(a.spin,dt*a.rate)
		var floor_y=p.world.height(Vector2(o.position.x,o.position.z))+a.r
		if o.position.y<floor_y:
			o.position.y=floor_y
			a.v=Vector3(a.v.x*.64,-a.v.y*.37,a.v.z*.64)
			a.rate*=.6
			if a.v.y<.53:
				a.still=true
				o.rotation=Vector3(0,o.rotation.y,PI*.5 if a.r>.2 else 0.)
				if a.r>.2:o.position.y=floor_y-a.r+.138
