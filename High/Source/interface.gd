extends Control
const INK=Color("111c2b")
const FOG=Color("b6c5d8")
const SUN=Color("ffca45")
const MINT=Color("56f1d1")
const HOT=Color("ff623d")
const WHITE=Color("fffdf6")
const SHADE=Color(.025,.054,.107,.89)
const NAMES=["Побережье","Горный перевал","Каньон","Долина","Длинный мост","Тоннель","Трамплин","Большое кольцо","Грунт","Шоссе"]
const UP=["Двигатель","Шины","Подвеска","Тормоза","Облегчение","Аэродинамика","Главная пара"]
const AIDS=["Антипробуксовка","ABS","Стабилизация","Помощь рулём","Автомат"]
var g
var font=ThemeDB.fallback_font
var heavy=FontVariation.new()
var sport=FontVariation.new()
var lines=[]
var route=[]
var entry=LineEdit.new()
var choice=0
var trail=[]
var map_scale=.178
func setup(game):
	g=game
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	heavy.base_font=font
	heavy.variation_embolden=.72
	sport.base_font=font
	sport.variation_embolden=1.12
	sport.variation_transform=Transform2D(Vector2(1,0),Vector2(-.212,1),Vector2.ZERO)
	for i in 8:
		var pts=PackedVector2Array()
		for j in range(g.world.starts[i],g.world.starts[i]+g.world.lengths[i],6):
			pts.append(g.world.flat(g.world.road[j]))
		route.append(pts)
	add_child(entry)
	entry.placeholder_text="help    •    car 1    •    tp coast    •    weather rain"
	entry.add_theme_font_size_override("font_size",24)
	entry.visible=false
	entry.text_submitted.connect(enter)
func enter(s):
	if s.length():lines.append("> "+s+"    "+g.command(s))
	if lines.size()>6:lines.pop_front()
	entry.clear()
	entry.grab_focus.call_deferred()
func text(s,x,y,h=20,c=WHITE,b=0,align=0):
	var f=[font,heavy,sport][b]
	var width=f.get_string_size(str(s),0,-1,h).x
	var p=Vector2(x-width*align,y)
	draw_string(f,p,str(s),0,-1,h,c)
func rect(x,y,w,h,col):
	draw_rect(Rect2(x,y,w,h),col)
func line(x,y,u,v,c,w=2):
	draw_line(Vector2(x,y),Vector2(u,v),c,w,true)
func block(x,y,w,h,col,d=12):
	draw_colored_polygon(PackedVector2Array([Vector2(x+d,y),Vector2(x+w+d,y),Vector2(x+w,y+h),Vector2(x,y+h)]),col)
func pin(p,angle,s):
	var a=PackedVector2Array()
	for i in [Vector2(0,-1),Vector2(.72,.78),Vector2(0,.49),Vector2(-.72,.78)]:
		a.append(p+i.rotated(angle)*s)
	draw_colored_polygon(a,SUN)
	a.append(a[0])
	draw_polyline(a,INK,2.5,true)
func minimap(p):
	var c=Vector2(163,size.y-163)
	draw_circle(c,115,SHADE)
	draw_arc(c,115,0,TAU,96,Color(1,1,1,.63),2,true)
	var a=p.yaw
	var k=.298
	for i in 8:
		var stroke=PackedVector2Array()
		for q in route[i]:
			if q.distance_squared_to(p.p)<134000:
				stroke.append(c+(q-p.p).rotated(a)*k)
			elif stroke.size():
				if stroke.size()>1:draw_polyline(stroke,WHITE if i<5 else FOG,5 if i==0 else 3,true)
				stroke=PackedVector2Array()
		if stroke.size()>1:draw_polyline(stroke,WHITE,4,true)
	if g.race.active:g.race.race_view.minimap(self,g.race,c,a,k)
	for j in g.events.DATA:
		if g.race.active:break
		var v=(g.world.flat(g.world.road[j])-p.p).rotated(a)*k
		if v.length()<109:
			draw_circle(c+v,8,INK)
			draw_circle(c+v,5,MINT)
	for item in g.traffic.pool:
		if item.o.visible and item.p.distance_to(p.p)<330:draw_circle(c+(item.p-p.p).rotated(a)*k,3.1,HOT)
	if g.mark!=Vector2.INF:
		var trail_points=PackedVector2Array()
		for q in g.nav.route:
			if q.distance_to(p.p)>359:break
			trail_points.append(c+(q-p.p).rotated(a)*k)
		if trail_points.size()>1:draw_polyline(trail_points,MINT,4,true)
		var delta=(g.mark-p.p).rotated(a)*k
		draw_circle(c+delta.limit_length(105),7,Color("ee70ef"))
	pin(c,0,16)
	var north=c+Vector2.UP.rotated(a)*114.
	draw_circle(north,13,INK)
	text("N",north.x,north.y+6,15,WHITE,1,.5)
