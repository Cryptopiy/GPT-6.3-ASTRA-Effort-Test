extends SceneTree
var errors=0
func check(ok:bool,caption:String):
 print("PASS " if ok else "FAIL ",caption)
 if not ok:errors+=1
func _initialize():run.call_deferred()
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_physics_process(false)
 var c=g.car
 var w=g.world
 var j=g.journey
 var t=g.traffic
 for i in 3:await physics_frame
 c.step(.008,0,0,false,false,false)
 check(c.suspension.contacts==4,"wheel ground hits %d / 4"%c.suspension.contacts)
 for r in 9:
  j.plot(w.point(r,280))
  check(j.route.size()>25 and j.travel<18000,"route %d = %.1f m"%[r,j.travel])
 j.plot(null)
 g.toggle("garage")
 for key in [KEY_1,KEY_3,KEY_5,KEY_7,KEY_8,KEY_9,KEY_0,KEY_V]:
  var e=InputEventKey.new()
  e.physical_keycode=key
  e.pressed=true
  g._input(e)
 var preset=c.tune.duplicate()
 g.select_car(4)
 g.select_car(0)
 check(c.tune==preset and c.tune[10]==1 and c.tune[9]==2,"garage tuning roundtrip "+str(c.tune))
 g.toggle("garage")
 g.teleport(0)
 for i in 180:
  t.tick(1./60,false)
  c.step(1./60,1,0,false,false,false)
  j.rewind(1./60)
 var end=c.position
 var k=InputEventKey.new()
 k.physical_keycode=KEY_Z
 k.keycode=KEY_Z
 k.pressed=true
 Input.parse_input_event(k)
 Input.flush_buffered_events()
 await process_frame
 for i in 40:j.rewind(1./60)
 check(c.position.distance_to(end)>6,"rewind distance %.2f"%c.position.distance_to(end))
 k=k.duplicate()
 k.pressed=false
 Input.parse_input_event(k)
 Input.flush_buffered_events()
 await process_frame
 g.teleport(0)
 var u=t.units[0]
 u.r=0
 u.index=.6
 u.car.position=c.position+c.forward()*2.4
 u.car.visible=true
 u.v=0
 u.wait=0
 c.speed=23.
 t.tick(.01,false)
 check(t.hits>0 and c.damage>0,"impact and damage %.2f"%c.damage)
 c.repair()
 check(c.damage==0,"repair")
 g.teleport(1)
 c.reset(3,w.roads[3].size()-8)
 u.car.visible=true
 u.r=3
 u.dir=1
 u.index=w.roads[3].size()-1.7
 u.car.position=t.center(u)
 t.tick(1./60,false)
 check(u.r==0,"turn at route end")
 var count=0
 for i in 1800:
  t.tick(1./60,i>900)
  if i%60==0:count+=t.units.filter(func(a):return a.car.visible).size()
 check(count>50,"traffic 30s: observations %d, turns %d"%[count,t.turns])
 g.teleport(0)
 c.position=j.tokens[0].position
 j.tick(.01)
 check(j.found.has(0) and j.credits==500,"compass credit")
 g.teleport(7)
 c.reset(0,4040)
 c.speed=30
 g.activity.tick(.01)
 check(g.activity.active=="VALLE CUP" and j.rivals[2].car.visible,"Cup grid")
 for i in 120:g.activity.tick(1./60)
 check(j.rivals[0].s>16,"AI progress")
 g.activity.cancel()
 check(not j.rivals[0].car.visible,"cancel race")
 g.teleport(0)
 for i in 4:
  g.cam=i
  g.view(.02)
 check(g.camera.fov>0,"camera modes")
 g.toggle("photo")
 var before=c.position
 g._physics_process(.05)
 check(c.position==before,"photo freezes car")
 g.toggle("photo")
 c.reset(0,692)
 c.speed=32
 g.activity.tick(.01)
 for i in 85:
  c.step(.008,1,.7,true,false,false)
  g.activity.tick(.008)
 check(g.activity.score>0,"handbrake score %.1f"%g.activity.score)
 g.activity.cancel()
 g.qa=[]
 g.save()
 j.found=[]
 j.credits=0
 g.restore()
 check(j.found.has(0) and j.credits>0 and c.tune==preset,"progress and tuning restored")
 print("FAILURES ",errors)
 quit(errors)
