shader_type spatial;
render_mode cull_disabled;
uniform sampler2D rock:source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D face:filter_linear_mipmap;
uniform sampler2D mask:filter_linear_mipmap;
uniform sampler2D brick:source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D plaster:source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D stone:source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D wall:filter_linear_mipmap;
uniform sampler2D metal:source_color, filter_linear_mipmap;
uniform sampler2D rust:filter_linear_mipmap;
uniform sampler2D wood:source_color, filter_linear_mipmap;
uniform sampler2D pave:source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D signs:source_color, filter_linear_mipmap_anisotropic;
uniform float night=0.;
uniform float wet=0.;
varying vec3 p;
varying vec3 local;
varying vec3 n;
varying flat int k;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=abs(NORMAL); local=VERTEX;
 k=int(UV2.x+.5);
}
void fragment(){
 vec2 uv=n.y>.74?local.xz:vec2(n.x>.74?local.z:local.x,-local.y);
 vec3 c=pow(COLOR.rgb,vec3(2.2));
 vec3 noise=texture(mask,(p.xz+vec2(.35,-1.)*p.y)*.154).rgb;
 float r=.79;
 vec2 detail=vec2(0.);
 if(k==1){
   vec3 norm=normalize(abs(cross(dFdx(p),dFdy(p))));
   vec2 q=vec2(norm.x>norm.z?p.z:p.x,-p.y)*.193;
   if(norm.y>.71) q=p.xz*.193;
   c*=texture(rock,q).rgb*vec3(.48,.62,.676)*mix(.52,1.63,noise.g);
   c*=.53+texture(rock,q*3.1).r*1.35;
   detail=(texture(face,q).xy-.5)*1.12;
 }else if(k==2)c*=texture(brick,uv*.29).rgb*1.72;
 else if(k==3)c*=texture(plaster,uv*.31).rgb*2.08;
 else if(k==4){c*=texture(stone,uv*.27).rgb*1.68;detail=(texture(wall,uv*.27).xy-.5)*.52;}
 else if(k==5){
    vec2 q=(abs(local.z)<.2?vec2(p.x+p.z,-p.y):uv)*.65;
    c*=texture(metal,q).rgb*1.26;
    detail=(texture(rust,q).xy-.5)*.37;
    METALLIC=.52;r=.51;
 }else if(k==6)c*=texture(wood,uv*.76).rgb*2.;
 else if(k==7)c*=texture(pave,uv*.3).rgb*1.7;
 else if(k==8){
   float room=step(.51,texture(mask,floor(p.xy*.41)*.38).b);
   c*=.12+noise.r*.18;
   r=.125; METALLIC=.58;
   EMISSION=c*night*room*vec3(9.,3.2,1.1);
 }else if(k==9){
   c=texture(signs,UV).rgb;
   EMISSION=c*night*.92;
 }else if(k==10)EMISSION=c*(.35+night*6.);
 if(k!=8)c*=.62+.59*noise.r;
 NORMAL=normalize(NORMAL+vec3(detail,0.));
 ALBEDO=c*(1.-wet*.18);
 ROUGHNESS=r*(1.-wet*.33);
}
