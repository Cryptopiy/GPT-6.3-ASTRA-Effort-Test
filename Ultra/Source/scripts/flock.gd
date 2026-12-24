extends Node3D
# Shared gull mesh. Flap around the wing roots during the low portion of a bank.
var birds:Array[Node3D]=[]
var centres:PackedVector3Array
var timer:=0.0
var tick:=0.0

func setup(w:Node) -> void:
	var shader:=Shader.new()
	shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color;
instance uniform float phase;
void vertex(){
	float radial=max(0.,abs(VERTEX.x)-.077);
	float stroke=sin(TIME*10.+phase);
	float power=smoothstep(.2,.65,sin(TIME*.77+phase));
	VERTEX.y+=radial*(power*.35*stroke+.09);
	VERTEX.x*=1.-.08*power*stroke*stroke;
}
void fragment(){ALBEDO=tint; ROUGHNESS=.76;}
"""
	var src:=preload("res://assets/imported/props/gull.glb").instantiate()
	var shape:MeshInstance3D=src.find_children("*","MeshInstance3D",true,false)[0]
	var materials:Array[ShaderMaterial]=[]
	for k in shape.mesh.get_surface_count():
		var paint:=ShaderMaterial.new()
		paint.shader=shader
		var color:Color=shape.mesh.surface_get_material(k).albedo_color
		paint.set_shader_parameter("tint",Vector3(color.r,color.g,color.b))
		materials.append(paint)
	for id in ["coast","harbor","lighthouse","bridge","farm","festival","castle"]:
		var pt:Vector3=w.pois[id]
		var centre:=pt+Vector3(20,19,0)
		if id=="festival":centre=pt+Vector3(78,14,-21)
		centres.append(centre)
		for k in 6:
			var bird:=MeshInstance3D.new()
			bird.mesh=shape.mesh
			bird.visibility_range_end=280
			bird.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for j in materials.size():bird.set_surface_override_material(j,materials[j])
			bird.set_instance_shader_parameter("phase",float(k)*1.3)
			add_child(bird)
			birds.append(bird)
	src.free()

func fly(p:Vector3,dt:float,dark:bool) -> void:
	timer+=dt
	tick-=dt
	if tick>0:return
	tick=.025
	for i in centres.size():
		var near:bool=not dark and centres[i].distance_squared_to(p)<290.*290.
		for k in 6:
			var bird:=birds[i*6+k]
			if bird.visible!=near:bird.visible=near
			if not near:continue
			var a:=timer*(.26+k*.012)+k*1.21
			var r:=18.+k*3.
			bird.position=centres[i]+Vector3(cos(a)*r,2.*sin(a*2.1)+k*1.42,sin(a)*r)
			bird.rotation=Vector3(.10*cos(a*2.1),PI-a,.23+.09*sin(a))
