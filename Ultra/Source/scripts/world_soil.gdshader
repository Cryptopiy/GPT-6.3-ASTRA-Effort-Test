shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
uniform sampler2D scrub : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leaves : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sand : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D face : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float wet;
uniform bool outcrop = false;
varying vec3 wp;
varying vec3 n;
void vertex(){
	wp=VERTEX;
	n=normalize(NORMAL);
}
void fragment(){
	vec2 p=wp.xz;
	vec3 patch = texture(grit,p*.00142).rgb;
	vec3 macro = texture(grit,p*.000142).rgb;
	float steep=1.-abs(n.y);
	float north=smoothstep(490.,805.,-p.y+macro.b*83.);
	float desert=smoothstep(476.,822.,p.y+60.*macro.r)*(1.-smoothstep(66.,412.,p.x));
	float coast=smoothstep(954.,1480.,p.x+macro.g*50.);
	float stone=outcrop ? 1.:smoothstep(.06,.32,steep+.1*patch.g);
	float snow=smoothstep(212.,310.,wp.y+20.*patch.g-74.*steep+25.*macro.r);
	float beach=(1.-smoothstep(1.7,9.,wp.y+patch.b*1.5))*coast;
	vec3 col=vec3(0.);
	if(!outcrop){
		vec3 moss=texture(scrub,p*.069).rgb;
		vec3 litter=texture(leaves,p*.27).rgb;
		vec3 loose=texture(sand,p*.135).rgb;
		float banks=1.-smoothstep(1.,5.,COLOR.r*255.+patch.x*2.7+litter.r*3.);
		vec3 grass=vec3(.39,.64,.41)*moss.r*mix(.56,1.43,macro.b);
		grass*=mix(vec3(1.),vec3(.48,.53,.73),north);
		grass=mix(grass,litter*vec3(.52,.56,.47),banks*.72);
		col=mix(grass,loose*vec3(1.5,1.3,1.05),desert);
		col=mix(col,loose*vec3(1.91,2.25,2.49),beach);
		col*=.51+patch.b*.56+macro.b*.29;
	}
	if(stone>.001){
		vec3 weights=pow(abs(n),vec3(5.));
		weights/=max(dot(weights,vec3(1.)),.001);
		vec3 a=wp*vec3(.121,-.128,.121);
		vec3 rock_col=texture(rock,a.zy).rgb*weights.x+texture(rock,a.xz).rgb*weights.y+texture(rock,a.xy).rgb*weights.z;
		vec2 dx=texture(face,a.zy).rg-.5;
		vec2 dy=texture(face,a.xz).rg-.5;
		vec2 dz=texture(face,a.xy).rg-.5;
		vec3 relief=vec3(0.,dx.y,dx.x)*weights.x+vec3(dy.x,0.,-dy.y)*weights.y+vec3(dz.x,dz.y,0.)*weights.z;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*relief*stone*1.85);
		rock_col=pow(rock_col,vec3(1.31))*1.28;
		vec3 granite=mix(vec3(dot(rock_col,vec3(.23,.64,.13))),rock_col,.35);
		granite*=mix(vec3(.41,.44,.45),vec3(1.66,1.1,.84),desert)*(.52+patch.g*.43+macro.b*.56);
		// Fine inclined seams and moss on ledges in the humid cut.
		float maritime=coast*north;
		if (maritime>.01) {
			vec2 strata=vec2(wp.z+.64*wp.x,wp.y+.19*wp.z-.26*wp.x);
			vec3 inclusions=texture(rock,strata*vec2(.24,-.38)+.04*patch.xy).rgb;
			vec3 vein=texture(grit,strata*vec2(.00062,.0031)).rgb;
			float ledge=smoothstep(.48,.78,abs(n.y)*.28+.47*patch.g+.35*vein.r+.22*inclusions.g);
			float seam=smoothstep(.19,.62,vein.g*.45+rock_col.r+.22*inclusions.r);
			vec3 granite_detail=granite*vec3(1.34,1.25,1.09)*(.34+.78*seam+1.12*inclusions.g);
			vec3 moss=vec3(.039,.062,.032)*(.15+patch.g*.61+inclusions.g*2.7);
			granite=mix(granite,mix(granite_detail,moss,ledge*.88),maritime);
		}
		granite*=mix(.45,1.,smoothstep(.15,3.,wp.y));
		col=mix(col,granite,stone);
	}
	col=mix(col,vec3(.71,.79,.87),snow);
	ALBEDO=col*(1.-wet*.35);
	ROUGHNESS=.88-wet*.27;
}