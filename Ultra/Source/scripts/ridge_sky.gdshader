shader_type sky;
uniform bool compatibility = false;
uniform vec3 sunlight;
uniform vec3 horizon;
uniform float cover;
uniform float day;
uniform float wind;
uniform float dusk;
uniform sampler2D cirrus : filter_linear_mipmap,repeat_enable;
uniform sampler2D stratus : filter_linear_mipmap,repeat_enable;
uniform sampler2D stars : filter_linear_mipmap,repeat_enable;

void sky(){
	vec3 dir=EYEDIR;
	float elevation=asin(clamp(dir.y,-1.,1.));
	float azimuth=atan(dir.x,dir.z)/6.283185;
	float angle=azimuth-atan(sunlight.x,sunlight.z)/6.283185;
	float facing=max(0.,dot(dir,sunlight));
	float rain=smoothstep(.22,.74,cover);
	float polar=.5-max(0.,elevation)/3.141593;
	vec2 uv=vec2(.5995+angle,polar);
	// Move the apparent centre of the solar halo with the time of day.
	float sun_alt=asin(clamp(sunlight.y,0.,.99));
	uv.y-=.31831*(.66-sun_alt)*smoothstep(.0,.32,elevation)*pow(max(0.,cos(angle*6.283185)),3.);
	vec3 cloud=min(texture(cirrus,uv).rgb*vec3(1.92,2.38,3.37),vec3(3.75));
	vec3 thick=texture(stratus,vec2(.53+azimuth+wind*.002,polar)).rgb;
	thick*=vec3(.76,.845,.94)*mix(1.37,.55,smoothstep(.66,.93,cover));
	cloud*=mix(vec3(1.),vec3(.99,.44,.255),dusk)*mix(.46,1.,smoothstep(.0,.18,sun_alt));
	vec3 sky_color=mix(cloud,thick,rain);
	vec3 sun=vec3(1.,.79,.49)*(pow(facing,10.)*.53+pow(facing,244.)*3.+pow(facing,2000.)*5.+smoothstep(.99989,.999966,facing)*25.);
	sky_color=mix(sky_color,sky_color*vec3(.67,.85,1.05),smoothstep(.0,.24,dir.y)*.65*(1.-rain));
	sky_color+=sun*(1.-smoothstep(.03,.93,rain));
	vec3 night=texture(stars,vec2(azimuth,polar)).rgb*vec3(.013,.026,.057);
	night+=vec3(.7,.82,1.)*(smoothstep(.99991,.99998,dot(dir,-sunlight))*2.+.13*pow(max(0.,dot(dir,-sunlight)),90.));
	sky_color=mix(night*(1.-rain*.7),sky_color,day);
	sky_color=mix(horizon,sky_color,smoothstep(-.026,.078,dir.y));
	// A dim, irregular terrain horizon for low reflection rays.
	if (dir.y<0.) sky_color*=mix(.043,1.,smoothstep(-.16,.0,dir.y));
	if (compatibility) sky_color=pow(max(sky_color,vec3(0.)),vec3(.62));
	COLOR=sky_color;
}