extends SceneTree
func _initialize():run.call_deferred()
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_physics_process(false)
 var w=g.world
 var c=g.car
 var a=g.activity
 g.select_car(6)
 for e in range(8,11):
  var gate=a.gates[e]
  g.teleport(e)
  var r=gate.r
  var step=gate.id-18
  var start=c.position
  var biggest=0.
  for j in 14500:
   var goal=w.point(r,step+4)
   if e==10 and a.active!="":goal=a.marker.position
   var offset=goal-c.position
   var angle=-c.forward().signed_angle_to(Vector3(offset.x,0,offset.z).normalized(),Vector3.UP)
   var target=19 if e!=10 else 13
   if absf(angle)>.17:target=10
   var steer=clampf(angle*3.7,-1.,1.)
   c.step(1./60,clampf((target-c.speed)*.5,-1.,1.),steer,false,false,false)
   a.tick(1./60)
   biggest=maxf(biggest,c.road[2])
   if c.position.distance_to(w.point(r,step+1))<c.position.distance_to(w.point(r,step)):step+=1
   if g.best.has(gate.title):break
   if step>gate.id+gate.length+15:break
  print(gate.title," elapsed ",g.best.get(gate.title,-1)," last sample ",step," passed ",a.passed," max offset ",biggest," position ",c.position)
 print("TRAILS ",g.best)
 quit()
