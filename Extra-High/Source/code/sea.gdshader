shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tide:filter_linear_mipmap,repeat_enable;
uniform sampler2D coast:filter_linear,repeat_disable;
varying vec2 p;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 float waves=sin(p.x*.62+sin(p.y*.38)+TIME*1.7)+sin(p.y*.79+p.x*1.11+TIME*2.67)*.31;
 VERTEX.y+=.32*waves;
}
void fragment(){
 vec3 a=texture(tide,p*vec2(.036,.024)+vec2(TIME*.019,0.)).rgb;
 vec3 b=texture(tide,p.yx*vec2(.053,.102)-TIME*.016).rgb;
 vec3 c=texture(tide,p*.006).rgb;
 float edge=texture(coast,p/4096.+.5).r;
 float spray=smoothstep(.43,.88,edge+b.r*.33)*smoothstep(.26,.65,a.r+.34*b.g);
 float wave=sin(p.x*.58+TIME*1.83+a.r*3.+c.x*6.);
 float crest=smoothstep(.68,.94,wave*.18+.66*a.r+.34*b.g);
 vec2 drift=texture(tide,p.yx*vec2(.016,.008)+TIME*.0015).rg;
 float swell=sin(p.x*.291+p.y*.139+TIME*1.72+drift.x*7.+c.r*8.+a.r*1.7);
 float breaker=smoothstep(.7,.99,swell)*smoothstep(.39,.73,c.r*.56+a.r*.24+drift.y*.2+.24*edge);
 breaker*=1.-smoothstep(56.,153.,distance(CAMERA_POSITION_WORLD.xz,p));
 float foam=clamp(smoothstep(.51,.76,.49*a.r+.31*b.r+.54*edge+.08*wave)+spray*.43+breaker*.64,0.,1.);
 vec3 blue=mix(vec3(.011,.037,.048),vec3(.033,.102,.127),c.r+.2*edge);
 NORMAL=normalize((VIEW_MATRIX*vec4(.56*(a.r-.5)+.22*(b.b-.5)+wave*.125,1.,.57*(b.r-.5),0.)).xyz);
 ALBEDO=mix(blue*.76,vec3(.78,.856,.92),clamp(foam+.76*crest,0.,1.));
 ROUGHNESS=.34+.44*foam;
 SPECULAR=.28;
}
