extends SceneTree
func _initialize() -> void:call_deferred("test")
func test() -> void:
	if not "--test" in OS.get_cmdline_user_args() or OS.get_environment("XDG_DATA_HOME").get_file()!="uisave":
		quit(2)
		return
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	for j in 6:await process_frame
	g.menu("garage")
	g.ui.change_tab(1)
	g.ui.row=g.ui.CUSTOM.size()
	assert(not g.apply_design(0))
	assert(not g.apply_design(3))
	g.events.credits=500
	g.ui._choose(1,true)
	assert(g.v.custom.decal=="2feeed")
	assert(g.events.credits==250)
	g.ui._choose(1,true)
	assert(g.events.credits==250)
	g.events.best["17"]=1
	assert(g.apply_design(3))
	assert(g.v.custom.paint=="307263")
	g.menu("")
	for k in 10:
		g.swap(k)
		assert(g.apply_design(0))
		await process_frame
		print(g.v.spec.title," stripes ",g.v._model.stripes!=null)
	g.Records.save(g)
	assert(g.Records.read().purchases.size()==2)
	assert(g.Records.read().credits==250)
	print("Purchased paint, find reward, saved finish and balance OK")
	quit()
