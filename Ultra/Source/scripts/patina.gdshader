shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
uniform sampler2D patina : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 wp;
void vertex(){ wp=VERTEX; }
void fragment(){
	vec3 rust=texture(patina,UV*vec2(.52,1.14)+floor(wp.xz*.012)).rgb;
	float scale=texture(grain,wp.xz*.17+wp.y*.061).g;
	if(UV2.x<.5){
		float pits=smoothstep(.04,.31,rust.g+scale*.61);
		ALBEDO=mix(rust*vec3(.65,.27,.11),vec3(.24,.138,.07),pits*.44)*(.58+scale*4.2);
		METALLIC=.22+.24*pits;
		ROUGHNESS=.75-.32*pits;
	}else if(UV2.x<1.5){
		float sap=texture(grain,vec2(wp.x+wp.z,wp.y*.054)*1.13).r;
		ALBEDO=vec3(.148,.089,.056)*(.27+sap*6.)*smoothstep(-.15,.42,UV.y);
		ROUGHNESS=.88;
	}else{
		ALBEDO=vec3(.094,.071,.056);
		METALLIC=.58;
		ROUGHNESS=.48;
	}
}