func gauge(p):
	var c=size-Vector2(169,159)
	draw_circle(c,126,SHADE)
	for i in 38:
		var a=deg_to_rad(149+i*6.3)
		var co=Color("576172") if p.rpm/8150.*38<i else (HOT if i>29 else MINT)
		draw_arc(c,114,a,a+.082,4,co,10,true)
	var v=roundi(absf(p.speed)*(2.23694 if g.mph else 3.6))
	text("%03d"%v,c.x-3,c.y+21,74,WHITE,2,.5)
	text("MPH" if g.mph else "КМ/Ч",c.x,c.y+50,15,FOG,1,.5)
	block(c.x-26,c.y-84,45,34,SUN,8)
	text("R" if p.speed<-.6 else str(p.gear),c.x,c.y-59,24,INK,2,.5)
	text(g.SURF[p.surface].to_upper(),c.x,c.y+91,17,WHITE,1,.5)
	text("   ".join([("TC" if p.assist.tc else "—"),("ABS" if p.assist.abs else "—"),("ESP" if p.assist.esp else "—")]),c.x,c.y+114,12,MINT,1,.5)
func hud():
	var p=g.player
	var e=g.events
	var w=size.x
	var h=size.y
	block(39,38,332,76,SHADE,15)
	for j in 5:
		var wid=[32,44,48,46,38][j]
		rect(90-wid/2.,55+j*9,wid,7,SUN.lerp(HOT,j/4.))
	text("DAYBREAK",126,75,27,WHITE,2)
	text(g.REGIONS[g.world.region(p.p)].to_upper(),126,99,15,SUN,1)
	var hr=g.weather.hour
	text("%02d:%02d"%[int(hr),int(hr*60)%60],348,75,18,WHITE,1,1)
	text(g.WEATHER[g.weather.state],348,99,15,FOG,0,1)
	block(w-349,38,289,54,SHADE)
	block(w-349,38,7,54,MINT)
	var title=e.DATA[e.upcoming]
	var value=("%d м"%e.meters if e.meters<1000 else "%.1f км"%(e.meters*.001))
	if g.mark!=Vector2.INF:
		title="Метка"
		value="%.2f км"%(g.nav.path_length*.001)
	text(title.to_upper(),w-317,72,17,WHITE,1)
	text(value,w-77,73,21,MINT,2,1)
	var check=e.next_checkpoint()
	if check>=0:
		var loc=g.world.road[check]+Vector3.UP*4.5
		var dist=loc.distance_to(p.position)
		if not g.cam.is_position_behind(loc) and dist<410:
			var screen=g.cam.unproject_position(loc)
			var xy=screen*size/get_viewport_rect().size
			if xy.y>130 and xy.x>100 and xy.x<w-100:
				block(xy.x-50,xy.y-35,96,33,INK,8)
				text("%d м"%dist,xy.x,xy.y-11,18,MINT,1,.5)
				line(xy.x-13,xy.y+4,xy.x,xy.y+15,MINT,5)
				line(xy.x+13,xy.y+4,xy.x,xy.y+15,MINT,5)
	if e.active>=0 or e.lap:
		block(w*.5-185,39,360,58,INK)
		text(("КОЛЬЦО" if e.active<0 else e.DATA[e.active].to_upper())+"    %.2f c"%(e.lap_time if e.active<0 else e.elapsed)+("    %d"%e.points if e.active==3750 else ""),w*.5,76,21,SUN,1,.5)
	if g.timer>0:
		var width=maxf(330,heavy.get_string_size(g.toast,0,-1,23).x+58)
		block((w-width)/2-6,139,width,54,SUN)
		text(g.toast,w*.5,175,23,INK,1,.5)
	minimap(p)
	if g.show_speed:gauge(p)
	block(w/2-369,h-75,730,43,SHADE,9)
	block(w/2-369,h-75,118,43,SUN,9)
	text("G   ГОНКИ",w/2-306,h-47,17,INK,2,.5)
	text("TAB   Гараж      M   Карта      C   Камера      F2   Мир      ~   Консоль",w/2+59,h-47,16,WHITE,1,.5)
	if g.fps:
		rect(47,135,328,111,SHADE)
		text("%d FPS     X %d   Z %d"%[Engine.get_frames_per_second(),p.p.x,p.p.y],62,163,19,WHITE,1)
		text("%d об/мин    угол %.1f°"%[p.rpm,rad_to_deg(p.slip)],62,195,19)
		text("%d вызовов   •   %d секций"%[RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),g.world.roots.size()],62,226,18,MINT)
