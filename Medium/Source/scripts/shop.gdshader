shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
varying vec3 p;
varying float seed;
void vertex(){p=VERTEX;seed=fract(sin(MODEL_MATRIX[3].x*31.7)*322.1);}
void fragment(){
 vec2 uv=p.xy;
 vec3 g=texture(grain,uv*.36).rgb;
 float curtain=smoothstep(.35,.47,abs(fract(uv.x/1.416)-.5));
 float shade=smoothstep(.37,.95,fract(sin(floor(uv.x/2.83)+seed*4.)*445.));
 float blind=smoothstep(.19,.28,fract(p.y*14.));
 float room=step(3.,p.y);
 ALBEDO=COLOR.rgb*(.26+.2*g.r)+vec3(.195,.161,.112)*room*shade*(.31+blind*.36+curtain*.5);
 ALBEDO+=vec3(.028,.017,.011)*smoothstep(.64,.7,g.r);
 ROUGHNESS=.14+.26*g.r;
 METALLIC=.62;
 SPECULAR=.64;
}
