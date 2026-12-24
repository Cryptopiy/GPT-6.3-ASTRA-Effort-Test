shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D foliage : source_color, filter_linear_mipmap, repeat_disable;
uniform float wet = 0.;
varying vec3 tint;
varying vec3 canopy_normal;
varying float threshold;

void vertex() {
    canopy_normal = normalize((MODELVIEW_MATRIX * vec4(NORMAL,0.)).xyz);
    vec3 origin = MODEL_MATRIX[3].xyz;
    float seed = fract(sin(dot(origin.xz,vec2(4.398,9.722))) * 5926.071);
    float dry = 0.5 + 0.5 * sin(dot(origin.xz,vec2(.17,.067)) + seed * 2.5);
    tint = COLOR.rgb * mix(vec3(.61,.86,.91),vec3(1.32,1.04,.69), dry);
    tint *= .69 + seed * .53;
    if (UV.y < .25 && UV.x < .5) {
        tint *= vec3(1.82,1.71,1.69);
    }
    if (UV.y > .75 && UV.x > .5 && UV.x < .75 && UV2.y > 0.) {
        tint *= 2.45;
    }
    float dist = distance(CAMERA_POSITION_WORLD,origin);
    threshold = mix(.46,.29,smoothstep(12.,97.,dist));
    if (UV2.y > 0.) {
        vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
        float phase = TIME*1.83 + dot(p.xz,vec2(.62,.44));
        float flutter = sin(phase) + .25*sin(2.6*phase+p.y);
        VERTEX.xz += vec2(.020,.007) * flutter * UV2.y * (1. + wet*1.4);
    }
}

void fragment() {
    vec4 leaf = texture(foliage, UV, -.35);
    // Hide paper-thin edge-on sprays while retaining the long palm fronds.
    vec3 surface = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    if (UV.y < .75) {
        leaf.a *= smoothstep(.024, .17, abs(dot(surface,VIEW)));
    }
    if (UV.y < .25 && UV.x < .5) {
        vec2 st = fract(UV*4.)-.5;
        float fringe = smoothstep(.065,.24,dot(st,st));
        leaf.a *= mix(1., clamp(leaf.g*4.8, .14, 1.), fringe);
    }
    ALPHA = leaf.a;
    ALPHA_SCISSOR_THRESHOLD = threshold;
    NORMAL = normalize(canopy_normal);
    vec3 colour = leaf.rgb * tint;
    ALBEDO = mix(colour,vec3(dot(colour,vec3(.21,.72,.07))),.21) * (1. - .31 * wet);
    ROUGHNESS = .92 - .32 * wet;
    SPECULAR = .12 + .14 * wet;
}

