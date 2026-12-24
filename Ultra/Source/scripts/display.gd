extends Control
const LIME=Color("d6ff44")
const CYAN=Color("55eff2")
const HOT=Color("ff596d")
const INK=Color("0b1221")
const SAND=Color("ffb753")
const LIGHT=Color("fafcff")
const DIM=Color("a6b6ce")
const GLASS=Color("081326df")
const FAINT=Color("e4f5ff28")
const FONT_SIZE=18
const LOCATION={"festival":"Фестиваль","farm":"Долина Роса","mountain":"Белый хребет","coast":"Бирюзовый берег","desert":"Янтарные каньоны","village":"Посёлок","harbor":"Порт","diner":"Закусочная","gas":"Заправка","castle":"Замок","wind":"Ветряки","lighthouse":"Маяк","bridge":"Мост","tunnel":"Тоннель","valley":"Равнина","canyon":"Каньон","pass":"Перевал","highway":"Речной экспресс","cliffs":"Морской обрыв"}
const SURF={"asphalt":"АСФАЛЬТ","wet":"МОКРЫЙ АСФАЛЬТ","wet_asphalt":"МОКРЫЙ АСФАЛЬТ","gravel":"ГРАВИЙ","grass":"ТРАВА","dirt":"ГРУНТ","sand":"ПЕСОК","concrete":"БЕТОН"}
const CLASS=["Хетчбэк","Седан","Маслкар","Спорткупе","Гран-турер","Суперкар","Ралли","Внедорожник","Пикап","Родстер"]
const COLOR_SET=["ff5823","e02844","ffb726","d1ff24","00a75f","14dfec","2666ed","9157ea","ed56a4","f4f5f7","91a2b6","141c2a"]
const CHART=preload("res://assets/chart.png")
const ASSISTS={"tc":"Антипробуксовка","stability":"Стабилизация","abs":"ABS","steering":"Помощь в рулении","auto":"Автоматическая КПП"}
const GARAGE=["Автомобили","Внешний вид","Улучшения","Настройка"]
const DEV=["Дороги","Испытания","Среда","Помощники"]
const CUSTOM=["paint","finish","stripes","rims","rim_color"]
const DESIGNS=[
	{"title":"Ночной прилив","paint":"091b38","finish":2,"decal":"2feeed","wheel":"32bec2"},
	{"title":"Солнечный склон","paint":"ffb51a","finish":0,"decal":"161b32","wheel":"1e2638"},
	{"title":"Тёмная вишня","paint":"920a45","finish":1,"decal":"ffb29c","wheel":"e9a371"},
	{"title":"Классика Mira","paint":"307263","finish":2,"decal":"fff1bc","wheel":"d3ac66"}
]
var design_index:=0
const UP=["engine","tires","brakes","weight","suspension","aero"]
const TUNE=["gearing","pressure","alignment","springs","damping","roll","downforce","bias"]
const FIELDS={"paint":"Кузов","finish":"Покрытие","stripes":"Полосы","rims":"Рисунок дисков","rim_color":"Цвет дисков","engine":"Двигатель","tires":"Шины","brakes":"Тормоза","weight":"Снижение массы","suspension":"Подвеска","aero":"Аэродинамика","gearing":"Главная передача","pressure":"Давление в шинах","alignment":"Развал","springs":"Пружины","damping":"Амортизаторы","roll":"Стабилизатор","downforce":"Прижимная сила","bias":"Баланс тормозов"}
var g
var v
var ev
var pos:=Vector2.ZERO
var elapsed:=0.
var title:=""
var subtitle:=""
var toast_time:=0.
var is_record:=false
var font:Font=ThemeDB.fallback_font
var bold:=FontVariation.new()
var italic:=FontVariation.new()
var box:=StyleBoxFlat.new()
var gallery:Array[Texture2D]=[]
var tracks:Array[PackedVector2Array]=[]
var panel:=""
var row:=0
var tab:=0
var hits:Array=[]
var input:=LineEdit.new()
var console_lines:=PackedStringArray()
var console_history:Array[String]=[]
var entry:=0
var map_area:=Rect2()
var cursor:=Vector2.ZERO
var pointer:=Vector2.ZERO
var map_event:=-1
var preview:SubViewport
var model:Node3D
var spin:=0.
var metric_time:=0.
var debug_msg:=""
var drift:=0.

func setup(game) -> void:
	g=game
	v=g.v
	ev=g.events
	clip_contents=true
	bold.base_font=font
	bold.variation_embolden=.75
	italic.base_font=font
	italic.variation_embolden=1.35
	italic.variation_transform=Transform2D(Vector2.RIGHT,Vector2(-.19,1),Vector2.ZERO)
	for r in g.world.roads:
		var pts:=PackedVector2Array()
		for i in range(0,r.points.size(),3):
			var p:Vector3=r.points[i]
			pts.append(Vector2(p.x,p.z))
		pts.append(xz(r.points[-1]))
		tracks.append(pts)
	for i in 10:gallery.append(load("res://assets/gallery/%d.png"%i))
	add_child(input)
	input.keep_editing_on_text_submit=true
	input.placeholder_text="Введите команду · help"
	input.add_theme_font_size_override("font_size",23)
	input.add_theme_color_override("font_color",LIGHT)
	input.max_length=150
	input.text_submitted.connect(_command)
	input.hide()
	console_lines.append(g.Commands.HELP)
	console_lines.append(g.Commands.run(g,"cars"))
	_init_studio()

func _command(s:String) -> void:
	if s.is_empty():return
	console_history.append(s)
	entry=console_history.size()
	console_lines.append("›   "+s)
	console_lines.append(g.Commands.run(g,s))
	while console_lines.size()>8:console_lines.remove_at(0)
	input.clear()
	input.grab_focus()

func toast(first:String,detail:String,record:bool) -> void:
	title=first
	subtitle=detail
	toast_time=3.7
	is_record=record

