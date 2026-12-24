shader_type spatial;
render_mode cull_disabled, fog_disabled;
uniform float daylight;
uniform sampler2D foam_map : repeat_enable,filter_linear_mipmap;
uniform sampler2D shore : repeat_disable,filter_linear;
varying vec3 p;
varying float mask;
float waves(vec2 u,float time){
 return .43*sin(dot(u,vec2(.34,.085))+time*1.72+sin(u.y*.09))
       +.19*sin(dot(u,vec2(-.33,.217))-time*1.34)
       +.128*sin(u.y*.726+u.x*.49+time*2.22);
}
void vertex(){
 // Reserve most of the grid for the eastern shore, with coarser rings offshore.
 float t=VERTEX.x;
 if(t<-2020.) VERTEX.x=mix(-4850.,1310.,(t+4850.)/2830.);
 else if(t>2680.) VERTEX.x=mix(1995.,4850.,(t-2680.)/2170.);
 else VERTEX.x=mix(1310.,1995.,(t+2020.)/4700.);
 float z=VERTEX.z;
 VERTEX.z=sign(z)*(abs(z)<4000.?abs(z)*.518:2072.+(abs(z)-4000.)*3.268);
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 mask=smoothstep(1310.,1450.,p.x);
 VERTEX.y+=waves(p.xz,TIME)*(.128+.89*mask);
}
void fragment(){
 vec2 u=p.xz;
 float coast=texture(shore,(u+2048.)/4096.).r;
 float broad=texture(foam_map,u*vec2(.015,.006)+TIME*vec2(.007,.001)).b;
 float grain=texture(foam_map,u.yx*vec2(.023,.054)-TIME*.014).b;
 float ripple=texture(foam_map,u*vec2(.206,.092)+TIME*.044).b;
 float phase=u.x*.324+sin(u.y*.112)*1.78+u.y*.146+TIME*1.52+broad*3.5+grain*1.74;
 float crest=pow(max(0.,sin(phase)),5.);
 float surf=smoothstep(.22,.91,coast);
 float foam=smoothstep(.671,.921,broad*.274+crest*.553+grain*.32+surf*.16);
 foam+=surf*smoothstep(.23,.66,grain*.71+ripple*.46+.14*crest);
 float chop=waves(u,TIME);
 vec3 body=mix(vec3(.012,.053,.069),vec3(.124,.248,.251),.54*broad+.245*chop+.46*grain);
 vec3 water=body*(.79+.41*ripple);
 float fog=smoothstep(94.,482.,length(VERTEX));
 // Atmospheric scattering fades the water towards the same grey as the sky.
 EMISSION=(vec3(.48,.57,.642)*fog+vec3(.066,.081,.093)*broad*(1.-fog))*daylight;
 ALBEDO=mix(water,vec3(.76,.817,.86),clamp(foam,0.,1.))*(1.-fog);
 if(OUTPUT_IS_SRGB){
  vec3 mist=mix(vec3(.22,.27,.294),vec3(.69,.748,.78),smoothstep(24.,325.,length(VERTEX)));
  EMISSION=mix(EMISSION,mist*daylight,.84);
  ALBEDO=pow(max(ALBEDO,vec3(.0)),vec3(.68))*.67;
 }
 SPECULAR=.37*(1.-fog);
 ROUGHNESS=.24+min(foam,.92)*.50;
 METALLIC=.133;
 vec2 slope=vec2(cos(phase)*.224+broad*.354-.159,grain*.54+ripple*.34-.42);
 NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(slope.x,0.,slope.y,0.)).xyz);
}