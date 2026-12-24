extends RefCounted
const INK=Color("111c2b")
const FOG=Color("b6c5d8")
const SUN=Color("ffca45")
const MINT=Color("56f1d1")
const HOT=Color("ff623d")
const WHITE=Color("fffdf6")
const SHADE=Color(.025,.054,.107,.91)
func menu(ui,r):
	var w=ui.size.x
	var c=w*.5
	var title=r.TRACKS[r.selected]
	ui.rect(0,0,w,ui.size.y,Color(.022,.042,.086,.884))
	ui.text("DAYBREAK    /    COSTA ALBA",c-663,97,20,SUN,1)
	ui.text("ГОНКИ",c-669,175,70,WHITE,2)
	ui.text("5 СОПЕРНИКОВ   /   "+r.p.spec.title.to_upper(),c+648,151,23,MINT,1,1)
	for j in r.TRACKS.size():
		var track=r.TRACKS[j]
		var y=220+j*80
		var color=INK if j==r.selected else WHITE
		ui.block(c-668,y,632,70,SUN if j==r.selected else Color("1c2a3d"),13)
		ui.text("0%d"%(j+1),c-633,y+44,20,color,1)
		ui.text(track[0],c-570,y+45,28,color,2)
		ui.text("%.2f км"%(track[3]*track[4]*.002),c-54,y+44,21,color,1,1)
	ui.block(c-668,650,632,65,Color("293c54"))
	ui.text("Сложность",c-629,692,24,WHITE,1)
	ui.text("‹    "+r.LEVELS[r.level]+"    ›",c-62,692,26,MINT,1,1)
	ui.rect(c+14,220,632,495,Color("142437"))
	ui.rect(c+14,220,632,4,MINT)
	ui.text(title[1],c+48,273,24,MINT,1)
	ui.text("%d %s    /    %d %s"%[title[4],"круга" if title[4]>1 else "заезд",title[4]*title[5],"точки" if title[5]==4 or title[4]*title[5]==44 else "точек"],c+609,272,19,FOG,1,1)
	var road=PackedVector2Array()
	var bounds=Rect2(r.w.flat(r.w.road[title[2]]),Vector2.ZERO)
	for j in range(0,title[3]+1,3):
		var v=r.w.flat(r.w.road[r.w.advance(title[2],j)])
		bounds=bounds.expand(v)
		road.append(v)
	road.append(r.w.flat(r.w.road[r.w.advance(title[2],title[3])]))
	var zoom=minf(501./maxf(1.,bounds.size.x),230./maxf(1.,bounds.size.y))
	for j in road.size():road[j]=Vector2(c+330,441)+(road[j]-bounds.get_center())*zoom
	ui.draw_polyline(road,Color("0b1321"),16,true)
	ui.draw_polyline(road,WHITE,6,true)
	for j in range(1,title[5]):
		ui.draw_circle(road[int(float(j)*road.size()/title[5])],5,MINT)
	ui.draw_circle(road[0],11,MINT)
	ui.draw_circle(road[-1],8,HOT)
	ui.line(c+48,601,c+610,601,Color("36516a"))
	ui.text("Личное время",c+48,648,20,FOG)
	ui.text(r.label_time(r.best_time()) if r.best_time()>0 else "—",c+609,648,22,WHITE,1,1)
	ui.text("Лучшее место",c+48,684,20,FOG)
	ui.text(str(r.g.best.get(r.key_for_record()+"_rank","—")),c+609,684,22,WHITE,1,1)
	ui.text("↑ ↓   Трасса       ← →   Сложность       Esc   Назад",c-656,804,21,WHITE,1)
	ui.block(c+230,750,404,80,MINT,14)
	ui.text("ENTER    НА СТАРТ",c+435,802,26,INK,2,.5)
func results(ui,r):
	var c=ui.size.x*.5
	ui.rect(0,0,ui.size.x,ui.size.y,Color(.022,.042,.086,.869))
	var pos=r.position_in_race
	ui.text(r.TRACKS[r.selected][0].to_upper()+"    /    "+r.LEVELS[r.level].to_upper(),c-499,107,20,MINT,1)
	ui.text("ПОБЕДА!" if pos==1 else "%d-е МЕСТО"%pos,c-506,191,64,SUN,2)
	ui.text(r.label_time(r.elapsed),c+493,178,46,WHITE,2,1)
	ui.text("ЛИЧНЫЙ РЕКОРД" if r.record_set else "ЛУЧШЕЕ    "+r.label_time(r.best_time()),c+493,216,19,MINT,1,1)
	ui.text("МЕСТО        ПИЛОТ",c-479,274,16,FOG,1)
	ui.text("АВТОМОБИЛЬ",c-40,274,16,FOG,1)
	ui.text("НА ФИНИШЕ ИГРОКА",c+472,274,16,FOG,1,1)
	for i in 6:
		var y=294+i*65
		var row=r.standings[i]
		var color=INK if i+1==pos else WHITE
		ui.block(c-505,y,996,57,SUN if i+1==pos else Color("1c2b3f"))
		ui.text(str(i+1),c-454,y+38,25,color,2,.5)
		ui.text(row[0],c-373,y+38,25,color,1)
		ui.draw_circle(Vector2(c-27,y+29),10,row[2])
		ui.text(row[1],c,y+38,25,color,2)
		ui.text(row[3],c+465,y+38,22,color,1,1)
	ui.text("Enter    Ещё раз           G    Другой заезд           Esc    Свободная езда",c,773,22,MINT,1,.5)
