shader_type spatial;
// Heads and bare hands. The colour picture's alpha is the share of hair, the
// relief picture holds the normal in R and G and gloss in B. On the vertices:
// R open sky, G how sharply the surface curves, B eye, A mouth.
#include "light.gdshaderinc"

#include "res://people/per_mesh.gdshaderinc"
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2DArray weave : filter_linear_mipmap_anisotropic, repeat_enable;
// Hands keep only their light and dark, as the root of a quarter.
uniform bool is_ratio = false;
PER_MESH vec4 dye_skin = vec4(0.62, 0.44, 0.33, 1.0);
// Dyes come in linear light. a: how grey
PER_MESH vec4 dye_hair = vec4(0.028, 0.022, 0.02, 0.0);
// x ruddiness, y stubble, z dirt, w seed
PER_MESH vec4 looks = vec4(0.3, 0.0, 0.2, 0.0);
// How she makes herself up: x lips, y how red, z brows and the line of the
// lid. w: how light the eyes are, for anyone.
PER_MESH vec4 paint = vec4(0.0);

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 base = texture(picture, UV);
	vec3 r = texture(relief, UV).rgb;
	float eye = smoothstep(0.4, 0.6, COLOR.b);
	float hair = is_ratio ? 0.0 : base.a * (1.0 - eye) * (1.0 - COLOR.a);
	if (is_ratio) {
		vec3 q = base.rgb;
		// The picture is read as a colour; undo that.
		q = mix(q * 12.92, 1.055 * pow(q, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, q));
		q = q * q * 4.0;
		// The reds of the photographed palms are stronger than a face's.
		base.rgb = dye_skin.rgb * 1.08 * mix(vec3(dot(q, vec3(0.3, 0.5, 0.2))), q, 0.2);
		base.rgb = mix(base.rgb, dot(base.rgb, vec3(0.3, 0.55, 0.15)) * vec3(1.08, 1.0, 0.86), 0.10);
	}
	if (paint.z > 0.0 && !is_ratio) {
		float brow = smoothstep(0.060, 0.045, abs(abs(UV.x - 0.5) - 0.088)) * smoothstep(0.028, 0.016, abs(UV.y - 0.306));
		hair = mix(hair, smoothstep(0.06, 0.55, hair), brow * paint.z);
	}
	vec3 n = vec3(r.rg * 2.0 - 1.0, 0.0);
	n.z = sqrt(max(1.0 - dot(n.xy, n.xy), 0.0));
	vec3 smooth_normal = normalize(NORMAL);
	NORMAL = normalize(TANGENT * n.x + BINORMAL * n.y + smooth_normal * n.z);
	float skin = 1.0 - eye - hair;
	vec3 c = base.rgb;
	if (!is_ratio) {
		// Weather: red where blood runs near the surface, then dirt.
		vec2 f = (UV - vec2(0.5, 0.42)) * vec2(1.0, 1.0);
		float cheek = exp(-dot((vec2(abs(f.x) - 0.13, f.y)) / vec2(0.07, 0.06), (vec2(abs(f.x) - 0.13, f.y)) / vec2(0.07, 0.06)));
		float nose = exp(-dot(f / vec2(0.035, 0.07), f / vec2(0.035, 0.07)));
		c *= mix(vec3(1.0), vec3(1.10, 0.86, 0.82), clamp(cheek + nose * 0.8, 0.0, 1.0) * looks.x * skin);
	}
	// The sheet is squeezed fourfold down the neck; undo it for what is fine.
	vec2 even = vec2(UV.x, UV.y < 0.72 || is_ratio ? UV.y : 0.72 + (UV.y - 0.72) * 4.1);
	float grime = person_noise(even * 24.0 + looks.w) * person_noise(even * 7.0 + looks.w * 3.0);
	c *= mix(vec3(1.0), vec3(0.72, 0.66, 0.6), clamp(grime * 1.6, 0.0, 1.0) * looks.z * skin);
	if (!is_ratio) {
		// Blood shows unevenly, in spots of a centimetre and of a few millimetres.
		float blood = person_noise(even * 38.0 + looks.w * 1.7) * 0.6 + person_noise(even * 105.0 + looks.w) * 0.4 - 0.5;
		c *= vec3(1.0) + vec3(0.05, -0.07, -0.08) * blood * 1.6 * skin;
	}
	float lips = 0.0;
	if (paint.x > 0.0 && !is_ratio) {
		vec2 m = vec2(abs(UV.x - 0.5) / 0.068, UV.y);
		float above = mix(0.5385, 0.5600, m.x * m.x) + 0.0030 * exp(-m.x * m.x * 60.0);
		float below = mix(0.5885, 0.5610, m.x * m.x);
		lips = smoothstep(above - 0.003, above + 0.004, m.y) * smoothstep(below + 0.003, below - 0.005, m.y) * smoothstep(0.98, 0.74, m.x) * (1.0 - COLOR.a) * paint.x;
		float light = dot(c, vec3(0.35, 0.5, 0.15));
		vec3 rouge = mix(vec3(1.42, 0.66, 0.60), vec3(1.55, 0.34, 0.33), paint.y) * light;
		c = mix(c, rouge, lips * 0.78);
	}
	// Pores and fine lines, for the closest looks.
	float pore_a = 0.5;
	if (skin > 0.001) {
		vec4 pore = texture(weave, vec3(even * 9.0, 17.0));
		vec4 fine = texture(weave, vec3(even.yx * 23.0, 17.0));
		vec2 dents = (pore.rg - 0.5) * 0.75 + (fine.gr - 0.5) * 0.65;
		NORMAL = normalize(NORMAL + (TANGENT * dents.x + BINORMAL * dents.y) * skin);
		c *= 1.0 + (pore.a - 0.5) * 0.16 * skin;
		pore_a = pore.a;
	}
	// Beard: hairs under and just out of the skin, one by one near by and a
	// cool shade from farther off; thin on the cheeks as beards here are.
	if (!is_ratio && looks.y > 0.0) {
		vec2 b = vec2(abs(UV.x - 0.5), UV.y);
		float lip = smoothstep(0.082, 0.050, b.x) * smoothstep(0.505, 0.530, b.y) * smoothstep(0.566, 0.546, b.y - b.x * 0.55) * mix(0.55, 1.0, smoothstep(0.0, 0.012, b.x));
		float chin = smoothstep(0.085, 0.030, b.x) * smoothstep(0.598, 0.640, b.y) * smoothstep(0.735, 0.69, b.y);
		float jaw = smoothstep(0.27, 0.17, b.x) * smoothstep(0.615, 0.70, b.y + b.x * 0.42) * smoothstep(0.740, 0.70, b.y) * 0.40;
		float where = max(max(lip, chin), jaw) * smoothstep(0.722, 0.700, UV.y) * skin * smoothstep(0.15, 0.75, person_noise(UV * 34.0 + looks.w) * 0.8 + looks.y * 0.45);
		// A root every 0.9 mm or so, a little longer than wide.
		vec2 cell = UV * vec2(500.0, 430.0);
		cell.x += 0.5 * mod(floor(cell.y), 2.0);
		vec2 id = floor(cell);
		vec2 off = fract(cell) - 0.5 - (vec2(person_hash(id), person_hash(id + 31.7)) - 0.5) * 0.6;
		float px = max(fwidth(cell.x), fwidth(cell.y));
		float dot_ = smoothstep(0.17 + px * 0.6, 0.13 - px * 0.2, length(off * vec2(1.0, 0.62))) * step(person_hash(id + 7.3), 0.35 + 0.6 * where);
		dot_ = mix(dot_, 0.10, smoothstep(0.5, 1.4, px));
		float much = where * min(looks.y, 1.0);
		c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(0.82, 0.76, 0.72), much * 0.36);
		c = mix(c, mix(dye_hair.rgb * 1.5, vec3(0.30), dye_hair.a * 0.8), dot_ * much * 0.75);
	}
	c = mix(c, mix(dye_hair.rgb * 1.15, vec3(0.42, 0.41, 0.39), dye_hair.a * mix(0.55, 1.0, smoothstep(0.25, 0.75, dot(base.rgb, vec3(0.33)) * 9.0 + 0.3 * dye_hair.a))), hair * 0.80);
	float wet = 0.0;
	if (eye > 0.5) {
		// The eye is drawn, not pictured. On the ball 1 unit of the sheet is
		// about 0.30 m; an iris here is 11.3 mm across.
		vec2 e = UV - vec2(0.2796, 0.9150);
		float r_ = length(e) * 1000.0;               // iris 19, pupil 6
		float turn = atan(e.y, e.x);
		float lid = COLOR.r;                         // shade of the upper lid
		float low = COLOR.g * 8.0;                   // mm above the lower lid
		// White: warm tissue, redder toward the corners, with fine vessels.
		float corner = smoothstep(18.0, 46.0, abs(e.x) * 1000.0);
		c = mix(vec3(0.40, 0.345, 0.295), vec3(0.33, 0.19, 0.15), corner * 0.75);
		vec2 v = vec2(turn * 9.0 + 1.6 * person_noise(e * 90.0 + looks.w), r_ * 0.045);
		float vein = smoothstep(0.075, 0.0, abs(person_noise(v * vec2(1.0, 1.4) + looks.w) - 0.5)) * smoothstep(20.0, 40.0, r_);
		c = mix(c, vec3(0.40, 0.13, 0.09), vein * (0.16 + 0.22 * corner));
		// Iris: nearly black at its rim, brown and streaked toward the pupil.
		float streak = person_noise(vec2(turn * 11.0, r_ * 0.10 + 3.0)) * 0.6 + person_noise(vec2(turn * 26.0, r_ * 0.25)) * 0.4;
		vec3 brown = mix(vec3(0.050, 0.022, 0.009), vec3(0.018, 0.008, 0.004), smoothstep(8.0, 17.0, r_)) * (0.50 + 1.0 * streak);
		brown = mix(brown, brown * vec3(3.2, 4.2, 4.0) + vec3(0.016, 0.020, 0.009) * (0.4 + streak), paint.w);
		brown *= mix(1.0, 0.25, smoothstep(14.5, 18.5, r_));
		brown = mix(vec3(0.0015), brown, smoothstep(5.6, 6.6, r_));
		// Light entering the cornea gathers on the far side of the iris.
		float iris = smoothstep(20.6, 17.6, r_);
		c = mix(c, brown, iris);
		c *= mix(0.16, 1.0, lid);
		// Tears stand along the lower lid.
		wet = smoothstep(1.1, 0.35, low) * smoothstep(-0.7, 0.0, low);
		vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
		NORMAL = normalize(mix(smooth_normal, normalize(smooth_normal + up * 0.9), wet));
	}
	// In the mouth there is no relief, and little light gets in.
	float mouth = is_ratio ? 0.0 : COLOR.a * (1.0 - eye);
	c *= mix(1.0, COLOR.r * 2.0, mouth);
	NORMAL = mix(NORMAL, smooth_normal, mouth);
	ALBEDO = c;

	flat_n = smooth_normal;
	strand = normalize(BINORMAL + TANGENT * (UV.x - 0.5) * 1.4);
	part = vec4(skin, hair, eye, 0.0);
	float hair_var = hair > 0.01 ? (texture(weave, vec3(UV * 5.0, 16.0)).a - 0.5) * 2.0 : 0.0;
	misc = vec4(mix(COLOR.r, 1.0, eye), hair_var, 0.0, 0.0);
	wrap = clamp(FREE_PATH * max(COLOR.g * 200.0 * (1.0 - eye), 14.0), vec3(0.0), vec3(is_ratio ? 0.16 : 0.55));
	LIGHT_VERTEX = VERTEX + smooth_normal * 0.010;
	METALLIC = 0.0;
	SPECULAR = 0.418 * skin + 0.3 * hair + 0.395 * eye;
	ROUGHNESS = clamp(mix(0.60, 0.38, smoothstep(0.02, 0.5, r.b)) + (pore_a - 0.5) * 0.14, 0.2, 0.8) * skin + 0.5 * hair + 0.09 * eye;
	ROUGHNESS = mix(ROUGHNESS, 0.34, lips);
	ROUGHNESS = mix(ROUGHNESS, 0.22, veil_wet * 0.6 * skin);

	vec3 out_normal = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec2 env = anka_field_surface(place, out_normal);
	vec2 cover = anka_field_occlusion(env.x, env.y);
	AnkaBounce near = anka_bounce_at(place, out_normal);
	IRRADIANCE = vec4(anka_bounce_light(near, out_normal), near.weight);
	float self = mix(0.22, 1.0, smoothstep(0.0, 0.75, COLOR.r)) * mix(1.0, 0.5, COLOR.a);
	AO = mix(cover.x, 1.0, near.weight) * self;
	AO_LIGHT_AFFECT = 0.35;
}
