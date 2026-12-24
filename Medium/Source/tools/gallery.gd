extends SceneTree
func _initialize():run.call_deferred()
func run():
 var game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.mode="garage"
 for i in 10:
  game.select_car(i)
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("user://garage%d.png"%i)
 game.mode=""
 for i in 4:
  game.cam=i
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("user://cam%d.png"%i)
 game.toggle("demo")
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("user://options.png")
 game.toggle("demo")
 game.sound.queue_free()
 game.set_process(false)
 for i in 6:await process_frame
 quit()
