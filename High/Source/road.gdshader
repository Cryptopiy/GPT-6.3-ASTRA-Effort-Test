shader_type spatial;
render_mode cull_disabled;
uniform bool dirt=false;
uniform float wet=0.;
uniform sampler2D asphalt:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D grain:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D path:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D cracks:filter_linear_mipmap_anisotropic;
uniform sampler2D mask:filter_linear_mipmap;
uniform sampler2D fine:filter_linear_mipmap_anisotropic;
uniform sampler2D bump:filter_linear_mipmap_anisotropic;
uniform sampler2D blocks:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D stone:filter_linear_mipmap_anisotropic;
varying vec3 p;
void vertex(){p=VERTEX;TANGENT=vec3(1.,0.,0.);BINORMAL=vec3(0.,0.,-1.);}
float band(float x,float w){float a=min(.15,fwidth(x))*.59+.0006;return 1.-smoothstep(w-a,w+a,abs(x));}
void fragment(){
 vec2 q=p.xz;
 float v=UV.y;
 vec3 noise=texture(mask,q*.072).rgb;
 vec3 chips=texture(mask,q*.66).rgb;
 vec3 scar=texture(cracks,vec2(UV.x*.49+.5,v/31.)).rgb;
 vec3 cross_cracks=texture(cracks,vec2(UV.x*-.39+.46,v/19.4)).rgb;
 scar.rb=max(scar.rb,cross_cracks.rb*.63);
 float x=abs(UV.x+.004*(chips.r-.5));
 float edge=smoothstep(.949,1.016,x+noise.r*.034);
 vec2 a=q*.185;
 vec3 gravel=texture(path,q*.26).rgb;
 vec3 c=texture(asphalt,a).rgb;
 c=mix(c,texture(grain,q*.277).rgb,noise.b*.69);
 c*=vec3(.452,.581,.714)*(.66+noise.g*.62);
 vec3 nm=mix(texture(fine,a).rgb,texture(bump,q*.277).rgb,.36);
 if(dirt){
  c=gravel*vec3(1.09,.77,.57)*(.71+noise.g*.7);
 }else{
  float city=1.-smoothstep(100.,120.,min(abs(v-286.),abs(v-1850.)));
  c=mix(c,vec3(.15,.128,.099)*(.52+noise.b),city*.36);
  scar*=1.-city*.72;
  c*=1.-.18*band(abs(x-.48)-.156,.069+noise.r*.041);
  c=mix(c,vec3(.032,.036,.044)*(.52+chips.r),smoothstep(.19,.44,scar.g)*.79);
  c*=1.-.78*smoothstep(.68,.94,scar.g);
  float dashed=1.-smoothstep(4.1,4.24,mod(v,10.));
  float wear=smoothstep(.18,.72,chips.b*.75+noise.g*.38);
  c=mix(c,vec3(.77,.74,.66),band(x-.927,.011)*COLOR.r*wear*.78);
  c=mix(c,vec3(.73,.48,.206),band(x,.012)*COLOR.r*wear*.93*dashed);
  c*=1.-clamp(scar.r*1.27+scar.b*1.13,0.,.94);
  c=mix(c,gravel*vec3(.32,.43,.47),edge);
  float village=1.-smoothstep(174.,194.,abs(v-21884.));
  c=mix(c,texture(blocks,q*.311).rgb*.8,village);
  nm=mix(nm,texture(stone,q*.311).rgb,village);
 }
 float water=smoothstep(.46,.555,noise.r*.62+chips.g*.18+noise.g*.28+.21*(wet-.8))*wet;
 c*=1.-.66*wet;
 ALBEDO=c;
 NORMAL_MAP=nm;
 NORMAL_MAP_DEPTH=mix(.46,.017,min(1.,water*1.41));
 ROUGHNESS=mix(.84-wet*.41,.066,min(1.,water*1.35));
 SPECULAR=.24+wet*.39;
}
