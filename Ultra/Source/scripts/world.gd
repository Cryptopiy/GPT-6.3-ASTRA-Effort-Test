extends Node3D
const Routes = preload("res://scripts/world_routes.gd")
const Paving = preload("res://scripts/world_paving.gd")
const Stream = preload("res://scripts/world_stream.gd")
const MapData = preload("res://scripts/world_map.gd")
var atlas: MapData = preload("res://scripts/world_map.res")
var routes := Routes.new()
var paving := Paving.new()
var stream := Stream.new()
var scenery := preload("res://scripts/world_scenery.gd").new()
var water := ShaderMaterial.new()
var roads: Array = []
var pois: Dictionary[String,Vector3] = {}
var parking: Array[Transform3D] = []
var wet := 0.0
var night := false
var last_wet := -1.0

func build() -> void:
	var started := Time.get_ticks_msec()
	routes.build()
	roads = routes.roads
	pois = routes.pois
	var grit := _noise()
	paving.build(self,grit)
	_ocean(grit)
	scenery.build(self,atlas)
	stream.build(self,atlas,grit,scenery)
	update_focus(roads[0].points[0])
	print("Ridgeway • ",snappedf(routes.length/1000,0.001)," km / ",routes.junctions.size()," junctions in ", Time.get_ticks_msec()-started, " ms")

func _exit_tree() -> void:
	stream.shutdown()

func _noise() -> Texture2D:
	var image := Image.create_empty(128,128,false,Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = MapData.SEED
	for y in image.get_height():
		for x in image.get_width():
			image.set_pixel(x,y,Color(rng.randf(),rng.randf(),rng.randf()))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _ocean(grit:Texture2D) -> void:
	water.shader = preload("res://scripts/world_water.gdshader")
	water.set_shader_parameter("grit",grit)
	var depths:=Image.create_from_data(MapData.N,MapData.N,false,Image.FORMAT_RF,atlas.heights.to_byte_array())
	water.set_shader_parameter("bathymetry",ImageTexture.create_from_image(depths))
	var plane := PlaneMesh.new()
	plane.size = Vector2(12500,12500)
	plane.subdivide_depth = 238
	plane.subdivide_width = 238
	var node := MeshInstance3D.new()
	node.name = "Sea"
	node.mesh = plane
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = water
	add_child(node)

func update_focus(pos:Vector3) -> void:
	if absf(last_wet-wet)>0.002:
		for mat in [water,paving.mat,stream.material]:
			mat.set_shader_parameter("wet",wet)
		last_wet = wet
	stream.update(Vector2(pos.x,pos.z))
	if scenery!=null:
		scenery.lighting(pos,night)

func height_at(x:float,z:float) -> float:
	return atlas.height_at(x,z)

func nearest(pos:Vector3) -> Dictionary:
	var c := routes.closest(pos)
	return {"road":c.x,"index":c.y}

func surface(pos:Vector3) -> String:
	var code := routes.paved_branch(pos,routes.closest(pos))
	var road: Dictionary = roads[code.x]
	var i := code.y
	var d: Vector3 = pos-road.points[i]
	if absf(d.y)<5 and absf(d.dot(road.side[i]))<=road.width*0.5:
		if road.flags[i]==1:
			return "concrete"
		return road.surface
	if (pos.z>600 and pos.x<200) or (pos.x>1080 and pos.y<9.0):
		return "sand"
	if pos.z< -780:
		return "gravel"
	return "grass"

func region(pos:Vector3) -> String:
	if pos.x>1050:
		return "Бирюзовый берег"
	if pos.z< -550:
		return "Белый хребет"
	if pos.z>600 and pos.x<200:
		return "Янтарные каньоны"
	return "Долина Роса"
