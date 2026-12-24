extends RefCounted
const DATA={170:"Радар",415:"Спринт",810:"Финиш",1600:"Кольцо",2180:"Радар",3750:"Дрифт",5390:"Финиш",7000:"Радар",7250:"Средняя скорость",7660:"Финиш",8210:"Радар",9250:"Ралли",10000:"Финиш",10920:"Радар",11750:"Радар"}
const ENDS={415:810,3750:5390,7250:7660,9250:10000}
var game
var active=-1
var elapsed=0.
var progress=0.
var points=0.
var last=-1
var prev=-1
var upcoming=170
var meters=0
var lap=false
var lap_time=0.
var lap_road=0.
var checked=0
var checkpoints=[]
func next_checkpoint():
	if active<0 or checkpoints.size()<=checked:return -1
	return checkpoints[checked]
func cancel():
	active=-1
	last=-1
	prev=-1
	lap=false
func record(k,label,value,unit,lower=false):
	var old=game.best.get(str(k),-1.)
	var changed=old<0 or (value<old if lower else value>old)
	if changed:game.best[str(k)]=value
	game.notify("%s   %.1f %s    •    %s"%[label,value,unit,"НОВЫЙ РЕКОРД" if changed else "РЕКОРД %.1f"%old])
func tick(dt):
	var p=game.player
	var w=game.world
	if p.landing>6.:
		record("air","Прыжок",p.landing,"м")
		p.landing=0
	var nearest=INF
	var gate=-1
	for j in DATA:
		var d=p.p.distance_to(w.flat(w.road[j]))
		if d<nearest and (w.flat(w.road[j])-p.p).dot(p.forward())>0:
			upcoming=j
			nearest=d
		if d<7 and absf((p.p-w.flat(w.road[j])).dot(w.tangent(j)))<2.:gate=j
	meters=roundi(nearest) if nearest<INF else 0
	if active>=0 or lap:
		if lap:
			lap_time+=dt
			if abs(p.n-prev)<12:lap_road+=p.n-prev
		if active>=0:
			elapsed+=dt
			if abs(p.n-prev)<12:progress+=p.n-prev
			var check=next_checkpoint()
			if check>=0 and p.p.distance_to(w.flat(w.road[check]))<9.:
				checked+=1
				game.notify("Контрольная точка   %d / %d"%[checked,checkpoints.size()])
		if active==3750 and p.slip>.126 and absf(p.speed)>7:points+=p.slip*absf(p.speed)*dt*26.
		if p.surface>1 and w.distance[w.grid(p.p)]>55:
			active=-1
			lap=false
			game.notify("Заезд прерван")
	prev=p.n
	if gate==-1:
		if last>=0 and p.p.distance_to(w.flat(w.road[last]))>17:last=-1
		return
	if last==gate:return
	last=gate
	if DATA[gate]=="Радар":
		record(gate,"Радар",absf(p.speed)*3.6,"км/ч")
	if gate==1600:
		if lap and lap_road>11800:
			record(gate,"Кольцо",lap_time,"с",true)
			lap=false
		else:
			lap=true
			lap_time=0.
			lap_road=0.
			game.notify("Большое кольцо   •   24,2 км")
	if ENDS.has(gate) and p.vel.dot(w.tangent(gate))>0:
		active=gate
		checked=0
		checkpoints=[]
		if gate==415:checkpoints=[505,605,710]
		if gate==9250:checkpoints=[9410,9590,9780,9900]
		points=0.
		elapsed=0.
		progress=0.
		game.notify(DATA[gate]+"   •   СТАРТ")
	elif active>=0 and gate==ENDS[active]:
		if progress>.91*(gate-active) and checked==checkpoints.size():
			if active==3750:record(active,"Дрифт",points,"очк.")
			elif active==7250:record(active,"Средняя скорость",7.2*progress/elapsed,"км/ч")
			else:record(active,DATA[active],elapsed,"с",true)
		else:game.notify("Пропущена часть трассы")
		active=-1
