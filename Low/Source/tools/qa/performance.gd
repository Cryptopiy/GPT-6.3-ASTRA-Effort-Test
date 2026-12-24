extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var scene=load("res://main.tscn").instantiate()
 root.add_child(scene)
 scene.demo=true
 if OS.get_cmdline_user_args().has("low"):
  scene.quality=false
  scene.lighting()
 var samples=[]
 for i in 46:
  var t=Time.get_ticks_usec()
  await process_frame
  if i>=6:samples.append((Time.get_ticks_usec()-t)*.001)
  if i==30:root.get_texture().get_image().save_png("user://perf.png")
 samples.sort()
 print("PERF median ms ",samples[20]," p95 ",samples[37]," fps ",40000./samples.reduce(func(a,b):return a+b)," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
 scene.shutdown()
