shader_type spatial;
render_mode cull_disabled;
uniform sampler2D skin:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D relief:repeat_enable,filter_linear_mipmap;
uniform sampler2D stains:repeat_enable,filter_linear_mipmap;
uniform int layer=0;
uniform float night=0.;
uniform float wet=0.;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
 vec3 tint=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
 vec2 uv=UV*(layer==3?.6:layer==4?.37:layer==7?.264:.406);
 vec3 dust=texture(stains,UV*.369).rgb;
 vec3 c=texture(skin,layer==10?UV:uv).rgb;
 float ao=.66+.34*smoothstep(-.03,1.53,p.y);
 ALBEDO=tint*(.85+.22*dust.r+.08*dust.b);
 ROUGHNESS=.765;
 if(layer==0||layer==1||layer==5||layer==8){
  ALBEDO=tint*c*(layer==1?4.1:(layer==8?1.8:1.93));
  if(layer==8)ALBEDO=vec3(dot(ALBEDO,vec3(.21,.7,.09)))*vec3(1.,.92,.88);
  vec2 bump=texture(relief,uv).xy-.5;
  NORMAL=normalize(NORMAL+vec3(bump.xy*.42,0.));
 }else if(layer==2){
  ALBEDO*=.85+.26*dust.r+.09*dust.g;
 }else if(layer==3||layer==4||layer==7){
  ALBEDO=tint*c*1.76;
  if(layer==3){METALLIC=.43;ROUGHNESS=.42;}
  if(layer==7)ROUGHNESS-=wet*.73;
 }else if(layer==10){
  ALBEDO=c*tint*(.54+.62*dust.g);
  EMISSION=ALBEDO*night*.65;
 }else if(layer==11){
  ALBEDO*=.91+.09*step(.5,fract(UV.x*10.));
 }else if(layer==12){
  METALLIC=.42;
  ROUGHNESS=.129+.075*dust.r;
  float shade=smoothstep(.15,.55,fract(UV.x*.78));
  ALBEDO*=.53+.47*shade;
  ALBEDO+=vec3(.058,.052,.044)*step(.4,fract(p.x*.317))*smoothstep(.42,.85,dust.r);
  ALBEDO*=.73+.27*smoothstep(.04,.12,fract(p.y*3.47));
  EMISSION=vec3(.68,.375,.148)*night*step(.5,fract(sin(floor(p.x*.57)+floor(p.y*.38)*7.5)*93.))*(.25+.68*shade);
 }else if(layer==13){
  METALLIC=.53;ROUGHNESS=.39;
 }else if(layer==14){EMISSION=tint*(.4+night*3.1);}
 if(layer!=14&&layer!=12){
  float grime=smoothstep(.43,.88,dust.g+.24*dust.r)*(.06+.36*(1.-smoothstep(.22,1.35,p.y)));
  ALBEDO*=1.-grime;
 }
 ALBEDO*=ao*(1.-wet*.44);
}
