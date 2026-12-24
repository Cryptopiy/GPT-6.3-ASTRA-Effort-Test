shader_type spatial;
render_mode cull_disabled;
void vertex(){
	// Only blade panels occupy this depth slice of the turbine mesh.
	if (VERTEX.z>3.33 && VERTEX.z<3.68 && VERTEX.y>10.0){
		float a=TIME*0.74+MODEL_MATRIX[3].x;
		mat2 turn=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		VERTEX.xy=turn*(VERTEX.xy-vec2(0.0,35.0))+vec2(0.0,35.0);
		NORMAL.xy=turn*NORMAL.xy;
	}
}
void fragment(){
	ALBEDO=COLOR.rgb;
	ROUGHNESS=0.72;
}
