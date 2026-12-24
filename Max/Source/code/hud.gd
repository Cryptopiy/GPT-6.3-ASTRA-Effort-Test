extends Control
const regular=preload("res://assets/fonts/OpenSans-Regular.ttf")
const bold=preload("res://assets/fonts/OpenSans-Bold.ttf")
const display=preload("res://assets/fonts/OpenSans-ExtraBoldItalic.ttf")
const dark=Color("0b1426")
const panel=Color("0c172ce9")
const chalk=Color("edf5fc")
const muted=Color("afc3d8")
const mint=Color("39f4d3")
const orange=Color("ff5a39")
const yellow=Color("ffcf4b")
const palette=["ff4326","feae22","ffdc22","69f140","17b989","39dffe","007aff","7049f3","ff2573","f7eee2","9cabbc","212638"]
const regions=["Долина","Альпы","Каньон","Побережье","Тоннель","Виадук","Причал","Руины","Шоссе","Кольцо","Гравий","Ферма","АЗС","Перевал","Грунт"]
const labels=["Антипробуксовка","АБС","Стабилизация","Помощь рулём","Автоматическая КПП","Тормозная линия"]
const modes=["Парк","Облик","Детали","Настройка"]
const sizes=[10,5,6,8]
const pauses=["Продолжить","Гараж","Карта","Настройки и тесты","Фоторежим","Сохранить и выйти"]
const screen=Vector2(1600,900)
const map_center=Vector2(956,446)
const ms=.181
var g
var console:=LineEdit.new()
var history:=["help   /   список команд                  tp   /   точки мира                  cars   /   гараж"]
var row:=5
var tab:=0
var cursor:=Vector2.ZERO
var zones:=[]
var origin:=Vector2.ZERO
var ui_scale:=1.
var map_points:=[]
var debug_actions:Array=[]
var garage_values:=[]
func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	console.visible=false
	console.placeholder_text="Введите команду..."
	console.add_theme_font_override("font",bold)
	console.add_theme_font_size_override("font_size",22)
	console.add_theme_color_override("font_color",mint)
	console.text_submitted.connect(submit)
	console.keep_editing_on_text_submit=true
	add_child(console)
	for r in g.net.roads:
		var line:=PackedVector2Array()
		for j in range(0,r.pos.size(),4):line.append(Vector2(r.pos[j].x,r.pos[j].z))
		map_points.append(line)
	debug_actions=regions.duplicate()
	debug_actions.append_array(["Авто","Время","Погода","Трафик","Графика","Телеметрия","Звук","Единицы","Ход часов","Ремонт и возврат"])
	debug_actions.append_array(labels)
func submit(s:String):
	history.append(">  "+s+"    /    "+g.command(s))
	if history.size()>7:history.pop_front()
	console.clear()
	console.grab_focus()
func redraw(dt:float):
	ui_scale=minf(size.x/1600.,size.y/900.)
	origin=(size-screen*ui_scale)*.5
	if console.visible:
		console.position=origin+Vector2(56,314)*ui_scale
		console.scale=Vector2.ONE*ui_scale
		console.size=Vector2(1485,47)
	if g.menu=="map":
		cursor+=Input.get_vector("left","right","gas","brake")*dt*1190.
		cursor=cursor.clamp(Vector2(-2030,-2030),Vector2(2030,2030))
	queue_redraw()
func rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)
func type(x,y,txt,px:=20,c:=chalk,font=bold,align:=0,shadow:=false):
	var s:=str(txt)
	var pos:=Vector2(x,y)
	if align!=0:pos.x-=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*(.5 if align==1 else 1.)
	if shadow:draw_string_outline(font,pos+Vector2(1,1),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,6,Color(0,0,.03,.54))
	draw_string(font,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)
func slash(x,y,w,h,c,lean:=11):
	draw_colored_polygon(PackedVector2Array([Vector2(x+lean,y),Vector2(x+w+lean,y),Vector2(x+w,y+h),Vector2(x,y+h)]),c)
func action(x,y,w,h,cmd):
	zones.append([Rect2(x,y,w,h),cmd])
func icon(x,y,s,c):
	for j in 3:slash(x+j*s*.65,y,s*.43,s,c,s*.41)
