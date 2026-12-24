class_name TestMenu
extends RefCounted
const TEST:=["ЛОКАЦИИ","МАШИНЫ","МИР","ПОМОЩЬ","ПРИБОРЫ","СИСТЕМА"]
const PREFS:=["СИСТЕМА","ПОМОЩЬ","ПРИБОРЫ","МИР"]
const HELP:=["ЕЗДА","ГЕЙМПАД","МЕНЮ","ЗАЕЗДЫ"]
const ORDER:=[5,3,4,2]
const QUALITY:=["Лёгкая","Высокая","Ультра"]
const GUIDE:=[
	[["W  /  S","Газ и тормоз. На автомате удерживайте S после остановки для заднего хода."],["A  /  D","Поворот руля. Можно использовать стрелки."],["Пробел","Ручник. Для дрифта проще отключить стабилизацию и контроль тяги."],["Q  /  E","Вниз и вверх на механике. Задняя передача доступна при остановке."],["C  /  V","Смена камеры и взгляд назад."],["ПКМ","Осмотреться. Можно использовать J, K, I и запятую."],["L  /  H","Автоматический или ручной свет. Удерживайте H для сигнала."],["Z","Удерживайте для перемотки до 12 секунд. Активный заезд прервётся."],["F  /  R","Ремонт на месте или возврат на дорогу с ремонтом."] ],
	[["RT  /  LT","Газ и тормоз. При остановке автомат включает задний ход."],["Стики","Левый управляет рулём, правый — взглядом. Нажатия включают гудок и вид назад."],["A  /  B  /  X","Ручник, передача вверх и передача вниз."],["Y  /  LB","Возврат на дорогу и перемотка."],["RB  /  VIEW","Смена камеры и гараж."],["Крестовина","Вверх — ремонт, вниз — тесты, вправо — карта, влево — фары."],["MENU","Пауза и параметры. В меню крестовина выбирает, A принимает, B возвращает."],["LB  /  RB","В меню меняют вкладки. На карте Y переносит к выбранной точке."],["Фото","Стики для движения и обзора. Бамперы меняют высоту, A делает снимок."] ],
	[["Tab  /  F1","Машины и мастерская. Перетаскивайте машину мышью, колесо меняет масштаб."],["Q  /  E","Переключить вкладку. Стрелки меняют строку и значение."],["Enter","Выбрать машину или подтвердить действие. X сбрасывает её настройку."],["M","Карта. Выберите испытание или щёлкните по дороге для GPS."],["P  /  F12","Фоторежим и сохранение снимка. В кадр интерфейс не попадёт."],["~  /  F10","Консоль. Введите help для списка команд, places для списка мест."],["F2  /  F3","Тестовое меню и счётчик частоты кадров."],["F4  /  U  /  N","Скрыть интерфейс, сменить км/ч на mph, включить музыку."],["Esc  /  F5  /  F11","Пауза, быстрое сохранение и полноэкранный режим."] ],
	[["Радар","Пересеките линию между яркими флагами в любом направлении."],["Средняя скорость","Пройдите все ворота подряд. Результат равен длине зоны, делённой на время."],["Дрифт","Держите занос на скорости от 32 км/ч. Непрерывный занос повышает множитель."],["Прыжок","Разгонитесь перед трамплином. Результат зачтётся при посадке на колёса."],["Гонка","Следите за флагами и обгоняйте призраков. Они не сталкиваются с игроком."],["На время","Кольцо ветров. Длина 21,14 км. Отсчёт начинается между стартовыми флагами."],["Жетоны и фото","Собирайте знаки у обочин. На панорамах нажмите P и сделайте снимок."],["CR","Кредиты открывают особую окраску. Ищите забытый родстер в горах."],["Backspace  /  T","Отмена заезда. После финиша, прыжка или отмены нажмите T для повтора."] ]
]
var h: Sheet
var host: Linefall
var poi: Array
var names: Array
var mode:=0
var list: Array=[]
var last_density:=.626

func install(ui: Sheet) -> void:
	h=ui
	host=h.host
	poi=RoadAtlas.POI.keys()
	names=h.user.assists.keys()

func show() -> void:
	tab(0)

func tab(n: int) -> void:
	var size:=HELP.size() if h.mode=="help" else (TEST.size() if h.mode=="debug" else PREFS.size())
	h.page=posmod(n,size)
	mode=ORDER[h.page] if h.mode=="settings" else h.page
	h.cursor=host.driver.index if mode==1 and h.mode!="help" else 0
	update()

