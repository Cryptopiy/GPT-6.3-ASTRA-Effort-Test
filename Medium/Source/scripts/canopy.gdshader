shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaf:source_color,filter_linear_mipmap_anisotropic;
uniform bool pine;
varying vec3 pos;
varying float shade;
void vertex(){
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 shade=.76+.24*sin(MODEL_MATRIX[3].x*7.+MODEL_MATRIX[3].z*.9);
}
void fragment(){
 vec4 tex=texture(leaf,UV);
 ALPHA=tex.a;
 ALPHA_SCISSOR_THRESHOLD=.38;
 float detail=.74+.25*sin(dot(pos,vec3(1.,4.,.35)));
 ALBEDO=(tex.rgb*1.86+vec3(.022,.035,.01))*shade*(.64+.65*UV.y)*detail;
 if(pine)ALBEDO*=vec3(.52,.79,.78);
 NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(.24*sin(pos.x*8.),1.,.31*cos(pos.z*6.)));
 ROUGHNESS=.84;
 SPECULAR=.13;
}
