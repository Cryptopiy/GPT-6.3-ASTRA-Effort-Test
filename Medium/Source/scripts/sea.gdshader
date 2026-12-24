shader_type spatial;
varying vec3 pos;
uniform float clock;
void vertex(){pos=VERTEX;}
void fragment(){
 vec2 p=pos.xz;
 float a=sin(p.x*.62+sin(p.y*.16+clock)*1.4+clock)*cos(p.y*.14+clock);
 float b=cos(p.x*.3+sin(p.y*.1+clock)+clock*.84);
 float depth=clamp((-p.x-1630.)/265.,0.,1.);
 float shine=smoothstep(.74,.98,a*.71+b*.31);
 float fade=1.-smoothstep(90.,440.,distance(CAMERA_POSITION_WORLD,pos));
 ALBEDO=mix(vec3(.013,.55,.58),vec3(.018,.21,.38),depth)+vec3(.46,.42,.31)*shine*fade+vec3(.018,.047,.055)*b*fade;
 ROUGHNESS=.34;
}
