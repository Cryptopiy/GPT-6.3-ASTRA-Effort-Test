shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform sampler2D asphalt:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D relief:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D cracks:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grass:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D stone:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform bool road;
uniform float wet;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 uv=wp.xz;
 vec3 tint=COLOR.rgb;
 float grit=texture(grain,uv*.37).r;
 vec3 f=texture(cracks,uv/17.0).rgb;
 float clouds=texture(cracks,uv/43.).g;
 if(road){
  vec2 st=uv/6.5;
  float lane=abs(UV.x);
  float tyre=1.-smoothstep(.1,.52,abs(abs(lane-2.55)-.84));
  vec3 tar=texture(asphalt,st).rgb;
  vec3 base=vec3(dot(tar,vec3(.29,.57,.14)))*vec3(.94,.93,.95);
  base*= (1.01+.57*clouds+.21*f.g-.13*tyre)*(1.-f.b*.55);
  if(wp.x>120. && wp.x<550. && wp.z< -1400.)base=texture(stone,uv*.31).rgb*.72;
  if(tint.r>.76)base=mix(base,tint*.76,smoothstep(.33,.64,f.g*.62+grit*.38));
  else if(tint.r>.24)base=mix(base,tint*.48,.6);
  float pool=wet*smoothstep(.46,.61,.72*f.g+.28*clouds);
  ALBEDO=base*(1.-1.0*min(1.,f.r*1.42))*(1.-wet*.38);
  ROUGHNESS=mix(.85-wet*.37,.075,pool);
  SPECULAR=.33+.35*pool;
  vec3 n=texture(relief,st).rgb*2.-1.;
  NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(n.x,0.,n.y)*(.36-.33*pool));
 }else{
  ALBEDO=texture(grass,uv*.19).rgb*(.5+clouds)*mix(vec3(.48,.53,.34),tint*2.,.48);
  ROUGHNESS=.96;
 }
}
