shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform bool burning;
uniform bool dusk;
uniform float seconds;
varying vec4 data;

float hash21(vec2 p){
	vec3 f=fract(vec3(p.xyx)*vec3(.1031,.1023,.1099));
	f+=dot(f,f.yzx+19.17);
	return fract((f.x+f.y)*f.z);
}
float noise2(vec2 x){
	vec2 i=floor(x),f=fract(x);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),
			   mix(hash21(i+vec2(0.,1.)),hash21(i+1.),f.x),f.y);
}
float cloud(vec2 p) {
	return .57*noise2(p)+.28*noise2(p*2.14+vec2(5.,7.))+.15*noise2(p*4.63);
}
void vertex(){
	data=INSTANCE_CUSTOM;
	// Preserve per-instance scale while billboarding in a paused photo camera.
	vec4 pivot=MODELVIEW_MATRIX[3];
	MODELVIEW_MATRIX=mat4(vec4(length(MODEL_MATRIX[0].xyz),0.,0.,0.),
						vec4(0.,length(MODEL_MATRIX[1].xyz),0.,0.),
						vec4(0.,0.,1.,0.), pivot);
}
void fragment(){
	// x is the normalized age, y the seed, z the opacity, w the smoke grade.
	float seed=data.y*123.;
	vec2 p=UV*2.-1.;
	vec3 color;
	float alpha;
	if (burning){
		float h=1.-UV.y;
		vec2 q=vec2(UV.x*3.+seed,h*3.2-seconds*3.7);
		float eddies=cloud(q);
		float curl=sin(5.*h-10.*seconds+seed)*.07+(.5-eddies)*.86;
		float x=abs(p.x+curl*(.3+h));
		float d=x+.74*h+.28*h*h+.44*abs(.55-eddies)-.08*sin(seconds*11.+seed);
		float a=1.-smoothstep(.76,.97,d);
		alpha=a*smoothstep(.0,.18,h)*(1.-smoothstep(.70,.99,h))*data.z;
		float hot=clamp(1.-d+.18,0.,1.);
		color=mix(vec3(2.3,.055,.002),vec3(3.,.35,.008),smoothstep(.16,.50,hot));
		color=mix(color,vec3(5.,2.4,.39),smoothstep(.52,.9,hot));
	}else{
		float radial=length(p);
		float billow=cloud(p*1.9+vec2(seed,seed*.25+data.x*1.3));
		float boundary=radial+.52*(.5-billow);
		float soft=(1.-smoothstep(.36,.94,boundary))*(1.-smoothstep(.86,1.,radial));
		float light=.66+billow*.86-.3*p.y;
		vec3 haze=mix(vec3(.39,.44,.48),vec3(.029,.033,.04),data.w);
		color=haze*light*(dusk?.29:1.);
		alpha=soft*data.z*(.61+billow*.72);
	}
	if(OUTPUT_IS_SRGB) color=pow(color,vec3(.4545));
	ALBEDO=color;
	ALPHA=clamp(alpha,0.,1.);
}
