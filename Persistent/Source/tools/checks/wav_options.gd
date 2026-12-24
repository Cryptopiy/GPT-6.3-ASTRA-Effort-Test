extends SceneTree
func _initialize() -> void:
	for type in ["AudioEffectHardLimiter","AudioEffectLimiter","AudioEffectReverb","AudioEffectCapture"]:
		print(type," ",ClassDB.class_exists(type))
	var a:=load("res://audio/motors/Pico0.wav") as AudioStreamWAV
	print("WAV ",a.format," ",a.loop_mode," ",a.loop_begin," ",a.loop_end," ",a.mix_rate," ",a.get_length())
	var radio:=load("res://audio/radio/late_light.ogg") as AudioStreamOggVorbis
	print("Signal FM ",radio.loop," ",radio.get_length())
	quit()
