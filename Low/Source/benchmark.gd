extends RefCounted

static func run(g):
 var dt=1./90
 g.density=0
 for i in 10:
  g.select(i)
  var wheels=0
  for part in g.car.get_children():
   if part.is_in_group("wheel"):wheels+=1
  assert(wheels==4)
  var hundred=0.
  var stopping=0.
  var vmax=0.
  for k in 4050:
   g.pos=Vector2(314.159,-1650)
   g.angle=0
   g.road=[g.pos,Vector2.RIGHT,0,0.,10.]
   g.drive(dt,1,0,false)
   if hundred==0 and g.speed>=100:hundred=(k+1)*dt
   vmax=maxf(vmax,g.speed)
  g.pos=Vector2(314.159,-1650)
  g.vel=Vector2.RIGHT*27.778
  for k in 800:
   g.drive(dt,-1,0,false)
   if g.vel.x<=0:break
  stopping=g.pos.x-314.159
  g.vel=Vector2.ZERO
  g.road[3]=15
  for k in 450:g.drive(dt,1,0,false)
  print("BENCH %s | %.2f s | %.1f km/h | %.1f m | %.1f km/h"%[g.Fleet.DATA[i][0],hundred,vmax,stopping,g.speed])
 g.select(0)
 g.pos=Vector2(314.159,-1650)
 g.vel=Vector2.RIGHT*15.
 g.angle=0
 g.road=[g.pos,Vector2.RIGHT,0,0.,10.]
 var start_angle=0.
 for k in 540:
  if k==90:start_angle=g.angle
  g.drive(dt,clampf((15.-g.vel.length())*.7,-1.,1.),.72,false)
 print("Skidpad estimate ",g.vel.length()*(g.angle-start_angle)/5./9.81," g")
 g.teleport(0,2190)
 g.steer=0.
 g.vel=Vector2.from_angle(g.angle)*37
 for k in 220:
  g.road=g.land.near(g.pos)
  g.drive(dt,0,0,false)
  g.activities(dt)
 print("Ramp ",g.records.jump," m; remaining height ",g.lift)
 g.course(true)
 var length=g.land.routes[0].get_baked_length()
 var start_count=g.get_tree().get_node_count()
 for i in range(0,int(length)+4,3):
  var s=fposmod(310+i,length)
  g.pos=g.land.sample(0,s)
  g.road=g.land.near(g.pos)
  g.land.stream(g.pos)
  g.activities(3./65.)
 print("Loop gate replay ",g.records.lap," s; next=",g.checkpoint,"; node delta=",g.get_tree().get_node_count()-start_count)
 for text in ["car 7","time 8","weather rain","traffic 0.45","assist abs off","paint ff0000","tp 2","respawn","fps","speed"]:
  g.command(text)
 assert(g.index==6 and g.weather==1 and not g.assists.abs and g.paint=="ff0000" and g.road[2]==2)
 print("Console OK")
 g.get_tree().quit()