func _draw():
	if not g:return
	zones.clear()
	draw_set_transform(origin,0,Vector2.ONE*ui_scale)
	match g.menu:
		"garage":garage()
		"debug":debug()
		"pause":pause_panel()
		"map":bigmap()
		"console":
			rect(31,24,1538,360,panel)
			rect(31,24,6,360,mint)
			type(56,66,"SKYLANE     /     КОНСОЛЬ",24,mint,display)
			for i in history.size():type(57,102+i*30,history[i],18,chalk,regular)
		"photo":
			if not g.hide_ui:
				rect(210,816,1180,51,panel)
				type(800,849,"WASD + Q/E    Полёт     ПКМ    Взгляд     Колесо    Зум     F    Фокус     T / G    Свет     F4    HUD     F12    Снять     P    Назад",17,chalk,bold,1)
		_:
			if not g.hide_ui:drive()
func drive():
	var c=g.car
	var e=g.events
	var s:Dictionary=g.climate.settings.data
	var time:="%02d:%02d"%[int(g.climate.hour),int(fmod(g.climate.hour,1.)*60.)]
	slash(40,36,195,50,panel)
	icon(59,49,23,mint)
	type(121,70,"SKYLANE",25,chalk,display)
	slash(240,36,277,50,Color("0a1526ba"))
	type(263,68,g.net.regions[g.net.region(c.position)],19)
	type(54,113,g.net.roads[g.pair.x].name.to_upper()+"   /   "+time+"   /   "+s.labels[g.climate.weather].to_upper(),17,chalk,bold,0,true)
	if g.telemetry:
		rect(47,132,361,151,panel)
		var p:Vector3=c.position
		var lines=["%d FPS    %d вызовов    %d секций"%[Engine.get_frames_per_second(),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),g.land.live.size()],"XYZ  %.1f    %.1f    %.1f"%[p.x,p.y,p.z],"RPM %d    SLIP %.2f    μ %.2f"%[c.rpm,c.slip,c.grip],"Поток %d    Урон %d%%    Лучи %d"%[g.traffic.active,c.wear,c.grounded],"Угол %.1f°    Ряд %d / %d"%[rad_to_deg(c.steer),g.pair.x,g.pair.y]]
		for i in lines.size():type(62,161+i*26,lines[i],17,mint if i==0 else chalk)
	var helptext:="TAB   Гараж      M   Карта      P   Фото      F2   Тесты      ~   Консоль"
	slash(956,36,588,42,Color("0b1529cb"))
	type(1255,64,helptext,17,chalk,bold,1)
	if e.active>=0:
		var a:Array=e.items[e.active]
		slash(551,34,380,78,panel)
		type(750,63,a[1].to_upper(),18,mint,display,1)
		var value:String="%.1f с   /   %d%%"%[e.timer,clampi(100*e.progress/(a[4]-a[3]),0,100)] if a[0] in ["race","lap","country"] else "%.1f   %s"%[e.score,{"jump":"м","drift":"очк.","zone":"км/ч"}[a[0]]]
		if a[0]=="country":value="%.1f с    /    %d из %d"%[e.timer,e.check,e.field.size()]
		type(750,132,"X    Отмена",14,chalk,bold,1,true)
		type(750,98,"НА ТРАССУ!" if e.wrong>1. else value,28,chalk,display,1)
	elif e.waypoint.x>=0:
		slash(633,36,260,45,panel)
		type(769,67,"GPS     %.2f км"%(e.way_left*.001),22,mint,display,1)
	if c.wrecked and not g.rewinding:wreck_banner()
	elif g.delay>0 or g.region_flash>0 or g.rewinding:
		slash(526,146,539,80,panel)
		type(800,179,"ПЕРЕМОТКА" if g.rewinding else (g.notice if g.delay>0 else g.net.regions[g.zone_id]),25,mint,display,1)
		type(800,207,"Z   /   ОТПУСТИТЕ ДЛЯ ВОЗВРАТА" if g.rewinding else (g.detail if g.delay>0 else "НОВЫЙ РЕГИОН"),15,chalk,bold,1)
	if g.hud_time<11 and e.active<0 and not c.wrecked:
		slash(444,812,700,43,Color("0b1529c3"))
		type(800,841,"WASD    Управление     SPACE    Ручник     C    Камера     R    На дорогу     Z    Назад",16,chalk,bold,1)
	radar()
	if g.speedometer:gauges()
	if c.wear>0:damage_panel(c)

