shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cliff:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D detail:repeat_enable,filter_linear_mipmap;
uniform sampler2D occlusion:repeat_enable,filter_linear_mipmap;
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 vec3 weight=pow(abs(n),vec3(5.));weight/=dot(weight,vec3(1.));
 vec2 u=vec2(p.z*.166,-p.y*.178+p.z*.051);
 vec2 v=p.xz*.155;
 vec2 w=vec2(p.x*.161,-p.y*.163-p.x*.036);
 vec3 base=texture(cliff,u).rgb*weight.x+texture(cliff,v).rgb*weight.y+texture(cliff,w).rgb*weight.z;
 vec2 bx=texture(detail,u).xy-.5;
 vec2 by=texture(detail,v).xy-.5;
 vec2 bz=texture(detail,w).xy-.5;
 vec3 bump=vec3(0.,bx.y,bx.x)*weight.x+vec3(by.x,0.,-by.y)*weight.y+vec3(bz.x,bz.y,0.)*weight.z;
 vec3 perturbed=normalize(n+(bump-n*dot(n,bump))*1.56);
 NORMAL=(VIEW_MATRIX*vec4(perturbed,0.)).xyz;
 vec3 c=pow(COLOR.rgb,vec3(2.2));
 float layer=texture(occlusion,u).r*weight.x+texture(occlusion,v).r*weight.y+texture(occlusion,w).r*weight.z;
 vec2 strata=vec2(p.x+p.z,-p.y+.26*p.x+.32*p.z);
 vec3 rock=texture(cliff,strata*vec2(.064,.209)).rgb;
 float moss=smoothstep(.04,.31,rock.g)*smoothstep(.26,.65,perturbed.y);
 ALBEDO=mix(base,vec3(dot(base,vec3(.33))),.46)*c*(.16+1.02*layer)*(.61+rock*2.35);
 ALBEDO*=mix(vec3(1.),vec3(.54,.77,.39),moss);
 AO=layer;
 ALBEDO=mix(ALBEDO,vec3(.69,.75,.81),step(.94,c.b)*smoothstep(.31,.77,n.y));
 ROUGHNESS=.83;
}
