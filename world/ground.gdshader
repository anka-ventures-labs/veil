shader_type spatial;
// The town's ground: five scanned surfaces laid by art/ground/cover.png, each
// breaking into the next where its joints and hollows are deepest.
#include "res://world/surface.gdshaderinc"
#include "res://world/loess.gdshaderinc"

// r street slabs, g courtyard brick, b alley brick, a leaf litter, rest earth
uniform sampler2D cover : filter_linear_mipmap, repeat_disable;
// Slices of street, court, alley, trodden earth, leaves, dried mud.
uniform float lay[6];
// Metres that the cover picture is wide.
uniform float span = 400.0;

void vertex() {
	SURFACE_VERTEX
}

void fragment() {
	vec2 p = at.xz;
	vec2 dx = dFdx(p), dy = dFdy(p);
	vec4 c = texture(cover, p / span + 0.5);
	float inside = step(abs(p.x), span * 0.5 - 1.0) * step(abs(p.y), span * 0.5 - 1.0);
	c *= inside;
	// The upright bank of a cut: along it and up it, or the scan would be drawn out into stripes.
	vec2 along = vec2(dot(at.xz, vec2(-facing.z, facing.x)), at.y);
	vec2 ax = dFdx(along), ay = dFdy(along);
	if (abs(facing.y) < 0.3) { p = along; dx = ax; dy = ay; }
	float fine = surface_cloud(p * 1.3);
	float broad = surface_cloud(p * 0.11 + 5.0);
	// Ragged edges, as slabs and bricks go missing one by one.
	vec3 pave = clamp((c.rgb - 0.5 + (fine - 0.5) * 0.7) * 4.0 + 0.5, 0.0, 1.0);

	Lay bare = loess(lay[3], lay[5], p, dx, dy, broad);
	vec3 albedo = bare.albedo;
	vec4 relief = bare.relief;

	float hard = 0.0;
	for (int i = 0; i < 3; i++) {
		float w = pave[2 - i];
		if (w < 0.01) continue;
		Lay l = lay_read(lay[2 - i], p, dx, dy);
		// Earth fills the joints, more of it toward the edge of the paving.
		float show = smoothstep(0.0, 0.35, w * 1.35 - (1.0 - l.relief.a) * 0.55 - (1.0 - w) * 0.35);
		vec3 dusted = mix(l.albedo, albedo, 0.10 + 0.22 * smoothstep(0.45, 0.8, fine) * (1.0 - c.r * 0.6));
		albedo = mix(albedo, dusted, show);
		relief = mix(relief, l.relief, show);
		hard = max(hard, show);
	}
	if (c.a > 0.02) {
		Lay l = lay_read(lay[4], p, dx, dy);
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
