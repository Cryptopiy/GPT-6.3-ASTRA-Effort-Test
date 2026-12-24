extends Control
var game
const mint=Color("65ffcf")
const ink=Color("10142de5")
func label(x,y,t,size=17,c=Color.WHITE):
 draw_string(ThemeDB.fallback_font,Vector2(x,y),str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)
func panel(x,y,w,h):
 draw_rect(Rect2(x,y,w,h),ink)
 draw_rect(Rect2(x,y,5,h),mint)
var atlases={}
func map(center,scale_factor):
 if not atlases.has(scale_factor):
  var paths=[]
  for curve in game.land.routes:
   var path=PackedVector2Array()
   for i in range(0,int(curve.get_baked_length()),55):
    var p=curve.sample_baked(i)
    path.append(center+Vector2(p.x,p.z)*scale_factor)
   paths.append(path)
  atlases[scale_factor]=paths
 for path in atlases[scale_factor]:draw_polyline(path,Color.WHITE,2,true)
 if game.nav.path.size()>1:
  var route=PackedVector2Array()
  for v in game.nav.path:route.append(center+v*scale_factor)
  draw_polyline(route,mint,3,true)
 if game.race!="" and game.rival.visible:draw_circle(center+Vector2(game.rival.position.x,game.rival.position.z)*scale_factor,5,Color.ORANGE)
 if game.destination>=0:draw_circle(center+game.land.sample(game.destination_id,game.destination)*scale_factor,6,mint)
 if game.race!="":draw_circle(center+game.land.sample(0,game.checkpoint)*scale_factor,6,Color.GOLD)
 var point=center+game.pos*scale_factor
 draw_circle(point,7,Color("ff485a"))
 draw_line(point,point+Vector2.from_angle(game.angle)*16,mint,4)
