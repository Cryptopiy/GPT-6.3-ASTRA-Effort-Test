shader_type spatial;
#include "res://scripts/crush.gdshaderinc"
uniform vec4 tint : source_color;
void fragment() {
	// Unequal cells form branching fracture lines on the bent glass.
	vec2 grid = vec2(panel.x+0.73*panel.z, panel.y+0.42*panel.x-0.56*panel.z)*6.4;
	vec2 cell = floor(grid);
	float a = 4.0;
	float b = 4.0;
	for (int x=-1;x<=1;x++) {
		for (int y=-1;y<=1;y++) {
			vec2 index = cell+vec2(float(x),float(y));
			vec2 offset = vec2(noise21(index),noise21(index+12.4));
			float d = distance(grid,index+offset);
			b = min(b,max(a,d));
			a = min(a,d);
		}
	}
	float reveal = smoothstep(0.13,0.41,damage+wear*0.95);
	float crack = (1.0-smoothstep(0.007,0.029,b-a))*reveal;
	ALBEDO = mix(tint.rgb,vec3(.76,.91,.98),crack);
	ALPHA = mix(tint.a,1.0,crack);
	METALLIC = 0.33;
	ROUGHNESS = 0.115 + 0.27*crack;
}