func panel(title,sub):
	rect(0,0,586,size.y,Color(.03,.055,.101,.966))
	rect(582,0,4,size.y,SUN)
	text("D A Y B R E A K     /     COSTA ALBA",51,59,17,SUN,1)
	text(title,48,123,52,WHITE,2)
	text(sub,52,164,19,FOG)
func garage():
	var p=g.player
	var style=g.styles[g.id]
	panel("ГАРАЖ  /  10","↑ ↓   Выбор      Enter   На дорогу      T   Настройка")
	for i in 10:
		var y=195+i*53
		var car=g.list[i]
		var c=INK if i==g.id else WHITE
		block(42,y,484,46,SUN if i==g.id else Color("1d2b40"),9)
		text("%02d"%(i+1),64,y+30,17,c,1)
		text(car.title,112,y+32,24,c,2)
		text(car.kind,262,y+30,17,c)
		text(car.grade,422,y+31,20,c,1)
		text("%d"%car.power,511,y+30,18,c,1,1)
	text("X   Цвет      F   Покрытие      Esc   Закрыть",51,777,19)
	for j in g.palette.size():
		var pos=Vector2(65+j*40,823)
		draw_circle(pos,16,Color(g.palette[j]))
		if style[0]==g.palette[j]:draw_arc(pos,20,0,TAU,32,WHITE,2,true)
	stats()
func stats():
	var p=g.player
	var x=(size.x+586)*.5
	var y=size.y-133
	block(x-358,y-25,701,104,SHADE,19)
	text(p.spec.title.to_upper()+"   /   "+p.spec.layout,x-318,y+20,31,WHITE,2)
	text("%d км/ч    •    %d л. с."%[p.max_kph(),p.spec.power*(1.+p.tuning[0]*.123)],x+307,y+17,24,MINT,1,1)
	text(p.spec.kind+"    •    "+["Глянец","Матовая","Металлик"][int(g.styles[g.id][1])],x-318,y+54,19,FOG)
	text("%d кг"%(p.spec.mass*(1.-p.tuning[4]*.063)),x+309,y+54,19,WHITE,1,1)
func options():
	var tune=g.mode=="tune"
	panel("НАСТРОЙКА" if tune else "МИР И ЕЗДА","↑ ↓   Выбор     ← →   Изменить      Enter   Применить")
	var items=g.items()
	for i in items.size():
		var y=190+i*45
		var c=INK if choice==i else WHITE
		block(46,y,479,39,SUN if choice==i else Color("1c283b"),8)
		text(items[i][0],66,y+27,19,c,1)
		text("‹   "+str(items[i][1])+"   ›",504,y+27,18,c,1,1)
	if tune:
		text("T    Вернуться в гараж",54,565,20,MINT)
		stats()
	else:text("Esc    Вернуться к езде",54,840,20,MINT)
func atlas():
	rect(0,0,size.x,size.y,Color(.03,.06,.11,.967))
	var c=Vector2(size.x*.62,size.y*.5)
	map_scale=minf((size.y-120)/4096.,(size.x-610)/4096.)
	var span=map_scale*2048
	rect(c.x-span,c.y-span,span*2,span*2,Color("192f40"))
	for j in range(-4,5):
		line(c.x+j*span*.25,c.y-span,c.x+j*span*.25,c.y+span,Color("294051"),1)
		line(c.x-span,c.y+j*span*.25,c.x+span,c.y+j*span*.25,Color("294051"),1)
	for i in 8:
		var pts=PackedVector2Array()
		for v in route[i]:pts.append(c+v*map_scale)
		draw_polyline(pts,[SUN,WHITE,WHITE,WHITE,WHITE,Color("ba8566"),Color("ba8566"),Color("ba8566")][i],3.8 if i==0 else 2.1,true)
	for j in g.events.DATA:
		var p=c+g.world.flat(g.world.road[j])*map_scale
		draw_circle(p,8,INK)
		draw_circle(p,5,MINT)
	if g.mark!=Vector2.INF:
		var path=PackedVector2Array()
		for pt in g.nav.route:path.append(c+pt*map_scale)
		if path.size()>1:draw_polyline(path,MINT,6,true)
		draw_circle(c+g.mark*map_scale,10,Color("f065f2"))
	for l in [["СЬЕРРА АЛЬТА",Vector2(-180,-1450)],["ДОЛИНА ОРО",Vector2(-404,718)],["КАНЬОН",Vector2(1270,91)],["КОСТА-БРАВА",Vector2(-1534,-275)]]:
		var loc=c+l[1]*map_scale
		rect(loc.x-67,loc.y-16,134,23,SHADE)
		text(l[0],loc.x,loc.y,13,WHITE,1,.5)
	pin(c+g.player.p*map_scale,-g.player.yaw,17)
	text("COSTA ALBA",60,111,53,WHITE,2)
	text("55,9 КМ     /     8 МАРШРУТОВ",61,151,20,SUN,1)
	text("БЫСТРЫЙ ПЕРЕЕЗД",63,226,19,MINT,1)
	for i in NAMES.size():
		text("%s     %s"%[(i+1)%10,NAMES[i]],63,274+39*i,22)
	text("ЛКМ    Поставить метку",62,734,19)
	text("ПКМ    Снять метку",62,771,19)
	text("M        Закрыть карту",62,810,19,FOG)
