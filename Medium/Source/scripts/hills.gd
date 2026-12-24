extends RefCounted
# Horizontal velocity from sliding is independent of the engine and steering.
var slide=Vector3.ZERO
func grade(w,p:Vector3)->Vector3:
 var x=Vector3.RIGHT*.85
 var z=Vector3.BACK*.85
 return Vector3(w.ground(p+x)-w.ground(p-x),0,w.ground(p+z)-w.ground(p-z))/1.7

func travel(c,dt:float,on:bool,wet:bool)->Vector3:
 var f=c.forward()
 var right=f.cross(Vector3.UP)
 var v=f*c.speed+right*c.lateral
 if c.airborne:
  # Keep ballistic motion above the ridge, but sweep the nose into rock
  # when the hillside actually reaches the chassis during this step.
  var motion=(v+slide)*dt
  var dir=motion.normalized()
  var probe=c.position+motion+dir*(absf(dir.dot(f))*absf(c.wheels[0].position.z)*1.58+absf(dir.dot(right)))
  if c.world.ground(probe)>c.position.y+maxf(0,c.vertical*dt)+.16:
   var face=grade(c.world,probe)
   if face.length()>.85 and face.dot(dir)>0:
    var n=face.normalized()
    var closing=(v+slide).dot(n)
    if closing>6 and c.impact<=0:c.crash(closing*3.6,n)
    motion-=n*closing*dt
    slide-=n*maxf(0,slide.dot(n))
    c.speed=(motion/dt-slide).dot(f)
    c.lateral=(motion/dt-slide).dot(right)
  return motion
 if on:
  slide=slide.move_toward(Vector3.ZERO,dt*15)
  return (v+slide)*dt
 var g=grade(c.world,c.position)
 var k=g.length()
 var up=g.normalized()
 var grip=clampf(c.spec.dirt*.68,.46,.74)*(.78 if wet else 1.)
 var loss=smoothstep(grip,grip+.24,k)
 # Rolling resistance already acts in Drive. Resolve gravity along the car
 # and pass excess over static tyre grip to a separate downhill velocity.
 c.speed-=dt*9.81*g.dot(f)/(1+k*k)*(1-loss)
 var normal=1./sqrt(1+k*k)
 if loss>0:
  c.speed=move_toward(c.speed,0,dt*loss*22)
  c.lateral=move_toward(c.lateral,0,dt*loss*14)
  slide-=up*dt*9.81*normal*normal*k*loss
 slide=slide.move_toward(Vector3.ZERO,dt*maxf(.3,(grip-k)*14))
 slide=slide.limit_length(22)
 v=f*c.speed+right*c.lateral
 v-=up*v.dot(up)*(1-normal)
 v+=slide
 # Check the leading edge as well as the centre. A cliff is a wall when
 # approached uphill. Retain tangential momentum and allow a downhill exit.
 var direction=v.normalized()
 var extent=absf(direction.dot(f))*absf(c.wheels[0].position.z)*1.58+absf(direction.dot(right))*(absf(c.wheels[0].position.x)+.1)
 var edge=c.position+v*dt+direction*extent
 var ahead=grade(c.world,edge)
 if ahead.length()>k and ahead.dot(v)>0:
  g=ahead
  k=g.length()
 if k>.85:
  up=g.normalized()
  var into=v.dot(up)
  if into>0:
   if into>6 and c.impact<=0:c.crash(into*3.6,up)
   v-=up*into
   slide-=up*maxf(0,slide.dot(up))
   c.speed=(v-slide).dot(f)
   c.lateral=(v-slide).dot(right)
 return v*dt

# Fit a plane through the four wheel contact patches. Two iterations
# account for the shorter horizontal footprint of a tilted chassis.
func support(c,ground:float)->Vector3:
 var w=c.world
 var f=c.forward()
 var right=f.cross(Vector3.UP)
 var track=absf(c.wheels[0].position.x)
 var axle=absf(c.wheels[0].position.z)
 var b=Basis(Vector3.UP,c.yaw)
 var pitch=0.
 var roll=0.
 for pass_index in 2:
  var x=b.x*track
  var z=-b.z*axle
  var fl=w.ground(c.position+z-x)
  var fr=w.ground(c.position+z+x)
  var bl=w.ground(c.position-z-x)
  var br=w.ground(c.position-z+x)
  var along=(fl+fr-bl-br)/(4.*axle*maxf(.2,-b.z.dot(f)))
  var across=((fr+br-fl-bl)/(4.*track)-along*b.x.dot(f))/maxf(.2,b.x.dot(right))
  pitch=atan(along)
  roll=atan(across*cos(pitch))
  b=Basis.from_euler(Vector3(pitch,c.yaw,roll))
 return Vector3(pitch,clearance(c,b,ground),roll)

func clearance(c,b:Basis,ground:float)->float:
 var track=absf(c.wheels[0].position.x)
 var axle=absf(c.wheels[0].position.z)
 var w=c.world
 var floor_y=ground
 for i in [-1,0,1]:
  for j in [-1,0,1]:
   var offset=b.x*track*i+b.z*axle*j
   var h=w.ground(c.position+offset)-offset.y
   floor_y=maxf(floor_y,h-.08)
   if j:
    var tip=offset+b.z*axle*.54*j
    floor_y=maxf(floor_y,w.ground(c.position+tip)-tip.y-.115)
 return floor_y
