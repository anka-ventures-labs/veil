#ifndef VEIL_FIELDS
#define VEIL_FIELDS
// Ploughland as it is dealt out on the plain, the same for the hills and for
// the country one can walk. Include after surface.gdshaderinc.

float hash1(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// 1 on the drawn side of an edge, softened to the size of the pixel.
float edge(float value, float width) {
	return clamp(value / max(width, 1e-4) + 0.5, 0.0, 1.0);
}

vec3 tilth(float id) {
	// Loess as it lies, turned earth, millet stubble, winter wheat.
	if (id < 0.36) { return vec3(0.200, 0.158, 0.110); }
	if (id < 0.58) { return vec3(0.150, 0.115, 0.079); }
	if (id < 0.84) { return vec3(0.232, 0.186, 0.118); }
	return vec3(0.132, 0.128, 0.070);
}

struct Crop { vec3 albedo; vec2 bump; float baulk; float track; float across; float id; };

// grain: metres a pixel covers. mid and fine: stains, 0 to 1.
Crop field_strips(vec2 p, float grain, float mid, float fine) {
	Crop c;
	// Strips of ploughland: blocks of a few acres, each with its own run.
	vec2 q = p + (vec2(surface_cloud(p * 0.0035 + 50.0), surface_cloud(p * 0.0035 + 90.0)) - 0.5) * 90.0;
	vec2 block = floor(q / vec2(148.0, 118.0));
	q.x += 61.0 * hash1(vec2(block.y, 3.0));
	block.x = floor(q.x / 148.0);
	vec2 inside = q - block * vec2(148.0, 118.0);
	bool turned = hash1(block + 5.0) > 0.5;
	float across = turned ? inside.x : inside.y;
	float wide = mix(8.0, 19.0, hash1(block + 9.0));
	float strip = floor(across / wide);
	float id = hash1(block * 7.0 + strip + 0.5);
	vec3 crop = tilth(id) * mix(0.86, 1.14, hash1(block + strip * 3.1));
	crop *= mix(0.82, 1.16, mid) * mix(0.92, 1.08, fine);
	// Grassed baulks between strips, cart tracks between blocks.
	float baulk = 1.0 - edge(min(fract(across / wide), 1.0 - fract(across / wide)) * wide - 0.35, grain + 0.3);
	baulk *= clamp(0.9 / max(grain, 0.9), 0.25, 1.0);
	crop = mix(crop, vec3(0.155, 0.130, 0.072), baulk * 0.8);
	vec2 rimed = min(inside, vec2(148.0, 118.0) - inside);
	float track = (1.0 - edge(min(rimed.x, rimed.y) - 1.3, grain + 0.5)) * clamp(2.6 / max(grain, 2.6), 0.0, 1.0);
	crop = mix(crop, vec3(0.225, 0.182, 0.130), track);
	// Furrows.
	float furrow = sin(across * 6.2831853 / 0.72) * (1.0 - smoothstep(0.05, 0.20, grain)) * (1.0 - track) * (1.0 - baulk);
	float ploughed = id < 0.84 && id > 0.36 ? 1.0 : 0.35;
	crop *= 1.0 + 0.16 * furrow * ploughed;
	c.bump = (turned ? vec2(1.0, 0.0) : vec2(0.0, 1.0)) * cos(across * 6.2831853 / 0.72) * 0.28 * ploughed * (1.0 - smoothstep(0.05, 0.20, grain)) * (1.0 - track);
	c.albedo = crop;
	c.baulk = baulk;
	c.track = track;
	c.across = across;
	c.id = id;
	return c;
}
#endif
