shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
uniform sampler2D tarmac : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D micro : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D chips : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D faults : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cobble : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stones : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gravel : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D buildings : source_color, filter_linear, repeat_disable;
uniform float mirror_amount;
uniform float wet;
varying vec3 wp;
void vertex(){ wp=VERTEX; }
float line(float x,float w,float blur){
	return 1.0-smoothstep(w-blur,w+blur,abs(x));
}
void fragment(){
	vec2 p=wp.xz;
	float x=abs(UV.x);
	float edge=UV2.x-x;
	float type=UV2.y;
	// Mix two scales of aggregate with longitudinal wear, independent of the survey grid.
	vec2 a=UV*0.153, b=UV*.354;
	vec3 grain=texture(tarmac,a).rgb;
	vec3 stone=texture(aggregate,b).rgb;
	float speck=stone.g*3.0+grain.g*1.6;
	vec2 s=UV*vec2(.07142857,.03571428)+vec2(.48,.0);
	vec3 cracks=texture(faults,s).rgb;
	vec3 scatter=texture(faults,p.yx*vec2(.055,.016)).rgb;
	float noise=texture(grit,p*.00162).r;
	float streak=texture(grit,UV*vec2(.019,.00083)).g;
	float wheel=line(x-3.98,.20,.25)+line(x-2.15,.22,.24);
	float rural=smoothstep(1030.,1470.,p.x)*smoothstep(550.,1030.,-p.y);
	float age=clamp(.24+noise*.65+rural*.4+wet*.25,0.,1.);
	float fracture=clamp(cracks.r+scatter.r*.5,0.,1.)*age;
	float patch=cracks.g*age;
	float grime=clamp(cracks.b*.45+scatter.b*.5+speck*.35,0.,1.);
	vec3 col=grain*vec3(.69,.78,.79)+vec3(stone.g)*.62;
	col*=.64+grime*.36+streak*.21+noise*.13-wheel*.13;
	col*=mix(vec3(1.),vec3(.79,.704,.597),rural*.81);
	col*=mix(vec3(1.),vec3(.74,.67,.59),rural*smoothstep(3.55,6.42,x));
	col+=vec3(.031,.023,.013)*rural*smoothstep(.35,.68,scatter.b)*(.68+.32*wheel);
	col=mix(col,col*vec3(.44,.49,.59),patch);
	vec2 bump=(texture(micro,a).rg-.5)*.64+(texture(chips,b).rg-.5)*.62;
	bump+=(texture(relief,s).rg-.5)*age*1.2;
	float paint=0.;
	float stones_factor=0.;
	if(type<1.5){
		if(type>.5){
			col*=vec3(1.69,1.66,1.58)*(1.-line(mod(UV.y,12.)-6.,.015,max(fwidth(UV.y),.016))*.39);
			fracture*=.23;
		}
		float soft=min(.16,.5*fwidth(UV.x)+.005);
		float dash=1.-smoothstep(1.93,2.1,abs(mod(UV.y,10.)-5.));
		float marks=smoothstep(9.,14.,COLOR.r*100.);
		float stripe=line(edge-.49-rural*.46,.07,soft);
		float yellow=line(x-.133,.065,soft)*mix(mix(.58,.05,rural),1.,dash);
		float scraped=smoothstep(.22,.62,grime*.62+speck*.34+streak*.16-age*.19);
		float town=1.-smoothstep(95.,155.,distance(p,vec2(-150.,95.)));
		stones_factor=1.-smoothstep(110.,127.,distance(p,vec2(290.,540.)));
		paint=marks*(1.-smoothstep(.18,.73,fwidth(UV.x)))*scraped*(1.-town*.97);
		col=mix(col,vec3(.6,.584,.502),paint*stripe*(1.-rural*.50));
		col=mix(col,vec3(.68,.415,.12),paint*yellow*(1.-rural*.25));
		float track=sin((x+noise*.055)*3.65-1.6);
		col*=1.-fracture*.9;
		col*=1.-rural*(.127+wheel*.111+track*.107-streak*.15);
		col+=vec3(.037,.022,.011)*rural*smoothstep(.48,.74,track*.26+grime*.72+scatter.g*.2);
		// Darken the recessed strip of aggregate at the verge.
		col*=1.-rural*.39*(1.-smoothstep(.08,1.26,edge+grime*.36));
		vec3 loose=texture(gravel,p*.43).rgb;
		float shoulder=1.-smoothstep(.0,.37,edge+grime*.51-.28);
		col=mix(col,loose*vec3(.59,.83,1.12),shoulder*marks);
		if(stones_factor>0.){
			col=mix(col,texture(cobble,UV*.48).rgb*.83,stones_factor);
			bump=mix(bump,texture(stones,UV*.48).rg-.5,stones_factor);
		}
	}else{
		vec3 loose=texture(gravel,p*.31).rgb;
		col=mix(loose,stone*vec3(2.,2.,1.92),type<2.5?.14:.64);
		col*=.62+streak*.35+scatter.b*.39-wheel*.26;
	}
	float pools=smoothstep(.43,.58,cracks.b*.5+scatter.b*.32+noise*.18+fracture*.34-patch*.14);
	float water=smoothstep(.11,.82,wet);
	if(type>1.5) water*=.46;
	bump*=1.-water*(.28+.66*pools);
	NORMAL_MAP=vec3(.5+bump,1.);
	ALBEDO=col*COLOR.g*(1.-wet*.51-water*pools*.32);
	ROUGHNESS=mix(.78-speck*.16-patch*.12,.43-pools*.31,water);
	SPECULAR=.32+water*.24;
	if(OUTPUT_IS_SRGB){ SPECULAR*=.26; ALBEDO*=.86; }
	if(mirror_amount>.01){
		vec2 mirror_uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
		mirror_uv+=bump*vec2(.055,.185)+.008*(scatter.bg-.5);
		vec3 echo=texture(buildings,mirror_uv).rgb;
		float fade=1.-smoothstep(29.,56.,length(VERTEX));
		float gloss=clamp(water*(.31+pools*.69)*fade*mirror_amount,0.,1.);
		float fresnel=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
		SPECULAR*=1.-gloss;
		ALBEDO*=1.-gloss*.58;
		EMISSION=echo*gloss*(.098+.57*fresnel)*(OUTPUT_IS_SRGB?.68:1.);
	}
}
