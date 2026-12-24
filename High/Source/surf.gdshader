shader_type spatial;
render_mode world_vertex_coords;
uniform sampler2D mask:filter_linear_mipmap;
uniform sampler2D depth_tex:hint_depth_texture,filter_nearest;
varying vec3 p;
void vertex(){
 p=VERTEX;
 VERTEX.y+=.16*sin(p.x*1.15+sin(p.z*.73)+TIME*1.5)+.28*sin(p.x*.42+p.z*.17+TIME*.92);
}
void fragment(){
 vec3 a=texture(mask,p.xz*vec2(.047,.021)+vec2(TIME*.038,.0)).rgb;
 vec3 b=texture(mask,p.xz*.19-vec2(.017,.046)*TIME).rgb;
 float d=textureLod(depth_tex,SCREEN_UV,0.).x;
 vec4 q=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,d,1.);
 float depth=max(0.,-q.z/q.w+VERTEX.z);
 float crest=sin(p.x*.47+p.z*.031+a.r*2.7+TIME*1.24);
 float foam=smoothstep(.68,.918,crest*.32+a.b*.56+b.g*.38+max(0.,1.-depth*.13));
 vec3 base=mix(vec3(.024,.063,.074),vec3(.115,.24,.25),.65*a.r+.34*b.g);
 ALBEDO=mix(base*.96,vec3(.86,.95,1.),foam);
 SPECULAR=.14;
 ROUGHNESS=.32+foam*.53;
 NORMAL=normalize(NORMAL+vec3((a.r+b.g-1.)*.36,(a.b+b.r-1.)*.23,0.));
}
