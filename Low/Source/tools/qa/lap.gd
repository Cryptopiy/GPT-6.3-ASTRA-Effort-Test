extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.demo=true
 g.set_physics_process(false)
 g.set_process(false)
 for k in 36:await process_frame
 g.course(true)
 g.density=0
 var length=g.land.routes[0].get_baked_length()
 var s=310.
 var worst=0.
 var maximum=0.
 var dt=1./90
 var start=Performance.get_monitor(Performance.MEMORY_STATIC)
 for step in 110000:
  g.road=g.land.near(g.pos)
  var closest=INF
  for j in range(-2,4):
   var new_s=fposmod(s+j*.55,length)
   var dist=g.land.sample(0,new_s).distance_to(g.pos)
   if dist<closest:
    closest=dist
    s=new_s if j==3 else s
  if step%2==0:s=g.land.routes[0].get_closest_offset(Vector3(g.pos.x,0,g.pos.y))
  worst=maxf(worst,closest)
  var v=g.vel.length()
  var point=g.land.sample(0,fposmod(s+clampf(6+v*.21,7,21),length))
  var delta=wrapf((point-g.pos).angle()-g.angle,-PI,PI)
  var turn=clampf(delta*3.4,-1,1)
  var target=59.
  for d in [25,55,100,165]:
   var a=g.land.sample(0,fposmod(s+d,length))
   var b=g.land.sample(0,fposmod(s+d+19,length))
   if abs(wrapf((b-a).angle()-g.angle,-PI,PI))>.19:target=minf(target,sqrt(11*11+13*maxf(0,d-25)))
  g.drive(dt,clampf((target-v)*.45,-1,1),turn,false)
  g.activities(dt)
  g.land.stream(g.pos)
  if step%90==0:await process_frame
  maximum=maxf(maximum,g.speed)
  if step%5000==0:print("progress ",step," ",s," ",g.checkpoint," ",worst)
  if g.records.lap>0 or closest>22:break
 for k in 36:await process_frame
 print("Live terrain ",g.land.live.size()," Jobs ",g.land.jobs.size())
 print("LAP ",g.records.lap," max speed ",maximum," max deviation ",worst," memory delta ",Performance.get_monitor(Performance.MEMORY_STATIC)-start)
 quit()
