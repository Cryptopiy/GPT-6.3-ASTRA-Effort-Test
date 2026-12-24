shader_type spatial;
render_mode cull_disabled;
void vertex(){
 float phase=TIME*1.86+MODEL_MATRIX[3].x*1.134+MODEL_MATRIX[3].z*.243;
 float turn=.215*sin(phase*.37)*smoothstep(1.44,1.52,VERTEX.y);
 mat2 angle=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)));
 VERTEX.xz=angle*VERTEX.xz;
 NORMAL.xz=angle*NORMAL.xz;
 VERTEX.z+=.009*cos(phase)*smoothstep(.78,1.37,VERTEX.y);
 VERTEX.x+=.016*sin(phase*.43)*smoothstep(.34,1.17,VERTEX.y);
 VERTEX.y+=.005*sin(phase)*smoothstep(.98,1.39,VERTEX.y);
}
void fragment(){
 ALBEDO=pow(COLOR.rgb,vec3(2.2))*.8;
 ROUGHNESS=.84;
 SPECULAR=.24;
}
