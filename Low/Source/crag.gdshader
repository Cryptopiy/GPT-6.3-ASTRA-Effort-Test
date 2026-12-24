shader_type spatial;
render_mode cull_disabled;
uniform sampler2D surface_tex:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D noise_map:repeat_enable,filter_linear_mipmap;
varying vec3 world;
varying vec3 norm;
void vertex(){
 float h=textureLod(noise_map,VERTEX.xy*.043+VERTEX.zy*.071,2.).g;
 VERTEX*=.82+h*.37;
 VERTEX.x+=VERTEX.y*.19;
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec3 w=pow(abs(norm),vec3(4.));
 w/=max(.001,w.x+w.y+w.z);
 vec3 rock=texture(surface_tex,world.xy*.083).rgb*w.z+texture(surface_tex,world.zy*.083).rgb*w.x+texture(surface_tex,world.xz*.083).rgb*w.y;
 float cliff=texture(noise_map,world.xy*.032+world.zy*.027).g;
 vec3 detail=texture(surface_tex,(world.xy+world.zy)*.34).rgb;
 ALBEDO=rock*(.36+1.55*detail)*(.65+.57*cliff);
 vec3 face=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
 NORMAL=normalize(mix(NORMAL,face*sign(dot(face,NORMAL)),.56)+.37*(detail-.3));
 ROUGHNESS=.92;
}
