shader_type spatial;
render_mode world_vertex_coords;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
uniform sampler2D bathymetry : repeat_disable, filter_linear;
uniform float wet;
varying vec3 wp;
varying float swell;
float sea(vec2 p,float t){
	return .54*sin(p.x*.51+p.y*.26+t*1.35+sin(p.y*.35))+.27*sin(dot(p,vec2(.73,-.60))+t*1.8)+.19*sin(p.x*1.48+p.y*.36+t*2.39);
}
void vertex(){
	vec2 axis=VERTEX.xz/6250.;
	vec2 p=floor(CAMERA_POSITION_WORLD.xz/32.)*32.+axis*(185.+6065.*axis*axis*axis*axis);
	VERTEX.xz=p;
	swell=sea(p,TIME);
	VERTEX.y+=swell*(.72+wet*.36)*smoothstep(1130.,1490.,p.x);
	wp=VERTEX;
}
void fragment(){
	vec2 p=wp.xz;
	float t=TIME;
	float depth=-texture(bathymetry,p/4100.+.5).r*.035;
	float shore=1.-smoothstep(.19,.49,depth);
	vec3 tide=texture(grit,p*.00031+vec2(.00018,0.)*t).rgb;
	p+=13.*(tide.gb-.5)+3.1*texture(grit,p*.00163).gr;
	float tier=sea(p,t);
	vec3 a=texture(grit,p*vec2(.0053,.0021)+vec2(.004,.002)*t).rgb;
	vec3 b=texture(grit,p.yx*vec2(.013,.029)-vec2(.009,-.007)*t).rgb;
	vec3 c=texture(grit,p*vec2(.067,.029)+vec2(.022,.007)*t).rgb;
	float surge=smoothstep(.35,1.08,swell*.36+tier*.61+a.r*.32);
	float crest=smoothstep(.44,.82,a.b*.4+b.g*.36+c.r*.24+surge*.52-.13);
	float wash=smoothstep(.45,.87,a.g*.51+b.r*.29+c.g*.2+shore*.41-.08);
	float littoral=1.-smoothstep(1.,75.,abs(p.x-1710.-sin(p.y*.067)*9.));
	float comb=sin(dot(p,vec2(.48,.22))+1.64*t+a.g*3.1+b.b*.86);
	float breakwater=smoothstep(.42,.95,comb)*smoothstep(.21,.7,a.b*.72+b.r*.28);
	float reefs=1.-smoothstep(41.,137.,length(p-vec2(1782.,-1517.)));
	float white=clamp(crest*(.24+.79*surge)*(.41+1.23*tide.r)+wash*shore+smoothstep(.3,.55,shore)*.37+wash*littoral*.63+breakwater*(.11+1.1*reefs)*(.09+1.57*tide.g)+reefs*wash*.89,0.,1.);
	white*=smoothstep(700.,1200.,p.x);
	vec2 ripple=(a.rg-.5)*.49+(b.bg-.5)*.29+(c.gr-.5)*.18;
	ripple+=vec2(cos(.51*p.x+p.y*.26+t*1.35)*.13,sin(p.x*.7-p.y*.6+t*1.8)*.081);
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(ripple.x,0.,ripple.y));
	vec3 water=mix(vec3(.009,.059,.077),vec3(.076,.19,.207),.12+tide.b*.25+surge*.39+shore*.3);
	ALBEDO=mix(water,vec3(.84,.9,.91),white);
	ROUGHNESS=mix(.29,.62,white);
	SPECULAR=.19;
}