func update() -> void:
	var p:=h.user.prefs
	var d:=host.driver
	var w:=host.weather
	list.clear()
	if h.mode=="help":
		list=GUIDE[h.page].duplicate()
		return
	match mode:
		0:
			for key in poi:list.append([RoadAtlas.POI[key][0],key])
		1:
			for c in Catalog.cars:list.append([c.model+"    /    "+c.family,c.rank+"    "+c.drive])
		2:
			list=[["Часы",w.clock_text()],["Смена дня и ночи",h.bool_text(w.cycle)],["Погода",w.preset.title],["Смена погоды",h.bool_text(w.weather_auto)],["Трафик",h.bool_text(host.traffic.density>.001)],["Плотность","%d%%"%roundi(host.traffic.density*100.)],["Фары",["Авто","Вкл","Выкл"][d.lights_mode]],["Камера",FollowCam.LABELS[h.cam.mode]]]
		3:
			for k: String in names:
				var label:=h.bool_text(h.user.assists[k])
				if k=="auto":label="Автомат" if h.user.assists[k] else "Механика"
				list.append([Sheet.ASSIST_NAMES[k],label])
		4:
			list=[["Частота кадров",h.bool_text(p.show_fps)],["Телеметрия и XYZ",h.bool_text(p.telemetry)],["Спидометр",h.bool_text(p.speed)],["Единицы","mph" if p.imperial else "км/ч"],["Тряска камеры",h.bool_text(p.shake)],["Ремонт на месте","F"],["Вернуть на колёса","R"],["Замедление при аварии",h.bool_text(p.slow_crash)]]
		5:
			list=[["Графика",QUALITY[w.quality]],["Разрешение 3D","%d%%"%roundi(p.scale*100.)],["Полный экран",h.bool_text(p.fullscreen)],["Общая громкость","%d%%"%roundi(p.volume*100.)],["Радио SIGNAL 93.6",h.bool_text(p.music)],["Линия маршрута",h.bool_text(h.user.assists.line)],["Сохранить профиль","F5"]]

func select(n: int) -> void:
	h.cursor=posmod(n,list.size())

func adjust(dir: int) -> void:
	if h.mode=="help":
		tab(h.page+dir)
		return
	var i:=h.cursor
	var w:=host.weather
	var d:=host.driver
	var p:=h.user.prefs
	match mode:
		0:select(i+8*dir)
		1:select(i+dir)
		2:
			match i:
				0:w.set_hour(w.hour+dir*.5)
				1:w.cycle=not w.cycle
				2:
					w.change_weather(posmod(w.weather_id+dir,5),true)
					w.till_front=210.
				3:w.weather_auto=not w.weather_auto
				4:
					if host.traffic.density>.001:
						last_density=host.traffic.density
						host.traffic.set_density(.0)
					else:
						host.traffic.set_density(last_density)
						host.traffic.seed_around()
				5:host.traffic.set_density(snappedf(host.traffic.density+dir*.05,.05))
				6:
					d.lights_mode=posmod(d.lights_mode+dir,3)
					p.lights=d.lights_mode
					d.shell.lights(w.dark if d.lights_mode==0 else d.lights_mode==1,false,false)
				7:
					h.cam.mode=posmod(h.cam.mode+dir,4)
					h.cam.recenter()
		3:
			var id: String=names[i]
			h.user.assists[id]=not h.user.assists[id]
		4:
			match i:
				0:p.show_fps=not p.show_fps
				1:p.telemetry=not p.telemetry
				2:p.speed=not p.speed
				3:p.imperial=not p.imperial
				4:
					p.shake=not p.shake
					h.cam.shake_enabled=p.shake
				5,6:confirm()
				7:p.slow_crash=not p.slow_crash
		5:
			match i:
				0:w.set_quality(posmod(w.quality+dir,3))
				1:host.set_render_scale(clampf(snappedf(p.scale+dir*.05,.05),.6,1.))
				2:host.set_fullscreen(not p.fullscreen)
				3:host.set_volume(snappedf(p.volume+dir*.05,.05))
				4:p.music=not p.music
				5:h.user.assists.line=not h.user.assists.line
				6:confirm()
	update()

