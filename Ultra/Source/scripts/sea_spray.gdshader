shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform sampler2D grit : filter_linear_mipmap,repeat_enable;
uniform vec3 tint;
varying float phase;
varying float seed;
void vertex(){
	seed=fract(float(INSTANCE_ID)*.72819);
	phase=fract(TIME*(.138+seed*.083)+float(INSTANCE_ID)*.314159);
	vec3 origin=MODEL_MATRIX[3].xyz;
	float climb=1.-pow(1.-phase,3.);
	origin.y+=climb*(3.5+seed*3.)-phase*phase*2.;
	origin.x-=phase*3.;
	vec3 billboard=INV_VIEW_MATRIX[0].xyz*VERTEX.x*(.47+phase);
	billboard+=vec3(.0,VERTEX.y*(.4+climb*.81),.0);
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(origin+billboard,1.);
}
void fragment(){
	vec2 p=UV*2.-1.;
	float n=texture(grit,p*.026+vec2(seed,phase*.012)).g;
	n=n*.72+texture(grit,p*.13-vec2(seed,phase*.031)).b*.28;
	float plume=1.-smoothstep(.0,1.04,length(p)+.44-n*.91);
	float life=smoothstep(.01,.17,phase)*(1.-smoothstep(.18,.95,phase));
	ALBEDO=tint;
	ALPHA=clamp(plume*life*(.38+n*.46),0.,.75);
}