func damage_panel(c):
	var d=c.damage
	var f:float=c.wear*.01
	var ink:Color=yellow.lerp(orange,smoothstep(.16,.74,f))
	if d.elapsed<.41 and not g.rewinding:
		for i in 14:
			var glow:=Color(orange,.092*(1.-i/14.)*(1.-d.elapsed/.41))
			var inset:=i*4.
			draw_rect(Rect2(inset,inset,1600-inset*2,900-inset*2),glow,false,4.)
	var x:=1275
	var y:=489 if g.speedometer else 735
	slash(x-5,y,267,96,panel,13)
	# Top-down shell schematic. Each panel reflects local damage.
	var colours:=[]
	for j in 5:
		var amount:float=d.zones[j]
		var part_ink:Color=muted if amount<1 else yellow.lerp(orange,smoothstep(4.,37.,amount))
		colours.append(orange if c.wrecked else part_ink)
	var p:=Vector2(x+41,y+47)
	draw_rect(Rect2(p-Vector2(16,33),Vector2(32,66)),Color("253847"))
	draw_colored_polygon([p+Vector2(-15,-16),p+Vector2(-12,-32),p+Vector2(12,-32),p+Vector2(15,-16)],colours[0])
	draw_colored_polygon([p+Vector2(-15,19),p+Vector2(-13,32),p+Vector2(13,32),p+Vector2(15,19)],colours[1])
	for j in 2:
		var side:=2*j-1
		draw_rect(Rect2(p+Vector2(side*14-2,-13),Vector2(4,29)),colours[2+j])
		for a in [-1,1]:draw_rect(Rect2(p+Vector2(side*19-2,a*21-6),Vector2(4,12)),Color("6e8596") if not c.wrecked else orange)
	draw_rect(Rect2(p-Vector2(8,8),Vector2(16,20)),colours[4])
	type(x+76,y+30,"УРОН",17,chalk,bold)
	type(x+246,y+31,"%d%%"%clampi(roundi(c.wear),1,100 if c.wrecked else 99),23,ink,display,2)
	rect(x+76,y+41,170,7,Color("394a5c"))
	rect(x+76,y+41,maxf(2,170*f),7,ink)
	var msg:String="R   РЕМОНТ"
	if c.wrecked:msg="ДВИГАТЕЛЬ ЗАГЛОХ"
	elif d.elapsed<3:msg=d.label
	elif f>=.52:msg="ПОТЕРЯ МОЩНОСТИ"
	type(x+76,y+75,msg,14,ink,bold)

func wreck_banner():
	slash(496,142,598,103,Color("0b1426f5"),18)
	slash(496,142,8,103,orange,18)
	slash(1086,142,8,103,orange,18)
	type(800,187,"МАШИНА УНИЧТОЖЕНА",34,orange,display,1)
	var hint:="R   ВОССТАНОВИТЬ"
	if Input.get_connected_joypads().size()>0:hint="R / X   ВОССТАНОВИТЬ"
	if g.history.size()>1:hint+="        Z    ПЕРЕМОТАТЬ"
	type(800,222,hint,17,chalk,bold,1)

func gauges():
	var c=g.car
	var pos:=Vector2(1412,733)
	draw_circle(pos,125,Color("081327ca"),true,-1,true)
	draw_arc(pos,124,-3.76,.594,80,Color("c3e2ed50"),2,true)
	for i in range(42):
		var a:float=-3.76+i*.104
		var color:=Color("7593aa75")
		if i/42.<=c.rpm/c.spec.rpm:color=mint if i<34 else orange
		elif i>35:color=Color("ee604d9a")
		draw_arc(pos,114,a,a+.077,4,color,10 if i%5 else 15,true)
	var s:=roundi(c.speed*(2.23694 if g.mph else 3.6)) if c.speed>.38 else 0
	type(1409,751,"%03d"%s,80,chalk,display,1)
	type(1411,781,"MPH" if g.mph else "КМ/Ч",16,mint,bold,1)
	slash(1390,650,39,32,mint,6)
	type(1412,675,"–" if c.wrecked else ("R" if c.fwd<-.4 else str(c.gear)),23,dark,display,1)
	type(1412,812,("A" if c.assist.auto else "M")+"   "+("TC" if c.assist.tc else "–")+"   "+("ABS" if c.assist.abs else "–")+"   "+("ESC" if c.assist.esc else "–"),14,muted,bold,1)
	type(1412,839,c.surface_data.data.names[c.surface],14,chalk,bold,1)
	type(1414,879,c.spec.title.to_upper()+"     /     "+c.spec.rank,18,chalk,display,1,true)
