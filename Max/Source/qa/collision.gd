extends SceneTree
const Driver=preload("res://code/driver.gd")
var c
var fails:=[]
var count:=0
func _initialize():run.call_deferred()
func block(p:Vector3,size:Vector3):
	var wall=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	wall.add_child(shape)
	root.add_child(wall)
	wall.position=p
func check(ok:bool,what:String):
	count+=1
	if not ok:
		print("FAIL ",c.spec.title," ",what)
		fails.append(what)
func ticks(n:int):
	for i in n:
		if i%5==0:OS.delay_usec(850)
		await physics_frame
func drive_into_wall(angle:float,speed:float):
	c.place(Transform3D(Basis(Vector3.UP,angle),Vector3(0,.035,5)),Vector3(0,0,-speed))
	c.input=Vector3.ZERO
	await ticks(ceil(500/speed)+13)
	print(c.spec.title," @",speed,"m/s angle=",snappedf(angle,.01)," damage=",snappedf(c.wear,.01)," ",c.damage.zones," hit ",c.damage.point," detached=",c.damage.pieces.size()," RPM ",int(c.rpm))
func run():
	seed(86122)
	block(Vector3(0,-1,0),Vector3(300,2,300))
	block(Vector3(0,2,-1),Vector3(85,6,2))
	c=Driver.new()
	root.add_child(c)
	for i in [5,0,1,2,3,4,6,7,8,9]:
		var d=load("res://data/car%d.tres"%i).data
		var kit=Driver.factory(d)
		kit.rim=i%2
		kit.band=i%2==0
		c.mount(d,kit)
		c.place(Transform3D(Basis(),Vector3(0,.09,5)))
		await ticks(23)
		check(c.wear==0. and c.grounded==4 and not c.mesh.Crack_Front.visible,"pristine")
		c.place(Transform3D(Basis(),Vector3(0,.61,10)),Vector3(0,0,-2.4))
		c.input=Vector3(0,0,1)
		await ticks(55)
		check(c.wear==0 and c.grounded==4,"gentle landing and braking do not damage the car")
		c.input=Vector3.ZERO
		c.place(Transform3D(Basis(Vector3.FORWARD,PI),Vector3(0,3.6,10)),Vector3(0,-11,0))
		await ticks(42)
		check(c.damage.last_zone==4 and c.wear>8 and c.mesh.Body.mesh!=c.damage.rest.Body,"roof impact")
		c.repair()
		var normal=c.mesh.Body.mesh
		var pristine=c.damage.snapshot()
		await drive_into_wall(0,12)
		check(c.wear>5 and c.wear<24 and c.damage.last_zone==0 and c.mesh.Body.mesh!=normal,"dent")
		check(c.mesh.Crack_Front.visible and c.mesh.Lights_Front.visible,"cracked glass before headlights break")
		var light=c.damage.snapshot()
		await drive_into_wall(0,20)
		check(not c.mesh.Bonnet.visible and not c.mesh.Bumper_Front.visible and not c.mesh.Lights_Front.visible and c.damage.pieces.size()>=2,"bonnet and bumper")
		check(c.mesh.Door_R.visible and c.mesh.Bumper_Back.visible,"preserve other parts")
		var part:RigidBody3D=c.damage.pieces[0][0]
		var before:Transform3D=part.global_transform
		await ticks(7)
		check(part.position.distance_to(before.origin)>.055 and not part.basis.is_equal_approx(before.basis),"panel moves and tumbles independently")
		c.damage.restore(light)
		check(c.mesh.Bonnet.visible and c.wear==light[1] and c.damage.pieces.is_empty(),"rewind one impact")
		c.damage.restore(pristine)
		check(c.wear==0 and c.mesh.Body.mesh==normal and c.damage.zones[0]==0,"rewind to pristine")
		await drive_into_wall(-PI*.5,28.)
		check(c.damage.last_zone==2 and not c.mesh.Door_L.visible and c.mesh.Door_R.visible and not c.mesh.Mirror_L.visible,"side hit")
		await drive_into_wall(PI,24)
		check(c.damage.last_zone==1 and not c.mesh.Bumper_Back.visible and not c.mesh.Lights_Rear.visible,"rear hit")
		await drive_into_wall(PI*.5,31.)
		check(c.wrecked and c.rpm==0 and c.grounded==0 and not c.mesh.Wheel_FR.visible and not c.mesh.Windshield.visible,"complete destruction")
		c.input=Vector3(0,1,0)
		await ticks(25)
		check(c.rpm==0 and c.engine_load==0 and c.damage.pieces.size()<=16,"no engine")
		c.apply_kit()
		check(not c.mesh.Wheel_RR.visible and not c.mesh.Sport_FL.visible,"tuning cannot restore parts")
		c.repair()
		c.place(Transform3D(Basis(),Vector3(0,.06,5)))
		await ticks(36)
		check(c.wear==0 and c.mesh.Bonnet.visible and c.mesh.Body.mesh==normal and c.mesh.Wheel_RR.visible and c.grounded==4 and c.rpm>0 and c.damage.detached.get_child_count()==0,"repair")
		check(c.mesh.Stripe.visible==kit.band and c.mesh.Sport_RL.visible==(kit.rim==1),"livery after repair")
		await drive_into_wall(0,69.)
		check(c.wrecked and c.damage.pieces.size()>=11,"severe single impact")
	await ticks(1000)
	check(c.damage.detached.get_child_count()==0,"timed cleanup")
	print("CHECKS ",count," FAILURES ",fails)
	quit(int(not fails.is_empty()))
