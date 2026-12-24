extends Control
var g
var font=ThemeDB.fallback_font
var bold=FontVariation.new()
const INK=Color(.027,.065,.115,.89)
const WHITE=Color("fafaf4")
const MUTED=Color("b2c5cd")
const GOLD=Color("ffcb59")
const MINT=Color("58e7cf")
var paths=[]
func _ready():bold.base_font=font;bold.variation_embolden=.8
func label(x,y,s,n=20,col=WHITE,strong=false):
 draw_string(bold if strong else font,Vector2(x,y),str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,n,col)
func panel(x,y,w,h,c=INK):
 var b=StyleBoxFlat.new()
 b.bg_color=c
 b.set_corner_radius_all(12)
 draw_style_box(b,Rect2(x,y,w,h))
func arrow(p,a):
 var poly=PackedVector2Array()
 for v in [Vector2(0,-13),Vector2(9,10),Vector2(0,6),Vector2(-9,10)]:poly.append(p+v.rotated(-a))
 draw_colored_polygon(poly,GOLD)
func coord(p):return Vector2(p.x,p.z)
func map_view(mid,full):
 var center=Vector2.ZERO if full else coord(g.car.position)
 var scale=.188 if full else .36
 var angle=0 if full else g.car.yaw
 if not full:
  draw_circle(mid,117,INK,true,-1,true)
  draw_circle(mid,114,Color(1,1,1,.38),false,1.5,true)
 if not paths:
  for route in g.world.roads:
   var path=PackedVector2Array()
   for i in range(0,route.size(),5):path.append(coord(route[i]))
   path.append(coord(route[-1]))
   paths.append(path)
 for j in paths.size():
  var points=PackedVector2Array()
  for v in paths[j]:
   var delta=(v-center)*scale
   if full or delta.length()<110:points.append(mid+delta.rotated(angle))
   elif points.size():
    if points.size()>1:draw_polyline(points,MINT if j==0 else MUTED,4 if j==0 else 2,true)
    points.clear()
  if points.size()>1:draw_polyline(points,MINT if j==0 else (MUTED if j<6 else Color("ae9063")),4 if j==0 else 2,true)
 var route=g.journey.route
 if route.size()>1:
  var line=PackedVector2Array()
  for point in route:
   var offset=(coord(point)-center)*scale
   if not full and offset.length()>110:break
   line.append(mid+offset.rotated(angle))
  if line.size()>1:draw_polyline(line,Color("ff6980"),4,true)
 for token in g.journey.tokens:
  if not token.visible:continue
  var v=(coord(token.position)-center)*scale
  if full or v.length()<106:
   var at=mid+v.rotated(angle)
   draw_circle(at,5,Color("ffc654"),false,2,true)
 for u in g.journey.rivals:
  var v=(coord(u.car.position)-center)*scale
  if u.car.visible and (full or v.length()<110):draw_circle(mid+v.rotated(angle),5,Color("fd6476"))
 if g.activity:
  for e in g.activity.gates:
   var v=(coord(e.pos)-center)*scale
   if full or v.length()<110:
    draw_circle(mid+v.rotated(angle),6,GOLD)
    if full:label(mid.x+v.x+10,mid.y+v.y,e.title,15,GOLD,true)
 if g.activity and g.activity.active!="":
  var off=(coord(g.activity.marker.position)-center)*scale
  if not full:off=off.limit_length(109).rotated(angle)
  draw_circle(mid+off,7,MINT)
  draw_circle(mid+off,10,WHITE,false,1.5)
 if not full:
  for u in g.traffic.units:
   var v=(coord(u.car.position)-center)*scale
   if u.car.visible and v.length()<109:draw_circle(mid+v.rotated(angle),3,WHITE)
 var ramp=(coord(g.world.ramp.position)-center)*scale
 if full or ramp.length()<109:
  draw_circle(mid+ramp.rotated(angle),6,GOLD)
  if full:label(mid.x+ramp.x+10,mid.y+ramp.y,"JUMP",15,GOLD,true)
 if g.waypoint!=null:
  var q=(coord(g.waypoint)-center)*scale
  if not full:q=q.limit_length(108).rotated(angle)
  draw_circle(mid+q,8,Color("fa5d7a"))
  draw_circle(mid+q,10,WHITE,false,2)
  if not full:
   panel(70,size.y-324,195,32)
   label(86,size.y-302,"GPS   %d m"%maxf(g.journey.travel,g.car.position.distance_to(g.waypoint)),16)
 arrow(mid+(coord(g.car.position)-center)*scale,g.car.yaw if full else 0.)
