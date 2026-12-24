extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.demo=true
 g.set_physics_process(false)
 g.course(false)
 var dt=1./90
 var t=0
 var transfers=0
 var nearest=INF
 var changes=0
 for i in 7000:
  g.road=g.land.near(g.pos)
  var s=g.road[4]
  var track=g.land.sample(0,s+12)
  var delta=wrapf((track-g.pos).angle()-g.angle,-PI,PI)
  var turn=clampf(delta*2.9,-1,1)
  g.drive(dt,clampf((48.-g.vel.length())*.38,-1,1),turn,false)
  g.activities(dt)
  g.opponent(dt)
  g.pose()
  if i%3==0:
   var routes=g.bots.map(func(b):return b[1])
   g.traffic(dt*3.)
   for j in g.bots.size():
    var b=g.bots[j]
    if b[0].visible:
     nearest=minf(nearest,g.car.position.distance_to(b[0].position))
     if routes[j]!=b[1]:changes+=1
  if i%90==0:
   g.land.stream(g.pos)
   await process_frame
  if g.race=="":break
 print("SPRINT time ",g.records.race," last s ",g.road[4]," rival ",g.rival_s," damage ",g.damage," traffic nearest ",nearest," route changes ",changes)
 g.teleport(0,530)
 g.road=g.land.near(g.pos)
 g.vel=Vector2.from_angle(g.angle)*25.
 for i in 30:
  g.drive(dt,0.,.7,true)
  if i%5==0:g.trail.update_marks(g,true)
 print("SKID marks ",g.trail.marks.size()," slip ",g.chassis.slip)
 g.menu=4
 await process_frame
 if DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("user://tune.png")
 g.shutdown()
