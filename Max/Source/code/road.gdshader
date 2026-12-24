shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://code/ambient.gdshaderinc"
uniform sampler2D asphalt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scree : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D gravel : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pavers : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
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
varying vec3 world;
void vertex(){ world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
float stripe(float d,float w){
 float aa=clamp(fwidth(d)*.5,.004,.24);
 return 1.-smoothstep(w-aa,w+aa,abs(d));
}
void fragment(){
 float w=UV2.x, kind=UV2.y, x=abs(UV.x), y=UV.y;
 float edgeGap=w-x;
 float junction=1.-COLOR.r;
 vec2 u=world.xz*.19;
 vec2 r=UV*vec2(.068,.043);
 float grade=COLOR.g;
 float village=COLOR.b;
 float coastal=smoothstep(.35,.91,grade);
 // Vary the offsets of the repair mask to break up long repeats in perspective.
 vec2 drift=.124*texture(grain,vec2(.20,y*.00073)).rg;
 vec3 mask=texture(wear,r+vec2(.38,.09)+drift).rgb;
 vec3 raw=texture(asphalt,u).rgb;
 vec3 fine=texture(asphalt,world.zx*.694).rgb;
 if(OUTPUT_IS_SRGB){raw=pow(raw,vec3(2.2));fine=pow(fine,vec3(2.2));}
 float aggregate=dot(fine,vec3(.32,.43,.25));
 float macro=texture(grain,world.xz*.0014).r;
 float flow=texture(grain,UV*vec2(.018,.00056)).r;
 float patch=smoothstep(.04,.21,mask.g);
 float pothole=smoothstep(.80,.89,mask.g);
 float track=1.-smoothstep(.15,.83,abs(abs(x-w*.434)-.84));
 float damage=(.43+.64*grade)*(1.-village);
 vec3 c=mix(raw,vec3(dot(raw,vec3(.35,.38,.27)))*vec3(1.,.98,.948),.81);
 c*=.53+aggregate*1.78;
 c*=.68+.37*flow+.23*macro+.39*mask.b-.15*track;
 c=mix(c,mix(vec3(.048,.051,.056),fine*.56,.6),patch*damage*.79);
 c*=max(.10,1.-damage*(mask.r*.91+pothole*.65));
 float fade=smoothstep(.07,.53,mask.b+aggregate*.58-mask.r*.52-patch*.36);
 float edge=smoothstep(-1.04,-.04,-edgeGap+.74*(mask.b-.5))*junction;
 vec3 soil=texture(gravel,world.xz*.29).rgb;
 if(OUTPUT_IS_SRGB)soil=pow(soil,vec3(2.2));
 if(kind>1.5){
  c=soil*(kind<2.5?vec3(1.13,.91,.74):vec3(.72,.99,1.31))*(.60+.49*mask.b+.27*macro-.25*track);
 }else{
  c=mix(c,c*vec3(1.31,1.20,1.09)+soil*.17,edge);
  vec3 pebbles=texture(scree,world.xz*.416).rgb;
  float verge=grade*junction*smoothstep(-.83,.43,x-w+(mask.b-.5)*.8+pebbles.r*.59);
  c=mix(c,pebbles*vec3(1.17,1.13,1.22),verge);
  // Salt and gravel collect at the verge and in the seam between the lanes.
  vec3 streaks=texture(wear,UV*vec2(.24,.019)+.13).rgb;
  float sweep=texture(grain,UV*vec2(.037,.00098)).r;
  float dust=(1.-smoothstep(.14,.79,abs(x-.17)+.29*(streaks.b-.5)))+.79*(1.-smoothstep(.03,1.81,edgeGap));
  float grit=dot(pebbles,vec3(.31,.43,.26));
  float scuff=smoothstep(.21,.62,sweep*.42+streaks.b*.5+grit*.33);
  float exposed=clamp(scuff*dust*(.24+.77*mask.b)+smoothstep(.49,.85,sweep*.55+streaks.b*.31+mask.b*.31)*.245,0.,1.);
  exposed*=1.-.56*mask.r-.46*patch;
  c=mix(c*mix(vec3(1.),vec3(.80,.83,.88),coastal),c*vec3(1.09,.874,.697)+soil*vec3(.317,.248,.18),exposed*coastal);
  float center=mix(stripe(x,.074)*smoothstep(.48,.51,fract(y/9.3)),stripe(x-.137,.064),coastal);
  float white=stripe(edgeGap-.77,.081);
  if(w>7.2){
   white+=stripe(x-w*.46,.072)*step(.61,fract(y/10.));
   center=stripe(x-.153,.063);
  }
  float ink=junction*fade*smoothstep(.017,.12,aggregate+.11*mask.b)*clamp(.026+aggregate*3.1+macro*.59,.12,1.)*(1.-grade*.24);
  ink*=mix(.68+.32*smoothstep(.34,.58,streaks.b+grit*.29),smoothstep(.31,.61,streaks.b+.41*aggregate+.14*grit-.61*mask.r),coastal);
  c=mix(c,vec3(.575,.549,.473),min(1.,white*ink));
  c=mix(c,vec3(.68,.421,.12),center*ink);
  float stud=coastal*stripe(x,.052)*stripe(abs(fract(y/5.6)-.5)*5.6,.062)*junction;
  c=mix(c,vec3(.60,.396,.103),stud);
  c+=vec3(.51,.43,.32)*stud*stripe(abs(fract(y/5.6)-.5)*5.6-.046,.015);
 }
 float stone=0.;
 if(village>.001){
  vec3 block=texture(pavers,UV/2.84).rgb;
  if(OUTPUT_IS_SRGB)block=pow(block,vec3(2.2));
  stone=block.g;
  c=mix(c,block*.421*(.67+.55*mask.b-.14*track),village);
 }
 // Low spots are smoother, with a different normal from the broken aggregate.
 float depth=mask.b+.103*flow+.034*macro-.26*pothole-.1*mask.r;
 float pool=smoothstep(.32,.78,wet)*(1.-smoothstep(.47,.549,depth))*(kind>1.5?.24:1.);
 float shade=contact_shade(world)*city_shade(world.xz);
 ALBEDO=max(c,vec3(.006))*(1.-.56*wet-.21*pool)*shade;
 if(OUTPUT_IS_SRGB){ALBEDO=pow(ALBEDO,vec3(.692));}
 AO=shade;
 ROUGHNESS=mix(clamp(.89-.69*wet-.12*patch+.29*(aggregate-.12),.23,.99),.062,pool);
 METALLIC=.012+.16*pool;
 SPECULAR=(.274+.282*wet)*shade;
 vec2 slope=texture(relief,u).rg-vec2(.532);
 float h=aggregate*.22-mask.r*.19-pothole*.43+stone*.87;
 vec3 di=vec3(dFdx(h),dFdy(h),0.);
 vec3 bump=(VIEW_MATRIX*vec4(slope.x,0.,slope.y,0.)).xyz;
 float near=1.-smoothstep(12.,57.,length(VERTEX));
 NORMAL=normalize(NORMAL+(bump*.83+clamp(di,vec3(-.22),vec3(.22)))*near*(1.-pool*.962));
}
