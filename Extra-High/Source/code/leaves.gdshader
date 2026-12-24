shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform sampler2D atlas:repeat_disable,filter_linear_mipmap;
varying float ao;
varying float tint;
void vertex(){
 vec3 p=MODEL_MATRIX[3].xyz;
 tint=fract(sin(dot(p.xz,vec2(.231,1.51)))*235.);
 float h=VERTEX.y;
 ao=.5+.5*smoothstep(-.1,1.55,h);
 VERTEX.x+=sin(TIME*1.55+p.x+p.z+h*.57)*min(max(h,0.),6.)*.012;
}
void fragment(){
 vec4 tex=texture(atlas,UV);
 ALPHA=tex.a;
 ALPHA_SCISSOR_THRESHOLD=.39;
 vec3 col=pow(COLOR.rgb,vec3(2.2));
 vec3 shading=vec3(.69+.41*tint,.74+.33*tint,.86+.32*tint);
 ALBEDO=col*shading*tex.rgb*tex.rgb*2.15*ao;
 vec3 up=(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;
 NORMAL=normalize(NORMAL*.41+up*.76);
 ROUGHNESS=.88;
 SPECULAR=.14;
 BACKLIGHT=ALBEDO*.45;
}
