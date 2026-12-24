shader_type spatial;
render_mode cull_disabled;
varying vec3 pos;
uniform float wet;
uniform vec3 driver;
uniform vec3 heading;
uniform bool lights;
uniform sampler2D asphalt_tex: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cobble: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cracks: filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D bump: hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain: filter_linear_mipmap,repeat_enable;
void vertex(){pos=VERTEX;}
void fragment(){
 vec2 uv=pos.xz;
 vec3 g=texture(grain,uv*.087).rgb;
 vec3 a=texture(cracks,uv/15.+(g.b-.5)*.003).rgb;
 vec3 b=texture(cracks,uv.yx/29.).rgb;
 float dust=g.g-.5;
 float patches=max(a.g,b.g*.61);
 float split=max(a.r,b.r*.82);
 float stone=step(.51,UV.x);
 vec3 tex=texture(asphalt_tex,uv*.182).rgb;
 vec3 road=vec3(dot(tex,vec3(.43,.43,.14)))*vec3(1.41,1.55,1.77);
 road*=.64+.57*a.b+.34*(b.b-.5)+dust*.29;
 road=mix(road,road*.43,patches);
 road=mix(road,texture(cobble,uv*.31).rgb*vec3(1.,1.02,1.13),stone);
 if(COLOR.r>.85){
  float paint=smoothstep(.32,.68,g.g*.5+g.b*.29+.21*a.b);
  road=mix(road,COLOR.rgb*vec3(.68,.56,.47),paint*.83*(1.-stone));
 }else if(COLOR.r>.5 && COLOR.b<.48){
  road=COLOR.rgb*(.25+.51*g.g)*(.56+a.b);
 }else if(COLOR.r>.49){
  road*=1.33;
 }
 float pit=smoothstep(.75,.85,b.b*.4+a.b*.54+split*.19);
 road*=1.-.96*max(split,pit);
 float pool=smoothstep(.445,.536,.57*a.b+.43*b.b+.041*dust);
 vec2 n=texture(bump,uv*.182).xy*2.-1.;
 NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(n.x*.084*(1.-pool*wet*.91),1.,n.y*.084*(1.-pool*wet*.91)));
 ROUGHNESS=mix(.83-.2*patches,.43-.401*pool,wet);
 SPECULAR=.29+wet*.38;
 ALBEDO=road*(1.-wet*.63);
 vec2 offset=pos.xz-driver.xz;
 vec2 car=vec2(dot(offset,heading.xz),dot(offset,vec2(heading.z,-heading.x)));
 vec2 delta=max(abs(car)-vec2(1.82,.77),vec2(0.));
 float contact=(1.-smoothstep(.0,.79,length(delta)))*(1.-smoothstep(.17,1.2,abs(pos.y-driver.y)));
 ALBEDO*=1.-.81*contact;
 SPECULAR*=1.-.82*contact;
 if(lights){vec2 d=pos.xz-driver.xz;float z=dot(d,heading.xz);float x=abs(dot(d,vec2(heading.z,-heading.x)));EMISSION=ALBEDO*vec3(1.,.96,.82)*2.25*(1.-smoothstep(6.,46.,z))*smoothstep(1.,5.,z)*(1.-smoothstep(.08,.31,x/max(4.,z+6.)));}
}
