shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment(){
 vec2 d=max(abs(UV*2.-1.)-vec2(.33,.41),vec2(0.));
 ALBEDO=vec3(.006,.007,.008);
 ALPHA=.62*(1.-smoothstep(.0,.61,length(d)));
}
