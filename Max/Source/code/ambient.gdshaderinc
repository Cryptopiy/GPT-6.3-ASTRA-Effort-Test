uniform sampler2D cavities : filter_linear_mipmap,repeat_disable;
float city_shade(vec2 p) {
 vec2 uv;
 uv=(p-vec2(13.289,1048.879))/512.+vec2(.5);
 if(all(lessThan(abs(uv-.5),vec2(.497))))return texture(cavities,(uv+vec2(0.,0.))/vec2(3.,2.)).r;
 uv=(p-vec2(-982.780,547.576))/512.+vec2(.5);
 if(all(lessThan(abs(uv-.5),vec2(.497))))return texture(cavities,(uv+vec2(1.,0.))/vec2(3.,2.)).r;
 uv=(p-vec2(730.393,-1724.079))/512.+vec2(.5);
 if(all(lessThan(abs(uv-.5),vec2(.497))))return texture(cavities,(uv+vec2(2.,0.))/vec2(3.,2.)).r;
 uv=(p-vec2(1148.572,-1770.091))/512.+vec2(.5);
 if(all(lessThan(abs(uv-.5),vec2(.497))))return texture(cavities,(uv+vec2(0.,1.))/vec2(3.,2.)).r;
 uv=(p-vec2(1575.007,1287.048))/512.+vec2(.5);
 if(all(lessThan(abs(uv-.5),vec2(.497))))return texture(cavities,(uv+vec2(1.,1.))/vec2(3.,2.)).r;
 uv=(p-vec2(-966.321,-269.191))/512.+vec2(.5);
 if(all(lessThan(abs(uv-.5),vec2(.497))))return texture(cavities,(uv+vec2(2.,1.))/vec2(3.,2.)).r;
 return 1.;
}