func tick(dt:float) -> void:
	elapsed+=dt
	pos=xz(v.position)
	if panel=="" or panel=="photo":toast_time-=dt
	if panel=="map":
		var axis:=Input.get_vector("left","right","accelerate","brake")
		if axis.length_squared()>.01:
			cursor=(cursor+axis*dt*780).clamp(Vector2(-2020,-2020),Vector2(2020,2020))
			_near_cursor()
	if panel=="garage" and tab>0 and is_instance_valid(model):
		spin+=dt*.23
		model.rotation.y=spin
	if panel=="console":
		input.position=Vector2(66,314)
		input.size=Vector2(size.x-132,49)
		_history()
	metric_time-=dt
	if g.telemetry and metric_time<0:
		metric_time=.24
		debug_msg="%.0f FPS    /    %d draw    %d k△    /    %d машин"%[Engine.get_frames_per_second(),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1000),g.traffic.active_count()]
	queue_redraw()

func _history() -> void:
	if Input.is_action_just_pressed("ui_up") or Input.is_action_just_pressed("ui_down"):
		entry=clampi(entry+(-1 if Input.is_action_just_pressed("ui_up") else 1),0,console_history.size())
		input.text=console_history[entry] if entry<console_history.size() else ""
		input.caret_column=input.text.length()

func xz(p:Vector3) -> Vector2:return Vector2(p.x,p.z)
func rect(x:float,y:float,w:float,h:float,col:Color,curve:int=0) -> void:
	if curve:
		box.bg_color=col
		box.set_corner_radius_all(curve)
		draw_style_box(box,Rect2(x,y,w,h))
	else:draw_rect(Rect2(x,y,w,h),col)
func txt(x:float,y:float,s:String,n:int=18,col:Color=LIGHT,weight:int=0,width:float=-1,align:int=0) -> void:
	var face:Font=italic if weight==2 else bold if weight==1 else font
	if width>0:
		var sz:=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
		if sz>width:n=maxi(12,floori(n*width/sz))
	draw_string(face,Vector2(x,y),s,align,width,n,col)
func center(x:float,y:float,width:float,s:String,n:int=18,col:Color=LIGHT,weight:int=0) -> void:
	txt(x,y,s,n,col,weight,width,1)
func slash(x:float,y:float,w:float,h:float,c:Color) -> void:
	var a:=Vector2(x,y)
	var lean:=Vector2(-h*.26,h)
	draw_colored_polygon(PackedVector2Array([a,a+Vector2(w,0),a+Vector2(w,0)+lean,a+lean]),c)
func keycap(x:float,y:float,key:String,label:String,wide:=128.) -> void:
	rect(x,y,wide,36,GLASS,6)
	var k:=maxf(28,key.length()*10+12)
	rect(x+5,y+5,k,26,Color("eff6ff"),4)
	center(x+5,y+24,k,key,15,INK,1)
	txt(x+k+14,y+24,label,16,LIGHT,1,wide-k-21)
func badge(x:float,y:float,small:=false) -> void:
	for i in 3:slash(x+9+i*11,y,7,25,LIME if i!=1 else CYAN)
	if not small:txt(x+46,y+24,"RIDGEWAY",28,LIGHT,2)
func _draw() -> void:
	if g==null:return
	hits.clear()
	match panel:
		"console":
			rect(38,32,size.x-76,353,Color("050e1df7"),12)
			badge(66,53)
			txt(311,76,"КОНСОЛЬ     /     Вверх / вниз   История     /     ~   Закрыть",17,DIM,1)
			for i in console_lines.size():
				var msg:=console_lines[i]
				txt(66,114+i*26,msg,18,LIME if msg.begins_with("›") else LIGHT,0,size.x-140)
		"map":_atlas()
		"garage","debug_panel","pause":_menu()
		_:
			if g.clean:return
			if panel=="photo":
				rect(38,size.y-105,1035,68,GLASS,8)
				txt(59,size.y-78,"ФОТО    /    %.0f°     ФОКУС  %.1f м    /    H  Глубина резкости     [ ]  Фокус     F3  Скрыть     F12  Снимок"%[g.free_cam.fov,g.focus],18,LIME,1)
				txt(59,size.y-52,"WASD   Движение     Пробел / Ctrl   Вверх / вниз     ПКМ   Взгляд     Колесо   Зум     Shift   Быстрее     P   Выйти",16)
			else:_hud()
			if g.inspector.active:
				var y0:=32. if panel=="photo" else (227. if g.telemetry else (160. if g.fps else 114.))
				_frame_panel(38,y0)
			if toast_time>0.:
				var w:=560.
				var x:float=(size.x-w)*.5
				var y:=112.+maxf(0.,toast_time-3.4)*-90.
				rect(x,y,w,74,GLASS,9)
				rect(x,y,6,74,LIME if is_record else CYAN,2)
				center(x+15,y+31,w-30,title.to_upper(),23,LIGHT,2)
				center(x+15,y+58,w-30,subtitle,17,LIME if is_record else CYAN,1)

