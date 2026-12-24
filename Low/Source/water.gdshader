shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D surf:repeat_enable,filter_linear_mipmap;
uniform float daylight=1.;
varying vec2 p;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 VERTEX.y+=.36*sin(p.x*.43+p.y*.23+TIME*1.6)+.19*sin(p.y*.71-TIME);
}
void fragment(){
 float a=texture(surf,p*vec2(.017,.048)+vec2(.0,TIME*.023)).g;
 float c=texture(surf,p*.11-vec2(TIME*.013,.0)).g;
 float wave=sin(p.y*.87+p.x*.26+TIME*1.62+4.*a);
 float foam=smoothstep(.62,.755,a*.57+c*.31+wave*.19+.23*(1.-smoothstep(4.,25.,abs(p.y+1660.+sin(p.x*.004)*110.))));
 float b=pow(1.-abs(VIEW.y),5.);
 ALBEDO=(mix(vec3(.028,.115,.125),vec3(.42,.54,.63),b)*(.35+a+.32*c+.16*wave)+foam*.8)*daylight;
}
