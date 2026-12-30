#ifndef VEIL_LOESS
#define VEIL_LOESS
// Bare earth, the same in the town and outside it. Include after
// surface.gdshaderinc.

struct Lay { vec3 albedo; vec4 relief; };

Lay lay_read(float which, vec2 p, vec2 dx, vec2 dy) {
	float metres = surface_table[int(which)].x;
	Lay l;
	l.albedo = textureGrad(surface_albedo, vec3(p / metres, which), dx / metres, dy / metres).rgb;
	l.relief = textureGrad(surface_relief, vec3(p / metres, which), dx / metres, dy / metres);
	return l;
}

// Trodden loess at two sizes that never line up, cracked where rain stood.
Lay loess(float rammed, float dried_mud, vec2 p, vec2 dx, vec2 dy, float broad) {
	Lay earth = lay_read(rammed, p, dx, dy);
	mat2 turn = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	Lay wide = lay_read(rammed, turn * p * 0.31 + 7.0, turn * dx * 0.31, turn * dy * 0.31);
	Lay l;
	l.albedo = mix(earth.albedo, wide.albedo, 0.5) * mix(0.72, 1.12, broad);
	// The scan is a yellower clay than Shanxi loess, near 10YR 5/3 dry.
	l.albedo = mix(vec3(dot(l.albedo, vec3(0.3, 0.6, 0.1))), l.albedo, 0.55) * vec3(0.80, 0.80, 0.84);
	l.relief = mix(earth.relief, wide.relief, 0.5);
	float dried = smoothstep(0.52, 0.66, surface_cloud(p * 0.31 + 40.0)) * 0.6;
	if (dried > 0.005) {
		Lay mud = lay_read(dried_mud, p * 1.7, dx * 1.7, dy * 1.7);
		l.albedo = mix(l.albedo, mix(vec3(dot(mud.albedo, vec3(0.3, 0.6, 0.1))), mud.albedo, 0.6) * 0.72, dried);
		l.relief = mix(l.relief, mud.relief, dried);
	}
	return l;
}
#endif