func _hud() -> void:
	var h:=size.y
	var w:=size.x
	rect(38,32,333,71,GLASS,9)
	badge(53,44)
	txt(273,68,g.sky.show_time(),20,LIME,1)
	txt(61,91,g.region.to_upper()+"    /    "+g.sky.climate.labels[g.sky.climate.ids.find(g.sky.state)].to_upper(),14,LIGHT,1,289.)
	if g.fps or g.telemetry:
		rect(38,114,436 if g.telemetry else 114,102 if g.telemetry else 35,GLASS,6)
		txt(52,138,debug_msg if g.telemetry else "%d FPS"%Engine.get_frames_per_second(),17,LIME,1,406)
		if g.telemetry:
			txt(52,168,"XYZ   %.0f    %.0f    %.0f     /    Урон  %d%%"%[v.position.x,v.position.y,v.position.z,v.damage*100.],17)
			txt(52,198,"%d RPM    /    снос %.1f°    /    скольжение %.2f"%[v.rpm,v.drift_angle,v.slip],17)
	keycap(w-486,32,"F1","Гараж",106)
	keycap(w-373,32,"M","Карта",105)
	keycap(w-261,32,"F2","Мир",88)
	keycap(w-166,32,"~","Консоль")
	if g.backwards:
		rect(w/2.-190,36,380,54,GLASS,8)
		center(w/2.-190,72,380,"«   ПЕРЕМОТКА   %.1f с"%(g.history.size()/24.),26,LIME,2)
	elif ev.active>=0:
		var e=ev.events[ev.active]
		var line:String=ev.result({"kind":"race"},ev.time)
		if e.kind=="drift":line+="   /   %d оч."%ev.score
		if e.kind=="zone":line+="   /   %.0f км/ч"%(ev.length*3.6*ev.progress/ev.route.size()/maxf(.1,ev.time))
		if not ev.jumping:line+="    •    %d / %d"%[ev.gate+1,ev.gates.size()]
		if e.kind=="race":line+="     %d из 3"%ev.place()
		rect(w/2.-220,32,440,76,GLASS,8)
		center(w/2.-220,61,440,e.label.to_upper(),20,LIME,2)
		center(w/2.-220,90,440,line,19,LIGHT,1)
	elif g.nav.target.is_finite():
		rect(w/2.-175,32,350,44,GLASS,7)
		center(w/2.-175,62,350,"GPS   %.2f км    %s"%[g.nav.distance/1000.,g.nav.guidance],20,LIME,1)
	elif g.region_time>0 and g.clock>4:
		center(w/2.-250,88,500,g.region.to_upper(),35,INK,2)
		center(w/2.-250,86,500,g.region.to_upper(),35,LIGHT,2)
	if ev.nearby>=0 and ev.active<0 and not v.wrecked:
		var e=ev.events[ev.nearby]
		rect(w-370,82,332,55,GLASS,6)
		txt(w-354,106,e.label.to_upper(),17,CYAN,1)
		txt(w-354,127,("P + F12   " if e.kind=="photo" else ev.TYPES[e.kind]+"   ")+str(int(v.position.distance_to(e.pos)))+" м",15)
	var mini:=Rect2(38,h-254,300,211)
	rect(mini.position.x-3,mini.position.y-3,306,217,GLASS,6)
	_chart(mini,false)
	rect(45,h-245,32,29,GLASS,5)
	center(45,h-224,32,"N",17,LIGHT,1)
	rect(38,h-44,300,16,GLASS,3)
	rect(38,h-44,300,4,LIME)
	if g.speedometer:_gauge(Vector2(w-161,h-150))
	if v.damage>0.:
		_damage_panel(38,h-350)
	if v.wrecked and not g.backwards:
		_wreck_banner(w*.5,h-141)
	elif not g.backwards and g.clock<11 and v.speed<60.:
		keycap(w*.5-202,h-75,"WASD","Ехать",122.)
		keycap(w*.5-73,h-75,"C","Камера",121.)
		keycap(w*.5+55,h-75,"Esc","Управление",161.)

func _frame_panel(x:float,y:float) -> void:
	var lattice=v.frame
	if lattice==null:return
	rect(x,y,333,226,GLASS,9)
	rect(x+16,y+13,34,24,CYAN,4)
	center(x+16,y+31,34,"F4",15,INK,1)
	txt(x+62,y+32,"КАРКАС",20,LIGHT,2)
	txt(x+187,y+31,"%d УЗЛОВ"%lattice.pos.size(),15,DIM,1,129,HORIZONTAL_ALIGNMENT_RIGHT)
	txt(x+16,y+68,"Макс. смещение",17,LIGHT)
	txt(x+185,y+69,"%.1f см"%(lattice.peak*100.),25,CYAN,2,130,HORIZONTAL_ALIGNMENT_RIGHT)
	rect(x+16,y+82,301,1,FAINT)
	var captions:=["СВЯЗЕЙ","ИЗМЕНЕНО","РАЗОРВАНО"]
	var counts:=[lattice.links.size()>>1,lattice.yielded,lattice.tears]
	var hues:=[CYAN,SAND,HOT]
	for j in 3:
		var at:=x+16+j*104
		rect(at,y+96,4,36,hues[j],2)
		txt(at+11,y+108,captions[j],13,LIGHT,1)
		txt(at+11,y+132,str(counts[j]),22,hues[j],2)
	rect(x+16,y+145,301,1,FAINT)
	txt(x+16,y+166,"СХОЖДЕНИЕ",14,DIM,1)
	for col in 2:
		var at:=x+132+col*101
		center(at,y+166,83,"ЛЕВОЕ" if col==0 else "ПРАВОЕ",13,DIM,1)
		for row_id in 2:
			var i:=2*row_id+col
			var lost:bool=(v.lost_wheels & (1<<i))!=0
			# Positive values denote toe-in on both sides of the vehicle.
			var angle:=rad_to_deg(float(v.axles.toe[i]))*(-1. if col==0 else 1.)
			if absf(angle)<.05:angle=0.
			var tone:=HOT if lost or absf(angle)>4. else (SAND if absf(angle)>.5 else LIGHT)
			center(at,y+189+row_id*22,83,"—" if lost else ("%+.1f°"%angle if angle!=0. else "0.0°"),17,tone,1)
	txt(x+16,y+189,"Передние",16,LIGHT)
	txt(x+16,y+211,"Задние",16,LIGHT)

func _zone_color(index:int) -> Color:
	var loss:float=v.zones[index]
	if loss<.001:return Color("849ab7")
	return SAND.lerp(HOT,smoothstep(.12,.8,loss))

