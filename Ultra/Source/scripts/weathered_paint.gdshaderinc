// Coating in rest coordinates. Deformation must advect the oxidised streaks
// with the panel, including for a bumper tumbling independently of the car.
uniform float ageing = 0.0;
uniform float water_film = 0.0;
uniform vec3 scale_to_body = vec3(1.0);
float mottling(vec2 p) {
    vec2 k = floor(p);
    vec2 f = fract(p);
    f *= f*(3.0-2.0*f);
    return mix(mix(noise21(k), noise21(k+vec2(1.,0.)), f.x),
               mix(noise21(k+vec2(0.,1.)), noise21(k+vec2(1.)), f.x), f.y);
}
void finish_metal(vec3 xyz, inout vec3 pigment, inout float metallic, inout float roughness, inout float clear_coat) {
    vec3 local = xyz*scale_to_body;
    vec2 sheet = vec2(xyz.x+.866*xyz.z, xyz.y-.31*xyz.z+.11*xyz.x);
    vec2 upright = vec2(xyz.x+xyz.z*.56,xyz.y);
    float shoulder = smoothstep(.72,.93,abs(local.x));
    float stern = smoothstep(.84,.94,local.z);
    float low = 1.-smoothstep(.20,.64,local.y);
    // Streaks originate beneath trim, with irregular spacing and length.
    float broad = mottling(sheet*8.);
    float detail = mottling(sheet*76.);
    float fleck = mottling(sheet*255.);
    float grain = noise21(floor(sheet*812.));
    float x = upright.x + .005*broad + .002*detail;
    float plume = mottling(vec2(x*4.2,xyz.y*2.7));
    float run = mottling(vec2(x*19.,xyz.y*2.7));
    float fine = mottling(vec2(x*107.,xyz.y*4.1));
    float line = mottling(vec2(x*221.,xyz.y*17.));
    float under_lamp = 1.-smoothstep(.47,.57,local.y);
    float drip = smoothstep(.42,.86,run*.40 + fine*.24 + line*.23 + detail*.13);
    float tracks = min(1., stern*1.35 + shoulder*.58)*under_lamp*drip;
    tracks *= .43 + .82*smoothstep(.22,.74,plume);
    float flakes = smoothstep(.47,.80,detail*.35+fleck*.36+grain*.29);
    float dust = (.48*low+.13*shoulder)*(.28+.62*broad+.28*detail+.28*flakes);
    float grime = smoothstep(.3,.84,.62*plume+.38*detail);
    dust += stern*(.226*under_lamp*grime+.057*flakes);
    dust += .04*(broad+detail+flakes);
    float fade = .096*detail+.115*fleck+.095*grain;
    float dirt = clamp((dust+tracks*.665+low*flakes*.29)*ageing,0.,.86);
    float oxide = smoothstep(.43,.91,(tracks*.92+low*.11)*(.42+flakes))*ageing*.87;
    vec3 earth = mix(vec3(.026,.023,.019),vec3(.107,.084,.058),broad);
    vec3 rust = mix(vec3(.058,.024,.009),vec3(.295,.102,.026),detail);
    pigment *= 1.+(fade-.317)*ageing;
    pigment = mix(pigment,earth,dirt);
    pigment = mix(pigment,rust,oxide);
    metallic *= 1.-dirt*.78;
    roughness = mix(roughness,.83,dirt*.74) + (fleck-.5)*.068*ageing;
    float bead = smoothstep(.79,.95,detail*.44+fleck*.56);
    roughness = mix(roughness,.119,water_film*.56);
    roughness += (.15*bead-.022*detail)*water_film;
    pigment *= 1.-bead*.39*water_film;
    clear_coat = mix(clear_coat*(1.-dirt),.91,water_film*.52);
}
