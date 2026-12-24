shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grass:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D path:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D rock:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D mask:filter_linear_mipmap;
varying vec3 p;
varying float slope;
void vertex(){p=VERTEX;slope=abs(NORMAL.y);}
void fragment(){
 if(dot(NORMAL,VIEW_MATRIX[1].xyz)<0.) NORMAL=-NORMAL;
 vec3 f=texture(mask,p.xz*.017).rgb;
 vec3 meadow=texture(grass,p.xz*.19).rgb;
 vec3 grit=texture(path,p.xz*.26).rgb;
 vec3 cliff=texture(rock,(p.xz+p.y*.63)*.088).rgb;
 vec3 c=mix(meadow*vec3(.62,.75,.56),grit*.84,smoothstep(.86,1.23,COLOR.r/COLOR.g+f.r*.25));
 c=mix(cliff,c,smoothstep(.58,.88,slope+f.g*.15));
 ALBEDO=c*(.6+.81*f.b)*pow(COLOR.rgb,vec3(1.4))*2.1;
 ROUGHNESS=.93;
}
