shader_type spatial;
// The ground one can walk outside the walls. Its height is a picture that the
// vertices read, so every level of detail stands on the same land. By the
// walls it is the town's own earth, at the outer edge the hills' own fields.
#include "res://nature/air.gdshaderinc"
#include "res://world/surface.gdshaderinc"
#include "res://world/loess.gdshaderinc"
#include "res://nature/fields.gdshaderinc"

// A height a metre, the first at `corner`.
uniform highp sampler2D heights : filter_nearest, repeat_disable;
// Normal x and z, sky seen, bare rock.
uniform sampler2D land : filter_linear_mipmap_anisotropic, repeat_disable;
// Wood, ploughland, trodden, scree.
uniform sampler2D cover : filter_linear_mipmap_anisotropic, repeat_disable;
// The skyline of this ground toward the winter sun, in the bearings of dusk.gdshaderinc.
uniform sampler2D dusk_a : filter_linear, repeat_disable;
uniform sampler2D dusk_b : filter_linear, repeat_disable;
uniform vec2 corner;
uniform vec2 far_corner;
// Rammed earth, dried mud, leaves, rock, gravel.
uniform float lay[5];

varying flat vec3 eye;
varying vec4 east;
varying vec4 west;

void vertex() {
	vec2 q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - corner;
	VERTEX.y += texelFetch(heights, ivec2(q + 0.5), 0).r;
	SURFACE_VERTEX
	eye = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	vec2 uv = (q + 0.5) / (far_corner - corner + 1.0);
	vec4 a = textureLod(dusk_a, uv, 0.0), b = textureLod(dusk_b, uv, 0.0);
	east = a * a * 1.2;
	west = b * b * 1.2;
}

float sunlit(vec3 to) {
	const float BEARING[8] = { 116.0, 125.0, 136.0, 152.0, 208.0, 224.0, 234.0, 243.0 };
	float bearing = mod(degrees(atan(to.x, -to.z)) + 360.0, 360.0);
	float line = bearing < 116.0 ? east.x : west.w;
	for (int k = 0; k < 7; k++) {
		if (bearing >= BEARING[k] && bearing < BEARING[k + 1]) {
			float a = k < 4 ? east[k] : west[k - 4], b = k < 3 ? east[k + 1] : west[k - 3];
			line = mix(a, b, (bearing - BEARING[k]) / (BEARING[k + 1] - BEARING[k]));
		}
	}
	return smoothstep(-0.02, 0.05, asin(clamp(to.y, -1.0, 1.0)) - line);
}

float grey(vec3 c) { return dot(c, vec3(0.3, 0.6, 0.1)); }

// A scan on a steep face, from its two sides. slope: its hollows and normals
// on the world's axes in xyz, height of the relief in w.
vec3 cliff(float which, vec3 q, vec3 n, float size, out vec4 slope) {
	vec2 w = pow(abs(n.xz), vec2(3.0));
	w /= w.x + w.y;
	vec2 a = q.zy * size, b = q.xy * size;
	Lay s = lay_read(which, a, dFdx(a), dFdy(a)), t = lay_read(which, b, dFdx(b), dFdy(b));
	vec2 u = s.relief.xy * 2.0 - 1.0, v = t.relief.xy * 2.0 - 1.0;
	slope = vec4(v.x * w.y, u.y * w.x + v.y * w.y, u.x * w.x, s.relief.a * w.x + t.relief.a * w.y);
	return s.albedo * w.x + t.albedo * w.y;
}

