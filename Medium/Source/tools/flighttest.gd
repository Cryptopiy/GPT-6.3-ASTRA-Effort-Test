extends SceneTree
class Crest:
 extends Node3D
 var obstacles={}
 var ramp=Node3D.new()
 var ramp_dir=Vector3.FORWARD
 var paved=false
 var flat=false
 func _ready():
  add_child(ramp)
  ramp.position.x=150
 func side(_r,_i):return Vector3.RIGHT
 func barrier(_r,_i):return false
 func width(_r):return 5.
 func direction(_r,i):return Vector3(0,clampf(i/80.,-.25,.25),-1).normalized() if not flat else Vector3.FORWARD
 func region(_p):return 1
 func ground(p):
  var s=absf(p.z)
  return 90. if flat else 90.-(s*s/160. if s<20 else s*.25-2.5)
 func cell(_p):return 0
 func nearest(p):return [0,p.z,0. if paved else INF,Vector3(p.x,ground(p)-.15,p.z)]
func _initialize():run.call_deferred()
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_physics_process(false)
 var c=g.car
 var w=Crest.new()
 root.add_child(w)
 for paved in [false,true]:
  w.paved=paved
  for hz in [60,120]:
   for speed in [9.,40.]:
    c.reset(0,0)
    c.world=w
    c.yaw=0
    c.position=Vector3(0,0,28)
    c.position.y=w.ground(c.position)
    c.road=w.nearest(c.position)
    c.speed=speed
    c.vertical=speed*.25
    var top=0.
    var longest=0.
    var drift=0.
    for j in 9*hz:
     var was=c.airborne
     var v=c.vertical
     var u=c.speed
     c.step(1./hz,-1 if was else (.68 if speed<10 else 0.),1 if was else 0.,was,false,false)
     if was and c.airborne:
      assert(absf(c.vertical-v+9.81/hz)<.0001)
      assert(absf(c.speed-u)<.0001)
      assert(c.suspension.contacts==0)
     top=maxf(top,c.position.y-w.ground(c.position))
     longest=maxf(longest,c.jump)
     drift=maxf(drift,absf(c.position.x))
     if c.position.z< -25 and not c.airborne:break
    print("crest paved=",paved," hz=",hz," entry=",speed," height=",top," distance=",longest," drift=",drift)
    assert(drift<.01)
    assert(longest<1. if speed<10 else longest>20.)
    c.world=g.world
 w.flat=true
 for paved in [false,true]:
  w.paved=paved
  c.reset(0,0)
  c.world=w
  c.position=Vector3(0,90,0)
  c.yaw=0
  c.road=w.nearest(c.position)
  c.speed=60
  for j in 480:
   c.step(1./120,1,0,false,false,false)
   assert(not c.airborne)
  print("PASS flat paved=",paved)
  c.world=g.world
 for i in 10:
  g.select_car(i)
  var key=InputEventKey.new()
  key.physical_keycode=KEY_J
  key.pressed=true
  g._input(key)
  var best=0.
  var peak=0.
  for j in 1500:
   c.step(1./120,1,0,false,false,false)
   if c.airborne:peak=maxf(peak,c.position.y-c.height(c.position,c.road))
   best=maxf(best,c.landed)
   if best>5:break
  print(c.spec.title," J ramp distance ",best," clearance ",peak)
  assert(best>10 and peak>2.2)
 print("PASS flight")
 quit()
