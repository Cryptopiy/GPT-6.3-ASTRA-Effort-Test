extends Control
const BOLD=preload("res://assets/fonts/OpenSans-ExtraBold.ttf")
const BODY=preload("res://assets/fonts/OpenSans-Semibold.ttf")
const IT=preload("res://assets/fonts/OpenSans-ExtraBoldItalic.ttf")
const ICE=Color("6af4e1")
const ORANGE=Color("ff7041")
const LIME=Color("e2ff5b")
const INK=Color("10182a")
const SLATE=Color("19263d")
const SOFT=Color("b3c5d6")
const PANEL=Color("0c1528ee")
const WHITE=Color.WHITE
const MAP=Vector2(477,456)
const SCALE=.188
var game
var command=LineEdit.new()
var logs=["SOLARA / КОНСОЛЬ    ~  Закрыть       help  Список команд"]
var origin:=Vector2.ZERO
var map_paths:Array=[]
var map_land:ImageTexture
func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(command)
	command.hide()
	command.size=Vector2(1328,54)
	command.placeholder_text="Введите команду"
	command.add_theme_font_override("font",BODY)
	command.add_theme_font_size_override("font_size",21)
	command.text_submitted.connect(submit)
	var r=game.road
	var i=0
	while i<r.total:
		var pts=PackedVector2Array()
		for j in range(i,r.ends[i]+1,3):pts.append(MAP+flat(r.points[j])*SCALE)
		pts.append(MAP+flat(r.points[r.ends[i]])*SCALE)
		map_paths.append([pts,r.kind(i)])
		i=r.ends[i]+1
	var img=Image.create(512,512,false,Image.FORMAT_RGB8)
	for y in 512:
		for x in 512:
			var h:float=r.land[y*4*2049+x*4]
			var diff=h-r.land[(y*4+2)*2049+x*4+2]
			var color=Color("2e524c").lerp(Color("616675"),smoothstep(55,170,h))
			if y>340 and x<365:color=color.lerp(Color("965740"),smoothstep(340,409,y))
			color=color.lightened(clampf(diff*.021,0,.26)).darkened(clampf(-diff*.021,0,.22))
			if fposmod(h,20)<1.1:color=color.lightened(.087)
			if h<=0:color=Color("1f3a56")
			img.set_pixel(x,y,color)
	map_land=ImageTexture.create_from_image(img)
func submit(s:String):
	logs.append("›  "+s)
	for line in game.console(s).split("\n"):logs.append(line)
	while logs.size()>7:logs.pop_front()
	command.clear()
func flat(p:Vector3)->Vector2:return Vector2(p.x,p.z)
func label(x,y,s,pt=18,c=WHITE,font=BODY,align=0):
	var text=str(s)
	var w=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	draw_string(font,Vector2(round(x-align*w*.5),round(y)),text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,c)
func rect(x,y,w,h,c=PANEL):
	draw_rect(Rect2(x,y,w,h),c)
func box(x,y,w,h,c=PANEL,rad=12):
	var style=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(rad)
	draw_style_box(style,Rect2(x,y,w,h))
func pill(x,y,w,text,c=ICE,bg=INK):
	box(x,y,w,29,bg,6)
	label(x+w*.5,y+21,text,15,c,BOLD,1)
func key(x,y,title,desc,w):
	box(x,y-24,w,32,Color("f4f7ff"),6)
	label(x+w/2,y,title,17,INK,BOLD,1)
	label(x+w+10,y,desc,17,WHITE,BODY)
func brand(x,y):
	for j in 3:
		var p=Vector2(x+j*12,y)
		draw_colored_polygon(PackedVector2Array([p,p+Vector2(11,-25),p+Vector2(20,-25),p+Vector2(9,0)]),[ORANGE,LIME,ICE][j])
	label(x+52,y,"SOLARA",34,WHITE,IT)
func clock_text():
	var h=game.day.hour
	return "%02d:%02d"%[int(h),int(fmod(h,1)*60)]
