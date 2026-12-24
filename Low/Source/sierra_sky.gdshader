shader_type sky;
uniform float light_level=1.;
uniform float overcast=0.;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
void sky(){
 vec3 d=EYEDIR;
 float h=max(.0,d.y);
 float twilight=1.-smoothstep(.05,.77,light_level);
 vec3 top=mix(vec3(.115,.36,.68),vec3(.065,.11,.29),twilight);
 vec3 edge=mix(vec3(1.34,1.27,1.13),vec3(1.,.37,.145),twilight);
 vec3 col=mix(edge,top,smoothstep(.0,.49,pow(h,.62)));
 vec2 uv=d.xz/max(.07,h)*.005;
 float a=texture(grain,uv).r*.62+texture(grain,uv*2.6).r*.26+texture(grain,uv*6.4).r*.12;
 col=mix(col,vec3(1.7,1.62,1.5),smoothstep(.54,.69,a)*.78*smoothstep(.023,.15,h));
 float theta=atan(d.x,d.z);
 float ridge=.061+.023*sin(8.*theta)+.013*sin(24.*theta)+.0035*sin(92.*theta)+.003*sin(158.*theta);
 col=mix(col,vec3(.52,.60,.71),1.-smoothstep(ridge-.001,ridge,h));
 col=mix(col,vec3(.39,.48,.59),1.-smoothstep(.56*ridge-.002,.56*ridge,h));
 if(LIGHT0_ENABLED){
  float sun=max(0.,dot(d,LIGHT0_DIRECTION));
  col+=vec3(1.,.78,.48)*(pow(sun,42.)*.37+smoothstep(.99978,.99985,sun)*3.);
 }
 COLOR=mix(col,vec3(.55,.64,.71)*(.42+a*1.12),overcast);
}
