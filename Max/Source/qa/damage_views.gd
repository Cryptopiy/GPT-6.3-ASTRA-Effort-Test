extends SceneTree
# Reproducible presentation of the damage model. Collision tests are in collision.gd.
var g
var c
var cam:Camera3D
func _initialize():run.call_deferred()
func frames(n:int):
	for frame in n:await process_frame
func shot(path:String,angle:Vector3,seconds:int=4,ui:=true):
	g.hide_ui=not ui
	if angle!=Vector3.ZERO:
		cam.current=true
		cam.position=c.global_transform*angle
		cam.look_at(c.global_transform*Vector3(0,.68,.02))
	else:
		g.cam.current=true
		cam.current=false
	await frames(seconds)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../damage-"+path+".png"))
	print("VIEW ",path," wear=",c.wear," parts=",c.damage.pieces.size()," pos=",c.position," fx=",g.fx.voices.size())
func hit(side:int,centre:Vector3,delta:float):
	c.damage.incoming=c.basis*Vector3(0,0,-7.)
	c.damage.strike(side,centre,delta)
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.command("traffic 0")
	c=g.car
	cam=Camera3D.new()
	cam.fov=46
	root.add_child(cam)
	g.climate.hour=15.9
	g.climate.locked=true
	g.teleport(Vector2i(0,42))
	g.delay=0
	g.hud_time=25
	await frames(8)
	var angle=Vector3(-3.76,2.26,-4.54)
	await shot("stock",angle,3,false)
	hit(0,Vector3(-.63,.65,-2.29),26.)
	await shot("bent",angle,9)
	hit(2,Vector3(-1.,.76,.14),34.)
	await shot("door",Vector3(-4.7,1.86,-4.67),6)
	hit(0,Vector3(-.33,.6,-2.29),18.)
	await shot("hood",Vector3(-3.94,2.63,-4.47),11)
	await shot("heavy",angle,19,false)
	hit(1,Vector3(-.13,.74,2.3),38.)
	await shot("break",Vector3(-3.87,1.96,5.96),6)
	await shot("burn",Vector3(-4.47,2.0,5.26),17)
	await shot("wreck",Vector3.ZERO,12)
	await shot("close",Vector3(-4.19,1.59,4.83),8,false)
	g.teleport(g.pair)
	g.hud_time=25
	await shot("repair",angle,6)
	g.shutdown()
