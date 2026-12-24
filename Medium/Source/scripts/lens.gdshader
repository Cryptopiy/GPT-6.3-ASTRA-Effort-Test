shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform float focus = 5.0;
void vertex() { POSITION = vec4(VERTEX.xy,1.,1.); }
void fragment(){
 float raw=textureLod(depth,SCREEN_UV,0.).r;
 vec3 ndc=vec3(SCREEN_UV*2.-1.,raw);
 vec4 v=INV_PROJECTION_MATRIX*vec4(ndc,1.);
 float dist=max(.01,-v.z/v.w);
 float strength=smoothstep(.27,1.65,abs(dist-focus)/max(.1,focus));
 vec3 sum=textureLod(frame,SCREEN_UV,0.).rgb;
 for(int i=1;i<=20;i++){
  float a=float(i)*2.39996;
  vec2 d=vec2(cos(a),sin(a))*sqrt(float(i))*.0022*vec2(.5625,1.);
  sum+=textureLod(frame,SCREEN_UV+d*strength,0.).rgb;
 }
 ALBEDO=sum/21.;
 ALPHA=1.;
}
