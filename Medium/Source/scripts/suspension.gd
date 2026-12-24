extends RefCounted
# Four vertical wheel rays. The tire solver uses the resulting axle loads.
var deflection=PackedFloat32Array([0,0,0,0])
var velocity=PackedFloat32Array([0,0,0,0])
var query=PhysicsRayQueryParameters3D.new()
var contacts:int=0
var roll:float=0
var heave:float=0
var pitch:float=0
var front:float=.5
var traction:float=1
var loads=PackedFloat32Array([1,1,1,1])
func solve(c,dt:float,longitudinal:float,sideways:float):
 var s=c.spec
 var basis=c.basis
 var space=c.get_world_3d().direct_space_state
 var radius=c.wheels[0].get_meta("radius")
 var wheelbase=absf(c.wheels[0].position.z-c.wheels[1].position.z)
 var track=absf(c.wheels[0].position.x)*2
 var weight=s.mass*(1-.025*c.tune[6])*9.81
 var down=s.aero*c.speed*c.speed*(1+c.tune[7]*.23)
 var rate=s.spring*(1+c.tune[4]*.13)
 var damping=s.damper*(1+c.tune[5]*.12)
 var sprung_mass=weight/39.24
 front=clampf((.59 if s.drive=="FWD" else .5)-s.cg*longitudinal/(9.81*wheelbase),.23,.77)
 contacts=0
 var sum=0.
 for i in 4:
  var w=c.wheels[i]
  var local=Vector3(w.position.x,0,w.position.z)
  var nominal=c.position+basis*local

  query.from=nominal+Vector3.UP*.8
  query.to=nominal-Vector3.UP*.55
  var hit=space.intersect_ray(query)
  var terrain=0.
  if c.airborne:
   terrain=-.095
  elif c.road[2]>c.world.width(c.road[0])+1.3:
   terrain=clampf((c.world.ground(nominal)-nominal.y)*basis.y.y,-.19,.19)
   if terrain>-.18:contacts+=1
  elif not hit.is_empty():
   terrain=clampf(hit.position.y-nominal.y,-.19,.19)
   if terrain>-.18:contacts+=1
  var outside=signf(local.x)*clampf(sideways*s.cg/(9.81*track),-.39,.39)
  var mass_part=(front if local.z<0 else 1.-front)*(.5-outside*(1.-.41*s.roll_bar))
  loads[i]=maxf(.08,mass_part*4+down/weight)
  var spring_force=rate*((0. if c.airborne else terrain)-deflection[i])-damping*velocity[i]-(loads[i]-1.)*.25*weight
  velocity[i]+=spring_force*dt/sprung_mass
  deflection[i]=clampf(deflection[i]+velocity[i]*dt,-.19,.19)
  w.set_meta("offset",terrain)
  sum+=deflection[i]
 heave=sum*.25
 roll=clampf((deflection[2]+deflection[3]-deflection[0]-deflection[1])/(track*2),-.155,.155)
 pitch=clampf((deflection[0]+deflection[2]-deflection[1]-deflection[3])/(wheelbase*2),-.11,.11)
 traction=clampf(1.+down/weight*.43-absf(roll)*.48,.85,1.23)
 for w in c.wheels:
  w.position.y=radius+w.get_meta("offset")-heave-pitch*(-w.position.z)-roll*w.position.x
  var disc=c.model.get_child(w.get_index()+1)
  disc.position.y=w.position.y
