shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D frame : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 disc;
uniform float strength;
uniform float daylight;
uniform float damp;
float luma(vec3 c) { return dot(c,vec3(.2126,.7152,.0722)); }
void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 px=SCREEN_PIXEL_SIZE;
	vec3 raw=textureLod(frame,uv,0.).rgb;
	vec3 blur=textureLod(frame,uv+vec2(px.x,0.),0.).rgb+textureLod(frame,uv-vec2(px.x,0.),0.).rgb;
	blur+=textureLod(frame,uv+vec2(.0,px.y),0.).rgb+textureLod(frame,uv-vec2(.0,px.y),0.).rgb;
	vec3 c=raw+clamp((raw-blur*.25)*.37,vec3(-.035),vec3(.035));
	float y=luma(raw);
	// Subtle cool shadows and a warm shoulder in direct sunlight.
	float amber=daylight*(1.-damp);
	c*=mix(vec3(.958,.995,1.016),vec3(1.055,1.012,.954),amber*smoothstep(.04,.69,y));
	c+=vec3(.009,.014,.017)*(1.-smoothstep(.0,.32,y));
	c-=vec3(.013,.012,.01)*daylight*(1.-smoothstep(.36,.88,y));
	c*=1.-.145*smoothstep(.16,.76,length(uv-.5));
	if (strength>.001){
		float visible=.0;
		for(int j=-1;j<2;j++){
			for(int i=-1;i<2;i++){
				vec2 p=disc+vec2(float(i),float(j))*vec2(.006,.011);
				visible+=smoothstep(.66,.99,luma(textureLod(frame,p,0.).rgb))/9.;
			}
		}
		float d=length((uv-disc)*vec2(px.y/px.x,1.));
		float scatter=.33*exp(-d*3.51)+.62*exp(-d*13.8);
		c+=vec3(1.,.61,.195)*scatter*strength*visible;
	}
	COLOR=vec4(clamp(c,.0,1.),1.);
}