func _damage_panel(x:float,y:float) -> void:
	var severity:Color=SAND.lerp(HOT,smoothstep(.27,.8,v.damage))
	var percent:=100 if v.wrecked else clampi(roundi(v.damage*100.),1,99)
	rect(x,y,234,82,GLASS,8)
	# Front faces up. Wheel indices run left to right on each axle.
	var c:=Vector2(x+36,y+41)
	draw_colored_polygon(PackedVector2Array([
		c+Vector2(-15,-13),c+Vector2(-12,-27),c+Vector2(-7,-30),
		c+Vector2(7,-30),c+Vector2(12,-27),c+Vector2(15,-13),
		c+Vector2(9,-16),c+Vector2(-9,-16)]),_zone_color(0))
	rect(c.x-14,c.y+17,28,12,_zone_color(1),4)
	rect(c.x-15,c.y-11,5,27,_zone_color(2),2)
	rect(c.x+10,c.y-11,5,27,_zone_color(3),2)
	rect(c.x-8,c.y-9,16,21,_zone_color(4),3)
	var lost:=0
	for i in 4:
		var p:=c+Vector2(-19 if i%2==0 else 19,-17 if i<2 else 18)
		if v.lost_wheels & (1<<i):
			lost+=1
			draw_line(p-Vector2(4,5),p+Vector2(4,5),HOT,2.4,true)
			draw_line(p-Vector2(-4,5),p+Vector2(-4,5),HOT,2.4,true)
		else:rect(p.x-2,p.y-7,4,14,LIGHT,2)
	txt(x+73,y+31,"УРОН",16,LIGHT,1)
	txt(x+135,y+32,"%d %%"%percent,24,severity,2,83,HORIZONTAL_ALIGNMENT_RIGHT)
	rect(x+73,y+41,145,5,FAINT,2)
	rect(x+73,y+41,maxf(3.,145*v.damage),5,severity,2)
	var detail:="КОЛЁС   %d / 4"%(4-lost) if lost else "R    Ремонт"
	txt(x+73,y+68,detail,15,HOT if lost else DIM,1)

func _wreck_banner(cx:float,y:float) -> void:
	var rewind:bool=g.history.size()>2
	var w:=456. if rewind else 352.
	var x:=cx-w*.5
	rect(x,y,w,108,Color("081326f0"),10)
	for i in 3:slash(cx-163+9*i,y+17,5,24,HOT)
	center(cx-136,y+40,300,"МАШИНА РАЗБИТА",27,LIGHT,2)
	keycap(cx-206 if rewind else cx-115,y+56,"R","Ремонт и возврат на трассу",230.)
	if rewind:keycap(cx+36,y+56,"Z","Перемотать",170.)

func _gauge(c:Vector2) -> void:
	draw_circle(c,123,Color("071224c9"),true,-1,true)
	var a:=PI*.8
	var span:=PI*1.4
	draw_arc(c,115,a,a+span,96,FAINT,7,true)
	draw_arc(c,115,a,a+span*clampf(v.rpm/v.redline,0,1),96,LIME if v.rpm/v.redline<.86 else HOT,7,true)
	for i in 41:
		var d:=Vector2.from_angle(a+span*i/40.)
		draw_line(c+d*102,c+d*(92 if i%5==0 else 98),HOT if i>33 else LIGHT,2,true)
	var x:=c.x-100.
	var y:=c.y
	center(x,y-55.,200,v.spec.title.to_upper()+"   /   "+v.spec.tier,16,LIGHT,1)
	center(x,y+13,200,"%03d"%roundi(v.speed*(.621371 if g.mph else 1.)),69,LIGHT,2)
	rect(c.x-54,y+25,35,30,HOT if v.wrecked else LIME,5)
	center(c.x-54,y+48,35,"—" if v.gear==0 else ("R" if v.gear<0 else str(v.gear)),23,INK,2)
	txt(c.x-8,y+47,"MPH" if g.mph else "КМ/Ч",18,LIGHT,1)
	var label:String=SURF.get(v.surface,"ГРУНТ")
	if v.surface=="asphalt" and v.wet>.5:label="МОКРЫЙ АСФАЛЬТ"
	center(x,y+78,200,label,14,CYAN,1)
	var step:=0
	rect(x+6.,y+85,188,24,GLASS,10)
	for key:String in ["abs","tc","stability","auto"]:
		var val:String={"abs":"ABS","tc":"TCS","stability":"ESC","auto":"AT" if v.assists.auto else "MT"}[key]
		center(x+9+step*45,y+102,45,val,14,LIGHT if v.assists[key] else HOT,1)
		step+=1

func _near_cursor() -> void:
	map_event=-1
	var d:=75.
	for i in ev.events.size():
		var dist:=cursor.distance_to(xz(ev.events[i].pos))
		if dist<d:
			d=dist
			map_event=i

func _pathline(points:PackedVector2Array,origin:Vector2,zoom:float,area:Rect2,col:Color,stroke:float) -> void:
	var run:=PackedVector2Array()
	for p:Vector2 in points:
		var m:=origin+p*zoom
		if area.has_point(m):
			run.append(m)
		elif run.size()>0:
			if run.size()>1:draw_polyline(run,col,stroke,true)
			run.clear()
	if run.size()>1:draw_polyline(run,col,stroke,true)

