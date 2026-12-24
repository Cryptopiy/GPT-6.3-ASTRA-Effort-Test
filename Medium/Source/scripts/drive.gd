extends Node3D
var world
var spec
var models={}
var model:Node3D
var wheels=[]
var paints=[]
var brake_material
var lamps
var speed:float=0
var lateral:float=0
var yaw:float=0
var steer:float=0
var rpm:float=900
var gear:int=1
var surface="ASPHALT"
var slip:float=0
var road=[]
const GRAVITY=9.81
var air_time=0.0
var airborne=false
var vertical=0.0
var jump=0.0
var landed=0.0
var assists={"abs":true,"tcs":true,"stm":true,"auto":true,"steer":true}
var tune=[0,0,0,0,0,0,0,0,1,1,0]
var hills=preload("res://scripts/hills.gd").new()
var suspension=preload("res://scripts/suspension.gd").new()
var damage=0.
var spin_slip=0.
var shift_timer=0.
var gear_last=1
var wreck=preload("res://scripts/wreck.gd").new()
func crash(kmh:float,dir=Vector3.ZERO):
 wreck.hit(self,kmh,forward() if dir==Vector3.ZERO else dir.normalized())
 impact=clampf(kmh/70,.1,1.)
func repair():
 wreck.restore(self,0,Vector4.ZERO,true)
 impact=0
func configure():
 while tune.size()<11:tune.append(1 if tune.size() in [8,9] else 0)
 for w in wheels:
  for j in w.mesh.get_surface_count():
   var m=w.mesh.surface_get_material(j)
   if m.resource_name in ["Rim","Gold"]:
    if not w.get_surface_override_material(j):w.set_surface_override_material(j,m.duplicate())
    w.get_surface_override_material(j).albedo_color=[m.albedo_color,Color("252936"),Color("ebba55"),Color("dfecef")][tune[10]]
var finish=0
var paint:Color
var impact=0.0
var spin=0.0
var braking=false
var head:SpotLight3D
var distance=0.0
func change(data):
 spec=data
 if model:
  model.hide()
 if models.has(data.title):
  var a=models[data.title]
  model=a[0]
  wheels=a[1]
  paints=a[2]
  lamps=a[3]
  brake_material=a[4]
  model.show()
  wreck.bind(self)
  return
 model=load("res://assets/imported/"+spec.title+".glb").instantiate()
 add_child(model)
 wheels=[]
 paints=[]
 for part in model.get_children():
  if part.name.begins_with("Wheel"):wheels.append(part);part.set_meta("radius",part.position.y)
  for j in part.mesh.get_surface_count():
   var mat=part.mesh.surface_get_material(j)
   if mat.resource_name in ["Paint","Lamp","Tail","Glass"]:
    var copy=mat.duplicate()
    part.set_surface_override_material(j,copy)
    match mat.resource_name:
     "Paint":paints.append(copy)
     "Lamp":lamps=copy
     "Tail":brake_material=copy
     "Glass":
      copy.cull_mode=BaseMaterial3D.CULL_BACK
      copy.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
      copy.albedo_color=Color(.086,.136,.167,.925)
      copy.roughness=.108
      copy.metallic=.52
 models[data.title]=[model,wheels,paints,lamps,brake_material]
 wreck.bind(self)
 repaint(spec.color)
 if not head:
  head=SpotLight3D.new()
  head.position=Vector3(0,.83,-2.45)
  head.rotation.x=-.12
  head.spot_range=74
  head.spot_angle=32
  head.light_energy=12
  add_child(head)
func repaint(c:Color):
 paint=c
 for m in paints:
  m.albedo_color=c
  m.metallic=[.48,.02,.72][finish]
  m.clearcoat_enabled=finish!=1
  m.clearcoat=.67
  m.clearcoat_roughness=.21
  if spec.title=="Corsa":
   m.albedo_texture=load("res://art/stains.png")
   m.uv1_triplanar=true
   m.uv1_scale=Vector3(.54,.91,.56)
   m.uv1_offset=Vector3(.5,0,.5)
  m.roughness=[.26,.85,.23][finish]
func reset(r:int,i:int):
 var v=world.direction(r,i)
 hills.slide=Vector3.ZERO
 yaw=atan2(-v.x,-v.z)
 position=world.point(r,i)+world.side(r,i)*2.46+Vector3.UP*(.15+r*.017)
 speed=0
 lateral=0
 steer=0
 vertical=0
 gear=1
 jump=0
 air_time=0
 landed=0
 airborne=false
 suspension=preload("res://scripts/suspension.gd").new()
 rotation=Vector3(0,yaw,0)
 road=world.nearest(position)
func forward()->Vector3:return Vector3(-sin(yaw),0,-cos(yaw))
func height(p:Vector3,ref:Array)->float:
 var edge=ref[2]-world.width(ref[0])
 if edge<1.3:return maxf(world.ground(p),ref[3].y+.15+ref[0]*.017-maxf(edge,0)*.53/1.3)
 return world.ground(p)
