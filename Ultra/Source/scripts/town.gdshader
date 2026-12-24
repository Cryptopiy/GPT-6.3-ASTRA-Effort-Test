shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D masonry : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
uniform sampler2D retail : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D contacts : filter_linear_mipmap,repeat_disable;
uniform float wetness = 0.0;
uniform float dusk = 0.0;
varying vec3 model_pos;
varying vec3 street_pos;
void vertex() {
	if(round(UV2.x)==21.) {
		float offset = MODEL_MATRIX[3].x*2.7 + MODEL_MATRIX[3].z*6.8;
		float t = TIME*1.25+offset;
		// Subtle weight shifting, breathing and glances while feet stay fixed.
		float angle = smoothstep(1.46,1.58,VERTEX.y)*sin(t*.72)*.43;
		VERTEX.xz = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle))) * VERTEX.xz;
		VERTEX.x += smoothstep(.08,1.24,VERTEX.y)*sin(t*.67)*.034;
		VERTEX.y += smoothstep(.88,1.32,VERTEX.y)*sin(t*1.4)*.009;
		VERTEX.z += smoothstep(.15,.23,abs(VERTEX.x))*(1.-smoothstep(.93,1.37,VERTEX.y))*sin(t)*.021;
	}
	model_pos = VERTEX;
	street_pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}
vec2 tile(vec2 q,float k) {
	return (vec2(mod(k,4.),floor(k*.25)) + .015625 + .96875*fract(q))*vec2(.25,.5);
}
void fragment() {
	float id = round(UV2.x);
	vec3 rgb = pow(COLOR.rgb,vec3(2.2));
	float variation = sin(MODEL_MATRIX[3].x*5.31+MODEL_MATRIX[3].z*2.15);
	if (id<6. || id==8.) {
		rgb *= vec3(.91+.19*variation,.92+.09*variation,.95-.06*variation);
	}
	vec3 normal = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec2 u = dFdx(UV);
	vec2 v = dFdy(UV);
	float occlusion = min(UV2.y,1.);
	if (UV2.y>1.5) {
		float band=round(UV2.y)-2.;
		vec2 walk_uv=vec2((band*8.+UV.x)/64.,(UV.y+128.)/256.);
		occlusion*=texture(contacts,walk_uv).r;
		occlusion*=1.-.65*smoothstep(3.55,5.51,UV.x);
		float joint=abs(UV.x-1.6);
		occlusion*=.47+.53*smoothstep(.01,.39,joint);
	} else if (model_pos.z>-.3 && model_pos.z<.43 && id!=21.) {
		float dist=abs(model_pos.x);
		float seam=1.-smoothstep(.0,.28,abs(dist-5.22));
		float detail=1.-smoothstep(0.,.32,abs(model_pos.y-3.59));
		occlusion*=1.-.28*max(seam,detail);
		float canopy=(1.-smoothstep(2.42,3.06,model_pos.y))*smoothstep(.06,1.8,model_pos.y);
		occlusion*=1.-.32*canopy;
	}
	ROUGHNESS = .78;
	SPECULAR = .27;
	if (id < 7.5) {
		float scale = (id==0.) ? .53 : ((id==3.) ? .30 : ((id==4.) ? .36 : .29));
		vec2 q = UV*scale;
		vec2 st = tile(q,id);
		vec2 gx = u*vec2(.2421875,.484375)*scale;
		vec2 gy = v*vec2(.2421875,.484375)*scale;
		vec3 albedo = textureGrad(masonry, st, gx, gy).rgb;
		vec3 bump = textureGrad(relief, st, gx, gy).rgb*2.-1.;
		vec3 p = cross(dy,normal);
		vec3 r = cross(normal,dx);
		vec3 tangent = p*u.x+r*v.x;
		vec3 bitangent = p*u.y+r*v.y;
		float strength = inversesqrt(max(max(dot(tangent,tangent),dot(bitangent,bitangent)),1.e-14));
		normal = normalize(normal + (tangent*bump.x-bitangent*bump.y)*strength*.75);
		if (id==4.) albedo *= 1.87;
		if (id==2.) albedo *= 1.24;
		if (id==0.) albedo *= 1.38;
		if (id==5.) albedo *= 1.36;
		if (id==3.) albedo *= 1.97;
		if (id<5.) {
			float h = max(0.,model_pos.y);
			occlusion *= mix(.59,1.,smoothstep(0.,1.4,h));
		}
		float moisture = wetness*clamp((INV_VIEW_MATRIX * vec4(normal,0.)).y+.13,.1,1.);
		ROUGHNESS = mix(.84,.24,moisture);
		rgb *= albedo*(1.-.4*moisture);
	} else if (id<=9.) {
		if (id==9.) {
			METALLIC = .55;
			SPECULAR = .45;
			ROUGHNESS = .37;
		}
	} else if (id < 18.) {
		vec2 window = (vec2(mod(id-10.,4.),floor((id-10.)*.25)+4.)+.074+UV*.852)*vec2(.25,1./6.);
		vec3 interior = texture(retail,window).rgb;
		vec3 glint = vec3(.009,.013,.015);
		float light = .12+.86*step(.28,fract(sin(variation+id*51.)*43758.5));
		float edge = smoothstep(0.,.065,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)));
		rgb = (glint+interior*.49)*mix(.4,1.,edge);
		EMISSION = interior*vec3(1.,.58,.26)*dusk*(id<14. ? 3.2 : 1.4)*light*edge;
		SPECULAR = .31;
		ROUGHNESS = .19;
		METALLIC = .055;
	} else if (id==20.) {
		EMISSION = rgb*vec3(1.,.69,.38)*dusk*3.1;
	} else if (id==21.) {
		float phase=sin(street_pos.x*4.+street_pos.z*3.);
		float offset=sin(MODEL_MATRIX[3].x*12.18);
		float dye=smoothstep(.86,1.,model_pos.y)*(1.-smoothstep(1.38,1.48,model_pos.y));
		rgb*=mix(vec3(1.),vec3(.85+.42*offset,.83+.14*offset,.91-.29*offset),dye);
		rgb*=.96+.04*sin(model_pos.y*99.+phase);
		SPECULAR=.13;
	} else if (id>=32.) {
		float k=id-32.;
		vec2 sign_uv=(vec2(mod(k,4.),floor(k*.25))+.036+UV*.928)*vec2(.25,1./12.);
		rgb *= texture(retail, sign_uv).rgb;
		EMISSION = rgb*dusk*(k<8. ? 1.1 : (k<24. ? .35 : 0.));
		ROUGHNESS = .54;
	}
	if (id<=9. && UV2.y<1.5) {
		// Streaks below window sills, dust on lower masonry and worn paint.
		vec2 p = vec2(model_pos.x+.63*model_pos.z,model_pos.y);
		vec3 patina = texture(masonry,tile(p*vec2(.73,.097),4.)).rgb;
		float stain = .82+clamp(patina.g*1.75,0.,.26);
		float band = abs(fract((model_pos.y-4.1)/3.07)-.96);
		float damp = (1.-smoothstep(.07,.41,band)) + (1.-smoothstep(.0,1.3,model_pos.y));
		rgb *= mix(1.,stain,clamp(.44+damp*.91,0.,1.5));
	}
	NORMAL = normal;
	ALBEDO = rgb*occlusion;
}