func arrow(p:Vector2,dir:Vector2,k:float):
	var n:=dir.orthogonal()
	var f:=dir*k
	var r:=n*k*.74
	draw_colored_polygon([p+f*1.32,p-f+r,p-f*.6,p-f-r],mint)
	draw_polyline([p+f*1.32,p-f+r,p-f*.6,p-f-r,p+f*1.32],Color.WHITE,2,true)
func radar():
	var pos:=Vector2(168,735)
	draw_circle(pos,124,Color("081528df"),true,-1,true)
	draw_arc(pos,124,0,TAU,93,Color("f1ffffac"),2,true)
	var p:=Vector2(g.car.position.x,g.car.position.z)
	for i in map_points.size():
		var r:PackedVector2Array=map_points[i]
		var prev:=Vector2.INF
		for v in r:
			var a:Vector2=(v-p)*.351
			if a.length_squared()>14161:prev=Vector2.INF;continue
			if prev!=Vector2.INF:draw_line(pos+prev,pos+a,Color("d8e1e5" if g.net.roads[i].surface==0 else "c0915c"),4 if i==0 else 2.7,true)
			prev=a
	if g.events.route.size():
		var path:=PackedVector2Array()
		for j in range(g.events.route_ptr,mini(g.events.route_ptr+125,g.events.route.size())):
			var q:Vector2i=g.events.route[j]
			var v:Vector3=g.net.at(q.x,q.y)
			var d:Vector2=(Vector2(v.x,v.z)-p)*.351
			if d.length()<119:path.append(pos+d)
		if path.size()>1:draw_polyline(path,mint,5,true)
	if g.events.active>=0 and g.events.items[g.events.active][0]=="country":
		var cp:Vector3=g.events.field[g.events.check]
		var offset:=Vector2(cp.x,cp.z)-p
		draw_line(pos,pos+offset.limit_length(290.)*.351,mint,4)
		draw_circle(pos+offset.limit_length(290.)*.351,6,mint)
	for i in g.events.items.size():
		var v:Vector3=g.events.points[i]
		var d:Vector2=(Vector2(v.x,v.z)-p)*.351
		if d.length()<105:token(pos+d,i,11)
	for a in g.traffic.pool:
		if a.alive:
			var dp:Vector2=(Vector2(a.body.position.x,a.body.position.z)-p)*.351
			if dp.length()<118:draw_circle(pos+dp,3.6,yellow)
	var f:Vector3=-g.car.basis.z
	arrow(pos,Vector2(f.x,f.z).normalized(),12)
	slash(141,601,46,24,mint,6)
	type(167,619,"N",15,dark,bold,1)
	type(169,883,"M   /   КАРТА",14,chalk,bold,1,true)
func token(pos:Vector2,i:int,r:float):
	var e:Array=g.events.items[i]
	var c:=Color(g.events.colors[e[0]])
	draw_circle(pos,r+2,dark)
	draw_circle(pos,r,c)
	type(pos.x,pos.y+r*.45,"+" if e[0]=="collect" else g.events.icons[e[0]],roundi(1.35*r),dark,display,1)
