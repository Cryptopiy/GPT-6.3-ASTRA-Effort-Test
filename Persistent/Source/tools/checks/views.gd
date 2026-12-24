extends SceneTree
var host
func _initialize() -> void:
	run.call_deferred()
func snap(label: String) -> void:
	for k in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	var where:=OS.get_environment("BASE")+"/tests/"+label+".png"
	img.save_png(where)
	print("FRAME ",label," ",host.driver.position," contacts ",host.driver.contacts," surface ",host.driver.surface," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," triangles")
func run() -> void:
	host=load("res://scenes/main.tscn").instantiate()
	host.debug_scripted=true
	root.add_child(host)
	host.weather.cycle=false
	for k in 7:await physics_frame
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		args=["valley","coast","pass","canyon","windfarm"]
	var scout:=Camera3D.new()
	root.add_child(scout)
	scout.fov=57.
	scout.far=4100.
	var sites: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/world/sites.json"))
	for id in args:
		scout.current=false
		host.camera.current=true
		if id.begins_with("site_"):
			var spec:=id.split("_")
			var which:=int(spec[2])
			for rec: Array in sites.objects:
				if rec[0]!=spec[1]:continue
				if which>0:
					which-=1
					continue
				var pose:=Transform3D(Basis(Vector3.UP,rec[4]),Vector3(rec[1],rec[2],rec[3]))
				var p:=pose*Vector3(float(spec[3]),float(spec[4]),float(spec[5]))
				var target:=pose*Vector3(0.,float(spec[6]),0.)
				var follow: Transform3D=host.atlas.closest_pose(pose.origin,-pose.basis.z)
				host.relocate(follow)
				scout.position=p
				scout.look_at(target)
				scout.current=true
				break
			await snap(id)
		elif id in ["drive","pause","exit","garage","console","photo","map","debug","settings","help"]:
			host.hud.change(id)
			host.hud.message_t=0
			await snap(id)
		elif id.begins_with("tab"):
			host.hud.tab(int(id.substr(3)))
			await snap(host.hud.mode+"_"+id)
		elif id.begins_with("choose"):
			host.hud.select(int(id.substr(6)))
			await snap(host.hud.mode+"_"+id)
		elif id.begins_with("cmd="):
			host.hud.console.submit(id.substr(4))
			await snap("cmd_"+id.substr(4).replace(" ","_"))
		elif id=="pause_event":
			host.jump_to("sprint")
			host.events.start(host.events.entrances.sprint,26.)
			host.hud.change("pause")
			await snap(id)
		elif id=="retry":
			host.hud.change("drive")
			host.events.cancel()
			host.hud.message_t=0
			await snap(id)
		elif id=="confirm":
			host.hud.confirm()
			await snap("confirm_"+host.hud.mode)
		elif id=="bokeh":
			host.hud.photo.row=3
			for i in 12:host.hud.photo.adjust(1)
			await snap(id)
		elif id=="capture":
			await host.hud.photo.capture()
			print("File ",host.hud.photo.path)
		elif id=="clean":
			host.hud.show_ui=false
			host.hud.message_t=0
		elif id=="show":
			host.hud.show_ui=true
			host.hud.message_t=0
		elif id=="hidehint":
			host.hud.hint_time=0
			host.hud.message_t=0
		elif id=="telemetry":
			host.profile.prefs.telemetry=true
			await snap(id)
		elif id=="preview":
			host.hud.message_t=0
			await snap(id)
		elif RoadAtlas.POI.has(id):
			host.jump_to(id)
			await snap(id)
		elif Catalog.WEATHER.has(id):
			host.weather.change_weather(Catalog.WEATHER.find(id))
			await snap(id)
		elif id.begins_with("hour"):
			host.weather.set_hour(float(id.substr(4)))
			await snap(id)
		elif id.begins_with("camera"):
			host.camera.mode=int(id.substr(6))
			host.camera.recenter()
			await snap(id)
		elif id.begins_with("point"):
			var parts:=id.split("_")
			if parts.size()!=4 or parts[0]!="point" or not parts[1].is_valid_int() or int(parts[1])<0 or int(parts[1])>=host.atlas.roads.size():
				push_error("Expected point_<road>_<metres>_<direction>, got "+id)
				host.finish()
				return
			var rd: RoadAtlas.Road=host.atlas.roads[int(parts[1])]
			var p:=rd.at(float(parts[2]),int(parts[3]),2.1,.065)
			host.relocate(p)
			await snap(id)
		elif id.begins_with("car"):
			host.switch_car(int(id.substr(3)),host.driver.global_transform)
			await snap(id)
	host.finish()
