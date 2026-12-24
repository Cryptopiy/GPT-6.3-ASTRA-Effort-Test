shader_type spatial;
varying vec3 p;
uniform float clock;
uniform sampler2D noise_tex:repeat_enable,filter_linear_mipmap;
uniform sampler2D coast:repeat_disable,filter_linear;
void vertex(){p=VERTEX;}
void fragment(){
 vec2 u=p.xz;
 float t=clock*.036;
 float f=texture(noise_tex,u*vec2(.033,.014)+vec2(-t,.0)).b;
 float v=texture(noise_tex,u*.012+vec2(-.5*t,t*.24)).b;
 float depth=texture(coast,u/4096.+.5).r;
 float lip=sin(u.x*.77+v*6.+f*2.-clock*1.6);
 float foam=(1.-smoothstep(.33,.86,depth))*(v*.8+f*.42+lip*.22);
 float white=smoothstep(.47,.74,foam)+smoothstep(.84,.99,f+.16*lip)*.58;
 ALBEDO=mix(vec3(.038,.115,.143)*(.61+v),vec3(.77,.87,.91),min(white,1.));
 NORMAL=normalize(mat3(VIEW_MATRIX)*vec3((v-.5)*.69+.084*lip,1.,(f-.5)*.68));
 ROUGHNESS=.27+white*.31;
}
