shader_type spatial;
render_mode cull_disabled;
uniform vec3 lacquer:source_color=vec3(.68,.68,.68);
uniform sampler2D stains:filter_linear_mipmap,repeat_enable;
uniform int finish=0;
varying vec3 p;
varying vec3 n;
void vertex(){p=VERTEX;n=NORMAL;}
void fragment(){
 vec2 uv=vec2(p.x+p.z,p.y+.065*p.z);
 vec3 a=texture(stains,uv*vec2(1.65,.85)).rgb;
 vec3 b=texture(stains,(p.xz+vec2(.52,p.y))*.75).rgb;
 float vertical=(1.-abs(normalize(n).y))*(1.-smoothstep(.59,1.11,p.y)*.87);
 float runs=smoothstep(.51,.91,a.g+.21*(b.g-.5));
 float rust=smoothstep(.55,.82,.59*a.g+.41*a.r+.17*(a.b-.5))*vertical;
 float dust=1.-smoothstep(.07,.84,p.y+.145*(a.r-.5));
 float patina=(dust*.69+.29*runs+rust*.85)*vertical;
 vec3 paint=mix(lacquer*(.835+.16*b.r),vec3(.118,.089,.057),clamp(patina,0.,.85));
 paint=mix(paint,vec3(.21,.068,.018),rust*dust*.96);
 ALBEDO=paint*COLOR.r;
 METALLIC=(finish==1?.09:(finish==2?.82:.61))*(1.-min(patina,1.));
 ROUGHNESS=clamp((finish==1?.79:.234)+patina*.46+.06*(b.b-.5),.17,.92);
 CLEARCOAT=finish==1?0.:.86*(1.-dust);
 CLEARCOAT_ROUGHNESS=.23;
 SPECULAR=.56;
}
