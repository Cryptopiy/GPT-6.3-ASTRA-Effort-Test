extends SceneTree
func _initialize():run.call_deferred()
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_physics_process(false)
 var c=g.car
 var w=g.world
 for i in 10:
  g.command("car "+str(i+1))
  assert(g.selected==i and c.wheels.size()==4)
  c.reset(0,0)
  var secs=0.
  while c.speed<27.78 and secs<16:
   c.step(1./120,1,0,false,false,false)
   secs+=1./120
  var p=c.position
  for j in 600:
   if c.speed<.1:break
   c.step(1./120,-1,0,false,false,false)
  print(c.spec.title," 0-100 %.2f brake %.1f m"%[secs,p.distance_to(c.position)])
 g.command("car Corsa")
 g.command("weather rain")
 assert(g.wet)
 g.command("time 23")
 assert(g.night)
 g.command("traffic 1")
 g.command("assist abs off")
 assert(not c.assists.abs)
 g.command("assist abs on")
 g.command("paint red")
 assert(c.paint==Color.RED)
 g.command("weather clear")
 g.command("time 13")
 for i in 6:
  g.command("tp "+g.locations[i])
  assert(c.road[2]<4)
  for j in 50:g.traffic.tick(.025,false)
  print(g.locations[i]," visible ",g.traffic.units.filter(func(u):return u.car.visible).size())
 g.command("tp coast")
 var prev=0
 var maxerr=0.
 var steps=0
 var progress=0
 var maxv=0.
 var maxair=0.
 var collisions=0
 while steps<88000 and progress<9757:
  var d=c.forward()
  var target=w.point(0,progress+5)+w.side(0,progress+5)*2.4
  var delta=target-c.position
  var turn=clampf(-d.signed_angle_to(Vector3(delta.x,0,delta.z).normalized(),Vector3.UP)*3.9,-1,1)
  var v=16 if w.direction(0,progress).dot(w.direction(0,progress+16))<.971 else 33
  c.step(1./60,clampf((v-c.speed)*.65,-1,1),turn,false,false,false)
  g.activity.tick(1./60)
  if steps%60==0:w.stream(c.position)
  if c.impact>0:collisions+=1
  maxv=maxf(c.speed,maxv)
  maxair=maxf(maxair,c.jump)
  maxerr=maxf(maxerr,c.road[2])
  if c.position.distance_to(w.point(0,progress+1))<c.position.distance_to(w.point(0,progress)):progress+=1
  if steps%1800==0:
   print("lap ",progress," error ",maxerr," speed ",c.speed)
   if steps and progress<=prev:break
   prev=progress
  steps+=1
 print("end ",progress," ticks ",steps," peak ",maxv*3.6," max jump ",maxair," collision frames ",collisions," bests ",g.best)
 g.teleport(6)
 for j in 1100:
  c.step(1./120,1,0,false,false,false)
  g.activity.tick(1./120)
 print("JUMP ",g.best.get("AIR",0)," landed at ",c.position)
 g.qa=[]
 g.save()
 g.select_car(5)
 g.restore()
 assert(g.selected==0 and c.paint==Color.RED)
 print("SAVE OK")
 g.stop_audio()
