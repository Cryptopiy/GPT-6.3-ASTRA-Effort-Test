extends SceneTree
func _initialize() -> void:
	var route := preload("res://scripts/world_routes.gd").new()
	route.build()
	print("Network ",route.length," m, loop ",route.roads[0].km[-1]," m | junctions ",route.junctions.size())
	for road in route.roads:
		var p: PackedVector3Array = road.points
		var max_grade := 0.0
		var min_turn := 10000.0
		var max_segment := 0.0
		for i in range(1,p.size()-1):
			var a := p[i]-p[i-1]
			var b := p[i+1]-p[i]
			max_grade = maxf(max_grade,absf(a.normalized().y))
			max_segment = maxf(max_segment,a.length())
			if a.angle_to(b)>0.0001:
				min_turn = minf(min_turn,b.length()/a.angle_to(b))
		print(road.name," > span ",snappedf(max_segment,0.01)," grade ", snappedf(max_grade,0.01)," radius ",snappedf(min_turn,0.01))
	quit()
