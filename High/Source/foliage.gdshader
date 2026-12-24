shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_disabled;
uniform sampler2D leaves:source_color,filter_linear_mipmap;
varying float light;
void vertex(){
 vec3 p=MODEL_MATRIX[3].xyz;
 light=.72+.35*fract(dot(p.xz,vec2(.318,.621)));
 VERTEX.x+=sin(TIME*1.4+p.x+p.z+VERTEX.y)*.029*(1.-UV.y);
}
void fragment(){
 vec4 tex=texture(leaves,(UV+vec2(mod(UV2.x,2.),floor(UV2.x*.5)))*.5);
 float edge=length((UV-.5)*vec2(1.82,1.69))+.26*(.5-tex.g*1.7);
 NORMAL=normalize(NORMAL*.39+mat3(VIEW_MATRIX)*vec3(0.,.71,0.));
 ALPHA=smoothstep(1.38,2.1,length(VERTEX))*tex.a*(1.-smoothstep(.75,1.,edge)*step(UV2.x,.1));
 ALPHA_SCISSOR_THRESHOLD=.36;
 vec3 c=tex.rgb*pow(COLOR.rgb,vec3(1.48))*light;
 c=mix(c,vec3(dot(c,vec3(.23,.66,.11))),.23);
 ALBEDO=c*mix(.65,.27,UV.y);
 BACKLIGHT=c*.21;
 ROUGHNESS=.97;
}
