extends SceneTree
func _initialize():
	var f=FileAccess.open("res://GODOT-NOTICES.txt",FileAccess.WRITE)
	f.store_string(Engine.get_license_text()+"\n")
	for lib in Engine.get_copyright_info():
		f.store_string("\n"+lib.name+"\n")
		for part in lib.parts:
			f.store_string("\n".join(part.copyright)+"\n"+part.license+"\n")
	var info=Engine.get_license_info()
	for name in info:f.store_string("\n"+name+"\n"+info[name])
	f.close()
	quit()
