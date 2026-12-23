#include "res://world/surface.gdshaderinc"
// world/surface.gdshaderinc for small things.
//
// The tint of a prop may go above one, since the darkest scans stand in for
// pale new timber, so COLOR.rgb holds the square root of a sixth of it.
// UV2.y of 2 to 3 is clean metal, its tint the metal's own colour, and 4 to 5
// is bronze under a patina, 6 to 7 glazed or fired clay. All are polished by the part after the point.

Surface made_read(vec2 uv, vec2 uv2, vec4 colour, bool front) {
	vec4 tint = vec4(colour.rgb * colour.rgb * 6.0, colour.a);
	float kind = uv2.y;
	if (kind < 1.5) { return surface_read(uv, uv2, tint, front); }
	float shine = fract(kind);
	Surface s = surface_read(uv, vec2(uv2.x, 0.0), vec4(vec3(1.0), colour.a), front);
	float grey = dot(s.albedo, vec3(0.3, 0.5, 0.2)) / 0.3;
	float spot = surface_cloud(uv * 9.0 + at.xz * 0.3);
	if (kind > 5.5) {
		float pooled = surface_cloud(uv * vec2(14.0, 5.0) + at.xz * 0.3);
		float pin = smoothstep(0.80, 0.86, surface_noise(uv * 260.0));
		s.albedo = tint.rgb * (0.80 + 0.40 * pooled) * (1.0 - 0.35 * pin) * mix(0.72, 1.0, smoothstep(0.1, 0.7, colour.a));
		s.roughness = clamp(mix(0.85, 0.07, shine) + 0.10 * spot, 0.08, 1.0);
		s.normal = normalize(mix(vec3(0.5, 0.5, 1.0), s.normal, 0.12 + 0.3 * (1.0 - shine)));
		s.metallic = 0.0;
		return s;
	}
	float speck = surface_noise(uv * 140.0) * 0.5 + surface_noise(uv * 47.0) * 0.5;
	s.metallic = 1.0;
	s.albedo = tint.rgb * mix(1.0, grey, 0.35) * (0.86 + 0.28 * spot);
	s.roughness = clamp(mix(0.75, 0.18, shine) + (speck - 0.5) * 0.18 + (spot - 0.5) * 0.24, 0.08, 1.0);
	s.normal = normalize(mix(vec3(0.5, 0.5, 1.0), s.normal, 0.35));
	if (kind > 3.5) {
		// Verdigris in the hollows and where rain stands; brown where hands pass.
		float open = colour.a;
		float green = smoothstep(0.34, 0.72, spot * 0.7 + speck * 0.25 + (1.0 - open) * 0.35);
		vec3 patina = mix(vec3(0.075, 0.105, 0.075), vec3(0.17, 0.235, 0.175), smoothstep(0.5, 0.9, speck * 0.6 + spot * 0.4));
		s.albedo = mix(s.albedo, patina, green * 0.85);
		s.metallic = mix(0.85, 0.05, green);
		s.roughness = mix(s.roughness, 0.8, green);
	} else {
		// Tarnish and old rust gather in the corners.
		float dull = smoothstep(0.45, 0.85, spot * 0.6 + speck * 0.3 + (1.0 - colour.a) * 0.3);
		s.albedo = mix(s.albedo, tint.rgb * vec3(0.30, 0.22, 0.16), dull * 0.7);
		s.roughness = mix(s.roughness, 0.7, dull * 0.6);
	}
	return s;
}