func step(dt:float,throttle:float,turn:float,hand:bool,wet:bool,night:bool):
 wreck.tick(self,dt)
 if damage>=1 and not airborne:
  throttle=0.
  turn=0.
  speed=move_toward(speed,0,dt*29)
  lateral=move_toward(lateral,0,dt*22)
 var r=road[0]
 var on=road[2]<world.width(r)
 surface=("GRAVEL" if r>=6 else ("WET" if wet else "ASPHALT")) if on else ("SAND" if world.region(position)==3 else "GRASS")
 if on and r==0 and absf(position.z+570)<167 and position.x< -1300:surface="CONCRETE"
 if on and r>=8:surface="DIRT"
 var surface_mu={"CONCRETE":.94,"DIRT":.91,"SAND":.81}.get(surface,1.)
 var mu=surface_mu*spec.grip*suspension.traction*(1+.055*tune[1])*(.78 if wet else 1.0)*(1.0 if on and r<6 else spec.dirt*(.98 if on else .76))
 var v=absf(speed)
 var ratio=1.+(tune[8]-1)*.055
 var vmax=spec.limit/3.6*(1+.038*tune[0])*ratio
 if wreck.missing>0:vmax=minf(vmax,14. if wreck.missing==1 else 6.)
 var rev=v/vmax*spec.gears[gear-1]
 if assists.auto:
  if rev>.971 and gear<6:gear+=1
  elif gear>1 and v/vmax*spec.gears[gear-2]<.824:gear-=1
 if gear!=gear_last:shift_timer=.145;gear_last=gear
 shift_timer=maxf(0.,shift_timer-dt)
 var index=clampf(rev*4.,0.,3.999)
 var torque=lerpf(spec.torque[int(index)],spec.torque[int(index)+1],index-int(index))
 var driven_load=1. if spec.drive=="AWD" else (suspension.front if spec.drive=="FWD" else 1-suspension.front)
 var max_drive=mu*10.8*minf(1,driven_load*1.72)
 var available=(4.3+spec.power/(spec.mass*(1-.025*tune[6]))*18.)*(1+.09*tune[0])*torque/ratio
 spin_slip=maxf(0,available-max_drive)*maxf(0,throttle)*(0.14 if assists.tcs else 1.)
 var bias=spec.brake_bias+.045*(tune[9]-1)
 var accel=minf(max_drive,available)*(1.-damage*.65)*(.52 if shift_timer>0 else 1.)
 var force=throttle*accel*(1-.29*v/vmax)
 braking=speed*throttle<0
 if braking:force=signf(throttle)*mu*11.6*(1.-absf(suspension.front-bias)*.41)*(1+.07*tune[2])*(1 if assists.abs else .78)
 if not assists.tcs and v<13 and throttle>0:force*=.83
 if not assists.auto and rpm>7730:force=minf(force,0)
 if not airborne:
  speed+=force*dt
  speed=move_toward(speed,0,dt*(.27+(4.+spec.power/spec.mass*13.)*(.8+tune[7]*.024)*(v/vmax)**2+(0 if on else 1.4+v*.044)+(4.6 if hand else 0)))
  speed=clampf(speed,-13,vmax)
 steer=move_toward(steer,turn,dt*(3.4 if turn else 5.4))
 var lock=spec.steering*(1+.045*tune[3])
 if wreck.missing>0 and not airborne:speed=move_toward(speed,0,dt*2.2*mini(wreck.missing,2))
 var rate=steer*lock*signf(speed)*minf(v*.164,1.54/(1+v*.039) if assists.steer else 1.32)
 if hand:rate*=1.55
 if not assists.tcs and spec.drive=="RWD":rate*=1.+minf(.33,spin_slip*.045)
 if airborne:
  rate=0
  force=0
  spin_slip=0
  braking=false
 else:
  yaw-=rate*dt
  lateral-=rate*speed*dt
  lateral=move_toward(lateral,0,dt*mu*(2.4 if hand else (18 if assists.stm else 10))*({"RWD":.94,"FWD":1.04,"AWD":1.11}[spec.drive]))
  lateral=clampf(lateral,-v*.66,v*.66)
 slip=absf(lateral)
 var f=forward()
 var old=position
 var travel=hills.travel(self,dt,on,wet)
 position+=travel
 impact=maxf(0,impact-dt*2)
 for o in world.obstacles.get(world.cell(position),[]):
  var delta=Vector3(position.x-o.x,0,position.z-o.y)
  var limit=o.z+1.+(.91*absf(delta.normalized().dot(f)) if o.z>=1.05 else 0.)
  if delta.length()<limit and abs(position.y-o.w)<4:
   position+=delta.normalized()*(limit-delta.length())
   hills.slide-=delta.normalized()*minf(0,hills.slide.dot(delta.normalized()))
   var closing=-delta.normalized().dot(f*speed+f.cross(Vector3.UP)*lateral)
   if closing>0:
    crash(closing*3.6,-delta)
    speed*=-.19
    lateral=0
 road=world.nearest(position)
 if position.y<road[3].y+1.04 and road[0]==0 and (world.barrier(0,road[1]) or (absf(position.z+570)<167 and position.x< -1300) or (position.x> -420 and position.x< -210 and position.z< -1100 and position.z> -1320)) and road[2]>4.6 and road[2]<7:
  var side=world.side(0,road[1])
  var offset=(position-road[3]).dot(side)
  var previous=(old-road[3]).dot(side)
  var boundary=4.57 if absf(previous)<5.7 else 7.02
  position-=side*signf(offset)*(absf(offset)-boundary)
  if impact<=0:crash(absf((f*speed+f.cross(Vector3.UP)*lateral).dot(side))*3.6,side*signf(offset))
  speed*=1.-absf(f.dot(side))*.07
  lateral*=.5
  impact=.35
 var floor_y=height(position,road)
 var launch=world.ramp.to_local(position)
 var rising=absf(launch.x)<2.4 and absf(launch.z)<6
 var off=road[2]>world.width(road[0])+1.3 and not rising
 var pose=Vector3(0,floor_y,0)
 if off:
  pose=hills.support(self,floor_y)
  floor_y=pose.y
 if rising:floor_y=world.ramp.to_global(Vector3(0,1.18-launch.z*.192,launch.z)).y
 if (floor_y<.2 and position.y<.3) or maxf(absf(position.x),absf(position.z))>2020:
  reset(0,world.nearest_loop(position))
  return
 var slope=world.direction(road[0],road[1])
 var pitch=pose.x if off else asin(clampf(slope.y*f.dot(slope),-1.,1.))
 if rising:pitch=atan(.192+world.ramp_dir.y)*f.dot(world.ramp_dir)
 var normal=Basis.from_euler(Vector3(pitch,yaw,pose.z)).y
 var tangent_y=-travel.dot(normal)/(dt*maxf(.16,normal.y))
 # Unilateral support: the ground can push up but cannot pull down.
 # Integrate even inside suspension travel so small gaps can grow at a crest.
 position.y+=vertical*dt-.5*GRAVITY*dt*dt
 vertical-=GRAVITY*dt
 landed=0
 var gap=position.y-floor_y
 var air_pitch=lerpf(rotation.x,atan2(vertical,maxf(v,8.)),dt*1.25)
 var touch=gap<=.00005
 if off and not touch:
  var air_pose=Basis.from_euler(Vector3(air_pitch,yaw,rotation.z))
  var under=hills.clearance(self,air_pose,world.ground(position))
  if position.y<under:
   # Rotate onto the slope when a wheel touches first. Never snap the
   # centre down to a lower surface just because the nose touched.
   air_pitch=pitch
   rotation.z=pose.z
 if touch:
  if airborne:
   landed=jump
   var hit_speed=(tangent_y-vertical)*normal.y
   for i in 4:suspension.velocity[i]-=clampf(hit_speed*.26,0.,2.8)
   if hit_speed>16:crash((hit_speed-12)*3.6,forward())
  var measured=(floor_y-old.y)/dt
  # Avoid converting a mesh seam or a landing correction into a launch.
  vertical=tangent_y if airborne or rising else clampf(measured,tangent_y-1.25,tangent_y+1.25)
  vertical=clampf(vertical,-48.,minf(44.,travel.length()/dt*.85))
  position.y=floor_y
  jump=0
  air_time=0
  airborne=false
 elif airborne or gap>.035:
  if not airborne:
   # Preserve horizontal momentum when leaving a banked slope.
   var horizontal=travel/dt-hills.slide
   speed=horizontal.dot(f)
   lateral=horizontal.dot(f.cross(Vector3.UP))
  airborne=true
  air_time+=dt
  jump+=travel.length()
 distance+=travel.length()
 if airborne:rotation=Vector3(air_pitch,yaw,rotation.z)
 else:rotation=Vector3(pitch,yaw,pose.z)
 suspension.solve(self,dt,force,rate*speed)
 model.position.y=suspension.heave
 model.rotation.z=suspension.roll
 model.rotation.x=suspension.pitch
 spin-=speed*dt/wheels[0].get_meta("radius")
 for w in wheels:
  var front=w.position.z<0
  var driven=spec.drive=="AWD" or (spec.drive=="FWD")==front
  w.rotation.y=-steer*.43 if front else 0.
  if not hand or front:w.rotation.x-=dt*(speed+(spin_slip if driven else 0.))/w.get_meta("radius")
 rpm=clampf(900+v/vmax*spec.gears[gear-1]*6900+spin_slip*130,900,7850)
 model.get_child(4).rotation.z=-steer*1.65
 head.visible=night or (road[0]==0 and road[1] in range(1490,1554))
 if damage>=1: rpm=0
 if damage>=1 or wreck.zones.x>.38:head.visible=false
 lamps.emission_enabled=head.visible
 lamps.emission=Color(1,.95,.73)
 brake_material.emission_enabled=night or braking
 brake_material.emission=Color(1,.015,.01) if speed>=0 else Color.WHITE
 brake_material.emission_energy_multiplier=3 if braking else .7
