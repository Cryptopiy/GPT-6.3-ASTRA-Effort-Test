extends RefCounted

# Each contact point is measured against the same analytic ground as the road mesh.
var wheels=[]
var load_n=PackedFloat32Array([0,0,0,0])
var travel=PackedFloat32Array([0,0,0,0])
var speeds=PackedFloat32Array([0,0,0,0])
var heave=0.
var heave_rate=0.
var pitch_rate=0.
var roll_rate=0.
var longitudinal=0.
var yaw_rate=0.
var shift=0.
var throttle=0.
var front_fraction=.5
var traction=1.
var brake_capacity=1.
var slip=0.
func bind(car):
 wheels.clear()
 for w in car.get_children():
  if w.is_in_group("wheel"):wheels.append([w,w.position])
 reset()
func reset():
 heave=0.
 heave_rate=0.
 roll_rate=0.
 pitch_rate=0.
 longitudinal=0.
 yaw_rate=0.
 shift=0.
 speeds.fill(0.)
 travel.fill(0.)
func contacts(g,dt,f,v,grip):
 var p=g.profile
 var front=.58 if p.drive=="FWD" else (.46 if p.drive=="RWD" else .52)
 var right=-f.orthogonal()
 var center=g.land.height(g.pos)
 var slope_x=(g.land.height(g.pos+right)-g.land.height(g.pos-right))*.5
 var slope_z=(g.land.height(g.pos+f)-g.land.height(g.pos-f))*.5
 var spring=p.spring*g.spring_scale*630.
 var damper=2.*sqrt(spring*p.mass*.25)*g.damping
 var normal=p.mass*9.81
 var height=.53 if g.index not in [7,8] else .82
 var torque_pitch=longitudinal*p.mass*height
 var torque_roll=yaw_rate*v*p.mass*height
 var sum_force=0.
 var forward_load=0.
 var aft_load=0.
 var limits=[0.,0.,0.,0.]
 var front_idx=[]
 var rear_idx=[]
 for i in 4:
  var loc=wheels[i][1]
  var x=loc.x
  var z=-loc.z
  var q=g.pos+right*x+f*z
  var residual=g.land.height(q)-center-x*slope_x-z*slope_z
  if g.road[3]>5.6 or g.road[2]>=4:
   residual+=.023*sin(q.x*1.71+q.y*.43)+.016*sin(q.y*2.45)
  var desired=clampf(residual-heave-g.pitch*z-g.roll*x,-.14,.14)
  var rate=clampf((desired-travel[i])/dt,-1.3,1.3)
  travel[i]=desired
  var force=desired*spring+rate*damper-g.roll*x*g.antiroll*8100.
  var static_weight=normal*.5*(front if z>0 else 1.-front)
  load_n[i]=clampf(static_weight+force,0,static_weight*2.6)
  sum_force+=load_n[i]-static_weight
  torque_pitch+=(load_n[i]-static_weight)*z
  torque_roll+=(load_n[i]-static_weight)*x
  var grip_here=grip
  if g.road[3]<7.2 and g.road[3]>4.:
   var distance=abs((q-g.road[0]).dot(g.road[1].orthogonal()))
   if distance>5.55 and g.road[3]<=5.55:grip_here*=p.offroad
   elif distance<=5.55 and g.road[3]>5.55:grip_here/=p.offroad
  limits[i]=load_n[i]*grip_here/normal
  if z>0:
   forward_load+=limits[i]
   front_idx.append(i)
  else:
   aft_load+=limits[i]
   rear_idx.append(i)
  wheels[i][0].position.y=loc.y+desired
 heave_rate=clampf(heave_rate+sum_force/p.mass*dt,-1.3,1.3)
 heave=clampf(heave+heave_rate*dt,-.115,.12)
 pitch_rate=clampf(pitch_rate+torque_pitch/(p.mass*1.55)*dt,-.8,.8)
 roll_rate=clampf(roll_rate+torque_roll/(p.mass*.63)*dt,-1.2,1.2)
 g.pitch=clampf(g.pitch+pitch_rate*dt,-.088,.088)
 g.roll=clampf(g.roll+roll_rate*dt,-.125,.125)
 var front_limit=lsd(limits,front_idx,g.locking)
 var rear_limit=lsd(limits,rear_idx,g.locking)
 front_fraction={"AWD":.47,"RWD":0.,"FWD":1.}[p.drive]
 if p.drive=="AWD":front_fraction=lerpf(.47,front_limit/maxf(.001,front_limit+rear_limit),g.locking)
 if p.drive=="AWD":traction=13.8*(front_limit+rear_limit)
 elif p.drive=="FWD":traction=18.*front_limit
 else:traction=16.9*rear_limit
 brake_capacity=minf(forward_load/g.bias,aft_load/(1.-g.bias))
 if g.assists.abs:brake_capacity=lerpf(brake_capacity,forward_load+aft_load,.78)
func lsd(limits,indices,lock):
 var a=limits[indices[0]]
 var b=limits[indices[1]]
 return 2*minf(a,b)+lock*absf(a-b)
func rotate_wheels(g,dt,v,spin,hand):
 slip=0
 for i in 4:
  var w=wheels[i][0]
  var loc=wheels[i][1]
  var front=loc.z<0.
  var share=front_fraction if front else 1.-front_fraction
  var ground_speed=v-loc.x*yaw_rate
  var wheel_speed=ground_speed+spin*share*signf(v)*(1.-.8*g.locking)
  if hand and not front:wheel_speed=0.
  speeds[i]=lerpf(speeds[i],wheel_speed,clampf(dt*36,0,1))
  slip+=abs(speeds[i]-ground_speed)*.25
  w.rotation.x-=speeds[i]*dt/loc.y
  w.rotation.z=deg_to_rad(g.camber)*signf(loc.x)
  if front:w.rotation.y=-g.steer*.38*(1.+g.steer*signf(loc.x)*.092)
