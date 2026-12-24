shader_type sky;
uniform vec3 horizon : source_color;
uniform vec3 zenith : source_color;
uniform float lightness;
uniform float overcast;
uniform float clock;
uniform sampler2D clear_map:filter_linear_mipmap,repeat_enable;
uniform sampler2D mist_map:filter_linear_mipmap,repeat_enable;
void sky(){
 vec2 uv=SKY_COORDS;
 uv.x+=.22+clock*.0001;
 uv.y=min(.495,uv.y);
 vec3 sun=texture(clear_map,uv).rgb*2.15;
 vec3 dim=texture(mist_map,uv).rgb*vec3(.69,.78,.9);
 vec3 scene=mix(sun,dim,smoothstep(.03,.54,overcast));
 float elev=max(EYEDIR.y,0.);
 vec3 skycol=mix(horizon,scene*max(.12,lightness),smoothstep(.0,.105,elev));
 vec3 noct=mix(horizon,zenith,smoothstep(.0,.35,elev))*.57;
 COLOR=mix(noct,skycol,smoothstep(.0,.42,lightness));
}