func _chart(area:Rect2,full:bool) -> void:
	var zoom:=area.size.x/4096. if full else lerpf(.62,.31,smoothstep(35.,290.,v.speed))
	var origin:=area.get_center() if full else area.get_center()-pos*zoom
	var source_area:=Rect2(Vector2(512,512)+(area.position-origin)*.25/zoom,area.size*.25/zoom)
	rect(area.position.x,area.position.y,area.size.x,area.size.y,INK)
	draw_texture_rect_region(CHART,area,source_area)
	for k in tracks.size():
		var offroad:bool=g.world.roads[k].surface in ["dirt","gravel"]
		var col:=Color("c19b78") if offroad else Color("ccdeef")
		var width:float=(2.3 if k==0 else 1.4) if full else (6. if k==0 else 3.5)
		_pathline(tracks[k],origin,zoom,area,col,width)
	var pts:PackedVector3Array=ev.route if ev.active>=0 else g.nav.path
	if pts.size():
		var line:=PackedVector2Array()
		for j in range(ev.progress if ev.active>=0 else g.nav.index,pts.size(),2):line.append(xz(pts[j]))
		_pathline(line,origin,zoom,area,LIME,4.5 if full else 6.)
	if full:
		for item in [[Vector2(190,-1510),"БЕЛЫЙ ХРЕБЕТ"],[Vector2(-917,-85),"ДОЛИНА РОСА"],[Vector2(1240,300),"БИРЮЗОВЫЙ БЕРЕГ"],[Vector2(-640,1370),"ЯНТАРНЫЕ КАНЬОНЫ"]]:
			var loc:Vector2=origin+item[0]*zoom
			rect(loc.x-96,loc.y-19,192,27,Color("060f20bb"),4)
			center(loc.x-93,loc.y,186,item[1],15,LIGHT,1)
	for i in ev.events.size():
		var e=ev.events[i]
		var m:=origin+xz(e.pos)*zoom
		if not area.grow(-14).has_point(m):continue
		var col:Color=CYAN if e.kind in ["zone","trap"] else HOT if e.kind in ["drift","jump"] else SAND if e.kind in ["board","photo","find"] else LIME
		if e.id in ev.best:col=DIM
		if full and i==map_event:draw_circle(m,17,LIGHT)
		draw_circle(m,14,INK)
		draw_circle(m,12,col)
		center(m.x-11,m.y+6,22,ev.SYMBOL[e.kind],16,INK,1)
	var marker:=origin+pos*zoom
	var heading:=xz(-v.basis.z).normalized()
	var right:=heading.orthogonal()
	draw_circle(marker,17,Color("0a1723ca"))
	draw_colored_polygon(PackedVector2Array([marker+heading*17,marker-heading*11-right*10,marker-heading*7,marker-heading*11+right*10]),LIGHT)
	if g.nav.target.is_finite():
		var to:=origin+xz(g.nav.target)*zoom
		if area.has_point(to):
			draw_circle(to,11,LIME,false,3,true)
			draw_circle(to,5,LIGHT)
	if full:
		var b:=origin+cursor*zoom
		draw_circle(b,23,LIGHT,false,2,true)
		for d in [Vector2.UP,Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN]:draw_line(b+d*16,b+d*29,LIGHT,2)

func _atlas() -> void:
	rect(0,0,size.x,size.y,Color("071222f7"))
	var side:=size.y-108.
	map_area=Rect2((size.x-side-600.)*.5,52,side,side)
	_chart(map_area,true)
	var x:=map_area.end.x+50.
	badge(x,65)
	txt(x,167,"КАРТА",64,LIGHT,2)
	txt(x,205,"45,16 КМ ДОРОГ    /    4 РЕГИОНА",20,CYAN,1)
	rect(x,242,513,1,FAINT)
	for j in 4:
		var col:Color=[LIME,CYAN,HOT,SAND][j]
		draw_circle(Vector2(x+10.,284.+j*36),8,col)
		txt(x+35,291+j*36,["Спринт, кросс и кольцо","Радары и скоростные зоны","Дрифт и прыжки","Щиты, фототочки и находки"][j],20)
	rect(x,446,513,1,FAINT)
	txt(x,495,"ВЫБРАНО",16,DIM,1)
	if map_event>=0:
		var e=ev.events[map_event]
		txt(x,548,e.label.to_upper(),34,LIGHT,2,512)
		txt(x,585,ev.TYPES[e.kind]+"     /     "+("Рекорд   "+ev.result(e,ev.best[e.id]) if e.id in ev.best else "Нет результата"),20,LIME,1)
		txt(x,629,"E   Перенестись к старту",19,LIGHT,1)
	else:
		txt(x,547,g.world.region(Vector3(cursor.x,0,cursor.y)).to_upper(),32,LIGHT,2,512)
		txt(x,587,"%.2f км по прямой"%(cursor.distance_to(pos)/1000.),20,LIME,1)
	txt(x,704,"ЛКМ  /  Enter     Проложить маршрут",19,LIGHT,1)
	txt(x,740,"ПКМ  /  X     Убрать маршрут",19)
	txt(x,776,"Стрелки     Переместить курсор",19)
	txt(x,812,"Esc     К машине",19,DIM)

func _init_studio() -> void:
	preview=SubViewport.new()
	preview.size=Vector2i(1260,590)
	preview.own_world_3d=true
	preview.transparent_bg=true
	preview.render_target_update_mode=SubViewport.UPDATE_DISABLED
	preview.msaa_3d=Viewport.MSAA_2X
	add_child(preview)
	var stage:=WorldEnvironment.new()
	stage.environment=Environment.new()
	stage.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	stage.environment.sky=Sky.new()
	var panels:=ShaderMaterial.new()
	panels.shader=preload("res://scripts/studio_sky.gdshader")
	stage.environment.sky.sky_material=panels
	stage.environment.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	stage.environment.ambient_light_energy=.61
	stage.environment.ambient_light_color=Color("dde6ff")
	preview.add_child(stage)
	for i in 3:
		var lamp:=DirectionalLight3D.new()
		lamp.rotation_degrees=[Vector3(-45,35,0),Vector3(-10,-142,0),Vector3(-62,140,0)][i]
		lamp.light_energy=[1.17,1.24,.48][i]
		lamp.light_color=[Color("fff3dc"),Color("deedff"),Color.WHITE][i]
		preview.add_child(lamp)
	var camera:=Camera3D.new()
	camera.fov=19
	preview.add_child(camera)
	camera.position=Vector3(7.9,3.,-5.6)
	camera.look_at(Vector3(0,.64,0))
	camera.make_current()

