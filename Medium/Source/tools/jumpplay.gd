extends SceneTree
func _initialize():run.call_deferred()
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_physics_process(false)
 var e=InputEventKey.new()
 e.physical_keycode=KEY_J
 e.pressed=true
 g._input(e)
 var c=g.car
 Input.action_press("gas")
 var peak=0.
 var best=0.
 for j in 1300:
  g._physics_process(1./120)
  peak=maxf(peak,c.jump)
  best=maxf(best,c.landed)
  if best>5:break
 print("Gameplay jump ",peak," landed ",best," traffic hits ",g.traffic.hits)
 assert(best>10)
 Input.action_release("gas")
 Input.action_press("rewind")
 for j in 16:g._physics_process(1./120)
 print("Rewind airborne ",c.airborne," at ",c.jump)
 assert(c.airborne and c.jump>0)
 Input.action_release("rewind")
 for j in 200:
  g._physics_process(1./120)
  if c.landed>5:break
 print("Replayed landing ",c.landed)
 assert(c.landed>10)
 quit()