void fragment() {
	vec2 p = at.xz;
	vec2 dx = dFdx(p), dy = dFdy(p);
	vec2 uv = (p - corner + 0.5) / (far_corner - corner + 1.0);
	vec4 a = texture(land, uv);
	vec4 c = texture(cover, uv);
	float grain = max(length(dFdx(at)), length(dFdy(at)));
	vec3 n = vec3(a.r * 2.0 - 1.0, 0.0, a.g * 2.0 - 1.0);
	n.y = sqrt(max(1.0 - dot(n, n), 0.02));
	float steep = length(n.xz) / n.y;
	vec2 down = n.xz / max(length(n.xz), 1e-3);
	float broad = surface_cloud(p * 0.11 + 5.0);
	float mid = surface_cloud(p * 0.13 + 11.0);
	float fine = surface_cloud(p * 1.3);
	float specks = surface_cloud(p * 0.9 + 29.0);
	float wide = surface_cloud(p * 0.021 + 3.0);
	vec2 off = max(max(vec2(-190.0, -210.0) - p, p - vec2(190.0, 210.0)), vec2(0.0));
	float out_ = length(off);
	float close = 1.0 - smoothstep(3.0, 34.0, out_ + (broad - 0.5) * 16.0);

	Lay bare = loess(lay[0], lay[1], p, dx, dy, broad);
	vec3 town = bare.albedo * mix(0.86, 1.1, surface_cloud(p * 0.45 + 17.0));
	float rubbed = grey(bare.albedo) / 0.150;
	vec3 bump = vec3((bare.relief.x * 2.0 - 1.0), 0.0, -(bare.relief.y * 2.0 - 1.0));
	float roughness = bare.relief.z;
	float hollow = bare.relief.a;

	// Dry grass and earth, as it lies where nobody ploughs.
	vec3 albedo = vec3(0.205, 0.163, 0.114) * mix(0.78, 1.18, wide) * mix(0.9, 1.1, mid) * mix(1.0, rubbed, 0.8);
	vec3 straw = vec3(0.215, 0.172, 0.102) * mix(0.72, 1.2, specks) * mix(0.75, 1.15, surface_noise(p * 9.0));
	float grassy = smoothstep(0.36, 0.62, mid * 0.6 + fine * 0.4) * (1.0 - c.b);
	albedo = mix(albedo, straw, grassy * 0.7);

	// Ploughland, its strips the same as those of the hills beyond.
	float held = smoothstep(0.35, 0.65, c.g + (mid - 0.5) * 0.4);
	if (held > 0.0) {
		Crop field = field_strips(p, grain, mid, specks);
		albedo = mix(albedo, field.albedo * mix(1.0, rubbed, 0.75), held);
		bump.xz += field.bump * held * 1.4;
	}
	// Banks of raw loess between the treads, upright and pale, with roots in them.
	float bank = smoothstep(0.42, 0.75, steep) * (1.0 - a.a);
	if (bank > 0.01) {
		vec4 s;
		vec3 raw = cliff(lay[0], at, n, 0.9, s);
		raw = mix(vec3(grey(raw)), raw, 0.6) * vec3(0.92, 0.86, 0.80) * mix(0.75, 1.15, surface_cloud(vec2(dot(p, vec2(0.7, 0.7)) * 0.8, at.y * 0.35)));
		raw = mix(raw, straw * 0.8, smoothstep(0.45, 0.7, fine) * 0.5);
		albedo = mix(albedo, raw, bank);
		bump = mix(bump, s.xyz, bank);
		hollow = mix(hollow, s.w, bank);
	}

	// Needles and oak leaves under the wood, thick in the hollows.
	float litter = smoothstep(0.28, 0.62, c.r + (mid - 0.5) * 0.6 + (fine - 0.5) * 0.3);
	if (litter > 0.01) {
		Lay l = lay_read(lay[2], p, dx, dy);
		mat2 turn = mat2(vec2(0.62, 0.78), vec2(-0.78, 0.62));
		Lay k = lay_read(lay[2], turn * p * 0.47 + 3.0, turn * dx * 0.47, turn * dy * 0.47);
		vec3 leaves = mix(l.albedo, k.albedo, 0.45);
		// Pine needles are a redder, darker brown than the broad leaves of the scan.
		leaves = mix(leaves, grey(leaves) * vec3(1.42, 0.98, 0.56), smoothstep(0.35, 0.65, wide) * 0.6) * mix(0.72, 1.05, broad);
		float w = smoothstep(0.25, 0.6, litter + (l.relief.a - 0.6) * 0.5);
		albedo = mix(albedo, leaves, w);
		bump = mix(bump, vec3(l.relief.x * 2.0 - 1.0, 0.0, 1.0 - l.relief.y * 2.0), w);
		roughness = mix(roughness, l.relief.z, w);
		hollow = mix(hollow, l.relief.a, w);
	}
	// Far off one sees no blade, but the brown of thickets.
	float bush = surface_cloud(p * 2.1 + 7.0) * 0.5 + surface_cloud(p * 0.62 + 19.0) * 0.5;
	float scrub = clamp(c.r * 1.2 + smoothstep(0.2, 0.5, steep) * 0.35, 0.0, 1.0) * (1.0 - c.g) * (1.0 - c.b);
	float clump = smoothstep(0.60 - 0.3 * scrub, 0.72 - 0.25 * scrub, bush + (wide - 0.5) * 0.25) * smoothstep(0.05, 0.3, scrub);
	vec3 brush = mix(vec3(0.100, 0.083, 0.056), vec3(0.135, 0.082, 0.042), smoothstep(0.45, 0.7, wide)) * mix(0.75, 1.2, specks);
	albedo = mix(albedo, brush, clump * mix(0.35, 0.8, smoothstep(25.0, 90.0, distance(at, eye))));

	if (c.a > 0.03) {
		Lay l = lay_read(lay[4], p * 1.6, dx * 1.6, dy * 1.6);
		float w = smoothstep(0.35, 0.65, c.a + (l.relief.a - 0.6) * 0.7 + (fine - 0.5) * 0.6);
		vec3 stones = grey(l.albedo) * vec3(1.12, 1.0, 0.84) * mix(0.8, 1.25, specks);
		albedo = mix(albedo, stones, w);
		bump = mix(bump, vec3(l.relief.x * 2.0 - 1.0, 0.0, 1.0 - l.relief.y * 2.0) * 1.3, w);
		hollow = mix(hollow, l.relief.a, w);
	}

	// Beds of grey Ordovician limestone, stained by the loess above them.
	float rock = smoothstep(0.30, 0.70, a.a + (mid - 0.5) * 0.45 + (fine - 0.5) * 0.3 + (hollow - 0.6) * 0.2);
	if (rock > 0.01) {
		vec4 s, t;
		vec3 one = cliff(lay[3], at, n, 0.55, s);
		vec3 two = cliff(lay[3], at.yxz * vec3(1.0, 1.0, 1.0) + 13.0, n.yxz + vec3(0.001), 0.13, t);
		two = cliff(lay[3], at + 13.0, n, 0.13, t);
		float along = dot(p, vec2(-down.y, down.x));
		float bed = at.y + (surface_cloud(p * 0.03) - 0.5) * 9.0;
		float beds = surface_cloud(vec2(bed * 0.62, along * 0.018));
		float thin = surface_cloud(vec2(bed * 2.9 + 60.0, along * 0.06));
		float crack = surface_cloud(vec2(along * 0.7, at.y * 0.11) + 12.0);
		vec3 stone = vec3(grey(one)) * mix(0.55, 1.45, grey(two) / 0.2 * 0.5) * vec3(1.10, 1.0, 0.86);
		stone *= mix(0.70, 1.30, beds) * mix(0.84, 1.16, thin) * mix(0.66, 1.14, crack);
		// Water leaves black runs and rust on a face, and lichen on what faces north.
		float runs = smoothstep(0.55, 0.78, surface_cloud(vec2(along * 0.55 + 40.0, at.y * 0.045)));
		stone *= mix(vec3(1.0), vec3(0.42, 0.41, 0.42), runs * 0.7);
		stone = mix(stone, stone * vec3(1.35, 0.98, 0.66), smoothstep(0.5, 0.72, surface_cloud(vec2(along * 0.21, bed * 0.3) + 80.0)) * 0.6);
		// Earth and grass hold on the ledges.
		float ledge = smoothstep(0.75, 0.93, n.y + (fine - 0.5) * 0.25);
		stone = mix(stone, straw * 0.85, ledge * 0.55);
		albedo = mix(albedo, stone, rock);
		bump = mix(bump, s.xyz * 1.2 + t.xyz * 1.1 + vec3(down.x, 0.0, down.y) * (beds - 0.5) * 0.9 + vec3(-down.y, 0.0, down.x) * (crack - 0.5) * 0.8, rock);
		hollow = mix(hollow, min(s.w, mix(1.0, t.w, 0.7)), rock);
		roughness = mix(roughness, 0.9, rock);
	}

	// Feet and wheels: pale dust, hard and bare.
	float trod = smoothstep(0.30, 0.62, c.b + (fine - 0.5) * 0.45 + (mid - 0.5) * 0.2);
	vec3 dust = town * mix(1.0, 1.16, c.b);
	albedo = mix(albedo, dust, trod * (1.0 - rock * 0.6));
	bump = mix(bump, vec3(bare.relief.x * 2.0 - 1.0, 0.0, 1.0 - bare.relief.y * 2.0), trod * (1.0 - rock));
	albedo = mix(albedo, town, close * (1.0 - rock));
	bump = mix(bump, vec3(bare.relief.x * 2.0 - 1.0, 0.0, 1.0 - bare.relief.y * 2.0), close * (1.0 - rock));

	vec4 env = anka_field(at);
	float nook = 1.0 - smoothstep(0.35, 0.8, env.x);
	albedo *= mix(vec3(1.0), vec3(0.72, 0.68, 0.62), nook * 0.6);
	float reached = veil_wet * smoothstep(0.35, 0.6, env.x);
	float low = smoothstep(0.62, 0.36, broad * 0.6 + bare.relief.a * 0.25 + fine * 0.15) * smoothstep(0.12, 0.02, steep);
	float pool = smoothstep(0.55, 1.0, reached) * low * max(c.b, close);
	albedo *= mix(1.0, 0.5, reached * 0.9);
	roughness = mix(roughness, 0.28 + bare.relief.z * 0.25, reached * 0.8);
	roughness = mix(roughness, 0.03, pool);
	n = normalize(n + bump * mix(1.0, 0.04, pool));

	vec4 fog;
	vec3 lost = veil_air(eye, at, fog);
	FOG = fog;
	vec2 open = anka_field_occlusion(env.x, env.y);
	ALBEDO = albedo * lost;
	ROUGHNESS = roughness;
	SPECULAR = mix(0.25, 0.28, pool);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AO = min(open.x, a.b) * mix(0.72, 1.0, hollow) * mix(1.0, 0.8, clump * rock);
	AO_LIGHT_AFFECT = open.y * step(a.b * 0.98, 2.0);
}

void light() {
	float open = LIGHT_IS_DIRECTIONAL ? sunlit((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz) : 1.0;
	float to = max(dot(NORMAL, LIGHT), 0.0);
	// Rough ground with grass on it keeps its brightness to the edge.
	float off = length(max(max(vec2(-190.0, -210.0) - at.xz, at.xz - vec2(190.0, 210.0)), vec2(0.0)));
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * open * mix(to, sqrt(to) * 0.72, 0.35 * smoothstep(10.0, 140.0, off)) / PI;
	vec3 h = normalize(VIEW + LIGHT);
	float a2 = ROUGHNESS * ROUGHNESS * ROUGHNESS * ROUGHNESS + 1e-4;
	float d = dot(NORMAL, h);
	d = d * d * (a2 - 1.0) + 1.0;
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * open * to * min(a2 / (PI * d * d) * 0.01 / max(to + 0.1, 0.1), 40.0);
}
