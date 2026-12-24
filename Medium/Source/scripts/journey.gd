extends Node3D
var g
var route=PackedVector3Array()
var ribbon=MeshInstance3D.new()
var guide=StandardMaterial3D.new()
var travel=0.
var previous=null
var history=[]
var cursor=0.
var reversing=false
var tokens=[]
var found=[]
var credits=0
var rivals=[]
var standings=1
var target_id=-1
var finish_rank=0
var podium=[]
var route_time=0.
var next_mark=0
var clock=0.
func setup(game):
 g=game
 add_child(ribbon)
 guide.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 guide.albedo_color=Color("51f2d4")
 guide.cull_mode=BaseMaterial3D.CULL_DISABLED
 ribbon.material_override=guide
 for pair in [[0,51],[0,450],[0,1210],[0,1799],[0,2270],[0,3190],[0,3930],[0,4670],[1,270],[3,333],[6,115],[8,140]]:
  var n=load("res://assets/imported/Compass.glb").instantiate()
  add_child(n)
  var p=g.world.point(pair[0],pair[1])+g.world.side(pair[0],pair[1])*7.85
  p.y=g.world.ground(p)+1.65
  n.position=p
  n.visible=not found.has(tokens.size())
  tokens.append(n)
 for i in 3:
  var n=load("res://assets/imported/"+["Vento","Terra","Rook"][i]+".glb").instantiate()
  add_child(n)
  for part in n.get_children():
   for k in part.mesh.get_surface_count():
    var m=part.mesh.surface_get_material(k)
    if m.resource_name=="Paint":
     var custom=m.duplicate()
     custom.albedo_color=[Color("8194ef"),Color("20ab86"),Color("ffbc30")][i]
     part.set_surface_override_material(k,custom)
  var label=Label3D.new()
  label.text=["01   LUNA","02   SOL","03   NICO"][i]
  label.position.y=2.26
  label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  label.modulate=Color("ffcf64")
  label.font_size=54
  label.pixel_size=.008
  label.visibility_range_end=95
  n.add_child(label)
  n.visible=false
  rivals.append({"car":n,"s":0.,"v":0.,"lane":0.})
func plot(target):
 route.clear()
 ribbon.mesh=null
 travel=0
 previous=target
 if target==null:return
 var nav=g.world.nav
 var start=nav.get_closest_point(g.car.position)
 var end=nav.get_closest_point(target)
 var ids=nav.get_id_path(start,end)
 if ids.size()<2:return
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var drawable=false
 var a=nav.get_point_position(ids[0])
 route.append(a)
 for i in range(1,ids.size()):
  var b=nav.get_point_position(ids[i])
  route.append(b)
  travel+=a.distance_to(b)
  if travel<265 and a.distance_to(b)>.4:
   drawable=true
   var d=(b-a).normalized()
   var right=d.cross(Vector3.UP).normalized()
   var center=a+Vector3.UP*(.23+.017*floori(ids[i-1]/10000.))
   for s in [-1,1]:
    var tip=center+d*1.3
    var tail=center+right*s*.55
    for v in [tail,tip,tail+d*.37,tip,tip+d*.37,tail+d*.37]:st.add_vertex(v)
  a=b
 if drawable:ribbon.mesh=st.commit()
 travel+=a.distance_to(target)
func clear():
 history.clear()
 reversing=false
 previous=null
