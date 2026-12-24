shader_type sky;
uniform vec3 horizon : source_color;
uniform vec3 sun_dir;
uniform float cloudiness;
uniform float stars;
uniform float dusk;
uniform sampler2D clear_map : repeat_enable,filter_linear_mipmap;
uniform sampler2D cloud_map : repeat_enable,filter_linear_mipmap;
void sky(){
 vec3 d=EYEDIR;
 float solar=max(0.,dot(d,sun_dir));
 float yaw=atan(sun_dir.z,sun_dir.x);
 vec2 uv=vec2((atan(d.z,d.x)-yaw)*.15915494+.595,acos(clamp(d.y,-1.,1.))*.31830989);
 vec3 fair=min(texture(clear_map,uv).rgb,vec3(3.2))*vec3(1.22,1.47,1.69);
 vec3 gray=texture(cloud_map,uv+vec2(.137,0.)).rgb*vec3(.45,.5,.56);
 float cloud=smoothstep(.36,.79,cloudiness);
 vec3 c=mix(fair,gray,cloud)*mix(vec3(1.),vec3(1.23,.77,.52),dusk);
 c=mix(horizon*1.34,c,smoothstep(-.026,.108,d.y));
 c+=vec3(1.,.674,.35)*(.52*pow(solar,16.)+2.6*pow(solar,350.)+16.*smoothstep(.9999,.999985,solar))*(1.-cloud*.97);
 float speck=fract(sin(dot(floor((d.xy+d.zy*.46)*435.),vec2(132.11,16.31)))*43377.);
 c=mix(c,vec3(.006,.011,.029)+.016*gray+smoothstep(.9987,.9998,speck)*(1.-cloud)*.68,stars);
 COLOR=mix(c*vec3(.078,.082,.086),c,smoothstep(-.176,.002,d.y));
}
