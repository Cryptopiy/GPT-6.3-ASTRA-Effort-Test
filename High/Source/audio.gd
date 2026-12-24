extends AudioStreamPlayer
var phase=0.
var clock=0.
var rng=RandomNumberGenerator.new()
var playback
var noise=0.
var freq=40.
var shift=0.
var old=1
func start():
	stream=AudioStreamGenerator.new()
	stream.mix_rate=24000
	stream.buffer_length=.115
	play()
	playback=get_stream_playback()
func tick(g):
	if playback==null:return
	var p=g.player
	var v=absf(p.speed)
	var horn=Input.is_action_pressed("horn") or g.traffic.honk>0
	if old!=p.gear:shift=1.
	old=p.gear
	var target=p.rpm/120.*p.spec.cylinders
	var howl=clampf(p.slip*2.1+p.drift,0,1)*minf(v/14.,1.)
	var wind=minf(v/65.,1.)
	var gain=.1 if g.mode!="" else .79
	var rival_level=0.
	var rival_pitch=0.
	if g.race.active and g.mode=="":
		for b in g.race.opponents:
			var k=maxf(0.,1.-b.node.p.distance_to(p.p)/28.)
			if b.time==0 and k>rival_level:
				rival_level=k
				rival_pitch=65.+fmod(b.v*8.,156.)
	var count=playback.get_frames_available()
	var data=PackedVector2Array()
	data.resize(count)
	for i in count:
		clock+=TAU/24000.
		shift=maxf(shift-.00041,0.)
		freq=lerpf(freq,target,.002)
		phase=fposmod(phase+TAU*freq/24000.,TAU*8.)
		var hiss=rng.randf_range(-1,1)
		noise=lerpf(noise,hiss,.099)
		var engine=sin(phase)+.52*sin(phase*2.+.43*sin(phase*.5))+.28*sin(phase*3.)+.57*sin(phase*.5)+.36*sin(phase*.25)
		var out=engine*(.045+p.throttle*.053+wind*.038)*(1.-shift*.67)
		if p.damage.wreck:out=0.
		out+=p.damage.flash*(noise*.86+hiss*.12+.14*sin(clock*71)+.049*sin(clock*1497))
		out+=noise*(.018+wind*.25+p.shock*.53+(.215 if p.surface>1 else .051)*wind+g.weather.wet*.19)
		out+=hiss*(shift*.067+g.weather.wet*.014)
		out+=howl*(.035*sin(clock*962+sin(clock*37)*1.7)+hiss*.064)
		if g.race.cue_time>0:
			out+=sin(clock*g.race.cue_pitch)*minf(.19,g.race.cue_time*3.)
			g.race.cue_time-=1./24000.
		if rival_level>0:out+=rival_level*.064*(sin(clock*rival_pitch)+.4*sin(clock*rival_pitch*2.))
		if horn:out+=.125*(sin(clock*406)+sin(clock*498))
		if g.weather.state==4:out+=noise*.33*pow(maxf(0.,cos(clock*.13)),44.)
		data[i]=Vector2.ONE*clampf(out*gain,-.98,.98)
	playback.push_buffer(data)
func _exit_tree():
	stop()
	playback=null
	stream=null
