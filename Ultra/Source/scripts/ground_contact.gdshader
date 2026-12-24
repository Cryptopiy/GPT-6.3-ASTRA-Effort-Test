shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
// A local contact term between tyre and tarmac, including when overcast
// conditions suppress the directional shadow entirely.
uniform vec2 tyres;
uniform vec2 extent;
uniform vec4 present = vec4(1.);
void fragment() {
    vec2 p = (UV-.5)*extent;
    vec2 q = abs(p);
    vec2 edge = max(q-extent*vec2(.168,.238),vec2(0.));
    float cone = length(edge*vec2(.90, .64));
    float shade = 1.-smoothstep(.0,extent.x*.358,cone);
    float contact = present.w;
    if (p.y<0.) contact = p.x<0. ? present.x : present.y;
    else if (p.x<0.) contact = present.z;
    float rim = length((q-tyres)*vec2(1.15,.88));
    float shoe = 1.-smoothstep(.085,.35,rim);
    ALBEDO = vec3(.001,.002,.003);
    ALPHA = clamp(shade*.875+shoe*contact*.63,0.,.957);
}