func _draw():
	origin=(size-Vector2(1600,900))*.5
	draw_set_transform(origin)
	var m=game.menu
	if m=="console":
		box(105,80,1390,351,PANEL,21)
		label(138,130,"SOLARA    /    КОНСОЛЬ",26,ICE,IT)
		for i in logs.size():label(138,161+i*25,logs[i],18,WHITE,BODY)
		command.position=origin+Vector2(137,355)
		return
	if m=="garage":garage()
	elif m=="bench":bench()
	elif m=="map":atlas()
	elif m=="pause":pause_view()
	elif game.hidden:return
	elif game.lens.photo:
		box(344,812,912,56)
		label(800,847,"WASD  полёт    Q / E  высота    Колесо  зум    F  фокус    C / U  свет    F3  скрыть    F12  снимок",17,WHITE,BODY,1)
		pill(44,45,210,"ФОТО   /   %02d°   ·   %s"%[int(game.lens.fov),clock_text()])
	else:drive()
	if game.msg_time>0:
		var length=maxf(400,BOLD.get_string_size(game.message,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+62)
		box(800-length/2,148,length,52,INK)
		label(800,182,game.message,21,LIME,BOLD,1)
func drive():
	var car=game.car
	var ev=game.events
	box(42,36,350,82)
	brand(61,73)
	label(62,101,game.road.regions[game.region].to_upper(),16,ICE,BOLD)
	label(370,73,clock_text(),21,WHITE,BOLD,2)
	label(370,101,game.opts.skies[game.day.weather],16,SOFT,BODY,2)
	if game.region_time>0:
		box(410,49,199,53,Color("10192bd5"))
		label(510,82,"РЕГИОН  /  0%d"%(game.region+1),18,LIME,IT,1)
	if game.fps or game.debug:
		pill(1360,135,185,"%d FPS   ·   %d АВТО"%[Engine.get_frames_per_second(),game.traffic.count])
	if game.debug:
		box(1182,184,363,139)
		label(1202,215,"X %.1f    Y %.1f    Z %.1f"%[car.xyz.x,car.xyz.y,car.xyz.z],17,WHITE,BODY)
		label(1202,244,"Обороты %d    Скольжение %.1f°"%[int(car.rpm),rad_to_deg(car.slip)],17,ICE)
		label(1202,274,"Сцепление %.2f    Износ %d%%"%[car.grip,roundi(car.damage*100)],17)
		label(1202,302,"Участки %d   ·   Узел %d"%[game.world.live.size(),game.road.nearest(car.xyz)],17)
	box(1223,38,329,80)
	pill(1240,51,81,car.spec.rating,INK,LIME)
	label(1338,75,car.spec.name.to_upper(),23,WHITE,IT)
	label(1533,75,car.spec.drive,15,SOFT,BOLD,2)
	label(1240,103,game.opts.surfaces[car.surface],16,ICE,BOLD)
	label(1533,103,str(ev.credits)+" CR",16,WHITE,BOLD,2)
	if game.winding:
		pill(673,80,254,"◀◀    ПЕРЕМОТКА",INK,LIME)
	elif not ev.active.is_empty():
		var event=ev.active
		box(625,36,552,90)
		var c=Color(ev.COLORS[event.type])
		rect(625,55,6,53,c)
		label(648,70,event.title.to_upper(),23,c,IT)
		label(1155,70,"%.2f с"%ev.time,25,WHITE,IT,2)
		var desc="Ворота  %d / %d"%[ev.index,ev.gates.size()]
		if event.type<4:desc="%.1f"%ev.score+ev.UNIT[event.type]
		if not ev.gates.is_empty():desc+="      "+str(roundi(car.xyz.distance_to(ev.gates[ev.index])))+" м"
		label(648,103,desc,17)
		if ev.best.has(event.title):label(1155,103,"Лучший  %.1f"%ev.best[event.title],16,SOFT,BODY,2)
	elif ev.near_title!="" and game.msg_time<=0:
		box(630,49,534,52)
		label(652,83,ev.near_title,18,LIME,BOLD)
		label(1143,83,"%d м"%int(ev.near_dist),18,WHITE,BOLD,2)
	if car.damage>0:condition(car)
	if game.show_speed and not car.wreck.dead:dial()
	minimap()
	if car.wreck.dead:
		box(486,763,628,105,Color("0c1427f3"),15)
		rect(486,786,6,60,Color("ff542e"))
		label(800,803,"МАШИНА РАЗБИТА",31,ORANGE,IT,1)
		if not game.history.is_empty():
			key(578,844,"Z","Перемотать",38)
			key(798,844,"R","Восстановить машину",38)
		else:key(674,844,"R","Восстановить машину",38)
	elif game.help_time>0 or car.speed_kph<3:
		box(390,812,828,54,Color("0d172ddd"))
		key(419,846,"TAB","Гараж",54)
		key(562,846,"M","Карта",34)
		key(687,846,"C","Камера",34)
		key(827,846,"F2","Тесты",41)
		key(963,846,"~","Консоль",36)
		key(1104,846,"R","Сброс",30)
func condition(car):
	var y=340 if game.debug else (178 if game.fps else 132)
	var w=car.wreck
	var alert=Color("ff6148")
	var pct=0 if w.dead else maxi(1,roundi((1.-car.damage)*100))
	var c=alert if pct<31 else (Color("ffba44") if pct<70 else ICE)
	box(1223,y,329,105)
	# Plan view. White outline marks the latest point of contact.
	for i in 6:
		var v=w.state[i]
		var color=Color("30435b") if v<.001 else LIME.lerp(ORANGE,minf(1.,v*1.68)).lerp(Color("ff3143"),smoothstep(.5,1.,v))
		var x=1246+(i%2)*21
		var row=y+16+floori(i/2.)*25
		box(x,row,19,22,color,4)
		if i==w.last_zone and w.flash>0. and not w.dead:
			draw_rect(Rect2(x-1,row-1,21,24),WHITE,false,2.)
		if i not in [2,3]:box(x+(-6 if i%2==0 else 21),row+4,4,15,SOFT,2)
	label(1307,y+36,"СОСТОЯНИЕ",15,SOFT,BOLD)
	label(1530,y+37,"%d%%"%pct,22,c,IT,2)
	box(1307,y+49,223,6,Color("354862"),3)
	if pct>0:box(1307,y+49,223*pct*.01,6,c,3)
	var desc="Двигатель заглох" if w.dead else (w.last_text if w.flash>0 else "R   Восстановить")
	label(1307,y+83,desc,16,WHITE,BODY)
func dial():
	var car=game.car
	var ctr=Vector2(1409,722)
	draw_circle(ctr,139,Color("0b142acf"),true,-1,true)
	draw_arc(ctr,140,0,TAU,100,Color("d6ffff42"),2,true)
	var a=PI*.77
	var b=PI*2.23
	var rpm=car.rpm/car.spec.redline
	for k in 48:
		var s=lerpf(a,b,k/48.)
		var c=(ORANGE if k>38 else ICE) if k/48.<=rpm else (Color("943e38") if k>38 else Color("445569"))
		draw_arc(ctr,124,s,s+.071,3,c,9,true)
	for j in range(9):
		var ang=lerpf(a,b,j*.125)
		var p=ctr+Vector2.from_angle(ang)*104
		label(p.x,p.y+5,str(roundi(j*.125*car.spec.redline*.001)),14,WHITE,BOLD,1)
	var speed=roundi(car.speed_kph*(.621371 if game.mph else 1.))
	label(1404,745,"%03d"%speed,83,WHITE,IT,1)
	label(1409,773,"MPH" if game.mph else "КМ/Ч",16,SOFT,BOLD,1)
	box(1384,788,50,40,LIME,8)
	label(1409,819,"R" if car.gear<0 else str(car.gear),29,INK,IT,1)
	label(1409,670,("AT" if game.assists.auto else "MT")+"   ·   %d"%int(car.rpm),16,ICE,BOLD,1)
	for j in 3:
		var x=1355+j*55
		label(x,842,["ABS","TCS","ESC"][j],14,ICE if game.assists.values()[j] else Color("778395"),BOLD,1)
func minimap():
	var r=game.road
	var ev=game.events
	var p=game.car.xyz
	var center=Vector2(185,723)
	draw_circle(center,141,Color("0b192edc"),true,-1,true)
	for j in [73,117]:draw_arc(center,j,0,TAU,70,Color("accadb29"),1,true)
	var conv=Transform2D(game.car.yaw,center)
	var scale_factor=.363
	var start=flat(p)
	var i=0
	while i<r.total:
		var end=r.ends[i]
		var prev=Vector2.ZERO
		var k=i
		var type=r.kind(i)
		var segments=PackedVector2Array()
		while k<=end:
			var diff=flat(r.points[k])-start
			if diff.length_squared()>212000:
				k+=16
				prev=Vector2.ZERO
				continue
			var q=diff*scale_factor
			if q.length()<134:
				var pos=conv*q
				if prev!=Vector2.ZERO:
					segments.append(prev)
					segments.append(pos)
				prev=pos
			else:prev=Vector2.ZERO
			k+=4
		if segments.size():draw_multiline(segments,Color("dfecfa") if type<2 else Color("cd9c71"),5.4 if type==0 else 3.8,true)
		i=end+1
	if ev.waypoint>=0:
		var last=Vector2.ZERO
		for j in range(ev.path_progress,mini(ev.route.size(),ev.path_progress+150),2):
			var diff=(flat(r.points[ev.route[j]])-start)*scale_factor
			if diff.length()>135:break
			var pt=conv*diff
			if last!=Vector2.ZERO:draw_line(last,pt,ICE,6,true)
			last=pt
		pill(69,549,231,"GPS    %.2f КМ"%((ev.route.size()-ev.path_progress)*.004),INK,ICE)
	for e in ev.list:
		var q=(flat(e.pos)-start)*scale_factor
		if q.length()<125 and e.node.visible:draw_circle(conv*q,7,Color(ev.COLORS[e.type]),true,-1,true)
	for a in game.traffic.pool:
		var q=(flat(a.pos)-start)*scale_factor
		if a.on and q.length()<133:draw_circle(conv*q,3.4,ORANGE,true,-1,true)
	draw_arc(center,140,0,TAU,105,Color("cee5f9b4"),2,true)
	var north=center+Vector2.UP.rotated(game.car.yaw)*137
	draw_circle(north,15,INK,true,-1,true)
	label(north.x,north.y+6,"N",16,WHITE,BOLD,1)
	arrow(center,0.)
func arrow(p:Vector2,a:float):
	var points=PackedVector2Array()
	for v in [Vector2(0,-18),Vector2(-13,12),Vector2(0,7),Vector2(13,12)]:points.append(p+v.rotated(a))
	draw_colored_polygon(points,LIME)
	points.append(points[0])
	draw_polyline(points,INK,2,true)
func atlas():
	var ev=game.events
	var r=game.road
	rect(-origin.x,-origin.y,size.x,size.y,Color("0a1325f9"))
	draw_texture_rect(map_land,Rect2(MAP-Vector2.ONE*385,Vector2.ONE*770),false)
	for j in 9:
		rect(92+j*96.25,71,1,770,Color("e4faff12"))
		rect(92,71+j*96.25,770,1,Color("e4faff12"))
	for row in map_paths:
		draw_polyline(row[0],Color("1e2536"),5.3,true)
		draw_polyline(row[0],WHITE if row[1]<2 else Color("fcbb74"),3.4 if row[1]==0 else 2.1,true)
	for row in [[195,174,1],[156,470,0],[173,753,2],[639,428,3]]:
		label(row[0],row[1],r.regions[row[2]].to_upper(),18,Color("e9fcffb6"),IT)
	if ev.route.size()>1:
		var points=PackedVector2Array()
		for ix in ev.route:points.append(MAP+flat(r.points[ix])*SCALE)
		draw_polyline(points,ICE,5.4,true)
		draw_circle(points[-1],13,ICE)
	for j in ev.list.size():
		var e=ev.list[j]
		var center=MAP+flat(e.pos)*SCALE
		var select=j==game.selected_event
		if select:draw_circle(center,22,WHITE,true,-1,true)
		draw_circle(center,16,INK,true,-1,true)
		draw_circle(center,13,Color(ev.COLORS[e.type]),true,-1,true)
		label(center.x,center.y+5,str(j+1),13,INK,BOLD,1)
	arrow(MAP+flat(game.car.xyz)*SCALE,-game.car.yaw)
	brand(910,101)
	label(910,175,"АТЛАС ДОРОГ",48,WHITE,IT)
	label(912,212,"46,57 КМ ДОРОГ     /     БОЛЬШОЕ КОЛЬЦО   20,78 КМ",18,ICE,BOLD)
	var first=clampi(game.selected_event-5,0,ev.list.size()-11)
	for n in 11:
		var j=first+n
		var e=ev.list[j]
		var yy=244+n*43
		var s=j==game.selected_event
		box(905,yy,607,40,LIME if s else SLATE,6)
		label(919,yy+26,"%02d"%(j+1),17,INK if s else Color(ev.COLORS[e.type]),BOLD)
		label(965,yy+26,ev.TYPES[e.type],16,INK if s else SOFT,BODY)
		label(1134,yy+26,e.title,17,INK if s else WHITE,BOLD)
		if ev.best.has(e.title):label(1500,yy+26,"%.1f"%ev.best[e.title]+ev.UNIT[e.type],15,INK if s else ICE,BODY,2)
	label(910,764,"ЛКМ   маршрут по карте      ПКМ   сброс",19)
	label(910,803,"↑ ↓   выбрать событие      Enter   проложить маршрут",18,SOFT)
	label(910,840,"M   к вождению      Del   отменить маршрут",18,SOFT)
func pick_row(pos,button):
	if game.menu=="map":
		map_click(pos,button)
		return
	var p=pos-origin
	if button in [4,5]:
		game.menu_move(-1 if button==4 else 1)
		return
	var inc=-1 if button==MOUSE_BUTTON_RIGHT else 1
	if game.menu=="garage":
		if Rect2(56,178,588,45).has_point(p):
			game.page=floori((p.x-56)/147)
			game.cursor=0
		elif game.page==0 and Rect2(56,245,582,510).has_point(p):
			game.select_car(floori((p.y-245)/51))
		elif game.page>0 and Rect2(56,249,582,61*[0,5,6,8][game.page]).has_point(p):
			game.cursor=floori((p.y-249)/61)
			game.adjust(inc)
		elif game.page==1 and Rect2(51,569,588,168).has_point(p):
			var i=floori((p.y-569)/84)*6+floori((p.x-51)/98)
			game.setups[game.current].color=game.colors[i]
			game.select_car(game.current)
		elif p.x>670:game.open("")
	elif game.menu=="pause" and Rect2(112,286,543,476).has_point(p):
		game.cursor=floori((p.y-286)/68)
		game.confirm()
	elif game.menu=="bench" and Rect2(73,117,708,680).has_point(p):
		game.cursor=floori((p.y-117)/34)
		if game.cursor==0 and p.x<351:game.confirm()
		else:game.adjust(inc)
func map_click(pos,button):
	var pt=pos-origin
	var ev=game.events
	if button==MOUSE_BUTTON_RIGHT:
		ev.navigate(-1)
		return
	if button in [4,5]:
		game.tab(-1 if button==4 else 1)
		return
	if Rect2(92,71,770,770).has_point(pt):
		var d=(pt-MAP)/SCALE
		var idx=game.road.nearest(Vector3(d.x,0,d.y))
		for j in ev.list.size():
			if (flat(ev.list[j].pos)-d).length()<68:
				game.selected_event=j
				idx=ev.list[j].a
				break
		ev.navigate(idx)
	elif Rect2(905,244,607,473).has_point(pt):
		game.selected_event=clampi(game.selected_event-5,0,ev.list.size()-11)+floori((pt.y-244)/43)
		ev.navigate(ev.list[game.selected_event].a)
func garage():
	var page=game.page
	var car=game.car
	var cfg=car.cfg
	var x=56
	box(32,33,635,831,Color("0b1429f6"),20)
	brand(x,90)
	label(636,87,"%d CR"%game.events.credits,21,LIME,BOLD,2)
	label(x,152,"ГАРАЖ",49,WHITE,IT)
	label(636,150,"Q  /  E     ВКЛАДКИ",17,SOFT,BOLD,2)
	for i in 4:
		var xx=x+i*147
		box(xx,178,139,45,ICE if page==i else SLATE,6)
		label(xx+69,207,game.pages[i],17,INK if i==page else WHITE,BOLD,1)
	if page==0:
		for i in 10:
			var s=game.fleet[i]
			var select=game.current==i
			var yy=245+i*51
			var c=INK if select else WHITE
			box(x,yy,582,47,LIME if select else SLATE,7)
			rect(x+10,yy+8,7,31,Color(game.setups[i].color))
			label(x+30,yy+31,"%02d"%(i+1),17,c,BOLD)
			label(x+80,yy+32,s.name.to_upper(),23,c,IT)
			label(x+306,yy+31,s.drive,16,c,BOLD)
			label(x+390,yy+31,"%d кВт"%s.kw,16,c)
			label(x+560,yy+31,s.rating,18,c,BOLD,2)
	elif page==1:
		var rows=[["Кузов",cfg.color.to_upper()],["Покрытие",game.finishes[cfg.finish]],["Цвет дисков",cfg.rim.to_upper()],["Диски","Заводские" if cfg.style==0 else "Vortex"],["Ливрея","Спорт" if cfg.get("stripe",0) else "Стандарт"]]
		for j in rows.size():value_row(j,rows[j][0],rows[j][1])
		for j in game.colors.size():
			var p=Vector2(99+(j%6)*98,611+floori(j/6.)*84)
			if game.colors[j]==cfg.color:draw_circle(p,37,WHITE,true,-1,true)
			draw_circle(p,31,Color(game.colors[j]),true,-1,true)
	elif page==2:
		for j in 6:
			var gain=game.opts.upgrades.values()[j]
			value_row(j,game.opts.upgrades.keys()[j]+("   %s%d%%"%["−" if j==4 else "+",roundi(gain*100)]),"Установлено" if cfg.parts[j] else "2 000 CR")
		label(x,681,"Снятие детали возвращает 2 000 CR",18,SOFT)
	else:
		for j in 8:
			value_row(j,game.opts.tuning[j],"%+d%%"%roundi(cfg.tune[j]*100))
			rect(x+220,298+61*j,140,3,Color("405570"))
			rect(x+289+67*cfg.tune[j],295+61*j,6,9,ORANGE)
	label(x,803,"↑ ↓   выбор        ← →   изменить        Tab   на дорогу",18,SOFT)
	box(942,678,608,185,PANEL,16)
	var d=car.spec
	label(972,733,d.name.to_upper(),44,WHITE,IT)
	pill(1413,703,107,d.rating,INK,LIME)
	for j in 3:
		var xx=971+j*193
		var base=[d.kw,d.mass,d.grip][j]
		var change=[d.kw*(1+cfg.parts[0]*.23),d.mass*(1-cfg.parts[4]*.12),d.grip*(1+cfg.parts[1]*.125)][j]
		label(xx,778,["МОЩНОСТЬ · кВт","МАССА · кг","СЦЕПЛЕНИЕ"][j],15,SOFT,BOLD)
		label(xx,826,("%.2f" if j==2 else "%d")%change,30,ICE,IT)
		if base!=change:label(xx+95,824,"← "+str(base),16,WHITE,BODY)
func value_row(i,k,v):
	var s=game.cursor==i
	var y=249+i*61
	box(56,y,582,54,LIME if s else SLATE,7)
	label(74,y+34,k,19,INK if s else WHITE,BOLD)
	label(617,y+34,v,18,INK if s else ICE,BOLD,2)
func yes(v):return "Вкл" if v else "Выкл"
func bench():
	box(45,33,768,832,Color("0b1429f3"),24)
	label(81,97,"ИСПЫТАНИЯ",41,WHITE,IT)
	label(775,92,"F2   /   ЗАКРЫТЬ",17,ICE,BOLD,2)
	var values=[game.road.labels[game.position_index],game.car.spec.name,clock_text(),game.opts.skies[game.day.weather],"%d%%"%roundi(game.traffic.density*100)]
	for j in 5:values.append(yes(game.assists.values()[j]))
	values.append_array([yes(game.debug),yes(game.fps),"MPH" if game.mph else "КМ/Ч","Высокая" if game.day.quality else "Экономная",yes(game.mixer.enabled),"Стоп" if game.paused_time else "Идут",yes(game.events.gps_enabled),"Enter","Enter",yes(game.assists.line)])
	for j in game.debug_items.size():
		var y=117+j*34
		var s=j==game.cursor
		box(73,y,708,32,LIME if s else SLATE,5)
		label(91,y+23,game.debug_items[j],17,INK if s else WHITE,BODY)
		label(759,y+23,values[j],17,INK if s else ICE,BOLD,2)
	label(80,832,"↑ ↓   пункт        ← →   изменить        Enter   применить",18,SOFT)
func pause_view():
	rect(-origin.x,-origin.y,size.x,size.y,Color("06102393"))
	box(68,75,633,748,INK,19)
	brand(112,150)
	label(111,237,"ПАУЗА",62,WHITE,IT)
	for j in game.pause_list.size():
		var y=286+j*68
		var s=game.cursor==j
		box(112,y,543,57,LIME if s else SLATE,7)
		label(132,y+38,game.pause_list[j],22,INK if s else WHITE,BOLD)
	box(846,220,555,485,PANEL,18)
	label(884,280,"УПРАВЛЕНИЕ",31,ICE,IT)
	var rows=[["W / S","Газ и тормоз, затем задний ход"],["A / D","Поворот"],["Пробел","Ручной тормоз"],["Z","Перемотка"],["Q / E","Передачи в ручном режиме"],["B / ПКМ","Вид назад и свободный обзор"],["H / P","Сигнал и фоторежим"],["U / F3","Единицы и интерфейс"],["F4 / F11","Качество и полный экран"]]
	for j in rows.size():
		label(884,326+39*j,rows[j][0],17,LIME,BOLD)
		label(1022,326+39*j,rows[j][1],17,WHITE,BODY)
