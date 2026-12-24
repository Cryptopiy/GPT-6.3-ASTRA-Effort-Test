extends SceneTree

var host: Linefall
var sound: RoadSound
var tap:=AudioEffectCapture.new()
var stream:=PackedVector2Array()
var minimum:=999.
var maximum:=0.
var failed:=0
var checks:=0
var fake:=false
var track:=0
func _initialize() -> void:run.call_deferred()
func test(ok: bool,key: String) -> void:
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",key)
func recorded() -> PackedVector2Array:
	var n:=tap.get_frames_available()
	if n<=0:return PackedVector2Array()
	var frames:=tap.get_buffer(n)
	stream.append_array(frames)
	return frames
func metering(segment: String,audible:=true) -> void:
	var pair:=recorded()
	var sum:=0.
	var peak:=0.
	for sample in pair:
		sum+=sample.length_squared()
		peak=maxf(peak,maxf(absf(sample.x),absf(sample.y)))
	var rms:=sqrt(sum/maxf(1.,2.*pair.size()))
	var level:=linear_to_db(maxf(.0000001,rms))
	minimum=minf(minimum,rms)
	maximum=maxf(maximum,peak)
	print("Audio %-16s %5d frames | %6.2f dB rms | %.4f peak"%[segment,pair.size(),level,peak])
	test(peak<=.993 and (not audible or rms>.00152),segment)
func run() -> void:
	Engine.max_fps=90
	host=load("res://scenes/main.tscn").instantiate()
	host.debug_scripted=true
	host.sound.capture_audio=true
	root.add_child(host)
	sound=host.sound
	tap.buffer_length=2.8
	AudioServer.add_bus_effect(0,tap)
	host.traffic.set_density(0.)
	host.weather.cycle=false
	for j in 54:await process_frame
	metering("drive initial")
	for i in 10:
		host.switch_car(i,host.atlas.poi_pose("highway"))
		for k in 28:await process_frame
		var motor:=sound.motors[0]
		test(motor.playing and motor.pitch>.795 and motor.amount>.18 and motor.stream.resource_path.ends_with(Catalog.FLEET[i]+"0.wav"),"motor active "+str(i))
		metering(Catalog.FLEET[i])
	host.switch_car(3,host.atlas.poi_pose("valley"))
	host.driver.accelerator=1.
	for k in 445:
		await process_frame
		if k%90==89:
			metering("rpm %d"%host.driver.rpm)
			test(sound.motors[1].amount+sound.motors[2].amount+sound.motors[3].amount>.075,"under load")
	host.driver.accelerator=0.
	test(sound.emission_counts.get("shift",0)>0,"shift")
	host.driver.hand=1.
	host.driver.wheel_input=.71
	Input.action_press("beep")
	for k in 42:await process_frame
	test(sound.voices.horn.playing,"horn")
	metering("drift and horn")
	Input.action_release("beep")
	host.driver.hand=0.
	host.driver.wheel_input=0.
	host.jump_to("valley")
	host.driver.absorb(Vector3(1.,.69,-1.6),25.,Vector3.ZERO)
	for k in 46:await process_frame
	metering("crash")
	host.driver.absorb(Vector3(-1.,.36,-1.7),50.,Vector3.ZERO)
	for k in 87:await process_frame
	metering("wreck")
	test(host.driver.disabled and not sound.motors[0].playing and sound.voices.burn.playing and sound.emission_counts.has("collapse"),"wreck music state")
	host.repair()
	host.relocate(host.atlas.roads[0].at(8916.,1,2.,.1))
	for k in 54:await process_frame
	metering("bore")
	test(sound.chamber>.73,"tunnel reverb")
	host.jump_to("harbor")
	host.weather.set_hour(23.)
	host.weather.change_weather(4)
	host.weather.thunder.emit()
	host.camera.mode=2
	for k in 67:await process_frame
	metering("storm")
	test(sound.voices.rain.amount>.134 and sound.shade.cutoff_hz<5419.,"storm in cockpit")
	host.weather.change_weather(0)
	host.camera.mode=0
	host.weather.set_hour(15.)
	host.jump_to("festival")
	for k in 85:await process_frame
	test(sound.voices.broadcast.playing and sound.voices.broadcast.amount>.08,"stage stream")
	metering("stage")
	host.profile.prefs.music=true
	host.jump_to("canyon")
	host.traffic.set_density(1.)
	for k in 79:await process_frame
	metering("radio")
	test(sound.voices.broadcast.amount>.197 and sound.beds[2].playing,"radio & canyon")
	host.hud.change("garage")
	for k in 51:await process_frame
	metering("garage")
	test(not sound.motors[0].playing and sound.voices.broadcast.playing,"menu")
	host.hud.change("drive")
	host.set_volume(0.)
	for k in 36:await process_frame
	recorded()
	for k in 27:await process_frame
	var quiet:=recorded()
	var loud:=0.
	for pair in quiet:loud=maxf(loud,pair.length())
	# Capture runs before the master fader. Check the fader, not the post-effect tap.
	test(AudioServer.is_bus_mute(0),"mute setting")
	print("Final fader muted ",AudioServer.is_bus_mute(0)," pre-fader max ",loud)
	host.set_volume(.79)
	var raw:=FileAccess.open(OS.get_environment("BASE")+"/tests/mix.f32",FileAccess.WRITE)
	raw.store_buffer(stream.to_byte_array())
	raw.close()
	print("AUDIO ",checks-failed,"/",checks," peak ",maximum," rate ",AudioServer.get_mix_rate()," cache drops ",tap.get_discarded_frames()," events ",sound.emission_counts)
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	if failed:quit(1)
	else:host.finish()