func _draw():
 if not g:return
 var c=g.car
 var w=size.x
 var h=size.y
 if g.mode=="photo":return
 if g.mode=="records":
  panel(w/2-375,68,750,760)
  label(w/2-328,134,"COAST   /   PERSONAL BESTS",29,MINT,true)
  label(w/2-328,187,"%d CR        COMPASSES   %d / 12"%[g.journey.credits,g.journey.found.size()],22,GOLD,true)
  var row=0
  for name in ["SPEED TRAP","SPEED ZONE","CANYON TRAP","AIR","ALPINE DRIFT","RIDGE DRIFT","PASS SPRINT","VALLE CUP","GRAND LOOP","VINE RALLY","RED TRAIL","FARM RUN"]:
   var unit="PTS" if "DRIFT" in name else ("KM/H" if "TRAP" in name or "ZONE" in name else ("M" if name=="AIR" else "S"))
   label(w/2-328,239+row*43,name,21)
   label(w/2+106,239+row*43,"%.1f  %s"%[g.best[name],unit] if g.best.has(name) else "—",21,MINT,true)
   row+=1
  label(w/2-328,774,"F5   Cup        F9   Trails        F7   Return        M   Map",20,GOLD)
  return
 if g.mode=="garage":
  panel(32,33,478,826)
  label(65,86,"VELA   /   GARAGE",29,WHITE,true)
  label(66,122,"MODEL                           DRIVE             KM/H",16,MUTED,true)
  for j in 10:
   var y=163+j*46
   var car=g.cars[j]
   var col=WHITE
   if j==g.selected:panel(48,y-30,445,42,MINT);col=INK
   label(66,y,"%02d"%[j+1],17,col)
   label(111,y,car.title,22,col,true)
   label(281,y,car.drive,17,col)
   label(380,y,int(car.limit),18,col,true)
   label(450,y,car.category,19,col,true)
  label(66,628,"←  PAINT  →       F   "+["GLOSS","MATTE","METAL"][c.finish],19,GOLD,true)
  draw_circle(Vector2(459,621),14,c.paint)
  for j in 4:
   label(65,679+j*34,str(j+1)+"    "+["Engine","Tires","Brakes","Steering"][j],18)
   for k in 3:panel(292+55*k,664+j*34,49,12,MINT if k<c.tune[j] else Color("415364"))
  panel(w-420,33,380,386)
  label(w-392,79,"TUNE    /    "+c.spec.title.to_upper(),21,MINT,true)
  for j in 7:
   var value=[str(int(c.spec.spring*(1+c.tune[4]*.13)))+" N/m",str(int(c.spec.damper*(1+c.tune[5]*.12))),str(int(c.spec.mass*(1-c.tune[6]*.025)))+" kg","+"+str(c.tune[7]*23)+"%",["Short","Stock","Tall"][c.tune[8]],str(roundi(100*(c.spec.brake_bias+.045*(c.tune[9]-1))))+"% F",["Stock","Carbon","Gold","Ice"][c.tune[10]]][j]
   label(w-392,125+j*40,["5    Springs","6    Damping","7    Weight","8    Aero","9    Gearing","0    Brake bias","V    Wheels"][j],18)
   label(w-201,125+j*40,value,18,GOLD)
  label(w-392,400,"Press a key to cycle its setting",16,MUTED)
  label(65,830,"↑ ↓   Select             ENTER   Drive",20,MINT,true)
  panel(w-460,h-110,420,70)
  label(w-436,h-65,"%d HP     %d KG     %d KM/H"%[c.spec.power*(1+.09*c.tune[0]),c.spec.mass*(1-c.tune[6]*.025),c.spec.limit*(1+.038*c.tune[0])*(1+.055*(c.tune[8]-1))],23,WHITE,true)
  return
 if g.mode in ["demo","pause"]:
  panel(40,42,505,816)
  label(76,104,"DRIVE  /  SETTINGS",29,MINT,true)
  var vals=[g.current_place,g.cars[g.selected].title,"%02d:00"%g.hour,g.climates[g.weather],"%d%%"%(100*g.traffic.density)]+c.assists.values()+[g.fps,"mph" if g.mph else "km/h","↵"]
  for j in g.menu_items.size():
   var y=163+j*49
   var col=WHITE
   if j==g.choice:panel(54,y-32,473,45,MINT);col=INK
   label(76,y,g.menu_items[j],21,col,true)
   label(340,y,str(vals[j]).to_upper(),19,col)
  panel(w-476,42,432,406)
  label(w-442,98,"%d CR    /    %d of 12 found"%[g.journey.credits,g.journey.found.size()],22,MINT,true)
  for i in 8:label(w-442,153+38*i,["F5    Valle Cup race","F6    Repair car","F7    Records","F4    Graphics quality","P      Photo mode","Z      Hold to rewind","M     Map and GPS","J      Jump ramp"][i],19)
  label(76,827,"↑ ↓   Select    ← →   Edit    ESC   Drive",18,GOLD)
  return
 if g.mode=="map":
  draw_rect(Rect2(Vector2.ZERO,size),Color(.024,.06,.1,.96))
  label(65,95,"VELA COAST",35,WHITE,true)
  label(65,140,"41.7 KM    /    ROAD ATLAS",18,MINT,true)
  for i in 4:label(69,260+i*46,"0%d    "%[i+1]+g.world.regions[i],21)
  label(67,535,"Scenic loop    20.3 km",20,MINT)
  label(67,574,"Click   Set destination",18)
  label(67,612,"Right click   Clear",18)
  label(67,650,"M   Return",18)
  label(67,702,"Compasses    %d / 12"%g.journey.found.size(),18,GOLD)
  label(67,744,"F5   Valle Cup",18,MINT)
  label(67,782,"F8   Nearest compass",18,MINT)
  label(67,820,"F9   Trail starts",18,MINT)
  map_view(Vector2(w*.59,h*.5),true)
  return
 if g.hidden:return
 panel(42,36,324,76)
 draw_colored_polygon(PackedVector2Array([Vector2(65,81),Vector2(87,53),Vector2(86,84)]),MINT)
 draw_colored_polygon(PackedVector2Array([Vector2(90,59),Vector2(104,84),Vector2(90,84)]),GOLD)
 draw_line(Vector2(64,90),Vector2(102,90),WHITE,3)
 label(124,65,"V E L A    C O A S T",15,MINT,true)
 label(123,95,g.world.regions[g.world.region(c.position)],23,WHITE,true)
 panel(w-306,36,264,51)
 label(w-283,69,"%02d:%02d    /    %s"%[g.hour,int(g.hour*60)%60,g.climates[g.weather].to_upper()],20,WHITE,true)
 map_view(Vector2(166,h-171),false)
 panel(51,h-62,230,34)
 label(68,h-39,"M   MAP      TAB   GARAGE",15,WHITE,true)
 if g.speed_visible:
  var mid=Vector2(w-175,h-166)
  draw_circle(mid,122,INK,true,-1,true)
  draw_arc(mid,107,2.51,6.91,92,Color("4a586a"),7,true)
  draw_arc(mid,107,2.51,2.51+c.rpm/8000*4.4,84,MINT if c.rpm<6900 else GOLD,7,true)
  var indicated=absf(c.speed) if c.hills.slide.is_zero_approx() else (c.forward()*c.speed+c.hills.slide+c.forward().cross(Vector3.UP)*c.lateral).length()
  var value="%03d"%roundi(indicated*(2.23694 if g.mph else 3.6))
  label(mid.x-70,mid.y+15,value,69,WHITE,true)
  label(mid.x-26,mid.y-54,"R" if c.speed<0 else ("D " if c.assists.auto else "M ")+str(c.gear),23,GOLD,true)
  label(mid.x-26,mid.y+46,"MPH" if g.mph else "KM/H",18,MUTED,true)
  if c.airborne and c.air_time>.06:
   label(mid.x-59,mid.y+81,"AIR  %.1f m"%c.jump,16,GOLD,true)
  else:label(mid.x-43,mid.y+82,c.surface,16,MINT,true)
 if g.journey.reversing:
  panel(w*.5-158,38,316,58)
  label(w*.5-138,76,"◀◀  REWIND   %.1f s"%(g.journey.history.size()*.05),23,MINT,true)
 if c.damage>.01:
  var dead=c.damage>=1
  panel(w-290,h-359,228,58)
  label(w-274,h-334,("WRECKED" if dead else "DMG %d%%"%int(c.damage*100))+"   F6  REPAIR",16,Color("ff705a") if dead else GOLD,true)
  for i in 4:
   var amount=c.wreck.zones[i]
   label(w-273+50*i,h-313,["F","B","L","R"][i],12,WHITE)
   draw_rect(Rect2(w-259+50*i,h-322,28,7),Color("536070"))
   draw_rect(Rect2(w-259+50*i,h-322,28*(1 if dead else amount),7),Color("ff705a"))
 if g.clock<1 and g.car.distance<100 and g.mode!="console" and g.activity.active=="":
  panel(w/2-295,h-71,590,42)
  label(w/2-274,h-43,"WASD   Drive      C   Camera      F2   Settings      ~   Console",18,WHITE,true)
 if g.fps:
  panel(42,135,360,110)
  label(58,164,"%d FPS    %d RPM    %.1f SLIP"%[Engine.get_frames_per_second(),c.rpm,c.slip],18)
  label(58,196,"XYZ   %.0f   %.0f   %.0f"%[c.position.x,c.position.y,c.position.z],17)
  label(58,226,"  ".join(c.assists.keys().filter(func(x):return c.assists[x])).to_upper(),16,MINT)
 if g.timer>0:
  var span=font.get_string_size(g.notice,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+46
  panel((w-span)/2,112,span,49)
  label((w-span)/2+23,145,g.notice,21,GOLD)
 if g.activity and g.activity.active!="":
  var target=g.activity.marker.position
  var local=g.camera.to_local(target)
  var dist=target.distance_to(c.position)
  var yaw=atan2(local.x,-local.z)
  var offset=clampf(yaw*330,-w*.41,w*.41)
  var center=Vector2(w*.5+offset,179)
  if absf(yaw)>.19 or dist>120:
   panel(center.x-49,center.y-23,98,62,INK)
   arrow(center-Vector2(0,6),-yaw)
   label(center.x-29,center.y+26,"%d m"%dist,16,MINT,true)
  panel(w/2-231,35,462,55)
  label(w/2-211,70,g.activity.status,21,MINT,true)
