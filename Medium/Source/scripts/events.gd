extends Node3D
var gates=[]
var active=""
var status=""
var g
var clock=0.
var score=0.
var checkpoints=[]
var passed=0
var origin=0
var route=0
var challenge_length=0
var marker
var locked=false
func setup(game):
 g=game
 for item in JSON.parse_string(FileAccess.get_file_as_string("res://data/events.json")):
  var r=int(item[0])
  var i=int(item[1])
  var p=g.world.point(r,i)
  gates.append({"pos":p,"title":item[2],"id":i,"r":r,"length":int(item[3])})
  gate(i,item[2],Color("f7b62d") if r==0 else Color("ff9151"),r)
 marker=gate(0,"CHECKPOINT",Color("24e5c4"))
 marker.visible=false
func gate(i,title,col,r=0):
 var base=Node3D.new()
 add_child(base)
 place(base,i,r)
 for s in [-1,1]:
  var flag=MeshInstance3D.new()
  flag.mesh=BoxMesh.new()
  flag.mesh.size=Vector3(.48,4.3,.1)
  flag.position=Vector3(5.83*s,2.04,0)
  flag.rotation.z=-s*.082
  flag.material_override=StandardMaterial3D.new()
  flag.material_override.albedo_color=col
  flag.material_override.emission_enabled=true
  flag.material_override.emission=col*.35
  base.add_child(flag)
 if DisplayServer.get_name()=="headless":return base
 var label=Label3D.new()
 label.text=title
 label.font_size=84
 label.outline_size=24
 label.modulate=col
 label.position.y=5
 label.pixel_size=.011
 label.visibility_range_end=135
 base.add_child(label)
 return base
func place(n,i,r=0):
 n.position=g.world.point(r,i)
 n.look_at(g.world.point(r,i+1))
 if n==marker and active=="FARM RUN" and i!=origin+challenge_length:
  var j=checkpoints.find(i)
  var side=[1,-1,-1,1,1,-1,1,-1,1][j%9]
  n.position+=g.world.side(r,i)*(19*side)
  n.position.y=g.world.ground(n.position)
  n.look_at(n.position+g.world.direction(r,i))
 if n==marker:
  for child in n.get_children():
   if child is Label3D:child.text="FINISH" if i==origin+challenge_length else "CHECKPOINT"
func cancel():
 locked=false
 active=""
 marker.visible=false
 g.journey.stop()
 g.journey.history.clear()
func result(title,value,unit,fast=false):
 var record=not g.best.has(title) or (value<g.best[title] if fast else value>g.best[title])
 if record:g.best[title]=value
 g.msg("%s    %.1f %s    %s"%[title,value,unit,"NEW BEST" if record else "PB %.1f"%g.best[title]])
 var reward=250 if record else 50
 if title=="VALLE CUP":
  g.journey.finish_rank=g.journey.podium.size()+1
  reward+=500*(5-g.journey.finish_rank)
  g.msg("VALLE CUP   P%d / 4    %.1f s    +%d CR"%[g.journey.finish_rank,value,reward])
 else:g.notice+="    +%d CR"%reward
 g.journey.credits+=reward
 g.save()
func tick(dt):
 var c=g.car
 if c.landed>5 and active=="":result("AIR",c.landed,"M")
 var near=false
 for e in gates:
  if c.position.distance_to(e.pos)>7:continue
  near=true
  if locked or absf(c.speed)<1:continue
  if e.title.ends_with("TRAP") and active=="":
   result(e.title,absf(c.speed)*3.6,"KM/H")
  elif active=="" and c.forward().dot(g.world.direction(e.r,e.id))*c.speed>0:
   active=e.title
   origin=e.id
   route=e.r
   score=0
   clock=0
   passed=0
   checkpoints=[]
   var length=e.length if e.length>0 else g.world.roads[route].size()
   challenge_length=length
   for i in range(35 if route else 50,length,35 if route else 50):checkpoints.append(origin+i)
   checkpoints.append(origin+length)
   if active=="VALLE CUP":g.journey.begin()
   g.journey.history.clear()
   marker.visible=true
   place(marker,checkpoints[0],route)
 locked=near
 if active=="":return
 clock+=dt
 score+=dt*c.slip*absf(c.speed)*.22
 var gap=marker.position.distance_to(c.position)
 status="%s    %d/%d    %.1f s"%[active,passed,checkpoints.size(),clock]
 if active=="VALLE CUP":
  g.journey.advance(dt)
  status="VALLE CUP   P%d/4    %d/%d    %.1f s"%[g.journey.standings,passed,checkpoints.size(),clock]
 elif "DRIFT" in active:status="%s   %d PTS   %d m"%[active,int(score),gap]
 if gap>360 or (c.road[2]>26 and active!="FARM RUN"):
  g.msg("Off course")
  cancel()
 elif gap<8:
  passed+=1
  if passed==checkpoints.size():
   if "DRIFT" in active:result(active,score,"PTS")
   elif active=="SPEED ZONE":result(active,600/clock*3.6,"KM/H")
   else:result(active,clock,"S",true)
   cancel()
  else:place(marker,checkpoints[passed],route)
