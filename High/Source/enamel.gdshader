shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint:source_color;
uniform float metalness=.54;
uniform float sheen=.24;
uniform sampler2D mask:filter_linear_mipmap;
uniform sampler2D corrosion:source_color,filter_linear_mipmap;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
 vec2 panel=vec2(p.x+p.z,-p.y);
 vec3 a=texture(mask,panel*vec2(1.47,.36)).rgb;
 vec3 b=texture(mask,panel*vec2(5.,1.5)).rgb;
 vec3 c=texture(corrosion,panel*vec2(1.35,.67)).rgb;
 float soil=(1.-smoothstep(.15,.88,p.y))*.87;
 float streak=smoothstep(.53,.87,a.r*.63+b.g*.26+b.b*.16);
 float stain=clamp(soil*(.19+.55*b.b)+streak*(.95*soil+.1),0.,.94);
 float chip=smoothstep(.68,.76,b.r*.38+b.g*.32+a.g*.29)*(.13+.84*soil);
 vec3 base=mix(tint.rgb*vec3(.76,.802,.854),c*vec3(.62,.54,.42),stain);
 ALBEDO=mix(base,c*vec3(.81,.46,.25),chip)*COLOR.rgb;
 if(p.y>.92 && p.y<1.068 && p.z>-.98 && p.z<1.52 && abs(p.x)<.824){ALBEDO*=.058;stain=.87;}
 METALLIC=metalness*(1.-stain);
 ROUGHNESS=clamp(sheen+(b.b-.5)*.064+.51*stain+chip,.11,.95);
 CLEARCOAT=(1.-stain)*max(0.,1.-sheen*1.6);
 CLEARCOAT_ROUGHNESS=.23;
}
