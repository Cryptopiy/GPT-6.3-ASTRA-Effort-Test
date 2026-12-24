shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float opacity = 0.0;
uniform float shade = 0.33;
void vertex(){
	vec3 offset = (MODELVIEW_MATRIX * vec4(0.0,0.0,0.0,1.0)).xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = mat4(vec4(size,0.,0.,0.),vec4(0.,size,0.,0.),vec4(0.,0.,size,0.),vec4(offset,1.));
}
void fragment(){
	vec2 p = UV*2.0-1.0;
	float r = length(p) + 0.065*sin(p.x*11.0+p.y*7.0)*cos(p.y*8.0);
	ALBEDO=vec3(0.89,0.94,1.0)*shade*(0.84+UV.y*.28);
	ALPHA=opacity*(1.0-smoothstep(.11,.98,r));
}