func _studio() -> void:
	if is_instance_valid(model):model.free()
	if panel!="garage" or tab==0:
		preview.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	model=v._model.body.duplicate()
	preview.add_child(model)
	# The turntable is separate from the road. A menu opened during a
	# jump should still display tyres at their nominal ride height.
	for corner in v.CORNERS:
		for kind in ["Wheel","Disc"]:
			var part:=model.find_child("%s_%s_*"%[kind,corner],true,false) as MeshInstance3D
			if part:
				part.position.y=v.spec.radius
	var shadow:=MeshInstance3D.new()
	var floor_mesh:=PlaneMesh.new()
	var size:Vector3=v.spec.dimensions
	floor_mesh.size=Vector2(size.x*1.53,size.z*1.36)
	var contact:=ShaderMaterial.new()
	contact.shader=preload("res://scripts/ground_contact.gdshader")
	contact.set_shader_parameter("tyres",Vector2(size.x*.5-.1,v.spec.half_base))
	contact.set_shader_parameter("extent",floor_mesh.size)
	floor_mesh.material=contact
	shadow.mesh=floor_mesh
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(shadow)
	model.rotation.y=spin
	preview.render_target_update_mode=SubViewport.UPDATE_ALWAYS

func open(id:String) -> void:
	panel=id
	input.visible=id=="console"
	if input.visible:
		input.clear()
		input.grab_focus()
	else:input.release_focus()
	cursor=pos
	map_event=-1
	tab=0
	row=v.index if id=="garage" else 0
	_studio()

func change_tab(i:int) -> void:
	tab=posmod(i,4)
	row=v.index if panel=="garage" and tab==0 else 0
	spin=0.
	_studio()

func labels() -> Array:
	if panel=="pause":return ["Продолжить","Гараж","Карта","Мир и настройки","Фоторежим","Сохранить и выйти"]
	if panel=="garage":
		if tab==0:return v.roster
		return [[],CUSTOM+["design"],UP,TUNE][tab]
	match tab:
		0:return LOCATION.keys()
		1:return ev.events
		2:return ["Автомобиль","Время","Погода","Остановить часы","Смена погоды","Трафик","Спидометр","Единицы","Телеметрия","Счётчик FPS","Громкость","Графика","Ремонт","Вернуть на дорогу"]
		_:return ASSISTS.keys()+["line"]

func _menu() -> void:
	rect(0,0,size.x,size.y,Color("060e1cf6"))
	var left:=(size.x-1456.)*.5
	badge(left,52)
	txt(left+251,77,"/     "+("ГАРАЖ" if panel=="garage" else "МИР И НАСТРОЙКИ" if panel=="debug_panel" else "ПАУЗА"),25,LIME,1)
	txt(left+1066,76,"%02d   /   19       %s CR"%[ev.best.size(),ev.credits],23,LIGHT,2,384,2)
	if panel!="pause":
		var tabs:=GARAGE if panel=="garage" else DEV
		for i in 4:
			var x:=left+365*i
			rect(x,115,354,54,LIME if i==tab else Color("17273d"),6)
			center(x,150,354,tabs[i].to_upper(),20,INK if i==tab else LIGHT,1)
			hits.append([Rect2(x,115,354,54),"tab",i])
	var items:=labels()
	var page:=clampi(row-5,0,maxi(0,items.size()-10))
	for i in range(page,mini(page+10,items.size())):
		var y:=198.+(i-page)*59.
		var col:=INK if i==row else LIGHT
		rect(left,y,638,54,LIME if i==row else Color("162334"),6)
		hits.append([Rect2(left,y,638,54),"item",i])
		if panel=="garage" and tab==0:
			var s:Resource=items[i]
			draw_texture_rect(gallery[i],Rect2(left+6,y+2,108,52),false)
			txt(left+126,y+35,s.title.to_upper(),23,col,2)
			txt(left+311,y+33,CLASS[i],18,col)
			txt(left+486,y+33,s.drive,17,col,1)
			rect(left+558,y+9,61,36,INK if i==row else Color("26394e"),5)
			center(left+558,y+34,61,s.tier,21,LIME,2)
		else:
			var words:=_label(items[i],i)
			txt(left+22,y+35,words[0],21,col,1,348)
			txt(left+384,y+35,words[1],19,INK if row==i else CYAN,1,232,2)
	if items.size()>10:
		rect(left+645,198,4,585,FAINT)
		rect(left+645,198+page*585./items.size(),4,5850./items.size(),CYAN)
	var right:=left+689.
	if panel=="garage":_garage(right)
	else:_information(right)
	rect(left,816,1447,1,FAINT)
	txt(left,856,"W / S   Выбор       A / D   Изменить       Enter   Применить       Esc   Назад"+("       Q / E   Разделы" if panel!="pause" else ""),20,LIGHT,1)
	txt(left+1252,856,"%02d   /   %02d"%[row+1,items.size()],20,CYAN,1,194,2)

func _label(item,i:int) -> Array:
	if panel=="pause":return [item,"›"]
	if panel=="garage":
		if item=="design":
			return ["Окраска фестиваля","‹   "+DESIGNS[design_index].title+"   ›"]
		var val=v.custom[item]
		var text:String
		match item:
			"paint","rim_color":text="#"+str(val).to_upper()
			"finish":text=["Глянец","Матовый","Металлик"][val]
			"stripes":text=yn(val)
			"rims":text=["Базовые","Спорт"][val]
			_:text="Этап %d / 2"%val if tab==2 else "%+d %%"%roundi(val*100)
		return [FIELDS[item],"‹    "+text+"    ›"]
	match tab:
		0:return [LOCATION[item],item.to_upper()]
		1:return [item.label,ev.TYPES[item.kind]]
		2:
			var text=[v.spec.title,g.sky.show_time(),g.sky.climate.labels[g.sky.climate.ids.find(g.sky.state)],yn(g.sky.frozen),yn(g.sky.dynamic),"%d %%"%roundi(g.traffic.density*100),yn(g.speedometer),"mph" if g.mph else "км/ч",yn(g.telemetry),yn(g.fps),"%d %%"%roundi(g.audio.volume*100),"Высокая" if g.sky.high else "Быстрая","›","›"][i]
			return [item,"‹   "+text+"   ›" if i<12 else text]
		_:return ["Траектория и торможение" if item=="line" else ASSISTS[item],yn(g.nav.assist if item=="line" else v.assists[item])]

