extends RefCounted
const G=9.81
const RAMP=.21
const LIP=5.01
var active=false
var y=0.
var tilt=Vector3.ZERO
var rate=Vector3.ZERO
var held=false
var ramp=false
var center=Vector2.ZERO
var axis=Vector2.ZERO

func snapshot():
 return [active,y,tilt,rate,held,ramp]
func restore(s):
 active=s[0]
 y=s[1]
 tilt=s[2]
 rate=s[3]
 held=s[4]
 ramp=s[5]

func floor_y(g):
 return g.land.height(g.pos)+(.212+g.road[2]*.023 if g.road[3]<5.6 else .045)

func ground(g,old,dt,gas):
 if axis==Vector2.ZERO:
  center=g.land.sample(0,2210)
  axis=(g.land.sample(0,2212)-center).normalized()
 tilt=tilt.move_toward(Vector3.ZERO,dt*3.6)
 if not ramp and g.pos.distance_squared_to(center)>64:return
 var p=g.pos-center
 var d=p.dot(axis)
 var side=p.dot(axis.orthogonal())
 var base=g.land.height(center)+1.+.12/cos(RAMP)
 var h=base+d*tan(RAMP)-floor_y(g)
 if (ramp or h<.32) and abs(side)<=3 and d<=LIP and h>0 and d>=-5.06:
  ramp=true
  g.lift=h
  var f=Vector2.from_angle(g.angle)
  tilt=Vector3(RAMP*axis.dot(f),-RAMP*axis.dot(f.orthogonal()),0)*smoothstep(0.,.48,h)
  return
 if not ramp:return
 ramp=false
 g.lift=0.
 if d<0 and h<=.32:return
 var start=old-center
 var delta=g.pos-old
 var t=1.
 if d>LIP:t=clampf((LIP-start.dot(axis))/delta.dot(axis),0.,1.)
 if abs(side)>3:t=minf(t,clampf((sign(side)*3-start.dot(axis.orthogonal()))/delta.dot(axis.orthogonal()),0.,1.))
 g.takeoff=old+delta*t
 g.pos=g.takeoff
 y=base+(g.pos-center).dot(axis)*tan(RAMP)
 var along=g.vel.dot(axis)
 g.vz=along*sin(RAMP)
 g.vel+=axis*along*(cos(RAMP)-1.)
 active=true
 held=gas>.1
 rate=Vector3(0,0,g.chassis.yaw_rate)
 g.dust.emitting=false
 step(g,dt*(1.-t),gas,0.)

func step(g,dt,gas,turn):
 if gas<=.1 or g.down(KEY_S)>0 or g.down(KEY_DOWN)>0:held=false
 var pitch_input=clampf((-gas if not held else 0.)+Input.get_joy_axis(0,JOY_AXIS_LEFT_Y)+g.down(KEY_DOWN)-g.down(KEY_UP),-1.,1.)
 var yaw=g.down(KEY_E)-g.down(KEY_Q)
 var trim=.65*atan2(g.vz,maxf(8.,g.vel.length()))
 var desired=Vector3(pitch_input*2.2 if abs(pitch_input)>.08 else (trim-tilt.x)*4.,-turn*2.8 if abs(turn)>.08 else -tilt.y*3.,yaw*1.85)
 rate=rate.lerp(desired,1.-exp(-9.*dt))
 tilt.x=clampf(tilt.x+rate.x*dt,-1.04,1.04)
 tilt.y=clampf(tilt.y+rate.y*dt,-1.35,1.35)
 g.angle+=rate.z*dt
 g.pos=(g.pos+g.vel*dt).clamp(Vector2.ONE*-1999,Vector2.ONE*1999)
 y+=g.vz*dt-.5*G*dt*dt
 g.vz-=G*dt
 g.road=g.land.near(g.pos)
 g.lift=y-floor_y(g)
 g.slide=0.
 g.impact=maxf(0.,g.impact-dt*3.4)
 g.hit_delay=maxf(0.,g.hit_delay-dt)
 g.chassis.rotate_wheels(g,dt,g.vel.length(),0.,false)
 var reach=1.28*abs(sin(tilt.x))+.78*abs(sin(tilt.y))
 if g.lift>reach or g.vz>0:return
 active=false
 var severity=maxf(0.,-g.vz-12.)+maxf(0.,reach-.36)*15.
 g.chassis.heave_rate=-minf(2.,abs(g.vz)*.1)
 g.chassis.yaw_rate=rate.z*.4
 g.impact=clampf(-g.vz*.04,.12,.8)
 g.lift=0.
 g.vz=0.
 g.pitch=0.
 g.roll=0.
 var dist=g.takeoff.distance_to(g.pos)
 g.records.jump=maxf(g.records.jump,dist)
 g.notify("JUMP    %.1f m"%dist)
 if severity>3.:
  var f=Vector2.from_angle(g.angle)
  g.hit(severity,(-f*tilt.x+f.orthogonal()*tilt.y).normalized())
  g.vel*=maxf(.48,1.-severity*.025)
 g.speed=g.vel.length()*3.6
