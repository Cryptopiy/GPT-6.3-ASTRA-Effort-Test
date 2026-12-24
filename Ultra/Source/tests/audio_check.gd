extends SceneTree
# godot --headless --path . --script res://tests/audio_check.gd
# Exercise the actual mixer including loop metadata, 10 car banks and muting.
const Sound = preload("res://scripts/soundscape.gd")
const REGIONS := ["Бирюзовый берег", "Белый хребет", "Янтарные каньоны", "Долина Роса"]
var state := "clear"
var next_flash := 8.0
var location := 0
var peak := 0.0
var energy := 0.0
var count := 0

func region(_point: Vector3) -> String:
	return REGIONS[location]

func _initialize() -> void:
	call_deferred("check_audio")

func check_audio() -> void:
	preload("res://scripts/inputs.gd").bind()
	var car := preload("res://scripts/vehicle.gd").new()
	car.visuals = false
	car.freeze = true
	car.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(car)
	var listener := Camera3D.new()
	root.add_child(listener)
	listener.make_current()
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 2.0
	AudioServer.add_bus_effect(0, capture)
	var snd := Sound.new()
	root.add_child(snd)
	snd.setup(car, self, self)
	snd.volume = 1.0
	for tag: String in snd._samples:
		var wave: AudioStreamWAV = snd._samples[tag]
		assert(wave.get_length() > 0.15)
		assert((wave.loop_mode == AudioStreamWAV.LOOP_FORWARD) == (tag not in Sound.FX), tag)
	for i in 10:
		car.select(i)
		location = i % 4
		state = ["clear", "cloudy", "fog", "rain", "storm"][i % 5]
		snd._region_timer = 0.0
		if state == "storm":
			next_flash += 11.0
		car.surface = Sound.ROADS[i % 6]
		car.wet = 1.0 if state in ["rain", "storm"] else 0.0
		car.throttle = 1.0
		car.speed = 120.0
		car.rpm = 4600.0
		car.grounded = true
		if i == 0:
			Input.action_press("horn")
		await create_timer(0.19).timeout
		assert(snd._model == i)
		assert(snd._biome == Sound.BIOMES[location])
		assert(snd._tracks["bank2"].playing)
		assert(snd._tracks[car.surface].playing)
		if i == 0:
			assert(snd._tracks["horn"].playing)
			Input.action_release("horn")
		if i in [2, 4]:
			snd.chime(i == 2)
		if i == 1:
			snd.horn(Vector3(2.0, 0.0, -8.0))
		car.gear = 3
		car.throttle = 0.0
		car.slip = 0.85
		car.impact = 0.7 if i == 6 else 0.0
		car.bump = 0.84
		await create_timer(0.18).timeout
		assert(snd._tracks["skid" if car.surface in ["asphalt", "concrete"] else "scrub"].playing)
		var frames := capture.get_frames_available()
		if frames > 0:
			for sample: Vector2 in capture.get_buffer(frames):
				peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
				energy += sample.length_squared() * 0.5
			count += frames
	snd.volume = 0
	for player: AudioStreamPlayer in snd._tracks.values():
		assert(player.volume_linear < 0.0001)
	await create_timer(0.2).timeout
	print("AUDIO cars=10 samples=", snd._samples.size(), " frames=", count, " peak=", peak, " rms=", sqrt(energy / maxf(1.0, count)))
	assert(count > 0 and peak > 0.01 and peak < 1.0)
	AudioServer.remove_bus_effect(0,0)
	quit()