func minimap(ui,r,c,a,k):
	var route=PackedVector2Array()
	for i in range(maxi(0,int(r.progress)-6),mini(r.finish+1,int(r.progress)+185),3):
		var rel=r.flat_at(i)-r.p.p
		if rel.length()*k>106:break
		route.append(c+rel.rotated(a)*k)
	if route.size()>=2:ui.draw_polyline(route,MINT,6,true)
	for b in r.opponents:
		if b.time>0:continue
		var d=b.node.p-r.p.p
		if d.length()*k<105:
			var center=c+d.rotated(a)*k
			ui.draw_circle(center,6,INK)
			ui.draw_circle(center,4,b.color)
func hud(ui,r):
	var c=ui.size.x*.5
	var right=ui.size.x-49
	var rpos=r.position_in_race
	ui.block(39,38,327,86,SHADE,17)
	ui.block(39,38,90,86,SUN,17)
	ui.text(str(rpos),88,104,60,INK,2,.5)
	ui.text("/ 6",151,78,24,WHITE,1)
	ui.text("МЕСТО",203,78,17,FOG,1)
	ui.text(r.TRACKS[r.selected][0].to_upper(),148,106,17,MINT,1)
	ui.block(right-320,38,308,86,SHADE,17)
	ui.text(r.label_time(r.elapsed),right-28,83,35,WHITE,2,1)
	ui.text("ТОЧКИ    %d / %d"%[r.checked,r.gates.size()],right-28,109,16,MINT,1,1)
	var ratio=clampf(r.progress/r.finish,0,1)
	ui.block(c-252,44,496,52,SHADE)
	ui.text("КРУГ  %d / 2"%(1+int(r.progress>=r.lap_length)) if r.finish>r.lap_length else "ДО ФИНИША",c-222,77,16,FOG,1)
	ui.text("%.2f км"%((r.finish-r.progress)*.002),c+212,78,22,WHITE,2,1)
	ui.rect(c-248,97,488,6,INK)
	ui.rect(c-248,97,488*ratio,6,MINT)
	var m=r.gates[r.checked]
	var point=r.w.road[r.point(m)]+Vector3.UP*5.45
	var screen=ui.get_viewport_rect().size
	if not r.g.cam.is_position_behind(point):
		var center=r.g.cam.unproject_position(point)*ui.size/screen
		if center.y>191 and center.x>100 and center.x<ui.size.x-100:
			ui.block(center.x-72,center.y-43,135,36,SHADE,8)
			ui.text("ФИНИШ" if m==r.finish else "%d м"%maxi(0,roundi((m-r.progress)*2)),center.x,center.y-17,20,MINT,1,.5)
			for side in [-1,1]:ui.line(center.x,center.y+14,center.x+18*side,center.y,MINT,6)
	var labels=[]
	var nearby=r.opponents.duplicate()
	nearby.sort_custom(func(a,b):return a.node.p.distance_squared_to(r.p.p)<b.node.p.distance_squared_to(r.p.p))
	for b in nearby:
		if b.time>0 or b.node.p.distance_to(r.p.p)>42:continue
		var above=b.node.position+Vector3.UP*(b.node.spec.roof+.36)
		if r.g.cam.is_position_behind(above):continue
		var place=ui.size*r.g.cam.unproject_position(above)/screen
		if place.y<160 or place.y>ui.size.y-170 or place.x<60 or place.x>ui.size.x-60:continue
		var area=Rect2(place-Vector2(58,28),Vector2(117,31))
		if labels.any(func(q):return area.intersects(q)):continue
		labels.append(area)
		var rank=1+int(r.progress>b.s)
		for other in r.opponents:
			if other.s>b.s:rank+=1
		ui.block(place.x-56,place.y-26,106,25,SHADE,5)
		ui.block(place.x-56,place.y-26,23,25,b.color,5)
		ui.text(rank,place.x-42,place.y-8,15,INK,1,.5)
		ui.text(b.name,place.x+11,place.y-8,15,WHITE,1,.5)
	if r.remaining>0:
		var n=ceili(r.remaining)
		ui.block(c-94,157,168,117,SHADE,16)
		ui.text(n,c-4,241,76,WHITE,2,.5)
		for i in 3:ui.draw_circle(Vector2(c+(i-1)*30,258),7,HOT if i<=3-n else Color("46506a"))
	elif r.notice_time>0 or r.wrong_way or r.far_time>.25:
		var s="РАЗВЕРНИТЕСЬ" if r.wrong_way else ("ВЕРНИТЕСЬ НА ТРАССУ" if r.far_time>.25 else r.notice)
		ui.block(c-202,141,393,51,SUN if r.wrong_way or r.far_time>.25 else MINT)
		ui.text(s,c,176,24,INK,2,.5)
	ui.minimap(r.p)
	if r.g.show_speed:ui.gauge(r.p)
	ui.block(c-253,ui.size.y-75,496,43,SHADE,9)
	ui.text("R   На трассу       C   Камера       Esc   Пауза и выход",c,ui.size.y-47,16,WHITE,1,.5)
func paused(ui):
	var c=ui.size.x*.5
	ui.rect(0,0,ui.size.x,ui.size.y,Color(.025,.05,.1,.79))
	ui.text("ГОНКА ПРИОСТАНОВЛЕНА",c,342,48,WHITE,2,.5)
	ui.text("Esc    Продолжить         Enter    Заново         G    Выйти из гонки",c,483,24,SUN,1,.5)
