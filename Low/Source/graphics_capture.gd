extends RefCounted
static func run(scene):
 var root=scene.get_tree().root
 root.content_scale_size=Vector2i(2560,1440)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
 scene.ui.get_parent().scale=Vector2(2,2)
 var folder=OS.get_executable_path().get_base_dir().path_join("graphics_upgrade/after")
 for shot in [["city",310,0,16],["garage",310,0,16],["coast",975,2,14],["rain",535,1,16],["night",380,0,23],["highland",17200,0,15],["avenue",1490,0,15],["village",1875,0,14],["oldtown",4540,1,16],["shore",1080,2,14]]:
  scene.ui.visible=not shot[0] in ["avenue","village","oldtown","shore"]
  scene.menu=0
  scene.hour=shot[3]
  scene.weather=shot[2]
  scene.teleport(0,shot[1])
  scene.lighting()
  for i in 12:await scene.get_tree().process_frame
  if shot[0]=="garage":scene.menu=1
  var start=Time.get_ticks_usec()
  var count=90 if folder.ends_with("after") else 6
  for i in count:await scene.get_tree().process_frame
  var fps=count*1000000./(Time.get_ticks_usec()-start)
  var im=root.get_texture().get_image()
  var results=FileAccess.open(folder.path_join(shot[0]+".txt"),FileAccess.WRITE)
  results.store_line(str(fps," ",im.get_size()))
  results.close()
  print(shot[0]," ",fps," ",im.get_size()," ",im.save_png(folder.path_join(shot[0]+".png")))
 scene.shutdown()


