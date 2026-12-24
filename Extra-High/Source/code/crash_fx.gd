extends Node3D
# Independent world-space bodies use the same road height as the suspension.
# The effect is cosmetic, so fragments cannot cause repeat contact impulses.
var pieces:Array=[]
var fumes:Array=[]
var rng:=RandomNumberGenerator.new()
var chip:=BoxMesh.new()
var ember:=BoxMesh.new()
var spark_mat:=StandardMaterial3D.new()
var glass_mat:=StandardMaterial3D.new()
var smoke:=QuadMesh.new()
var smoke_clock:=0.
var count:=0
var incoming:=Vector3.ZERO
func _ready():
	rng.seed=77538
	ember.size=Vector3(.016,.016,.21)
	chip.size=Vector3(.055,.016,.115)
	spark_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.albedo_color=Color(1.,.49,.08)
	spark_mat.emission_enabled=true
	spark_mat.emission=Color(1.,.34,.028)
	spark_mat.emission_energy_multiplier=5.
	ember.material=spark_mat
	glass_mat.albedo_color=Color("85d5eb")
	glass_mat.metallic=.72
	glass_mat.roughness=.11
	chip.material=glass_mat
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://code/smoke.gdshader")
	smoke.material=mat
func clear_fx():
	for pool in [pieces,fumes]:
		for obj in pool:obj.node.queue_free()
		pool.clear()
	smoke_clock=0.
func launch(node:Node3D,velocity:Vector3,spin:Vector3,radius:float,life:float,spark:=false):
	if pieces.size()>=128:pieces.pop_front().node.queue_free()
	pieces.append({"node":node,"v":velocity,"spin":spin,"r":radius,"life":life,"spark":spark,"sleep":false})
func scatter()->Vector3:
	return Vector3(rng.randf_range(-1.,1.),rng.randf_range(.46,1.11),rng.randf_range(-1.,1.))
func carried()->Vector3:
	return incoming.limit_length(23.)*.29
func detach(part:MeshInstance3D,car,k:String):
	var center:=part.get_aabb().get_center()
	var pivot:=Node3D.new()
	add_child(pivot)
	pivot.global_transform=part.global_transform.translated_local(center)
	var fragment=part.duplicate(0)
	pivot.add_child(fragment)
	fragment.transform=Transform3D(Basis.IDENTITY,-center)
	fragment.show()
	if k.begins_with("Lamp"):
		for j in fragment.mesh.get_surface_count():
			var mat=fragment.get_active_material(j).duplicate()
			mat.emission_enabled=false
			fragment.set_surface_override_material(j,mat)
	var out:Vector3=pivot.position-car.xyz
	out.y=0.
	out=out.normalized()
	var wheel:=k.begins_with("Wheel")
	var v:Vector3=carried()+out*rng.randf_range(1.1,3.3)+scatter()*rng.randf_range(2.4,5.1)
	if k=="Wing" or k=="Hood":v.y+=2.7
	var spin:=Vector3(rng.randf_range(-10.,10.),rng.randf_range(-7.,7.),rng.randf_range(-10.,10.))
	if wheel:
		spin=car.right*rng.randf_range(-18.,18.)
		v+=out*1.95
	launch(pivot,v,spin,car.spec.wheel if wheel else .082,8.5)
	count+=1
func shatter(p:Vector3,car):
	for j in 10:
		var n:=MeshInstance3D.new()
		n.mesh=chip
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		n.position=p+scatter()*.27
		n.scale=Vector3.ONE*rng.randf_range(.4,1.6)
		launch(n,carried()+scatter()*rng.randf_range(2.,6.),scatter()*19.,.02,3.)
func burst(car,zone:int,power:float):
	var offset:Vector3=car.right*(1. if zone%2 else -1.)*car.spec.width*.4
	if zone<2:offset+=car.forward*car.spec.length*.43
	if zone>3:offset-=car.forward*car.spec.length*.43
	var p:Vector3=car.xyz+offset+Vector3.UP*.46
	for j in clampi(int(power*1.26),8,54):
		var n:=MeshInstance3D.new()
		n.mesh=ember
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		n.position=p+car.right*rng.randf_range(-.57,.57)
		var v:Vector3=carried()+scatter()*rng.randf_range(3.,12.)
		v.y*=.76
		launch(n,v,Vector3.ZERO,.016,rng.randf_range(.18,.63),true)
func step(dt:float,car):
	if pieces.is_empty() and fumes.is_empty() and car.damage<.34 and car.wreck.front<.55:return
	dt=minf(.075,dt)
	for i in range(pieces.size()-1,-1,-1):
		var b=pieces[i]
		var obj:Node3D=b.node
		b.life-=dt
		if b.life<=0:
			obj.queue_free()
			pieces.remove_at(i)
			continue
		if b.sleep:continue
		b.v.y-=14.5*dt
		obj.position+=b.v*dt
		var h:float=car.road.height(obj.position)+b.r
		if obj.position.y<h and b.v.y<0.:
			obj.position.y=h
			b.v*=Vector3(.62,-.39,.62)
			b.spin*=.60
			if b.v.y<.45 and b.v.length_squared()<1.4:
				b.sleep=true
				if b.r>.04 and b.r<.2:obj.rotation=Vector3(0,obj.rotation.y,0)
		if b.spark:
			if b.v.length_squared()>.01 and absf(b.v.normalized().y)<.999:obj.look_at(obj.position+b.v)
		elif b.spin.length_squared()>.001:
			obj.global_rotate(b.spin.normalized(),b.spin.length()*dt)
	var heat:=clampf(maxf((car.damage-.34)*1.53,(car.wreck.front-.55)*1.26),0.,1.)
	smoke_clock-=dt
	if heat>0. and smoke_clock<=0 and fumes.size()<44:
		smoke_clock=lerpf(.18,.052,heat)
		var n:=MeshInstance3D.new()
		n.mesh=smoke
		n.material_override=smoke.material.duplicate()
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		var origin:Vector3=car.xyz+car.forward*car.spec.length*.285+Vector3.UP*car.spec.belt*.74
		n.position=origin+scatter()*.18
		var v:Vector3=Vector3(.42,1.04+heat*.84,-.31)+scatter()*.51+(car.forward*car.speed+car.right*car.lateral)*.11
		n.material_override.set_shader_parameter("shade",lerpf(.68,.153,heat)*rng.randf_range(.75,1.33))
		fumes.append({"node":n,"v":v,"age":0.,"heat":heat,"ttl":1.45+heat*.9})
	for i in range(fumes.size()-1,-1,-1):
		var f=fumes[i]
		var puff:MeshInstance3D=f.node
		f.age+=dt
		var t:float=f.age/f.ttl
		if t>=1.:
			puff.queue_free()
			fumes.remove_at(i)
			continue
		puff.position+=f.v*dt
		var s:float=(.28+t*1.61)*(.65+f.heat*.71)
		puff.scale=Vector3.ONE*s
		puff.material_override.set_shader_parameter("opacity",(.31+f.heat*.38)*(1.-t*t)*minf(1.,t*15.))
