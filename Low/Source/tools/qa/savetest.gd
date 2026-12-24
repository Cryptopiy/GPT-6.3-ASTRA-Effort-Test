extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var scene=load("res://main.tscn").instantiate()
 root.add_child(scene)
 if OS.get_cmdline_user_args().has("write"):
  scene.command("car 6")
  scene.command("paint 34bae0")
  scene.command("tp desert")
  scene.command("weather fog")
  scene.hour=9
  scene.engine=2
  scene.records.jump=88.5
  scene.save()
  print("Saved ",scene.pos)
 else:
  print("Loaded ",scene.pos," / ",scene.index," / ",scene.engine," / ",scene.weather," / ",scene.paint)
  if scene.index!=5 or scene.engine!=2 or scene.weather!=2 or scene.paint!="34bae0" or scene.records.jump!=88.5 or scene.land.region(scene.pos)!=2:
   quit(1)
   return
  print("SAVE OK")
 quit()
