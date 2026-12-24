shader_type spatial;
render_mode cull_disabled;
uniform sampler2D soil:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D stone:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D bump:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D pattern:repeat_enable,filter_linear_mipmap;
uniform bool rock=false;
varying vec3 p;
varying vec3 n;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;n=MODEL_NORMAL_MATRIX*NORMAL;}
void fragment(){
 vec3 w=pow(abs(n),vec3(4.));w/=max(.001,w.x+w.y+w.z);
 vec3 q=p*.154;
 vec3 cliff=texture(stone,q.zy).rgb*w.x+texture(stone,q.xz).rgb*w.y+texture(stone,q.xy).rgb*w.z;
 float noise=texture(pattern,p.xz*.015).b;
 float m=rock?1.:smoothstep(.08,.4,1.-w.y+noise*.24);
 vec3 grass=texture(soil,p.xz*.14).rgb;
 vec3 col=vec3(.31,.44,.28);
 if(p.y<7. || p.x>670.)col=vec3(.87,.75,.66);
 if(p.y>195.)col=vec3(2.2,2.4,2.8);
 ALBEDO=mix(grass*col,cliff*vec3(.78,1.05,1.48),m)*(.41+noise*.89);
 vec2 perturb=texture(bump,q.xy+q.zy*.6).xy-.5;
 NORMAL=normalize(NORMAL+vec3(perturb,.0)*(.2+m*1.56));
 ROUGHNESS=.89;
}
