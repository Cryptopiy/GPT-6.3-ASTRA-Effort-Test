extends SceneTree
class Straight:
 extends Node3D
 var obstacles={}
 var ramp=Node3D.new()
 var ramp_dir=Vector3.FORWARD
 var dirt=false
 func _ready():
  add_child(ramp)
  ramp.position.x=110
 func point(_r,_i):return Vector3(0,.85,0)
 func side(_r,_i):return Vector3.RIGHT
 func barrier(_r,_i):return false
 func width(_r):return 100.
 func direction(_r,_i):return Vector3.FORWARD
 func region(_p):return 1
 func ground(_p):return 0.
 func cell(_p):return 0
 func nearest(p):return [6 if dirt else 0,0,0.,Vector3(p.x,.85 if not dirt else .748,p.z)]
func _initialize():run.call_deferred()
func shape(parent,dim):
 var box=CollisionShape3D.new()
 box.shape=BoxShape3D.new()
 box.shape.size=dim
 parent.add_child(box)
func run():
 var floor_body=StaticBody3D.new()
 root.add_child(floor_body)
 floor_body.position.y=.75
 shape(floor_body,Vector3(400,.5,6000))
 var stock=VehicleBody3D.new()
 var custom=RigidBody3D.new()
 for body in [stock,custom]:
  body.mass=1320
  body.position=Vector3(10 if body==stock else -10,1.64,0)
  body.continuous_cd=true
  shape(body,Vector3(1.76,.45,4.2))
  body.center_of_mass_mode=RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
  body.center_of_mass=Vector3(0,-.15,0)
 for x in [-.84,.84]:
  for z in [-1.37,1.37]:
   var w=VehicleWheel3D.new()
   w.wheel_radius=.35
   w.wheel_rest_length=.36
   w.suspension_stiffness=43
   w.suspension_max_force=8500
   w.wheel_friction_slip=2.5
   w.use_as_traction=true
   w.position=Vector3(x,0,z)
   stock.add_child(w)
 root.add_child(stock)
 root.add_child(custom)
 var q=PhysicsRayQueryParameters3D.new()
 q.exclude=[custom.get_rid()]
 var wld=Straight.new()
 root.add_child(wld)
 var c=load("res://scripts/drive.gd").new()
 root.add_child(c)
 c.world=wld
 c.change(load("res://data/car0.tres"))
 c.reset(0,0)
 for j in 1320:
  await physics_frame
  stock.engine_force=2350 if j>=120 else 0
  for x in [-.84,.84]:
   for z in [-1.37,1.37]:
    var arm=custom.basis*Vector3(x,0,z)
    q.from=custom.position+arm
    q.to=q.from-Vector3.UP*.96
    var hit=custom.get_world_3d().direct_space_state.intersect_ray(q)
    if hit:
     var v=custom.linear_velocity+custom.angular_velocity.cross(arm)
     var spring=clampf((.71-q.from.distance_to(hit.position))*41000-v.y*3800,0,8500)
     custom.apply_force(Vector3(-v.x*1600,spring,-2350 if j>=120 else 0),arm)
  if j>=120:c.step(1./120,1.,0.,false,false,false)
 print("Ten-second straight • stock %.1f km/h y %.3f • custom rigid %.1f y %.3f • game %.1f"%[stock.linear_velocity.length()*3.6,stock.position.y,custom.linear_velocity.length()*3.6,custom.position.y,c.speed*3.6])
 for i in 10:
  c.change(load("res://data/car%d.tres"%i))
  c.reset(0,0)
  var peak=0.
  var pad=0.
  for j in 4800:
   c.step(1./120,1.,0.,false,false,false)
   peak=maxf(peak,c.speed)
   if c.position.z< -1300:c.position.z=0
  c.reset(0,0)
  c.speed=17
  for j in 400:
   var a=c.yaw
   c.step(1./120,.061,.73,false,false,false)
   if j>=160:pad+=absf(c.yaw-a)*120*absf(c.speed)/9.81/240
  c.reset(0,0)
  wld.dirt=true
  for j in 600:c.step(1./120,1.,0.,false,false,false)
  wld.dirt=false
  print("%s V40 %.1f km/h | yaw pad %.2f g | gravel 5s %.1f km/h"%[c.spec.title,peak*3.6,pad,c.speed*3.6])
 quit()
