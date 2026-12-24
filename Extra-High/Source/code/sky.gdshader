shader_type sky;
uniform sampler2D summer:filter_linear_mipmap,repeat_enable;
uniform sampler2D marine:filter_linear_mipmap,repeat_enable;
uniform sampler2D honey:filter_linear_mipmap,repeat_enable;
uniform vec3 disc=vec3(.25,.5,-.65);
uniform float coverage=.3;
uniform float daylight=1.;
uniform float clock=0.;
float hash(vec2 p){
 vec3 p3=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
 p3+=dot(p3,p3.yzx+33.33);
 return fract((p3.x+p3.y)*p3.z);
}
void sky(){
 vec3 d=EYEDIR;
 float h=max(.002,d.y);
 vec3 l=normalize(disc+vec3(0.,.0001,0.));
 float t=(atan(d.z,d.x)-atan(l.z,l.x))*.159155;
 vec2 uv=vec2(t+clock*.00017,clamp(acos(h)*.63662,.003,.997));
 float golden=1.-smoothstep(.12,.59,l.y);
 vec3 day=texture(summer,uv+vec2(.595,0.)).rgb*vec3(1.78,1.93,2.04);
 vec3 dusk=texture(honey,uv+vec2(.613,0.)).rgb*vec3(1.5,1.31,1.21);
 vec3 cloud=texture(marine,uv+vec2(.58,0.)).rgb*vec3(.57,.633,.701);
 vec3 c=mix(mix(day,dusk,golden),cloud,smoothstep(.2,.8,coverage));
 c=mix(c,vec3(1.13,1.25,1.39),.28*exp(-h*7.));
 vec3 noct=vec3(.009,.018,.046)*(1.75-h)+cloud*.007;
 noct+=smoothstep(.998,1.,hash(floor(d.xz*465.)))*smoothstep(.13,.41,d.y)*.65;
 c=mix(noct,c,daylight);
 float a=clamp(dot(d,l),.0001,1.);
 c+=mix(vec3(.4,.55,.88),vec3(1.,.79,.5),daylight)*(smoothstep(.99989,.999962,a)*11.+pow(a,340.)*1.7+pow(a,26.)*.52)*pow(1.-coverage,2.);
 // The lower hemisphere is seen in bodywork and storefront reflections.
 COLOR=mix(c,mix(vec3(.006,.009,.012),vec3(.068,.063,.056),daylight),smoothstep(.0,.125,-d.y));
}