func bigmap():
	rect(-800,-600,3200,2200,Color("081326ef"))
	type(56,86,"АТЛАС",51,chalk,display)
	type(57,124,"48,04 КМ   /   4 РЕГИОНА",20,mint)
	var p0:=map_center-Vector2.ONE*2048.*ms
	rect(p0.x,p0.y,741,741,Color("223e3d"))
	rect(p0.x,p0.y,741,266,Color("344963"))
	rect(p0.x,p0.y+326,257,415,Color("694037"))
	rect(p0.x+570,p0.y,171,741,Color("1b535e"))
	for i in 9:
		rect(p0.x+92.66*i,p0.y,1,741,Color("ffffff16"))
		rect(p0.x,p0.y+92.66*i,741,1,Color("ffffff16"))
	for i in map_points.size():
		var r:PackedVector2Array=map_points[i]
		var t:=Transform2D(0.,Vector2.ONE*ms,0.,map_center)
		draw_polyline(t*r,Color("ffcc8b" if g.net.roads[i].surface>0 else "cedaea"),3.34 if i==0 else 1.94,true)
	if g.events.route.size()>1:
		var nav:=PackedVector2Array()
		for q in g.events.route:
			var v:Vector3=g.net.at(q.x,q.y)
			nav.append(map_center+Vector2(v.x,v.z)*ms)
		draw_polyline(nav,mint,5,true)
	for i in g.events.items.size():
		var v:Vector3=g.events.points[i]
		token(map_center+Vector2(v.x,v.z)*ms,i,13)
	var c=g.car
	arrow(map_center+Vector2(c.position.x,c.position.z)*ms,Vector2(-c.basis.z.x,-c.basis.z.z),12.)
	var point:=map_center+cursor*ms
	draw_arc(point,16,0,TAU,32,chalk,2,true)
	draw_line(point-Vector2(24,0),point+Vector2(24,0),chalk,1)
	draw_line(point-Vector2(0,24),point+Vector2(0,24),chalk,1)
	var i:=0
	for tag in g.events.codes:
		var cy:=184+38*i
		draw_circle(Vector2(76,cy-6),13,Color(g.events.colors[tag]))
		type(76,cy,"+" if tag=="collect" else g.events.icons[tag],16,dark,display,1)
		type(107,cy,g.events.codes[tag],17)
		i+=1
	type(54,557,"РЕКОРДЫ   %d / %d"%[g.events.best.size(),g.events.items.size()],21,mint)
	var near:=nearest_event()
	var e:Array=g.events.items[near]
	type(56,608,e[1],26,chalk,display)
	type(56,643,"Лучший   %.1f"%g.events.best[e[1]] if g.events.best.has(e[1]) else "Ещё не пройдено",19,muted)
	type(56,704,"ЛКМ   или   WASD + Enter    Поставить GPS",17)
	type(56,742,"X    К старту ближайшего события",17)
	type(56,780,"Delete    Убрать маршрут",17)
	type(56,818,"M    Назад",17,mint)
	for j in 4:type(1362,139+j*50,regions[j].to_upper(),18,chalk)
	type(1362,736,"БЕЛЫЙ",16)
	type(1362,760,"Асфальт",16,muted)
	type(1362,801,"ОХРА",16,Color("ffcc8b"))
	type(1362,825,"Грунт и гравий",16,muted)
func nearest_event()->int:
	var best:=INF
	var k:=0
	for i in g.events.points.size():
		var p:Vector3=g.events.points[i]
		var d:=cursor.distance_squared_to(Vector2(p.x,p.z))
		if d<best:best=d;k=i
	return k
func choose_map():
	var p:=Vector3(cursor.x,0,cursor.y)
	var i:=nearest_event()
	var e:Array=g.events.items[i]
	var pt:Vector3=g.events.points[i]
	var to:Vector2i=g.net.near(p)
	if cursor.distance_to(Vector2(pt.x,pt.z))<74:to=Vector2i(e[2],e[3])
	g.events.navigate(to)
	g.open("")
	g.tell("Маршрут построен","GPS   /   %.2f км"%(g.events.way_left*.001))
