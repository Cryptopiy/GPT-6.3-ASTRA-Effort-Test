shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/crush.gdshaderinc"
#include "res://scripts/weathered_paint.gdshaderinc"
uniform vec4 tint : source_color;
uniform vec3 glow;
uniform float metal;
uniform float rough;
uniform float coat;
void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	vec2 plane = vec2(panel.x+panel.z*0.78,panel.y+panel.x*0.23+panel.z*0.075);
	float scratch = noise21(floor(plane*vec2(8.0,118.0)));
	float pit = noise21(floor(plane*vec2(72.0,81.0)));
	float raw = smoothstep(0.07,0.67,wear);
	float scuff = raw*smoothstep(0.67,0.92,scratch*0.76+pit*0.24);
	float soot = min(0.89,raw*(0.46+0.21*pit)+wreck*(0.27+0.13*smoothstep(.32,.94,panel.y)));
	vec3 pigment = tint.rgb;
	float m = metal;
	float r = rough;
	float c = coat;
	if (ageing>0.) finish_metal(panel,pigment,m,r,c);
	ALBEDO = mix(pigment,vec3(0.022,0.023,0.026),soot);
	ALBEDO = mix(ALBEDO,vec3(0.32,0.33,0.34)*(.33+pit),scuff);
	METALLIC = mix(m,0.86,scuff);
	ROUGHNESS = mix(r,0.89,soot);
	CLEARCOAT = c*(1.0-soot);
	CLEARCOAT_ROUGHNESS = 0.16;
	EMISSION = glow*(1.0-wreck);
}
