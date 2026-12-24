shader_type sky;
uniform sampler2D clear_sky:filter_linear_mipmap;
uniform sampler2D cloud_sky:filter_linear_mipmap;
uniform sampler2D sunset:filter_linear_mipmap;
uniform vec3 sun=vec3(-.31,.4,-.77);
uniform float day=1.;
uniform float overcast=0.;
uniform float dusk=0.;
void sky(){
 vec3 d=EYEDIR;
 vec2 uv=SKY_COORDS;
 uv.y=min(.467,uv.y*.934);
 vec3 a=texture(clear_sky,uv).rgb;
 vec3 b=texture(cloud_sky,uv).rgb;
 vec3 c=texture(sunset,uv).rgb;
 vec3 col=mix(a*1.72,c*1.48,dusk);
 col=mix(col,b*1.31,overcast);
 col=mix(col,vec3(.76,.87,.96),.46*(1.-smoothstep(.015,.23,d.y)));
 col=mix(vec3(.009,.021,.055)*(.83+col*.25),col,day);
 float l=distance(d,sun);
 col+=vec3(1.,.73,.46)*(.37*exp(-3.1*l)+2.21*exp(-14.*l)+18.*exp(-92.*l))*day*(1.-overcast);
 // Ground hemisphere and skyline for distant radiance.
 if(AT_CUBEMAP_PASS){
   vec3 ground=texture(sunset,SKY_COORDS).rgb;
   col=mix(ground*vec3(.39,.42,.49)*(.04+.96*day),col,smoothstep(-.19,.075,d.y));
 }
 COLOR=col;
}
