extends SceneTree
func _initialize() -> void:
	var route := preload("res://scripts/world_routes.gd").new()
	route.build()
	var map = load("res://scripts/world_map.res")
	var csv=FileAccess.open("user://world_paths.csv",FileAccess.WRITE)
	for r in route.roads.size():
		var road:Dictionary=route.roads[r]
		var error:float = 0
		var max_error:float = -999
		var count := 0
		var extreme:Vector3
		var deck := -99.0
		for i in road.points.size():
			var point:Vector3=road.points[i]
			csv.store_line("%d,%.3f,%.3f"%[r,point.x,point.z])
			for side in [-1,0,1]:
				var pos:Vector3=point+side*road.side[i]*road.width*0.5
				error=map.height_at(pos.x,pos.z)-pos.y
				if road.flags[i]==1:
					deck=maxf(deck,error)
				if error>0:
					count+=1
				if error>max_error:
					max_error=error
					extreme=pos
		print(r," buried samples ",count," max ",snappedf(max_error,0.01)," @",extreme," deck max ",snappedf(deck,0.01))
	quit()