func yn(b:bool) -> String:return "Вкл" if b else "Выкл"

func _garage(x:float) -> void:
	var i:int=row if tab==0 else v.index
	var s=v.roster[i]
	var base:Dictionary=v.stats(i)
	var now:Dictionary=v.stats(i,v.custom if i==v.index else g.styles.get(str(i),{}))
	txt(x,242,s.title.to_upper(),54,LIGHT,2)
	txt(x+398,239,CLASS[i].to_upper()+"     /     "+s.drive+"    "+s.tier,21,CYAN,1,357,2)
	for j in 5:slash(x+282+94*j,262,68,270,Color("aaceff08"))
	if tab==0:
		draw_texture_rect(gallery[i],Rect2(x+3,231,731,366),false)
	else:
		draw_texture_rect(preview.get_texture(),Rect2(x+26,230,700,328),false)
	if tab==1 and row==CUSTOM.size():
		var design=DESIGNS[design_index]
		var paid:bool=g.purchases.has(design.title)
		var msg:="Enter   /   Применить" if paid else "Enter   /   Открыть за 250 CR"
		if not paid:
			if design_index==3:msg="Enter   /   Применить" if "17" in ev.best else "Найдите забытую Mira у дороги «Сады Росы»"
			elif ev.credits<250:msg="Нужно 250 CR   /   Побейте рекорд на дороге"
		txt(x,568,msg,19,LIME,1,562)
		for j in 3:draw_circle(Vector2(x+606+j*51,561),18,Color([design.paint,design.decal,design.wheel][j]))
	elif tab==1 and CUSTOM[row] in ["paint","rim_color"]:
		for j in COLOR_SET.size():
			var value=COLOR_SET[j]
			var c:=Vector2(x+37+61*j,559)
			draw_circle(c,24,LIGHT if v.custom[CUSTOM[row]]==value else Color("2f4159"),true,-1,true)
			draw_circle(c,20,Color(value),true,-1,true)
			hits.append([Rect2(c-Vector2(25,25),Vector2(50,50)),"paint",j])
	else:
		txt(x,565,"СЕРИЯ     /     ТЕКУЩИЕ ПОКАЗАТЕЛИ",16,DIM,1)
	for j in 6:
		var key:String=["power","mass","speed","grip","brakes","spring"][j]
		var at:=Vector2(x+(j%3)*256,594+floorf(j/3.)*97)
		rect(at.x,at.y,244,86,Color("17273b"),7)
		txt(at.x+16,at.y+28,["МОЩНОСТЬ, Л.С.","МАССА, КГ","МАКС., КМ/Ч","СЦЕПЛЕНИЕ, G","ТОРМОЖЕНИЕ, G","ПРУЖИНЫ, Н/М"][j],15,DIM,1)
		var fmt:="%.2f" if j in [3,4] else "%.0f"
		var changed:=not is_equal_approx(now[key],base[key])
		txt(at.x+16,at.y+66,fmt%now[key],32,LIME if changed else LIGHT,2)
		if changed:txt(at.x+140,at.y+64,"из "+(fmt%base[key]),17,DIM,1)

func _information(x:float) -> void:
	if panel=="pause":
		txt(x,243,"УПРАВЛЕНИЕ",41,LIGHT,2)
		var lines:=[
			["W / S   ·   A / D","Газ и тормоз / задний ход   ·   Руль"],
			["Пробел   ·   Q / E","Ручник   ·   Понизить / повысить"],
			["C   ·   ПКМ","Смена камеры   ·   Осмотреться"],
			["H   ·   J / K / L","Сигнал   ·   Влево / назад / вправо"],
			["R   ·   Z   ·   F4","На дорогу   ·   Перемотать   ·   Показать каркас"],
			["F1   ·   F2   ·   M","Гараж   ·   Мир и тесты   ·   Карта"],
			["N   ·   X","Линия торможения   ·   Отменить заезд / GPS"],
			["P   ·   F3   ·   F12","Фоторежим   ·   Скрыть HUD   ·   Снимок"],
			["U   ·   F11   ·   ~","Единицы   ·   Полный экран   ·   Консоль"]]
		for i in lines.size():
			txt(x,304+i*48,lines[i][0],19,CYAN,1)
			txt(x+218,304+i*48,lines[i][1],20,LIGHT,0,535)
		txt(x,772,"Автосохранение каждые 25 секунд и при выходе.",18,DIM)
		return
	var s:String="ТЕЛЕМЕТРИЯ"
	if tab<2:
		var item=labels()[row]
		var p:Vector3=g.world.pois[item] if tab==0 else item.pos
		s=LOCATION[item] if tab==0 else item.label
		draw_texture_rect(CHART,Rect2(x,194,507,507),false)
		for r in tracks:_pathline(r,Vector2(x+253.5,447.5),507./4096.,Rect2(x,194,507,507),DIM,1.4)
		var pin:=Vector2(x+253.5,447.5)+xz(p)*507./4096.
		draw_circle(pin,18,LIME,false,3,true)
		draw_circle(pin,9,LIME)
		txt(x,746,s.to_upper(),33,LIGHT,2,730)
		var detail:String="Enter   /   Перенестись"
		if tab==1:
			detail+=" к старту    •    "+ev.TYPES[item.kind]
			if ev.best.has(item.id):detail+="     /     "+ev.result(item,ev.best[item.id])
		txt(x,783,detail,20,CYAN,1,742)
		return
	txt(x,248,s,41,LIGHT,2)
	var data:=[
		["Модель",v.spec.title+"   /   "+v.spec.drive],
		["Скорость","%.1f км/ч"%v.speed],["Обороты","%d об/мин"%v.rpm],
		["Контакт",SURF.get(v.surface,"ГРУНТ")],["Скольжение","%.1f %%"%(v.slip*100.)],
		["Повреждение","%.0f %%"%(v.damage*100.)],["Координаты","%.1f    %.1f    %.1f"%[v.position.x,v.position.y,v.position.z]],
		["Транспорт",str(g.traffic.active_count())],["Кадры","%d FPS"%Engine.get_frames_per_second()]]
	for i in data.size():
		txt(x,311+i*47,data[i][0],21,DIM)
		txt(x+332,311+i*47,data[i][1],21,LIGHT,1)
	txt(x,769,"F1   Гараж     /     F2   Закрыть     /     Esc   Вернуться",19,CYAN,1)

