shader_type spatial;
render_mode cull_disabled;
uniform sampler2D field_map:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D det:filter_linear_mipmap,repeat_enable;
uniform sampler2D cliff:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D rock_n:filter_linear_mipmap,repeat_enable;
uniform sampler2D dust:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D dirt_n:filter_linear_mipmap,repeat_enable;
uniform sampler2D noise_map:filter_linear_mipmap,repeat_enable;
uniform float wet;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
 vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 if(n.y<0.)n=-n;
 vec3 detail=texture(noise_map,p.xz*.013).rgb;
 vec2 uv=p.xz*.182;
 vec3 meadow=texture(field_map,uv).rgb;
 float a=smoothstep(.12,.52,1.-n.y+.34*(detail.r-.4));
 float sand=max(smoothstep(710.,1130.,p.z)*smoothstep(-1050.,-510.,-p.x),1.-smoothstep(1.,6.,p.y));
 vec3 soil=texture(dust,p.xz*.157).rgb*vec3(1.49,1.39,1.22);
 vec3 green=mix(vec3(.24,.39,.2),vec3(.61,.65,.31),detail.r)*(.74+.81*detail.g);
 green=mix(green,vec3(.31,.43,.32),smoothstep(54.,141.,p.y));
 vec3 c=mix(meadow*green,soil,sand);
 vec2 buv=vec2(p.x+p.z,-p.y)*.103;
 vec3 rock=texture(cliff,buv).rgb*mix(vec3(.64,.74,.85),vec3(1.2,.8,.58),sand);
 vec2 bump=mix(texture(det,uv).rg,texture(dirt_n,p.xz*.157).rg,sand)-.5;
 bump=mix(bump,texture(rock_n,buv).rg-.5,a);
 c=mix(c,rock,a);
 c=mix(c,vec3(.615,.68,.75)*(.69+meadow.r),smoothstep(146.,183.,p.y+detail.r*14.)*(1.-a*.7));
 NORMAL=normalize((VIEW_MATRIX*vec4(n+vec3(bump.x,0.,bump.y)*.48,0.)).xyz);
 ALBEDO=c*(1.-wet*.66);
 ROUGHNESS=.91-wet*.65;
}
