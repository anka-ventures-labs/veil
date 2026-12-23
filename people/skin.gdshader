shader_type spatial;
// Heads and bare hands. The colour picture's alpha is the share of hair, the
// relief picture holds the normal in R and G and gloss in B. On the vertices:
// R open sky, G how sharply the surface curves, B eye, A mouth.
#include "light.gdshaderinc"

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2DArray weave : filter_linear_mipmap_anisotropic, repeat_enable;
// Hands keep only their light and dark, as the root of a quarter.
uniform bool is_ratio = false;
instance uniform vec4 dye_skin = vec4(0.62, 0.44, 0.33, 1.0);
// Dyes come in linear light. a: how grey
instance uniform vec4 dye_hair = vec4(0.028, 0.022, 0.02, 0.0);
// x ruddiness, y stubble, z dirt, w seed
instance uniform vec4 looks = vec4(0.3, 0.0, 0.2, 0.0);

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 base = texture(picture, UV);
	vec3 r = texture(relief, UV).rgb;
	float eye = smoothstep(0.4, 0.6, COLOR.b);
	float hair = is_ratio ? 0.0 : base.a * (1.0 - eye) * (1.0 - COLOR.a);
	if (is_ratio) {
		vec3 q = texture(picture, UV).rgb;
		// The picture is read as a colour; undo that.
		q = mix(q * 12.92, 1.055 * pow(q, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, q));
		q = q * q * 4.0;
		// The reds of the photographed palms are stronger than a face's.
		base.rgb = dye_skin.rgb * 1.28 * mix(vec3(dot(q, vec3(0.3, 0.5, 0.2))), q, 0.2);
		base.rgb = mix(base.rgb, dot(base.rgb, vec3(0.3, 0.55, 0.15)) * vec3(1.08, 1.0, 0.86), 0.22);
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
	float grime = person_noise(UV * 24.0 + looks.w) * person_noise(UV * 7.0 + looks.w * 3.0);
	c *= mix(vec3(1.0), vec3(0.72, 0.66, 0.6), clamp(grime * 1.6, 0.0, 1.0) * looks.z * skin);
	// Pores and fine lines, for the closest looks.
	vec4 pore = texture(weave, vec3(UV * 9.0, 17.0));
	NORMAL = normalize(NORMAL + (TANGENT * (pore.r - 0.5) + BINORMAL * (pore.g - 0.5)) * 0.55 * skin);
	// Beard: dark roots under the skin, thicker where a beard grows out.
	float beard = 0.0;
	if (!is_ratio && looks.y > 0.0) {
		vec2 b = vec2(abs(UV.x - 0.5), UV.y);
		float lip = smoothstep(0.075, 0.045, b.x) * smoothstep(0.507, 0.527, b.y) * smoothstep(0.572, 0.552, b.y - b.x * 0.35);
		float chin = smoothstep(0.075, 0.035, b.x) * smoothstep(0.598, 0.632, b.y) * smoothstep(0.735, 0.69, b.y);
		float jaw = smoothstep(0.30, 0.20, b.x) * smoothstep(0.60, 0.66, b.y + b.x * 0.10) * smoothstep(0.735, 0.70, b.y + b.x * 0.05) * 0.55;
		beard = max(max(lip, chin), jaw) * skin * smoothstep(0.0, 0.35, person_noise(UV * 60.0) + looks.y * 0.6);
		float root = smoothstep(0.35, 0.8, person_hash(floor(UV * vec2(620.0, 420.0))));
		c = mix(c, mix(vec3(dot(c, vec3(0.33))) * vec3(0.44, 0.45, 0.47), dye_hair.rgb * 1.4, root * 0.7), beard * min(looks.y, 1.0) * mix(0.5, 0.85, smoothstep(0.7, 1.0, looks.y)));
	}
	c = mix(c, mix(dye_hair.rgb, vec3(0.42, 0.41, 0.39), dye_hair.a * smoothstep(0.25, 0.75, dot(base.rgb, vec3(0.33)) * 9.0 + 0.3 * dye_hair.a)), hair * 0.85);
	if (eye > 0.5) {
		// The white of an eye is wet tissue in the shade of its lids.
		c = pow(c, vec3(1.08)) * 0.80;
		// The pictured eyes are light brown with a window in them.
		float r_ = length(UV - vec2(0.2796, 0.9150));
		float iris = smoothstep(0.0235, 0.0205, r_);
		vec3 brown = mix(vec3(0.0035), vec3(0.055, 0.026, 0.012) * (0.55 + 0.9 * person_noise(vec2(atan(UV.y - 0.915, UV.x - 0.2796) * 9.0, r_ * 160.0))), smoothstep(0.0070, 0.0085, r_) * smoothstep(0.0225, 0.0175, r_));
		c = mix(c, brown, iris * 0.94);
	}
	ALBEDO = c;

	flat_n = smooth_normal;
	strand = normalize(BINORMAL + TANGENT * (UV.x - 0.5) * 1.4);
	part = vec4(skin, hair, eye, 0.0);
	misc = vec4(COLOR.r, (texture(weave, vec3(UV * 5.0, 16.0)).a - 0.5) * 2.0, 0.0, 0.0);
	wrap = clamp(FREE_PATH * max(COLOR.g * 200.0, 14.0), vec3(0.0), vec3(is_ratio ? 0.16 : 0.55));
	LIGHT_VERTEX = VERTEX + smooth_normal * 0.010;
	METALLIC = 0.0;
	SPECULAR = 0.418 * skin + 0.2 * hair + 0.395 * eye;
	ROUGHNESS = mix(0.60, 0.38, smoothstep(0.02, 0.5, r.b)) * skin + 0.6 * hair + 0.10 * eye;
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