func _choose(delta:int,confirm:=false) -> void:
	var item=labels()[row]
	if panel=="pause":
		if not confirm:return
		if row==5:
			if g.saving:g.Records.save(g)
			get_tree().quit()
		else:g.menu(["","garage","map","debug_panel","photo"][row])
	elif panel=="garage":
		if tab==0:
			if confirm:
				g.swap(row)
				g.menu("")
			else:row=posmod(row+delta,10)
			return
		if item=="design":
			if confirm:
				if g.apply_design(design_index):_studio()
			else:design_index=posmod(design_index+delta,DESIGNS.size())
			return
		var value=v.custom[item]
		if item in ["paint","rim_color"]:
			value=COLOR_SET[posmod(COLOR_SET.find(value)+delta,COLOR_SET.size())]
		elif item=="stripes":value=not value
		elif tab==3:value=clampf(snappedf(value+delta*.1,.1),-1.,1.)
		else:value=posmod(value+delta,2 if item=="rims" else 3)
		v.configure({item:value})
		_studio()
	elif panel=="debug_panel":
		match tab:
			0,1:
				if not confirm:
					row=posmod(row+delta,labels().size())
					return
				if tab==0:g.teleport(item)
				else:g.activity(row)
				g.menu("")
			2:
				match row:
					0:g.swap(posmod(v.index+delta,10))
					1:g.sky.hour=fposmod(g.sky.hour+delta,24.)
					2:g.sky.state=g.sky.climate.ids[posmod(g.sky.climate.ids.find(g.sky.state)+delta,5)]
					3:g.sky.frozen=not g.sky.frozen
					4:g.sky.dynamic=not g.sky.dynamic
					5:
						g.traffic.density=posmod(roundi(g.traffic.density*10.)+delta,11)*.1
						g.traffic.reset()
					6:g.speedometer=not g.speedometer
					7:g.mph=not g.mph
					8:g.telemetry=not g.telemetry
					9:g.fps=not g.fps
					10:g.audio.volume=posmod(roundi(g.audio.volume*10.)+delta,11)*.1
					11:g.sky.quality(not g.sky.high)
					12:
						g.repair()
						g.notify("Ремонт завершён")
						g.menu("")
					13:
						g.respawn()
						g.menu("")
				g.sky.refresh()
			3:
				if item=="line":g.nav.assist=not g.nav.assist
				else:v.assists[item]=not v.assists[item]

func handle(e:InputEvent) -> bool:
	if panel=="map":
		if e is InputEventMouseMotion or e is InputEventMouseButton:
			if map_area.has_point(e.position):
				cursor=(e.position-map_area.get_center())*4096./map_area.size.x
				_near_cursor()
			elif e is InputEventMouseButton:return true
		if e.is_action_pressed("cancel_race") or (e is InputEventMouseButton and e.pressed and e.button_index==2):
			g.nav.stop()
		elif e.is_action_pressed("next_tab") and map_event>=0:
			g.activity(map_event)
			g.menu("")
		elif e.is_action_pressed("accept") or (e is InputEventMouseButton and e.pressed and e.button_index==1):
			var dest:=Vector3(cursor.x,0,cursor.y)
			g.nav.plan(ev.events[map_event].pos if map_event>=0 else dest)
			g.menu("")
		else:return false
		return true
	if e is InputEventMouseButton and e.pressed:
		if e.button_index in [4,5]:
			row=posmod(row+(1 if e.button_index==5 else -1),labels().size())
			return true
		for hit in hits:
			if hit[0].has_point(e.position):
				match hit[1]:
					"tab":change_tab(hit[2])
					"item":
						row=hit[2]
						if panel=="garage" and tab==1 and row==CUSTOM.size() and e.position.x-hit[0].position.x>358:
							_choose(-1 if e.position.x-hit[0].position.x<500 else 1)
							return true
						_choose(-1 if e.button_index==2 or (e.position.x-hit[0].position.x>372 and e.position.x-hit[0].position.x<468) else 1,true)
					"paint":
						v.configure({CUSTOM[row]:COLOR_SET[hit[2]]})
						_studio()
				return true
	if e is InputEventJoypadMotion:return false
	if e.is_action_pressed("ui_down",true) or e.is_action_pressed("brake",true):
		row=posmod(row+1,labels().size())
	elif e.is_action_pressed("ui_up",true) or e.is_action_pressed("accelerate",true):
		row=posmod(row-1,labels().size())
	elif e.is_action_pressed("ui_left",true) or e.is_action_pressed("left",true):_choose(-1)
	elif e.is_action_pressed("ui_right",true) or e.is_action_pressed("right",true):_choose(1)
	elif e.is_action_pressed("next_tab") and panel!="pause":change_tab(tab+1)
	elif e.is_action_pressed("prev_tab") and panel!="pause":change_tab(tab-1)
	elif e.is_action_pressed("accept"): _choose(1,true)
	else:return false
	return true
