shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://code/ambient.gdshaderinc"
uniform sampler2D flora : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cracks : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D wood : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D rust : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
uniform sampler2D brick : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D masonry : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D signs : source_color, repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D blocks : source_color, repeat_enable, filter_linear_mipmap;
uniform float wet;
uniform float lamps;
varying vec3 world;
varying vec3 local;
varying vec3 nw;
varying float seed;
void vertex(){
 local=VERTEX;
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 nw=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 seed=fract(dot(MODEL_MATRIX[3].xz,vec2(.1213,.4157)));
 if(UV2.x>19.5){
  VERTEX.x+=(.029*sin(TIME*1.72+world.z*.8)+.016*sin(TIME*3.1+world.x*1.04))*(1.-UV.y);
 }
}
void fragment(){
 int id=int(UV2.x+.5);
 vec3 tint=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
 float alpha=1.;
 vec3 c=tint;
 float rough=.82;
 float metal=0.;
 vec3 glow=vec3(0.);
 if(id>=20){
  vec2 atlas=(clamp(UV,vec2(.005),vec2(.995))+vec2(float((id-20)%4),floor(float(id-20)/4.)))*vec2(.25,.5);
  vec4 leaf=texture(flora,atlas);
  alpha=leaf.a;
  c*=leaf.rgb*(.56+.38*seed)*(1.-.72*UV.y*UV.y);
  c*=mix(vec3(.71,.95,1.01),vec3(1.14,.91,.72),seed);
  rough=.93;
  NORMAL=normalize((VIEW_MATRIX*vec4(normalize(nw+vec3(0.,.26,0.)),0.)).xyz);
  BACKLIGHT=c*.38;
 }else if(id==4){
  vec3 w=pow(abs(nw),vec3(4.));
  w/=dot(w,vec3(1.));
  vec3 p=world/4.42;
  p.y+=p.x*.31-p.z*.17;
  vec3 rock=texture(stone,p.zy).rgb*w.x+texture(stone,p.xz).rgb*w.y+texture(stone,p.xy).rgb*w.z;
  vec3 micro=texture(cracks,p.zy).xyz*w.x+texture(cracks,p.xz).xyz*w.y+texture(cracks,p.xy).xyz*w.z;
  vec3 facets=texture(stone,p.zy*3.13).rgb*w.x+texture(stone,p.xz*3.13).rgb*w.y+texture(stone,p.xy*3.13).rgb*w.z;
  float strata=texture(wear,vec2((p.x+p.z)*.26,p.y*.84+.36*rock.r)).b;
  float crevice=smoothstep(.24,.63,strata*.73+rock.g*.54+facets.g*.27);
  float lichen=smoothstep(.46,.79,nw.y*.37+strata*.61+facets.r*.31);
  c*=mix(rock,facets,.19)*(.136+.263*seed)*(.88+nw.y*.28)*(.47+.85*crevice);
  c*=mix(vec3(1.),vec3(.62,.722,.366),lichen);
  AO=.58+.42*crevice;
  NORMAL=normalize(NORMAL+vec3(micro.xy-.5,0.)*1.53);
 }else{
  vec2 coords=vec2(local.x+local.z,-local.y);
  if(abs(nw.y)>.71)coords=local.xz;
  float noise=texture(wear,world.xz*.19+vec2(.17,world.y*.316)).b;
  if(id==5){
   vec3 bark=texture(wood,coords*vec2(.56,.78)).rgb;
   c*=bark*2.18;
  }else if(id==6){
   vec3 oxide=texture(rust,vec2(local.z*.58,-local.y*1.63)).rgb;
   c*=mix(oxide*vec3(.76,.55,.53),vec3(.44,.47,.49),smoothstep(.49,.81,noise))*(.34+1.23*noise);
   metal=.52;rough=.51;
  }else if(id==7){
   metal=.78;rough=.242;
  }else if(id==8){
   glow=c*(.018+lamps*2.3);
  }else if(id==1||id==2){
   vec3 tex=id==1?texture(brick,coords/3.64).rgb:texture(masonry,coords/4.).rgb;
   c*=tex*vec3(1.99,2.77,3.54)*(.694+seed*.51);
   float lum=dot(tex,vec3(.45,.35,.2));
   NORMAL=normalize(NORMAL+vec3(dFdx(lum),dFdy(lum),0.)*1.06);
  }else if(id==3){
   c*=.69+noise*.45+seed*.134;
  }else if(id==9){
   vec3 lettering=texture(signs,UV).rgb;
   c*=lettering*(.49+.84*noise);
   glow=c*lamps*.94;
  }else if(id==10){
   float lit=step(.51,fract(seed+floor(local.x*.4)*.64+floor(local.y*.31)*.39));
   float blinds=step(.78,fract(local.y*10.91));
   // Recessed windows with parallax behind the frame and a partly drawn shade.
   vec3 eye=(INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz;
   vec2 win=local.xy-vec2(dot(eye,vec3(nw.z,0.,-nw.x)),eye.y)*.67;
   float interior=texture(wear,win*vec2(.17,.33)).r;
   float shelf=smoothstep(.72,.93,fract(win.y*2.7));
   float curtain=smoothstep(.53,.81,cos(win.x*4.6+seed*3.));
   c*=vec3(.76,.78,.79)+vec3(.45,.32,.27)*(interior+curtain+shelf);
   glow+=vec3(.126,.079,.049)*shelf*clamp(.34+sin(win.x*9.),0.,1.)*(1.-curtain)*.19;
   c*=.77+interior*.67;
   c*=.19+.51*noise+blinds*.15;
   rough=.135;metal=.49;
   glow+=vec3(.92,.56,.25)*lit*lamps*(.43+.32*noise-.14*blinds);
  }else if(id==11){
   c*=texture(blocks,world.xz*.39).rgb*2.31;
  }else if(id==12){
   c*=.48+.38*noise+.21*step(.14,fract(local.y*6.));
  }else if(id==13){
   c*=.81+noise*.24;
   c*=mix(vec3(.64,.74,.85),vec3(1.14,1.02,.92),seed);
   rough=.254;metal=.49;
  }else if(id==15){
   c*=.54+.34*noise;
   c*=.81+smoothstep(.83,1.46,local.y)*.94;
   rough=.138;metal=.32;
  }else if(id==14){
   vec2 lines=fract(vec2(local.x+local.z,local.y)*vec2(6.7,5.));
   c*=.53+.47*noise+.16*step(.23,lines.x)*step(.15,lines.y);
  }
  if(id>0&&id<4)c*=(.43+.57*smoothstep(-.18,1.76,local.y))*(.63+.51*noise);
  if(id==11 || (id==3 && nw.y>.91)){
   float shade=city_shade(world.xz);
   c*=shade;
   AO=shade;
   rough-=wet*.37;
  }
 }
 ALBEDO=c*(1.-.26*wet);
 if(OUTPUT_IS_SRGB){
  // Compatibility renders to an sRGB framebuffer.
  if(id==4 || id==13 || id==15 || id==7 || id==0)ALBEDO=pow(max(ALBEDO,vec3(.0)),vec3(.72));
  if(id>=20)ALBEDO*=vec3(1.165,1.255,1.094);
 }
 ALPHA=alpha;
 ALPHA_SCISSOR_THRESHOLD=.39;
 METALLIC=metal;
 ROUGHNESS=max(.072,rough-.18*wet);
 SPECULAR=id>=20?.12:.38;
 EMISSION=glow;
}
