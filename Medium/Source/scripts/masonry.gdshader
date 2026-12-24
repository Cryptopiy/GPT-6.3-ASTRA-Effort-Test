shader_type spatial;
render_mode cull_disabled;
uniform sampler2D masonry:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform int kind;
varying vec3 p;
varying vec3 n;
void vertex(){p=VERTEX;n=NORMAL;}
void fragment(){
 vec2 uv=vec2(abs(n.z)>.5?p.x:p.z,p.y);
 vec3 g=texture(grain,uv*.21).rgb;
 vec3 col=texture(masonry,uv*.296).rgb;
 if(kind==0)col=mix(vec3(.48),col,.24);
 if(kind==1)col*=vec3(1.46,.65,.46);
 if(kind==2)col*=2.6;
 if(kind==3)col*=vec3(.76,.56,.47);
 ALBEDO=col*COLOR.rgb*(.6+.58*g.r+.14*g.g)*(.52+.48*smoothstep(.0,1.7,p.y));
 ROUGHNESS=.89;
}
