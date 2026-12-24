shader_type spatial;
render_mode cull_disabled;
varying vec3 pos;
uniform float wet;
uniform vec3 driver;
uniform vec3 heading;
uniform bool lights;
void vertex(){pos=VERTEX;}
void fragment(){
 float noise=fract(sin(dot(floor(pos.xz*16.),vec2(12.9898,78.233)))*43758.5453);
 ALBEDO=pow(COLOR.rgb,vec3(1.35))*(.95+noise*.09)*(1.-wet*.32);
 float puddle=sin(pos.z*.73+sin(pos.x*.5))*sin(pos.x*.86+sin(pos.z*.52));
 float patch=smoothstep(.26,.92,puddle)*wet;
 ALBEDO=mix(ALBEDO,ALBEDO*.71+vec3(.036,.071,.107),patch);
 ROUGHNESS=.85-.46*wet-.31*patch;
 SPECULAR=.38+.34*wet;
 if(lights){vec2 d=pos.xz-driver.xz;float z=dot(d,heading.xz);float x=abs(dot(d,vec2(heading.z,-heading.x)));EMISSION=ALBEDO*vec3(1.,.96,.82)*2.25*(1.-smoothstep(6.,46.,z))*smoothstep(1.,5.,z)*(1.-smoothstep(.08,.31,x/max(4.,z+6.)));}
 NORMAL=(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;
}
