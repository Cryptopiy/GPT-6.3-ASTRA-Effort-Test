extends SceneTree
var host:Linefall
func _initialize() -> void:measure.call_deferred()
func metrics(n:int)->Vector2i:
	for i in n:
		await process_frame
		await RenderingServer.frame_post_draw
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func measure() -> void:
	host=load("res://scenes/main.tscn").instantiate()
	host.debug_scripted=true
	root.add_child(host)
	host.weather.cycle=false
	host.weather.weather_auto=false
	var counts:Dictionary={}
	for i in host.groves.models.size():
		counts[i]=[host.groves.models[i].surface_get_array_index_len(0)/3,host.groves.proxies[i].surface_get_array_index_len(0)/3]
	print("GROVE TRIS ",counts)
	var areas:Dictionary={&"car":host.driver,&"traf":host.traffic,&"places":host.places,&"detail":host.routekit,&"ground":host.ground,&"foliage":host.groves,&"asphalt":host.roads,&"events":host.events}
	for xs:Array in [[1,1740.],[0,4860.],[0,16201.]]:
		var r:=host.atlas.roads[xs[0]]
		host.relocate(r.at(xs[1],1,r.lane(xs[1]),.085))
		await metrics(17)
		paused=true
		var base:=await metrics(3)
		print("POINT ",xs, "  cost ",base)
		for k:StringName in areas:
			areas[k].visible=false
			var delta:=base-await metrics(2)
			print(k," ",delta)
			areas[k].visible=true
		var light:=host.weather.sunlight
		light.shadow_enabled=false
		print("shadows ",base-await metrics(3))
		light.shadow_enabled=true
		var values:Dictionary={}
		for item: Groves.Item in host.groves.visible_set:
			values[item.key]=int(values.get(item.key,0))+item.n*counts[item.id][2-item.stage]
		print("max drawn ",values)
		paused=false
	quit()
