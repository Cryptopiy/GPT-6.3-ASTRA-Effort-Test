extends SceneTree
func _initialize():run.call_deferred()
func run():
 root.borderless=true
 root.size=Vector2i(2560,1440)
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 for n in [0,81,292]:
  g.weather=2 if n==292 else 0
  g.car.reset(0,n)
  g.car.speed=21
  g.cam_yaw=g.car.yaw
  g.world.stream(g.car.position)
  g.sky()
  g.view(1.)
  for i in 36:await process_frame
  var samples=[]
  var start=Time.get_ticks_usec()
  var t=start
  var loc=g.car.position
  for i in 150:
   await RenderingServer.frame_post_draw
   var now=Time.get_ticks_usec()
   samples.append(float(now-t)*.001)
   t=now
  samples.sort()
  print("Drive ",n," ",root.size," ",g.PRESETS[g.grade]," fps ",150000000./(t-start)," p95 ms ",samples[142]," distance ",g.car.position.distance_to(loc)," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
 g.stop_audio()
