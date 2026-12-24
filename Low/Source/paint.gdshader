shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec4 paint_color:source_color;
uniform sampler2D dirt:repeat_enable,filter_linear_mipmap;
uniform vec3 offset;
uniform float finish;
uniform float metalness;
uniform float damage=0.;
uniform float end_z=2.;
uniform float wet=0.;
varying vec3 local_pos;
void vertex(){
 local_pos=VERTEX+offset;
}
void fragment(){
 float edge=pow(1.-max(0.,dot(normalize(NORMAL),normalize(VIEW))),3.);
 float gloss=1.-finish;
 vec3 base=paint_color.rgb*(.71+.29*smoothstep(.19,.84,local_pos.y));
 float stripe=smoothstep(.0,.15,local_pos.y-.41)*smoothstep(.0,.26,.82-local_pos.y);
 base+=vec3(.028,.045,.065)*edge*gloss+base*.09*stripe;
 float stress=sin(240.*local_pos.y+5.*sin(local_pos.z*6.)+2.*sin(local_pos.x*28.));
 float wear=smoothstep(.985,.999,stress)*smoothstep(.4,.92,abs(local_pos.z)/end_z)*damage;
 vec2 uv=vec2(local_pos.x+local_pos.z*.83,local_pos.y);
 float muck=texture(dirt,uv*vec2(.55,.41)).g;
 float streak=texture(dirt,uv*vec2(2.4,.16)).g;
 float dust=(1.-smoothstep(.24,.78,local_pos.y))*smoothstep(.32,.68,.55*muck+.45*streak);
 base=mix(base,vec3(.113,.071,.042),dust*.61);
 ALBEDO=mix(base,vec3(.17,.16,.15),wear)*(1.-.87*smoothstep(.65,1.,damage));
 ROUGHNESS=max(.09,finish+.46*dust-.1*wet+.24*wear);
 METALLIC=metalness;
 CLEARCOAT=gloss*.65;
 CLEARCOAT_ROUGHNESS=.23;
}