func _draw():
 var g=game
 if not g or g.photo:return
 var d=g.Fleet.DATA[g.index]
 panel(34,30,322,70)
 label(52,58,"SIERRA    /    AFTERGLOW",20,mint)
 label(52,84,"%02d:%02d    •    %s    /    %s"%[g.hour,int(g.hour*60)%60,["CLEAR","RAIN","FOG"][g.weather],g.land.regions[g.land.region(g.pos)]],15)
 panel(716,30,530,44)
 label(735,58,"TAB  Garage     M  Map     C  Camera     F2  Tools     `  Console",16)
 panel(34,481,204,204)
 map(Vector2(136,583),.048)
 if g.flight.active:
  panel(393,596,494,66)
  label(410,622,"AIR   %.1f m      PITCH  %+.0f°      ROLL  %+.0f°"%[g.lift,rad_to_deg(g.flight.tilt.x),rad_to_deg(g.flight.tilt.y)],18,mint)
  label(410,648,"W / S   Nose down / up      A / D   Roll      Q / E   Yaw",16)
 if g.show_speed:
  panel(955,540,290,145)
  label(976,570,d[1]+"    /    "+d[0].to_upper(),18,mint)
  label(975,641,"%03d"%(g.speed*(.621371 if g.mph else 1)),68)
  label(1142,608,("M " if g.manual else "D ")+str(g.gear),25,mint)
  label(1142,636,"MPH" if g.mph else "KM/H")
  draw_rect(Rect2(979,658,240*g.rpm/7200,6),mint)
 if g.destination>=0:
  var goal=(g.nav.path[mini(4,g.nav.path.size()-1)] if g.nav.path.size()>1 else g.land.sample(g.destination_id,g.destination))-g.pos
  label(44,466,"◆    %d m"%g.nav.distance,19,mint)
  var arrow=Vector2.from_angle(goal.angle()-g.angle-PI*.5)
  draw_line(Vector2(640,204),Vector2(640,204)+arrow*35,mint,5)
  draw_circle(Vector2(640,204)+arrow*35,7,mint)
 if g.in_drift:
  panel(457,353,360,48)
  label(478,384,"DRIFT ZONE   %d pts"%g.drift_zone,22,mint)
 if g.rewinding:
  panel(455,437,370,50)
  label(476,470,"◀◀   REWIND     %.1f s"%(g.history.size()/18.),22,mint)
 if g.wreck.ruined and g.menu==0:
  panel(335,98,610,114)
  label(370,148,"WRECKED    /    100%",34,Color("ff7049"))
  label(372,186,"R   Repair and reset      •      Backspace   Rewind",19)
 elif g.damage>.015 and g.menu==0:
  panel(955,364,290,126)
  label(969,389,"DAMAGE  %d%%     R   Repair"%(g.damage*100),16,Color("ff9360"))
  for i in 4:
   var x=972+(i%2)*137
   var y=417+floori(i/2.)*37
   var amount=g.wreck.dents[i]
   label(x,y,["FRONT","REAR","LEFT","RIGHT"][i],13,Color("ff8754") if amount>.12 else Color.WHITE)
   draw_rect(Rect2(x,y+7,115,5),Color("44506a"))
   draw_rect(Rect2(x,y+7,115*amount,5),Color("ff7049"))
 if g.timer>0 and g.menu==0 and (g.timer<3.5 or not g.message in g.land.regions):
  panel(80 if g.message.length()>42 else 34,115,1120 if g.message.length()>42 else 455,40)
  label(99 if g.message.length()>42 else 52,142,g.message,16,mint)
 var enabled=[]
 for k in g.assists:
  if g.assists[k]:enabled.append(k)
 panel(955,498,290,35)
 label(970,522,g.surface+"  /  "+"  ".join(enabled).to_upper(),14)
 if g.race!="":
  panel(407,33,280,61)
  label(423,58,"%s    %.2f s     %s"%[g.race,g.elapsed,("P2" if g.rival_elapsed>0 or (g.rival_s>g.road[4] and g.checkpoint!=310) else "P1")],19,mint)
  label(423,82,"NEXT GATE    %d m"%fposmod(g.checkpoint-g.road[4],g.land.routes[0].get_baked_length()),15)
 else:
  panel(390,33,292,41)
  label(406,60,"J   Sprint     L   Lap     F6   Photo",16)
 if g.debug: label(273,675,"%d FPS    %d RPM    %d / %d    %s    SLIP %.1f"%[Engine.get_frames_per_second(),g.rpm,g.pos.x,g.pos.y,"GRASS" if g.road[3]>5.5 else ("DIRT" if g.road[2]>=4 else "TARMAC"),g.vel.dot(Vector2.from_angle(g.angle).orthogonal())])
 if g.menu==1:
  panel(135,95,706,554)
  draw_set_transform(Vector2(-152,0))
  label(330,150,"GARAGE   /   10",32,mint)
  label(330,188,"KEY         MODEL                          CLASS      DRIVE        KM/H       ACCEL")
  for i in 10:
   var row=g.Fleet.DATA[i]
   var y=227+i*39
   if i==g.index:draw_rect(Rect2(312,y-25,651,34),Color("32515e"))
   draw_circle(Vector2(384,y-6),7,Color(row[6]))
   for pair in [[330,(i+1)%10],[405,row[0]],[590,row[1]],[680,row[2]],[790,row[3]],[890,row[4]]]:label(pair[0],y,pair[1],19)
  label(330,624,"1–0  Select     /     P  Paint     /     ESC  Back",16,mint)
  draw_set_transform(Vector2.ZERO)
  panel(853,95,350,554)
  label(882,150,"WORKSHOP",28,mint)
  var rows=["P    Paint      B    "+["Gloss","Matte","Metal"][g.finish],"U    Engine    +%d%%"%(g.engine*10.5),"I     Tires       +%d%%"%(g.tires*7.5),"O    Brakes    +%d%%"%(g.brakes*9),"Y    Ratio       %.2f"%g.ratio,"Power    %d → %d kW"%[g.profile.power_kw,g.profile.power_kw*(1+g.engine*.105)],"Top    %d → %d km/h"%[d[3],d[3]*(1+g.engine*.036)*g.ratio],"Mass    %d kg"%g.profile.mass,"F10    Suspension   /   LSD"]
  for j in rows.size():label(884,211+j*45,rows[j],19)
 if g.menu==2:
  panel(313,87,654,603)
  label(350,165,"DRIVE LAB",32,mint)
  var lines=["0   Sun Loop      1   Ridge      2   Valley      3   Grove","4   Mesa             5   Dunes      6   Farm","T    Time     /     G    Weather     /     P    Paint","– / =    Traffic    %d %%"%round(g.density*100),"Z    ABS   %s        X    TC   %s        V    ESP   %s"%g.assists.values(),"F    Telemetry      /      R    Recover      /      H    Horn","WASD    Drive      /      Space    Handbrake","F3    Next region     /     K    Steering assist","F4    Quality    F5    Clock    F8    Jump    F9    Tunnel","F10   Chassis    F11   Gearbox    Backspace   Rewind"]
  for i in lines.size():label(350,220+46*i,lines[i],20)
 if g.menu==3:
  panel(336,46,608,628)
  label(375,98,"SIERRA     /     ROAD ATLAS",24,mint)
  map(Vector2(640,378),.136)
  label(380,656,"Click on the map to mark a destination",16,mint)
  panel(35,161,286,360)
  label(56,203,"PERSONAL BESTS",21,mint)
  var stats=["Radar    %d km/h"%g.best,"Speed zone    %d km/h"%g.records.zone,"Jump    %.1f m"%g.records.jump,"Drift    %d pts"%g.records.drift,"Sprint    %.2f s"%g.records.race,"Loop    %.2f s"%g.records.lap]
  for i in stats.size():label(56,252+i*46,stats[i])
  panel(969,173,277,315)
  label(993,210,"F3   REGIONS",20,mint)
  for i in 4:label(993,252+i*39,g.land.regions[i])
  label(993,430,"J    Sprint   /   L    Loop")
  label(993,462,"F12    Drift zone   %d"%g.records.get("zone_drift",0.))

 if g.menu==4:
  panel(296,92,688,556)
  label(334,150,"CHASSIS   /   "+d[0].to_upper(),29,mint)
  var settings=[["[","Spring stiffness",g.spring_scale,1.6],["]","Damping ratio",g.damping,1.15],["\\","Anti-roll bars",g.antiroll,2.25],[",","Differential lock",g.locking,1.],[ ".","Front brake bias",g.bias,1.]]
  for i in 5:
   var y=203+i*47
   var row=settings[i]
   label(336,y,row[0],21,mint)
   label(377,y,row[1],19)
   draw_rect(Rect2(610,y-12,205,7),Color("394866"))
   draw_rect(Rect2(610,y-12,205*row[2]/row[3],7),mint)
   label(850,y,"%d%%"%(row[2]*100),18)
  label(336,442,"7   Aero  %d%%     8   Camber  −%.1f°     9   Tires  %.1f bar"%[g.aero_setting*100,g.camber,g.pressure],18,mint)
  label(336,514,"F11   "+("MANUAL" if g.manual else "AUTO")+"       Shift   +     Ctrl   −",19,mint)
  label(336,565,"Backspace    Rewind      /      R    Repair and reset",17)
  label(336,610,"Tab    Garage       /       Esc    Drive",17)
