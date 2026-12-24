// One shared 15 x 13 floating point texture per chassis. Each row is a
// longitudinal section. RGB is measured displacement in metres, A is roof Y.
// Only this sampled displacement moves geometry, including on a total loss.
uniform sampler2D frame_field : filter_nearest, repeat_disable;
uniform vec3 frame_map; // cells/m along X and Z, floor height in Y
uniform float wreck;
uniform float damage;
varying float wear;
varying vec3 panel;

void vertex() {
	panel = VERTEX;
	// Invert the non-rectangular rest cage exactly as frame.sample() does.
	vec2 lane = clamp(panel.xz*frame_map.xz+vec2(2.,6.),vec2(0.),vec2(4.,12.));
	ivec2 xz = min(ivec2(lane),ivec2(3,11));
	vec2 f = lane-vec2(xz);
	vec4 section0 = texelFetch(frame_field,ivec2(0,xz.y),0);
	vec4 section1 = texelFetch(frame_field,ivec2(0,xz.y+1),0);
	float height = max(.01,mix(section0.a,section1.a,f.y)-frame_map.y);
	float h = clamp((panel.y-frame_map.y)*2./height,0.,2.);
	int row = min(int(h),1);
	float fy = h-float(row);
	ivec2 base = ivec2(xz.x+5*row,xz.y);

	// Interpolate the eight *displacements*, not absolute positions. Exterior
	// trim retains its offset from the cage even outside its bounding volume.
	vec3 a = texelFetch(frame_field,base,0).rgb;
	vec3 b = texelFetch(frame_field,base+ivec2(1,0),0).rgb;
	vec3 c = texelFetch(frame_field,base+ivec2(5,0),0).rgb;
	vec3 d = texelFetch(frame_field,base+ivec2(6,0),0).rgb;
	vec3 e = texelFetch(frame_field,base+ivec2(0,1),0).rgb;
	vec3 g = texelFetch(frame_field,base+ivec2(1,1),0).rgb;
	vec3 j = texelFetch(frame_field,base+ivec2(5,1),0).rgb;
	vec3 k = texelFetch(frame_field,base+ivec2(6,1),0).rgb;
	vec3 bottom0 = mix(a,b,f.x);
	vec3 top0 = mix(c,d,f.x);
	vec3 bottom1 = mix(e,g,f.x);
	vec3 top1 = mix(j,k,f.x);
	vec3 near_frame = mix(bottom0,top0,fy);
	vec3 far_frame = mix(bottom1,top1,fy);
	vec3 delta = mix(near_frame,far_frame,f.y);
	VERTEX = panel+delta;

	// Analytic cofactor of the deformation gradient transports the normal
	// through stretch, shear and rotation, including the sloping sections.
	vec3 dx = mix(mix(b-a,d-c,fy),mix(g-e,k-j,fy),f.y)*frame_map.x;
	vec3 dy = mix(top0-bottom0,top1-bottom1,f.y)*(2./height);
	vec3 dz = (far_frame-near_frame-dy*(.5*h*(section1.a-section0.a)))*frame_map.z;
	vec3 fx = vec3(1.,0.,0.)+dx;
	vec3 fv = vec3(0.,1.,0.)+dy;
	vec3 fz = vec3(0.,0.,1.)+dz;
	vec3 n = cross(fv,fz)*NORMAL.x + cross(fz,fx)*NORMAL.y + cross(fx,fv)*NORMAL.z;
	if (dot(n,n)>.000001) { NORMAL = normalize(n); }

	// Green strain vanishes under pure translation or rotation. Use it to
	// reveal scuffed paint and cracks even on highly localised glancing hits.
	vec3 stretch = vec3(dot(fx,fx),dot(fv,fv),dot(fz,fz))-vec3(1.);
	vec3 shear = vec3(dot(fx,fv),dot(fv,fz),dot(fz,fx));
	float strain = .5*sqrt(dot(stretch,stretch)+2.*dot(shear,shear));
	wear = clamp(strain*.82+length(delta)*.60,0.,1.);
}
float noise21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx)*vec3(0.1031,0.1030,0.0973));
	p3 += dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
