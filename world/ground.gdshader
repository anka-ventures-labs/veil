shader_type spatial;
// The town's ground: five scanned surfaces laid by art/ground/cover.png, each
// breaking into the next where its joints and hollows are deepest.
#include "res://world/surface.gdshaderinc"

// r street slabs, g courtyard brick, b alley brick, a leaf litter, rest earth
uniform sampler2D cover : filter_linear_mipmap, repeat_disable;
// Slices of street, court, alley, trodden earth, leaves, dried mud.
uniform float lay[6];

void vertex() {
	SURFACE_VERTEX
}

struct Lay { vec3 albedo; vec4 relief; };

Lay read(float which, vec2 p, vec2 dx, vec2 dy) {
	float metres = surface_table[int(which)].x;
	Lay l;
	l.albedo = textureGrad(surface_albedo, vec3(p / metres, which), dx / metres, dy / metres).rgb;
	l.relief = textureGrad(surface_relief, vec3(p / metres, which), dx / metres, dy / metres);
	return l;
}

void fragment() {
	vec2 p = at.xz;
	vec2 dx = dFdx(p), dy = dFdy(p);
	vec4 c = texture(cover, p / 400.0 + 0.5);
	float inside = step(abs(p.x), 199.0) * step(abs(p.y), 199.0);
	c *= inside;
	float fine = surface_cloud(p * 1.3);
	float broad = surface_cloud(p * 0.11 + 5.0);
	// Ragged edges, as slabs and bricks go missing one by one.
	vec3 pave = clamp((c.rgb - 0.5 + (fine - 0.5) * 0.7) * 4.0 + 0.5, 0.0, 1.0);

	// Trodden loess at two sizes that never line up, cracked where rain stood.
	Lay earth = read(lay[3], p, dx, dy);
	mat2 turn = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	Lay wide = read(lay[3], turn * p * 0.31 + 7.0, turn * dx * 0.31, turn * dy * 0.31);
	vec3 albedo = mix(earth.albedo, wide.albedo, 0.5) * mix(0.72, 1.12, broad);
	// The scan is a yellower clay than Shanxi loess, near 10YR 5/3 dry.
	albedo = mix(vec3(dot(albedo, vec3(0.3, 0.6, 0.1))), albedo, 0.55) * vec3(0.80, 0.80, 0.84);
	vec4 relief = mix(earth.relief, wide.relief, 0.5);
	Lay mud = read(lay[5], p * 1.7, dx * 1.7, dy * 1.7);
	float dried = smoothstep(0.52, 0.66, surface_cloud(p * 0.31 + 40.0)) * 0.6;
	albedo = mix(albedo, mix(vec3(dot(mud.albedo, vec3(0.3, 0.6, 0.1))), mud.albedo, 0.6) * 0.72, dried);
	relief = mix(relief, mud.relief, dried);

	float hard = 0.0;
	for (int i = 0; i < 3; i++) {
		float w = pave[2 - i];
		if (w < 0.01) continue;
		Lay l = read(lay[2 - i], p, dx, dy);
		// Earth fills the joints, more of it toward the edge of the paving.
		float show = smoothstep(0.0, 0.35, w * 1.35 - (1.0 - l.relief.a) * 0.55 - (1.0 - w) * 0.35);
		vec3 dusted = mix(l.albedo, albedo, 0.10 + 0.22 * smoothstep(0.45, 0.8, fine) * (1.0 - c.r * 0.6));
		albedo = mix(albedo, dusted, show);
		relief = mix(relief, l.relief, show);
		hard = max(hard, show);
	}
	if (c.a > 0.02) {
		Lay l = read(lay[4], p, dx, dy);
		float w = smoothstep(0.35, 0.62, c.a * 0.9 + (l.relief.a - 0.6) * 0.5 + (fine - 0.5) * 0.45);
		albedo = mix(albedo, l.albedo, w);
		relief = mix(relief, l.relief, w);
		hard *= 1.0 - w;
	}
	albedo *= mix(0.86, 1.1, surface_cloud(p * 0.45 + 17.0));

	vec4 env = anka_field(at);
	// The dirt that gathers where nobody walks, at the foot of things.
	float nook = 1.0 - smoothstep(0.35, 0.8, env.x);
	albedo *= mix(vec3(1.0), vec3(0.72, 0.68, 0.62), nook * 0.6);

	float roughness = relief.z;
	float reached = veil_wet * smoothstep(0.35, 0.6, env.x);
	// Water stands in the low places and films the rest.
	float low = smoothstep(0.62, 0.36, broad * 0.6 + relief.a * 0.25 + fine * 0.15);
	float pool = smoothstep(0.55, 1.0, reached) * low;
	albedo *= mix(1.0, 0.5, reached * 0.9);
	roughness = mix(roughness, 0.28 + relief.z * 0.25, reached * 0.8);
	roughness = mix(roughness, 0.03, pool);
	vec2 tilt = (relief.xy * 2.0 - 1.0) * mix(1.0, 0.04, pool);
	vec3 n = normalize(vec3(tilt.x, 1.0, -tilt.y) + vec3(facing.x, 0.0, facing.z) * 2.0);

	vec2 open = anka_field_occlusion(env.x, env.y);
	ALBEDO = albedo;
	ROUGHNESS = roughness;
	SPECULAR = mix(0.4, 0.28, pool);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AO = open.x * mix(0.75, 1.0, relief.a);
	AO_LIGHT_AFFECT = open.y;
}
