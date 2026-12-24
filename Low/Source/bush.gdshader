shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaves:source_color,filter_linear_mipmap;
void fragment(){
 vec4 c=texture(leaves,UV);
 ALPHA=c.a;
 ALPHA_SCISSOR_THRESHOLD=.42;
 ALBEDO=c.rgb*mix(.19,.85,1.-UV.y);
 NORMAL=normalize(mix(NORMAL,(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz,.72));
 ROUGHNESS=.96;
}
