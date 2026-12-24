shader_type spatial;
render_mode cull_disabled;
uniform sampler2D shadow_atlas : filter_linear_mipmap,repeat_disable;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D loam : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D turf : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D rock : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D sand : source_color,repeat_enable,filter_linear_mipmap;
uniform mat4 vehicle;
uniform vec3 footprint;
float contact_shade(vec3 pos) {
 vec3 q=(vehicle*vec4(pos,1.)).xyz;
 vec2 s=abs(q.xz)/footprint.xy;
 float proximity=1.-smoothstep(.09,.84,abs(q.y));
 float hull=1.-smoothstep(.44,1.52,length(max(s-vec2(.0,.45),vec2(0.,0.))*vec2(1.,1.85)));
 float contact=1.-smoothstep(.0,.287,length(vec2(abs(q.x)-footprint.x*.89,abs(q.z)-footprint.z)*vec2(1.23,.86)));
 return 1.-proximity*min(.945,hull*.94+contact*.82);
}
uniform float wet;
uniform bool distant=false;
varying vec3 p;
varying vec3 nw;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 nw=NORMAL;
}
void fragment(){
 if(distant && distance(CAMERA_POSITION_WORLD.xz,p.xz)<224.){discard;}
 float n=texture(grain,p.xz*.0032).r;
 float broad=texture(grain,p.xz*.00032).r;
 vec3 a=texture(turf,p.xz/26.).rgb;
 vec3 b=texture(loam,p.zx/5.3).rgb;
 vec3 c=mix(a*vec3(.73,.88,.94),b*vec3(.5,.71,.42),.25+.48*n);
 c*=vec3(.60,.84,.83)*(.52+.84*broad+.29*n);
 float alpine=smoothstep(495.,965.,-p.z+100.*broad)*(1.-smoothstep(1060.,1270.,p.x));
 float shore=smoothstep(1110.,1340.,p.x);
 c=mix(c,c*vec3(.48,.62,.92),max(shore,alpine));
 float desert=smoothstep(550.,800.,-p.x)*smoothstep(-380.,-130.,p.z);
 vec3 soil=texture(sand,p.xz*.136).rgb;
 c=mix(c,soil*vec3(1.11,.88,.68)*(.59+broad*.8),desert);
 c=mix(c,soil*(.58+.42*n),1.-smoothstep(1.,5.,p.y));
 float cliff=smoothstep(.053,.43,1.-abs(nw.y)+.11*(n-.4));
 vec2 coord=vec2(p.x*.76+p.z*.52,p.y-.35*p.x+.17*p.z);
 vec3 stone=texture(rock,coord/9.).rgb;
 c=mix(c,stone*mix(vec3(.39,.42,.45),vec3(.66,.36,.19),desert)*(.45+.74*broad),cliff);
 c=mix(c,vec3(.69,.75,.80)*(.73+.4*n+.57*b.r),smoothstep(165.,207.,p.y+36.*broad)*alpine*(1.-cliff*.72));
 float shadow=texture(shadow_atlas,(p.xz+2048.)/4096.).r;
 ALBEDO=c*(1.-wet*.38)*contact_shade(p)*shadow;
 AO=shadow;
 ROUGHNESS=.935-.27*wet;
 float g=mix(b.r,stone.r,cliff);
 NORMAL=normalize(NORMAL+vec3(dFdx(g),dFdy(g),0.)*.63);
}
