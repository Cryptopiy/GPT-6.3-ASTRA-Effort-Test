extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.demo=true
 g.set_physics_process(false)
 g.density=0
 var dt=1./90.
 for v in [15,37,60,0,41,42]:
  g.teleport(0,2190)
  g.pos=g.land.sample(0,2020 if v==0 else 2190)
  g.angle=(g.land.sample(0,2210)-g.pos).angle()
  if v==42:g.pos+=Vector2.from_angle(g.angle).orthogonal()*4.
  g.vel=Vector2.from_angle(g.angle)*v
  var n=0
  var peak=0.
  for i in 1200:
   g.road=g.land.near(g.pos)
   var air=g.flight.active
   var vy=g.vz
   var vel=g.vel
   var control=v==41 and air
   if control:Input.action_press("look_right")
   g.drive(dt,1. if v==0 else (-1. if control else 0.),1. if control else 0.,false)
   Input.action_release("look_right")
   g.activities(dt)
   g.pose()
   g.follow(dt)
   if air and g.flight.active:
    assert(abs(g.vz-vy+9.81*dt)<.00001 and g.vel==vel)
    n+=1
    peak=maxf(peak,g.lift)
    if n==12:
     var snap=g.flight.snapshot()
     g.record()
     g.drive(dt,0.,0.,false)
     g.rewind()
     assert(g.flight.snapshot()==snap)
    if n==28 and control:
     assert(g.flight.tilt.x>.4 and g.flight.tilt.y<-.4 and g.flight.rate.z>1.)
     if DisplayServer.get_name()!="headless":
      g.photo=true
      g.cam.position=g.car.position+g.car.global_basis.x*7.+Vector3.UP*5.+g.car.global_basis.z*4.
      g.cam.look_at(g.car.position)
      g.cam.fov=44
      await process_frame
      await RenderingServer.frame_post_draw
      root.get_texture().get_image().save_png("user://jump.png")
      g.photo=false
   if air and not g.flight.active:break
   if v==42 and i>100:break
  print(v," frames ",n," peak ",peak," distance ",g.pos.distance_to(g.takeoff)," damage ",g.damage)
  assert((n>0)==(v!=42) and not g.flight.active)
  if v==41:assert(g.damage>0.)
 print("AIR PASS")
 g.shutdown()
