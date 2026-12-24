shader_type spatial;
render_mode cull_disabled;
uniform sampler2D brick:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D old:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D stone:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D stain:repeat_enable,filter_linear_mipmap;
uniform float night;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 float dirt=texture(stain,world.xy*.28+world.zy*.21).g;
 vec3 c=COLOR.rgb;
 ROUGHNESS=.84;
 if(UV2.x>4.5) EMISSION=vec3(2.4,1.74,.94)*night;
 else if(UV2.x>3.5){c*=.6+dirt;METALLIC=.54;ROUGHNESS=.42;}
 else if(UV2.x>2.5){float room=fract(sin(floor(world.x/2.5)+floor(world.z/2.5)+floor(world.y/3.))*176.31);
 c*=.53+dirt*.51+room*.44;
 if(room>.62)EMISSION=vec3(.38,.218,.088)*night;
 c*=.85+.15*smoothstep(.15,.23,fract(world.y*8.));ROUGHNESS=.14;METALLIC=.44;}
 else if(UV2.x>1.5)c*=texture(stone,UV*.37).rgb*2.7;
 else if(UV2.x>.5)c*=(UV2.y>.5?texture(old,UV*.18).rgb:texture(brick,UV*.17).rgb)*1.95;
 ALBEDO=c*(.74+.46*dirt);
}
