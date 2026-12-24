extends Node
var units=[]
var world
var player
var density=.64
var hits=0
var turns=0
var tick_count=0
var honk=0.
var rng=RandomNumberGenerator.new()
func setup(w,p):
 world=w
 player=p
 rng.seed=987
 for j in 22:
  var n=["Linea","Courier","Pico","Shuttle","Rook","Terra","Bison","Lorry","Atlas","Pico","Tractor"][j%11]
  var car=load("res://assets/imported/"+n+".glb").instantiate()
  add_child(car)
  car.visible=false
  var wheels=[]
  var lamps=[]
  var length={"Shuttle":8.8,"Lorry":9.2,"Courier":5.36,"Tractor":3.96}.get(n,4.7)
  for part in car.get_children():
   part.visibility_range_end=350
   if part.name.begins_with("Wheel"):wheels.append(part)
   for k in part.mesh.get_surface_count():
    var original=part.mesh.surface_get_material(k)
    if original.resource_name in ["Lamp","Tail","Paint"]:
     var m=original.duplicate()
     if original.resource_name=="Paint":m.albedo_color=[Color("e6eae4"),Color("458595"),Color("bd4328"),Color("343b4c"),Color("e6b043")][j%5]
     if original.resource_name!="Paint":
      m.emission=Color("ff341c") if original.resource_name=="Tail" else Color("fff6d7")
      lamps.append([m,original.resource_name=="Tail"])
     part.set_surface_override_material(k,m)
  units.append({"car":car,"index":0.0,"v":0.0,"dir":1 if j%2==0 else -1,"r":0,"wait":0.0,"type":n,"length":length,"wheels":wheels,"lamps":lamps,"cool":0.0,"bump":0.0,"offset":0.0,"lean":0.0,"target":13.,"passing":0.,"lights":-1})
func center(u)->Vector3:
 var i=floori(u.index)
 var p=world.point(u.r,i).lerp(world.point(u.r,i+1),u.index-i)
 return p+world.side(u.r,i)*(minf(2.46,world.width(u.r)*.47)*u.dir+u.offset)+Vector3.UP*(.15+u.r*.017)
func spawn(u,j):
 u.car.visible=false
 u.r=player.road[0]
 if u.type=="Tractor" and world.region(player.position)!=1:return
 if u.length>7 and u.r>5:return
 u.offset=0
 for attempt in 6:
  var dist=[23,14,-35,-48][j] if j<4 and tick_count<4 and attempt==0 else rng.randi_range(70,104)*(1 if rng.randf()<.64 else -1)
  u.index=player.road[1]+dist
  if u.r!=0 and (u.index<1 or u.index>=world.roads[u.r].size()-2):continue
  var p=center(u)
  if p.distance_to(player.position)<38:continue
  var blocked=false
  for other in units:
   if other.car.visible and other.car.position.distance_squared_to(p)<225:
    blocked=true
    break
  if blocked:continue
  u.car.position=p
  u.car.visible=true
  u.v=12+j%7
  u.wait=0.
  u.cool=0.
  u.passing=0.
  u.bump=0.
  var d=world.direction(u.r,floori(u.index))*u.dir
  u.car.rotation=Vector3(d.y,atan2(-d.x,-d.z),0)
  break
func junction(u,i,j):
 var id=u.r*10000+posmod(i,world.roads[u.r].size())
 var end=u.r!=0 and ((u.dir==1 and i>=world.roads[u.r].size()-2) or (u.dir==-1 and i<=1))
 if end:id=u.r*10000+(0 if u.dir==-1 else world.roads[u.r].size()-1)
 if not world.joins.has(id) or (not end and u.cool>0):return
 u.cool=4.
 var to=world.joins[id]
 if not end and (j%3!=0 or (to.x>=6 and u.length>7)):return
 var before=world.direction(u.r,i)*u.dir
 u.r=to.x
 u.index=to.y
 u.dir=1 if before.dot(world.direction(to.x,to.y))>=0 else -1
 if to.x and to.y<3:u.dir=1
 if to.x and to.y>world.roads[to.x].size()-4:u.dir=-1
 u.v=minf(9,u.v)
 u.passing=0.
 turns+=1
