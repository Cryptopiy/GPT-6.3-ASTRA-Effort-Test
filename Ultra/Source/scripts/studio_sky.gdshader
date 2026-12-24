shader_type sky;
// Overhead diffusion panels, a strip light along the cove and the floor's
// broad horizon. The SubViewport stays transparent behind the car.
void sky() {
    vec3 n=normalize(EYEDIR);
    vec3 c=mix(vec3(.016,.017,.021),vec3(.22,.24,.31),smoothstep(-.58,.04,n.y));
    c*=1.-.77*smoothstep(.04,.9,n.y);
    c+=vec3(.46,.51,.57)*(1.-smoothstep(.03,.092,abs(n.y-.15)));
    vec2 top=abs(n.xz)/max(n.y,.0001);
    float softbox=(1.-smoothstep(.18,.24,abs(top.x-.69)))*(1.-smoothstep(1.82,1.96,top.y));
    c+=mix(vec3(2.94,3.35,3.8),vec3(3.35,3.22,2.95),step(0.,n.x))*softbox;
    c+=vec3(.68,.72,.76)*(1.-smoothstep(.042,.073,abs(top.y-.95)));
    COLOR=c;
}
