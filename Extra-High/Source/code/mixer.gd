extends Node
# All sample banks are synthesized locally, period aligned to a one second seam.
const RATE=22050
var bank={}
var last_gear:=1
var last_load:=0.
var last_hit:=0.
var last_air:=0.
var prev_flash:=0.
var wind:=0.
var enabled:=true
var rng=RandomNumberGenerator.new()
func _ready():
	rng.seed=331
	for n in ["motor","pipe","air","road","tires","tone","horn","birds","ocean","pop","impact","crunch","gear","thunder","ding"]:
		var looped=n not in ["pop","impact","crunch","gear","thunder","ding"]
		var stream=AudioStreamWAV.new()
		stream.mix_rate=RATE
		stream.format=AudioStreamWAV.FORMAT_16_BITS
		var bytes=PackedByteArray()
		bytes.resize(RATE*2)
		var noise=0.
		var low=0.
		for i in RATE:
			var t=float(i)/RATE
			var k=TAU*t
			var white=rng.randf_range(-1.,1.)
			noise=noise*.877+white*.123
			low=low*.974+white*.026
			var sample=0.
			match n:
				"motor":sample=.4*sin(k*56+.45*sin(k*28))+.22*sin(k*112)+.12*sin(k*168)+.086*sin(k*280)+noise*.16
				"pipe":sample=.42*tanh(sin(k*56+sin(k*112))+.69*sin(k*84)+.42*sin(k*224))+noise*.43
				"air":sample=low*2.1+noise*.54
				"road":sample=noise*(.66+.28*sin(k*18))+.13*white
				"tires":sample=noise*.74+.19*sin(k*633+7*sin(k*23))+.12*sin(k*812+2*sin(k*45))+.075*white
				"tone":sample=.26*sin(k*826)+.12*sin(k*1660)+noise*.27
				"horn":sample=.23*sin(392*k)+.25*sin(494*k)+.09*sin(784*k)+.085*sin(988*k)
				"birds":sample=sin(k*1708+38*sin(k*8))*pow(maxf(0,sin(k*2)),9)*.33
				"ocean":sample=(.53+.32*sin(k))*noise+low*.91
				"pop":sample=(white*.26+.58*noise+.16*sin(k*(990-599*t)))*exp(-t*7.)
				"impact":sample=(.36*white+noise+sin(k*62)*.66)*exp(-t*11)
				"crunch":sample=(.42*white+.31*sin(k*(51.-19.*t))+.31*noise)*exp(-5.*t)+(.22*sin(k*1732)+.28*white)*exp(-absf(t-.095)*12.)+.19*noise*pow(absf(sin(t*23.)),8)*exp(-3.*t)
				"gear":sample=(.73*sin(k*91)+.45*noise)*exp(-t*28)
				"thunder":sample=(low*4+.32*sin(k*42))*exp(-t*2.4)
				"ding":sample=(.28*sin(k*880)+.28*sin(k*1320)+.16*sin(k*1760))*exp(-t*6.7)
			bytes.encode_s16(i*2,clampi(int(sample*29500),-32767,32767))
		stream.data=bytes
		if looped:
			stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
			stream.loop_end=RATE
		var player=AudioStreamPlayer.new()
		player.stream=stream
		add_child(player)
		bank[n]=player
		player.volume_db=-80 if looped else -10
		if looped and DisplayServer.get_name()!="headless":player.play()
func level(key:String,v:float,pitch:float):
	bank[key].volume_db=linear_to_db(maxf(.0001,v))
	bank[key].pitch_scale=clampf(pitch,.25,6.25)
func fx(key:String,v:=.45,pitch:=1.):
	level(key,v,pitch)
	if DisplayServer.get_name()!="headless":bank[key].play()
func update(dt:float,game):
	var car=game.car
	var day=game.day
	var v=minf(1,car.speed_kph/248)
	var drive=car.drive_load
	var p=car.rpm/2040*car.spec.tone
	var dirt=car.surface in [2,3,4,5]
	var q=game.road.region(car.xyz)
	AudioServer.set_bus_volume_db(0,-80 if not enabled else (-15 if car.locked else -3))
	level("motor",0. if car.wreck.dead else .26+drive*.25+v*.1,p)
	level("pipe",0. if car.wreck.dead else .094+.31*drive,p*(.77+car.spec.cyl*.042))
	level("air",v*v*.42+day.wet*.48,.73+v*.87)
	level("road",v*(.38 if dirt else .14)+day.wet*.3,[1.,1.26,.68,.85,.48,.38,1.5][car.surface]*(.85+v))
	level("tires",minf(1,car.slip*2.34+(.5 if car.hand else 0)+car.wheelspin*.39)*minf(1,v*5.)*(.24 if dirt else .42),.65+v*.62)
	level("tone",drive*.085*v,p*.72)
	level("horn",.44 if Input.is_action_pressed("horn") else (.23 if game.traffic.horn>2.29 else .0),.92 if game.traffic.horn>2.29 else 1.12)
	level("birds",.079 if q in [0,3] and not day.night and fmod(day.time,7.1)<1.32 else .0,1.21 if q==0 else .79)
	level("ocean",.18 if q==3 else .067,[1.,.48,.67,.87][q])
	if car.gear!=last_gear:fx("gear")
	if drive<.21 and last_load>.79 and p>1.9:fx("pop",.34,p*.51)
	if car.impact>last_hit+.11:
		fx("impact",car.impact*.74,.78+car.impact*.35)
		if car.wreck.flash>3.1:fx("crunch",car.impact*.64,1.24-.42*car.impact)
	if day.storm>prev_flash:fx("thunder")
	last_gear=car.gear
	last_hit=car.impact
	last_load=drive
	prev_flash=day.storm
func _exit_tree():
	for p in bank.values():
		p.stop()
		p.stream=null
	bank.clear()