func garage():
	rect(-800,-700,1401,2300,Color("0a1326f6"))
	rect(601,-700,3,2300,Color("37fdcd75"))
	icon(44,42,40,mint)
	type(141,80,"ГАРАЖ",50,chalk,display)
	type(550,78,"%d CR"%g.events.money,20,yellow,bold,2)
	for j in 4:
		var x:=40+j*135
		rect(x,114,130,44,mint if j==tab else Color("1c2b47"))
		type(x+65,142,modes[j],18,dark if j==tab else chalk,bold,1)
		action(x,114,130,44,["tab",j])
	var d:Dictionary=g.garage[g.current]
	var kit:Dictionary=g.kits[g.current]
	var a:Dictionary=g.car.effective
	var t:Dictionary=g.car.tuning.data
	for i in sizes[tab]:
		var y:int=187+i*58
		var selected:bool=i==row
		var ink:=dark if selected else chalk
		rect(40,y,532,53,mint if selected else Color("17243c"))
		action(40,y,532,53,["row",i])
		if tab==0:
			var item:Dictionary=g.garage[i]
			type(54,y+34,"%02d"%(i+1),17,dark if selected else muted)
			rect(93,y+9,6,35,Color(g.kits[i].paint))
			type(114,y+36,item.title.to_upper(),23,ink,display)
			type(306,y+34,item.drive,16,ink)
			type(385,y+34,str(item.hp)+" л.с.",16,ink)
			type(554,y+34,item.rank,18,ink,bold,2)
		else:
			var label:String
			var value:String
			if tab==1:
				label=["Основной цвет","Покрытие","Диски","Цвет дисков","Полосы"][i]
				value=["#"+str(kit.paint).to_upper(),["Глянец","Матовый","Металлик","Перламутр"][int(kit.finish)],["Заводские","Турбина"][int(kit.rim)],"#"+str(kit.metal).to_upper(),"Да" if kit.band else "Нет"][i]
			elif tab==2:
				label=g.car.parts.data.labels[i]
				value=("Спорт" if kit.up[i]>0 else "Стандарт")+"   %d%%"%roundi(g.car.parts.data.gain[i]*100)
			else:
				label=t.labels[i]
				value=str(snappedf(kit.tune[i],.01))+str(t.units[i])
			type(58,y+34,label,19,ink)
			type(389,y+34,"‹    "+value+"    ›",18,ink,bold,1)
			if tab==1 and i in [0,3]:rect(506,y+10,49,33,Color(kit.paint if i==0 else kit.metal))
	if tab==1:
		for j in palette.size():
			var x:=43+(j%6)*89
			var y:=507+(j/6)*66
			rect(x,y,80,56,Color(palette[j]))
			action(x,y,80,56,["color",j])
		if g.events.bonus:type(44,684,"НАЙДЕНА СЕРИЯ MISTRAL   /   X   Янтарь",18,yellow)
		rect(42,702,528,49,Color("263659"))
		type(59,733,pearl_label(),17,mint)
		action(42,702,528,49,["pearl",0])
	type(41,820,"↑ ↓    Выбор     ← →    Изменить     1 – 4    Вкладки",17,muted)
	type(41,858,"ENTER    Принять      /      TAB    На дорогу",18,mint)
	slash(654,63,417,87,panel)
	type(689,102,d.title.to_upper(),35,chalk,display)
	type(693,132,d.role.to_upper()+"    /    "+d.drive+"    /    "+d.rank,17,mint)
	slash(689,741,831,106,panel)
	var names:=["МОЩНОСТЬ","МАССА","МАКС. СКОРОСТЬ","СЦЕПЛЕНИЕ"]
	var vs:=["%.0f л.с."%a.hp,"%.0f кг"%a.mass,"%.0f км/ч"%a.max,"%.2f μ"%(a.grip*d.mu)]
	var base:=["%.0f"%d.hp,"%.0f"%d.mass,"%.0f"%d.top,"%.2f"%d.mu]
	for j in 4:
		var x:=726+j*202
		type(x,774,names[j],14,muted)
		type(x,810,vs[j],26,chalk,display)
		type(x,833,"Сток   "+base[j],14,mint)
func pearl_label()->String:
	if g.events.pearl:return "ПЕРЛАМУТР    /    ОТКРЫТ"
	if g.events.money<300:return "ПЕРЛАМУТР    /    НУЖНО 300 CR"
	return "E    /    КУПИТЬ ПЕРЛАМУТР    •    300 CR"