func _draw():
	if g.mode=="":
		if not g.player.damage.wreck:
			if g.race.active:g.race.race_view.hud(self,g.race)
			else:hud()
		damage_panel()
		return
	match g.mode:
		"races":g.race.race_view.menu(self,g.race)
		"podium":g.race.race_view.results(self,g.race)
		"race_pause":g.race.race_view.paused(self)
		"garage":garage()
		"debug","tune":options()
		"map":atlas()
		"photo":
			if not g.hide_ui:
				block(44,42,756,51,SHADE)
				text("WASD   Полёт     Q / E   Высота     Колесо   Зум     H   Скрыть     F12   Снимок",71,75,17)
		"console":
			rect(0,0,size.x,360,SHADE)
			text("КОНСОЛЬ    /    help",46,55,24,MINT,1)
			for i in lines.size():text(lines[i],46,94+32*i,17)
			entry.position=Vector2(46,290)
			entry.size=Vector2(size.x-92,48)
		"pause":
			rect(0,0,size.x,size.y,Color(.025,.05,.1,.74))
			var x=size.x/2
			text("ПАУЗА",x,246,69,WHITE,2,.5)
			text("WASD   Езда       Пробел   Ручник       R   Ремонт       H   Сигнал",x,353,25,WHITE,1,.5)
			text("Tab   Гараж       M   Карта       F2   Мир и езда       P   Фото",x,407,24,WHITE,1,.5)
			text("C   Камера       V   Взгляд назад       U   Единицы       F11   Экран",x,461,22,FOG,0,.5)
			text("F5   Погода       F6   Время       Q / E   Передачи       F12   Снимок",x,513,22,FOG,0,.5)
			text("G   Гонки с соперниками       F4   Экономный режим",x,565,22,FOG,0,.5)
			text("Esc    Продолжить        Enter    Сохранить и выйти",x,654,24,SUN,1,.5)
		_:hud()
func damage_panel():
	var d=g.player.damage
	if d.severity<=0.:return
	var w=size.x
	var h=size.y
	if d.flash>.0:
		rect(0,0,w,h,Color(.94,.19,.05,d.flash*.126))
	if d.wreck:
		var x=w*.5
		block(x-303,h-179,590,129,SHADE,17)
		block(x-303,h-179,10,129,HOT,17)
		text("МАШИНА РАЗБИТА",x,h-123,39,HOT,2,.5)
		text("R    Новый заезд      Esc    Выйти из гонки" if g.race.active else "R    Починить и вернуться на дорогу",x,h-82,21,WHITE,1,.5)
		return
	var tint=SUN if d.severity<50 else HOT
	var x=w-349
	var y=h-382
	block(x,y,289,76,SHADE,12)
	text("ПОВРЕЖДЕНИЯ",x+21,y+27,16,WHITE,1)
	text("%d%%"%clampi(roundi(d.severity),1,99),x+270,y+28,21,tint,2,1)
	for i in 20:
		rect(x+19+12.6*i,y+36,10,6,tint if i<ceil(d.severity*.2) else Color("475368"))
	var area=["Перед","Задняя часть","Левый борт","Правый борт"][d.zones.find(d.zones.max())]
	var state=area+"   /   "+("Потеря тяги" if d.severity>=43 else "Вмятина")
	if d.caption_time>0:state="Потеря детали   /   "+d.latest
	text(state,x+19,y+63,14,FOG,1)
