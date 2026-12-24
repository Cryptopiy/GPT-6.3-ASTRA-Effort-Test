extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.demo=true
 g.set_physics_process(false)
 var visual=DisplayServer.get_name()!="headless"
 var dt=1./90.
 for i in 10:
  g.select(i)
  g.teleport(0,310)
  var f=Vector2.from_angle(g.angle)
  for j in 4:
   g.record()
   g.hit_delay=0.
   g.hit([22.,39.,39.,65.][j],[-f,-f,f.orthogonal(),f][j])
   g.pose()
   for k in 14:g.wreck.advance(g,dt)
   if visual and i==0:
    g.cam.position=g.car.to_global(Vector3(-3.3,2.14,4.55))
    g.cam.look_at(g.car.position+Vector3.UP*.7)
    await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("user://impact%d.png"%j)
   if j==0:assert(g.wreck.dents.x==0 and g.wreck.dents.y>.19)
  assert(g.wreck.ruined and g.damage==1. and g.wreck.flying.size()>22)
  print("WRECK ",i," debris ",g.wreck.flying.size())
  g.drive(dt,1.,0.,false)
  assert(g.speed==0)
  g.rewind()
  assert(not g.wreck.ruined and g.wreck.flying.is_empty())
  g.reset()
  assert(g.damage==0 and g.wreck.body.mesh==g.wreck.source)
  for part in g.wreck.pieces:assert(part[0].visible)
  await process_frame
 g.command("crash rear 150")
 assert(g.wreck.dents.y>.39 and g.wreck.dents.x==0.)
 g.command("crash front 310")
 assert(g.wreck.ruined)
 g.reset()
 # Simulate contact with a bridge guardrail from the right lane.
 g.teleport(0,950.)
 var right=-Vector2.from_angle(g.angle).orthogonal()
 g.pos+=right*2.7
 g.road=g.land.near(g.pos)
 g.vel=right*35.
 g.activities(dt)
 assert(g.wreck.dents.w>.3 and g.wreck.dents.x==0.)
 print("RAIL OK ",g.wreck.dents)
 print("CRASH OK")
 g.shutdown()