func rewind(dt:float)->bool:
 var c=g.car
 if Input.is_action_pressed("rewind") and g.activity.active=="":
  reversing=true
  cursor+=dt*3
  while cursor>=.05 and history.size():
   cursor-=.05
   var snap=history.pop_back()
   c.transform=snap[0]
   c.yaw=snap[1]
   c.speed=snap[2]
   c.lateral=snap[3]
   c.vertical=snap[4]
   c.hills.slide=snap[9]
   c.wreck.restore(c,snap[5],snap[8])
   c.gear=snap[6]
   c.road=g.world.nearest(c.position)
   c.jump=snap[10]
   c.airborne=snap[11]
   c.air_time=snap[12]
   c.landed=0
   c.impact=0
   for j in g.traffic.units.size():
    var u=g.traffic.units[j]
    var state=snap[7][j]
    u.index=state[0]
    u.r=state[1]
    u.v=state[2]
    u.dir=state[3]
    u.wait=state[4]
    u.car.transform=state[5]
    u.car.visible=state[6]
    u.bump=state[7]
    u.offset=state[8]
    u.passing=state[9]
    u.cool=state[10]
    u.target=state[11]
   g.cam_yaw=c.yaw
  cursor=minf(cursor,.05)
  g.world.stream(c.position)
  return true
 reversing=false
 cursor+=dt
 if cursor>=.05:
  cursor=0
  var states=[]
  for u in g.traffic.units:states.append([u.index,u.r,u.v,u.dir,u.wait,u.car.transform,u.car.visible,u.bump,u.offset,u.passing,u.cool,u.target])
  history.append([c.transform,c.yaw,c.speed,c.lateral,c.vertical,c.damage,c.gear,states,c.wreck.zones,c.hills.slide,c.jump,c.airborne,c.air_time])
  if history.size()>200:history.pop_front()
 return false
func begin():
 podium=[]
 finish_rank=0
 for i in rivals.size():
  var u=rivals[i]
  u.s=[8.,5.,2.][i]
  u.v=18.
  u.lane=[-2.6,2.6,-2.6][i]
  u.car.visible=true
 advance(0)
func stop():
 for u in rivals:u.car.visible=false
func advance(dt):
 var w=g.world
 var start=g.activity.origin
 var length=g.activity.checkpoints[-1]-start
 var player_progress=g.car.road[1]-start if g.car.road[0]==0 else g.activity.passed*50
 standings=1
 for j in rivals.size():
  var u=rivals[j]
  var i=start+floori(u.s)
  var turn=w.direction(0,i).dot(w.direction(0,i+13))
  var target=clampf([34.,31.,27.][j]-maxf(0,1.-turn)*160,14,34)
  var gap=g.car.position-u.car.position
  var ahead=gap.dot(w.direction(0,i))
  if ahead>0 and ahead<22 and absf(gap.dot(w.side(0,i)))<2.2 and gap.length()<23:
   var lane=-2.5 if u.lane>0 else 2.5
   var free=true
   for other in rivals:
    if other!=u and absf(other.s-u.s)<4 and other.lane*lane>0:free=false
   if free:u.lane=lane
   else:target=minf(target,absf(g.car.speed)*.85)
  u.v=move_toward(u.v,target,dt*(5 if target>u.v else 9))
  u.s+=dt*u.v*.25
  if u.s>player_progress:standings+=1
  if u.s>=length and j not in podium:podium.append(j)
  if u.s>length+45:u.car.visible=false;continue
  var t=u.s-floorf(u.s)
  var d=w.direction(0,i)
  var at=w.point(0,i).lerp(w.point(0,i+1),t)
  var offset=clampf((u.car.position-at).dot(w.side(0,i)),-2.6,2.6)
  if dt>0:offset=move_toward(offset,u.lane,dt*3.9)
  else:offset=u.lane
  u.car.position=at+w.side(0,i)*offset+Vector3.UP*.15
  if gap.length()<4.4 and absf(gap.dot(w.side(0,i)))<1.85 and g.car.impact<.1:
   var closing=(g.car.forward()*g.car.speed-d*u.v).dot(-gap.normalized())
   if closing>3:g.car.crash(closing*3.6,-gap)
   g.car.speed=lerpf(g.car.speed,u.v,.33)
   g.car.lateral+=signf(gap.dot(w.side(0,i)))*2.
   g.car.impact=.19
  u.car.rotation=Vector3(d.y,atan2(-d.x,-d.z),0)
  for wheel in [5,7,9,11]:u.car.get_child(wheel).rotation.x-=dt*u.v/.35
func tick(dt):
 clock+=dt
 route_time-=dt
 if previous!=g.waypoint or (g.waypoint!=null and route_time<0):
  plot(g.waypoint)
  route_time=.85
 for i in tokens.size():
  var n=tokens[i]
  if not n.visible:continue
  var distance=n.position.distance_to(g.car.position)
  if distance<100:n.rotation.y=clock*1.6
  if distance<3.15:
   found.append(i)
   n.visible=false
   credits+=500
   g.msg("COMPASS   %d / 12      +500 CR"%found.size())
   g.save()
