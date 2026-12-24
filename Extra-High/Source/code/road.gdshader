shader_type spatial;
render_mode cull_disabled;
uniform sampler2D paving:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D chips:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fine:filter_linear_mipmap,repeat_enable;
uniform sampler2D arm:filter_linear_mipmap,repeat_enable;
uniform sampler2D gravel:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cobble:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cobble_n:filter_linear_mipmap,repeat_enable;
uniform sampler2D faults:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D patina:filter_linear_mipmap,repeat_enable;
uniform float wet;
uniform vec3 car_pos;
uniform vec3 car_dir;
varying vec3 p;
varying vec3 side;
void vertex(){p=VERTEX;side=TANGENT;}
void fragment(){
 float w=abs(UV.x),s=UV.y;
 float edge=UV2.y;
 float village=COLOR.g,urban=COLOR.b;
 float paint=COLOR.r*(1.-village);
 vec2 m=vec2(UV.x/12.3,s/24.2);
 vec3 n=texture(patina,UV*vec2(.221,.103)).rgb;
 vec3 f=texture(faults,m).rgb;
 vec3 g=texture(faults,m*vec2(-.83,1.31)+.17).rgb;
 vec2 uv=p.xz*.212;
 vec3 road=texture(paving,uv).rgb;
 vec3 mixin=texture(chips,p.zx*.27).rgb;
 vec3 a=texture(arm,p.zx*.27).rgb;
 float crack=max(f.r,g.r*.69);
 float patch=clamp(min(f.g,g.g)*2.,.08,1.);
 float tread=abs(abs(w-edge*.466)-.875);
 float dry=1.-smoothstep(.06,.68,tread+.11*n.r);
 vec3 base=mix(road*.68,mixin.bgr*1.47,.36+.34*g.b);
 base=mix(base,vec3(dot(base,vec3(.333))),.63)*vec3(.981,1.,1.021);
 base*=mix(.34,1.07,patch)*(.74+.32*f.b+.18*g.b)*(.93+.19*n.b-.08*dry);
 base+=vec3(.056,.035,.019)*smoothstep(.52,.87,n.r+dry*.15);
 base=mix(base,texture(cobble,UV*.37).rgb*.92,village);
 if(UV2.x>1.5){
  base=texture(gravel,uv*1.31).rgb*(UV2.x>2.5?vec3(1.14,1.95,2.85):vec3(1.48,1.02,.71))*(1.-dry*.22);
  paint=0.;
 }else{
  float e=w-edge;
  float border=1.-smoothstep(.055,.078,abs(e+.248));
  float dash=1.-smoothstep(4.4,4.52,mod(s,9.7));
  float line=(1.-smoothstep(.054,.084,w))*dash;
  float loss=smoothstep(.24,.63,n.b*.4+f.b*.38+n.r*.22);
  base=mix(base,vec3(.72,.464,.161),line*paint*loss*.694);
  base=mix(base,vec3(.71,.675,.578),border*paint*loss*(.566-urban*.42));
  float rag=smoothstep(-.075,.12,e-.24*(f.b-.5));
  base=mix(base,texture(gravel,p.xz*.36).rgb*vec3(.76,1.,1.25),rag*COLOR.r*(1.-urban));
  base*=1.-crack*(1.-.44*urban);
 }
 vec2 grain=texture(relief,uv).xy-.5;
 grain+=(texture(fine,p.zx*.27).yx-.5)*.51;
 grain=mix(grain,texture(cobble_n,UV*.37).xy-.5,village);
 float rain=clamp(wet*4.68,0.,1.);
 float urbanwear=urban*(1.-village);
 base+=vec3(.019,.016,.012)*urbanwear;
 float sewer=length(vec2(w-(edge-1.6),mod(s,63.4)-9.));
 float stripes=step(.32,fract((UV.x+.24)*1.12))*(1.-smoothstep(.8,.86,abs(mod(s,146.)-46.)));
 if(urbanwear>.8){
   if(sewer<.354){base*=.32+.103*sin(sewer*113.)+.134*step(.91,sin(47.*UV.x)*cos(s*53.));}
   if(w<edge-.29&&s<399.)base=mix(base,vec3(.55,.51,.4),stripes*smoothstep(.32,.68,n.b+f.b*.17));
 }
 float pool=smoothstep(.425,.522,1.-(f.b*.51+n.r*.235+g.b*.255)+.07*(1.-patch))*rain;
 vec3 axis=normalize(side);
 vec3 up=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 vec3 bump=axis*grain.x+cross(axis,up)*grain.y;
 NORMAL=normalize((VIEW_MATRIX*vec4(up+bump*mix(.47,.012,pool),0.)).xyz);
 vec3 diff=p-car_pos;
 vec2 q=vec2(dot(diff,vec3(car_dir.z,0.,-car_dir.x)),dot(diff,car_dir));
 float footprint=length(max(abs(q)-vec2(.83,1.92),vec2(0.)));
 float shade=(1.-smoothstep(.03,1.13,footprint))*(1.-smoothstep(.14,1.6,abs(diff.y)));
 ALBEDO=base*(1.-rain*.42)*(1.-shade*.843);
 AO=(1.-shade*.86)*(.8+.2*a.r);
 ROUGHNESS=mix(.69+.19*a.g-.297*rain,.058+.035*n.r,pool);
 SPECULAR=(.295+rain*.238)*(1.-shade*.9);
}
