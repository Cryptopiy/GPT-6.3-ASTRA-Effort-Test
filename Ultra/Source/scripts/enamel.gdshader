shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint : source_color;
uniform float metal;
uniform float rough;
uniform float coat;
varying vec3 panel;
float noise21(vec2 p) {
    vec3 q = fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
    q += dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
#include "res://scripts/weathered_paint.gdshaderinc"
void vertex() { panel = VERTEX; }
void fragment() {
    if (!FRONT_FACING) NORMAL = -NORMAL;
    vec3 pigment = tint.rgb;
    float m = metal;
    float r = rough;
    float c = coat;
    finish_metal(panel,pigment,m,r,c);
    ALBEDO = pigment;
    METALLIC = m;
    ROUGHNESS = r;
    CLEARCOAT = c;
    CLEARCOAT_ROUGHNESS = .147;
}