func pearl():
	if not g.events.pearl and g.events.money>=300:
		g.events.money-=300
		g.events.pearl=true
	if g.events.pearl:
		g.kits[g.current].finish=3
		g.car.apply_kit()
		g.save_game()
func debug_value(i:int)->String:
	var s:Dictionary=g.climate.settings.data
	if i<15:return "↗"
	if i>=25:return yes(g.car.assist[g.car.assist.keys()[i-25]])
	match i:
		15:return str(g.car.spec.title)
		16:return "%02d:00"%int(g.climate.hour)
		17:return str(s.labels[g.climate.weather])
		18:return "%d%%"%roundi(g.traffic.density*100)
		19:return ["Низкая","Средняя","Высокая"][g.climate.quality]
		20:return yes(g.telemetry)
		21:return yes(g.sound)
		22:return "mph" if g.mph else "км/ч"
		23:return yes(not g.climate.locked)
	return "R"
func yes(v)->String:return "ВКЛ" if v else "ВЫКЛ"
func debug():
	rect(-800,-800,3200,2600,Color("091428eb"))
	type(94,93,"СТЕНД",49,chalk,display)
	type(373,88,"F2    /    УПРАВЛЕНИЕ МИРОМ",20,mint)
	for i in 3:type(102+i*485,160,["БЫСТРЫЙ ПЕРЕЕЗД","ПАРАМЕТРЫ","ПОМОЩНИКИ"][i],20,mint)
	for i in debug_actions.size():
		var col:=0 if i<15 else (1 if i<25 else 2)
		var y:int=181+(i-[0,15,25][col])*40
		var x:=95+col*485
		var chosen:=row==i
		rect(x,y,453,36,mint if chosen else Color("1b2b41"))
		type(x+14,y+25,debug_actions[i],17,dark if chosen else chalk)
		type(x+430,y+25,debug_value(i),17,dark if chosen else mint,bold,2)
		action(x,y,453,36,["debug",i])
	var c=g.car
	type(1070,498,"%d FPS   /   %d км/ч"%[Engine.get_frames_per_second(),c.speed*3.6],27,chalk,display)
	type(1070,545,"XYZ     %.0f    %.0f    %.0f"%[c.position.x,c.position.y,c.position.z],19,muted)
	type(1070,581,"RPM   %d    /    SLIP   %.2f"%[c.rpm,c.slip],19,muted)
	type(1070,618,"Поток   %d    /    Чанки   %d"%[g.traffic.active,g.land.live.size()],19,muted)
	type(1070,655,c.surface_data.data.names[c.surface],20,yellow)
	type(94,852,"↑ ↓   Выбор      ← →   Изменить      Enter   Применить      PgUp / PgDn   Раздел      F2   Закрыть",19)
func pause_panel():
	rect(-800,-800,3200,2600,Color("081324db"))
	type(135,153,"ПАУЗА",58,chalk,display)
	for j in pauses.size():
		var y:=224+j*77
		rect(137,y,475,67,mint if row==j else panel)
		type(166,y+43,pauses[j],23,dark if row==j else chalk)
		action(137,y,475,67,["pause",j])
	type(788,154,"УПРАВЛЕНИЕ",28,mint,display)
	var controls:=["W A S D    /    Стрелки    —    Движение","Пробел    —    Ручной тормоз","R    —    Возврат и ремонт      Z    —    Перемотка","J    —    Коробка      Q / E    —    Передачи","C    —    Камера      ПКМ    —    Осмотр      B    —    Назад","L    —    Свет      H    —    Сигнал      V    —    Звук","Tab    —    Гараж      M    —    Карта      P    —    Фото","F2    —    Стенд      F3    —    Телеметрия","F4    —    Скрыть HUD      F11    —    Полный экран","~    —    Консоль      U    —    км/ч или mph"]
	for j in controls.size():type(788,228+48*j,controls[j],20,chalk,regular)
	type(140,799,"ESC    /    Вернуться к поездке",21,mint)
