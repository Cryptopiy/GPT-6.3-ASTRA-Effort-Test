extends SceneTree
func _initialize():run.call_deferred()
func run():
 root.borderless=true
 root.size=Vector2i(2560,1440)
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 for tag in ["start","port","village","rain","cliff","garage","night","main","shore"]:
  g.mode="garage" if tag=="garage" else ""
  g.weather=2 if tag=="rain" else (1 if tag=="cliff" else 0)
  g.hour=22 if tag=="night" else 15.5
  g.car.reset(0,{"shore":36,"main":141,"start":0,"port":81,"village":213,"rain":292,"cliff":534,"garage":0,"night":81}[tag])
  if tag=="shore":
   g.car.yaw+=PI
   g.car.rotation.y=g.car.yaw
   g.weather=1
  g.cam_yaw=g.car.yaw
  g.world.stream(g.car.position)
  g.sky()
  g.view(1)
  for i in 18:await process_frame
  var start=Time.get_ticks_usec()
  for i in 45:await process_frame
  print(tag," fps ",45000000./(Time.get_ticks_usec()-start))
  await RenderingServer.frame_post_draw
  var shot=root.get_texture().get_image()
  print(shot.get_size())
  shot.save_png(OS.get_environment("VELA_QA_DIR").path_join(tag+".png"))
 g.stop_audio()

