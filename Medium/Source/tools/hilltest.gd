extends SceneTree
class Hill:
 extends Node3D
 var obstacles={}
 var ramp=Node3D.new()
 var ramp_dir=Vector3.FORWARD
 var slope=.5
 var wall=false
 func _ready():
  add_child(ramp)
  ramp.position.x=110
 func side(_r,_i):return Vector3.RIGHT
 func barrier(_r,_i):return false
 func width(_r):return 5.
 func direction(_r,_i):return Vector3.FORWARD
 func region(_p):return 1
 func ground(p):return 120.+slope*(maxf(0,p.x) if wall else p.x)
 func cell(_p):return 0
 func nearest(p):return [0,0,INF,p]
func _initialize():run.call_deferred()
func place(c,w,x,yaw):
 c.world=w
 c.position=Vector3(x,0,0)
 c.position.y=w.ground(c.position)
 c.yaw=yaw
 c.road=w.nearest(c.position)
 c.speed=0
 c.vertical=0
 c.lateral=0
 c.airborne=false
 c.hills.slide=Vector3.ZERO
 c.repair()
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_physics_process(false)
 var c=g.car
 var w=Hill.new()
 root.add_child(w)
 for i in 10:
  g.select_car(i)
  w.slope=.48
  w.wall=false
  for yaw in [-PI*.5,0.,PI*.5,.83]:
   place(c,w,0,yaw)
   for j in 24:c.step(1./120,0,0,false,false,false)
   assert(c.basis.y.dot(Vector3(-.48,1,0).normalized())>.999)
   assert(c.suspension.contacts==4)
  w.slope=2.4
  place(c,w,0,0.)
  for j in 240:c.step(1./120,1,0,false,false,false)
  print(c.spec.title," cross-slope displacement ",c.position.x," roll ",rad_to_deg(c.rotation.z))
  assert(c.position.x< -4.)
  place(c,w,0,-PI*.5)
  for j in 180:c.step(1./120,1,0,false,false,false)
  assert(c.position.x< -2.)
  w.wall=true
  w.slope=6.
  place(c,w,-12.,-PI*.5)
  c.speed=75
  for j in 240:c.step(1./120,1,0,false,false,false)
  print("wall stop ",c.position)
  assert(c.position.x< -1. and c.position.y<120.25)
  place(c,w,-9.,-PI*.5)
  c.position.y+=1.
  c.airborne=true
  c.speed=62
  for j in 90:c.step(1./120,1,0,false,false,false)
  assert(c.position.x< -1 and c.position.y<120.25)
 var land=g.world
 seed(887)
 var count=0
 var deepest=0.
 var worst=Vector3.ZERO
 for x in range(-1100,1750,19):
  for z in range(-1900,-900,17):
   var p=Vector3(x,0,z)
   var slope=c.hills.grade(land,p)
   if slope.length()<.75:continue
   if land.nearest(p)[2]<12:continue
   place(c,land,x,randf_range(-PI,PI))
   c.position.z=z
   c.position.y=land.ground(c.position)
   c.road=land.nearest(c.position)
   c.step(1./120,0,0,false,false,false)
   for wheel in c.wheels:
    var q=c.to_global(Vector3(wheel.position.x,0,wheel.position.z))
    if land.ground(q)-q.y>deepest:
     deepest=land.ground(q)-q.y
     worst=q
     if deepest>.16:print("offset ",deepest," origin ",p," at ",c.position," air ",c.airborne," angles ",c.rotation," pose ",c.hills.support(c,land.ground(c.position)))
   count+=1
 print("Real mountain sites ",count," deepest contact offset ",deepest," at ",worst)
 assert(count>20 and deepest<.16)
 print("PASS hills")
 quit()