func plan(u,j,d,gap):
 var target=(25 if u.r==0 else (17 if u.r<6 else 11))-.78*(j%6)
 if u.type=="Tractor":target=7
 if u.length>7:target*=.79
 var i=floori(u.index)
 if d.dot(world.direction(u.r,i+u.dir*10)*u.dir)<.96:target*=.58
 var safe=u.r==0 and u.length<6 and u.cool<=0 and d.dot(world.direction(0,i+u.dir*28)*u.dir)>.991 and gap.length()>34 and gap.length()<150
 var slower=false
 for o in units:
  if o==u or not o.car.visible:continue
  var offset=o.car.position-u.car.position
  var ahead=offset.dot(d)
  var dist=offset.length()
  if dist>130:continue
  if o.r!=u.r and o.r<u.r and dist<38:
   var future=offset+world.direction(o.r,floori(o.index))*o.dir*o.v*.78-d*u.v*.78
   if future.length()<9 and ahead>0:target=0.
  if o.dir!=u.dir and ahead>0:safe=false
  if ahead>0 and dist<32 and absf(offset.dot(d.cross(Vector3.UP)))<2.48:
   var gap_to=dist-.5*(u.length+o.length)-2
   if gap_to<18 and o.v<target-2:slower=true
   target=minf(target,maxf(0.,o.v+(gap_to-u.v*.7)*.94))
 if slower and safe and u.passing<=0:u.passing=4.
 if gap.dot(d)>0 and gap.length()<34 and absf(gap.dot(d.cross(Vector3.UP)))<2.35:
  target=minf(target,maxf(0.,(gap.length()-u.length*.5-4)*.77))
  if gap.length()<11 and u.v>7:honk=.29
 u.target=target
func tick(dt:float,night:bool):
 tick_count+=1
 honk=maxf(0.,honk-dt)
 var cap=roundi(density*(15 if night else 22)*(1. if player.road[0]<6 else .61))
 for j in units.size():
  var u=units[j]
  var car=u.car
  if j>=cap:
   car.visible=false
   continue
  if not car.visible or car.position.distance_to(player.position)>465:
   if tick_count>2 and tick_count%12!=j%12:continue
   spawn(u,j)
   if not car.visible:continue
  var gap=player.position-car.position
  var near=gap.length_squared()<110*110
  if not near and tick_count%4!=j%4:continue
  var step=dt if near else dt*4.
  var d=world.direction(u.r,floori(u.index))*u.dir
  if tick_count%6==j%6 or (not near and tick_count%16==j%16):plan(u,j,d,gap)
  var cross=d.cross(Vector3.UP)
  if absf(gap.dot(cross))<2.04 and absf(gap.y)<1.85 and absf(gap.dot(d))<u.length*.5+2. and u.wait<=0:
   var diff=player.forward()*player.speed-d*u.v
   var normal=gap.normalized()
   var closing=maxf(0,-diff.dot(normal))
   if closing>.2:
    player.crash(closing*3.6,-normal)
    player.speed+=normal.dot(player.forward())*closing*.84
    player.lateral+=normal.dot(player.forward().cross(Vector3.UP))*closing*.43
    player.position+=normal*.42
    u.bump=clampf(-normal.dot(cross)*closing,-6,6)
    u.v=maxf(0,u.v-normal.dot(d)*closing*.48)
    u.wait=2.2
    honk=.37
    hits+=1
  u.wait=maxf(0,u.wait-step)
  u.cool=maxf(0,u.cool-step)
  u.passing=maxf(0,u.passing-step)
  var target=0 if u.wait>0 else u.target
  u.v=move_toward(u.v,target,step*(9 if target<u.v else 3.5))
  u.offset+=u.bump*step
  u.bump=move_toward(u.bump,0,step*6)
  u.offset=move_toward(u.offset,-4.63*u.dir if u.passing>0 else 0.,step*2.6)
  u.index+=u.v*step*u.dir*.25
  junction(u,floori(u.index),j)
  if u.r==0:u.index=fposmod(u.index,world.roads[0].size())
  var pt=center(u)
  car.position=car.position.move_toward(pt,step*(u.v+4)) if u.cool>2.3 else pt
  car.rotation=Vector3(d.y,lerp_angle(car.rotation.y,atan2(-d.x,-d.z),minf(1,step*6)),u.bump*.017)
  if near:
   for wheel in u.wheels:wheel.rotation.x-=step*u.v/maxf(.28,wheel.position.y)
  var state=int(night)+2*int(target<u.v-1)
  if state!=u.lights:
   for light in u.lamps:
    light[0].emission_enabled=night or (light[1] and state>1)
    light[0].emission_energy_multiplier=2.2 if state>1 else .68
   u.lights=state
