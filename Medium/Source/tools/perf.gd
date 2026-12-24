extends SceneTree
func _initialize():run.call_deferred()
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 for j in 6:await process_frame
 for mode in 3:
  g.quality(mode==0,mode==2)
  g.teleport(0)
  g.sky()
  for k in 4:await process_frame
  g.car.speed=24
  var times=[]
  var begin=Time.get_ticks_msec()
  for j in 24:
   var t=Time.get_ticks_usec()
   await RenderingServer.frame_post_draw
   times.append((Time.get_ticks_usec()-t)*.001)

  times.sort()
  print("resolution ",root.size," mode ",g.PRESETS[mode]," p95 ms ",times[22]," fps ",24000./(Time.get_ticks_msec()-begin)," draw ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
  root.get_texture().get_image().save_png("user://quality%d-%d.png"%[root.size.x,mode])
 g.stop_audio()