func confirm() -> void:
	if h.mode=="help":
		tab(h.page+1)
		return
	var i:=h.cursor
	if mode==0:
		host.jump_to(poi[i])
		h.call("change","drive")
	elif mode==1:
		host.select_car(i)
		h.call("change","drive")
	elif mode==4 and i in [5,6]:
		if i==5:host.repair()
		else:host.reset_car()
		h.call("change","drive")
	elif mode==5 and i==6:
		h.hint("Профиль сохранён" if host.save_game() else "Сохранение недоступно")
	else:adjust(1)

func draw() -> void:
	if h.mode=="help":
		draw_help()
		return
	var wide:=mode==0
	var w:=1182. if wide else 724.
	h.backdrop(Color("030c1640"))
	h.fill(-h.margin.x/h.unit,-h.margin.y/h.unit,w+h.margin.x/h.unit,900.+h.margin.y*2./h.unit,Color("041423eb"))
	h.header("ТЕСТОВОЕ МЕНЮ" if h.mode=="debug" else "ПАРАМЕТРЫ","СВОБОДНАЯ ЕЗДА")
	h.tab_strip(TEST if h.mode=="debug" else PREFS,49,184,1080. if wide else 626.,h.page)
	for j in list.size():
		if wide:
			var x:=50+floori(j/8.)*362
			var y:=252+(j%8)*61
			var chosen: bool=h.cursor==j
			var over:=h.hot(Rect2(x,y,354.,56.),"option",j)
			h.cut(x,y,354.,56.,Sheet.LIME if chosen else (Color("2d4857") if over else Color("172f40ed")))
			h.txt(x+16,y+27,list[j][0],20,Sheet.INK if chosen else Sheet.FG,Sheet.BOLD,221)
			h.txt(x+227,y+27,list[j][1],16,Sheet.INK if chosen else Sheet.ICE,Sheet.BLACK,111,Sheet.RIGHT)
		else:
			h.option(50,253+j*51,624,j,list[j][0],list[j][1],51.)
	if h.mode=="debug":
		h.call("telemetry",host.driver)
	if mode==0:
		h.txt(51,785,"Enter   /   Переместиться сразу.   Команда в консоли    tp "+list[h.cursor][1],17,Sheet.PALE,Sheet.BOLD,901)
	elif mode==2:
		h.txt(51,688,"В горах дождь переходит в снег. В каньоне возможна пыль.",17,Sheet.PALE,Sheet.BOLD,622)
		h.txt(51,723,"%s     /     Множитель сцепления     × %.2f"%[host.weather.local_title(),host.weather.local_grip()],17,Sheet.AQUA,Sheet.BOLD,622)
	elif mode==3:
		h.txt(53,610,"Рекомендуется для дрифта",19,Sheet.LIME,Sheet.BLACK,600)
		h.txt(53,647,"Отключите ESC и TCS, оставьте помощь рулём.",17,Sheet.PALE,Sheet.BOLD,600)
		h.txt(53,682,"На механике передачи меняются клавишами Q и E.",17,Sheet.PALE,Sheet.BOLD,600)
	elif mode==4 or mode==5:
		var renderer:=RenderingServer.get_current_rendering_method().to_upper()
		var dims:=DisplayServer.window_get_size()
		h.txt(51,679,"%s    ·    %d × %d    ·    %s"%[renderer,dims.x,dims.y,h.fps_text],19,Sheet.AQUA,Sheet.BLACK,622)
		h.txt(51,713,h.ms_text,18,Sheet.PALE,Sheet.BOLD,622)
		h.txt(51,759,"Для слабого ПК выберите лёгкую графику и масштаб 75%.",17,Sheet.PALE,Sheet.BOLD,622)
	h.footer([["↑ ↓","Выбор"],["← →","Изменить"],["Q E","Вкладки"],["ENTER","Применить","confirm"],["ESC","Назад","back"]])

func draw_help() -> void:
	h.backdrop(Color("061522ef"))
	h.header("УПРАВЛЕНИЕ","СПРАВОЧНИК")
	h.tab_strip(HELP,51,187,1357,h.page)
	for i in list.size():
		var y:=261+i*58.
		h.cut(52,y,282,52,Sheet.LIME if h.cursor==i else Sheet.PANEL,11.)
		h.txt(68,y+25,list[i][0],20,Sheet.INK if h.cursor==i else Sheet.ICE,Sheet.BLACK,247)
		h.txt(371,y+25,list[i][1],20,Sheet.FG,Sheet.BOLD,1158)
		h.fill(363,y+53,1175,1,Sheet.HAZE)
	h.footer([["Q E","Вкладки"],["ENTER","Дальше","confirm"],["ESC","Назад","back"]])