func handle(ev:InputEvent):
	if g.menu=="map":
		if ev.is_action_pressed("choose"):choose_map()
		if ev.is_action_pressed("resetmap"):g.events.reset_nav()
		if ev.is_action_pressed("quick"):
			var e:Array=g.events.items[nearest_event()]
			g.teleport(Vector2i(e[2],g.net.idx(e[2],e[3]-26)))
			g.open("")
		return
	var v:=int(ev.is_action_pressed("brake"))-int(ev.is_action_pressed("gas"))
	var d:=int(ev.is_action_pressed("right"))-int(ev.is_action_pressed("left"))
	var page:=int(ev.is_action_pressed("next"))-int(ev.is_action_pressed("prev"))
	var enter:=ev.is_action_pressed("choose")
	if g.menu=="pause":
		row=posmod(row+v,pauses.size())
		if enter:pause_action()
	elif g.menu=="garage":
		for i in 4:
			if ev.is_action_pressed(["cars_tab","paint_tab","upgrade_tab","tune_tab"][i]):set_tab(i);return
		if page:set_tab(posmod(tab+page,4));return
		row=posmod(row+v,sizes[tab])
		if tab==0:
			if v or d:
				row=posmod(row+d,10)
				g.swap(row)
			if enter:g.open("")
		elif tab==1 and ev.is_action_pressed("higher"):pearl()
		elif d or enter:adjust(1 if enter else d)
		elif g.events.bonus and ev.is_action_pressed("quick"):
			g.kits[g.current].paint="ff911d";g.kits[g.current].band=true;g.car.apply_kit()
	elif g.menu=="debug":
		if page:row=[0,15,25][posmod((0 if row<15 else (1 if row<25 else 2))+page,3)]
		row=posmod(row+v,debug_actions.size())
		if enter or d:debug_action(1 if enter else d)
func set_tab(idx:int):
	tab=idx
	row=g.current if tab==0 else 0
func adjust(d:int):
	var k:Dictionary=g.kits[g.current]
	if tab==1:
		match row:
			0,3:
				var name0:="paint" if row==0 else "metal"
				k[name0]=palette[posmod(palette.find(k[name0])+d,palette.size())]
			1:k.finish=posmod(int(k.finish)+d,4 if g.events.pearl else 3)
			2:k.rim=1-int(k.rim)
			4:k.band=not k.band
	if tab==2:k.up[row]=1-int(k.up[row])
	if tab==3:
		var t:Dictionary=g.car.tuning.data
		k.tune[row]=clampf(k.tune[row]+t.steps[row]*d,t.low[row],t.high[row])
	g.car.apply_kit()
func pause_action():
	if row==5:g.shutdown()
	else:g.open(["","garage","map","debug","photo"][row])
func debug_action(d:int):
	if row<15:
		var a:Array=g.net.poi.values()[row]
		g.teleport(Vector2i(a[0],a[1]))
		g.open("")
	elif row>=25:
		var name0:String=g.car.assist.keys()[row-25]
		g.car.assist[name0]=not g.car.assist[name0]
	else:
		match row:
			15:g.swap(posmod(g.current+d,10))
			16:g.climate.hour=posmod(int(g.climate.hour)+d,24)
			17:g.climate.weather=posmod(g.climate.weather+d,5)
			18:g.traffic.density=posmod(roundi(g.traffic.density*10)+d,11)*.1;g.traffic.clear()
			19:g.climate.set_quality(posmod(g.climate.quality+d,3))
			20:g.telemetry=not g.telemetry
			21:g.sound=not g.sound
			22:g.mph=not g.mph
			23:g.climate.locked=not g.climate.locked
			24:g.teleport(g.pair);g.open("")
func click(pos:Vector2):
	var p:Vector2=(pos-origin)/ui_scale
	if g.menu=="map" and Rect2(map_center-Vector2(371,371),Vector2(742,742)).has_point(p):
		cursor=(p-map_center)/ms
		choose_map()
		return
	for r in zones:
		if r[0].has_point(p):
			var i:int=r[1][1]
			match r[1][0]:
				"tab":set_tab(i)
				"row":
					row=i
					if tab==0:g.swap(i)
					else:adjust(-1 if p.x<350 else 1)
				"pearl":pearl()
				"color":
					g.kits[g.current]["metal" if row==3 else "paint"]=palette[i]
					g.car.apply_kit()
				"pause":row=i;pause_action()
				"debug":row=i;debug_action(1 if fmod(p.x-95,485)>140 else -1)
			return
