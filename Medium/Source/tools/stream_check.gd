extends SceneTree
func _initialize():run.call_deferred()
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_physics_process(false)
 var w=g.world
 var peak_tiles=0
 var peak_nodes=0
 var worst=0
 for lap in 2:
  var begin=Time.get_ticks_msec()
  for i in range(0,w.roads[0].size(),8):
   var p=w.point(0,i)
   var t=Time.get_ticks_usec()
   w.stream(p)
   worst=maxi(worst,Time.get_ticks_usec()-t)
   peak_tiles=maxi(peak_tiles,w.chunks.size())
   peak_nodes=maxi(peak_nodes,get_node_count())
   if i%128==0:await process_frame
  await process_frame
  print("Lap %d: %d ms, tiles %d, nodes %d, static %.2f MiB"%[lap+1,Time.get_ticks_msec()-begin,w.chunks.size(),get_node_count(),Performance.get_monitor(Performance.MEMORY_STATIC)/1048576])
 print("Peak tiles %d, nodes %d, worst synchronous headless load %.1f ms"%[peak_tiles,peak_nodes,worst/1000.])
 quit()
