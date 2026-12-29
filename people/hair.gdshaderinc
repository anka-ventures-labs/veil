// Beards, lashes and loose hairs near by: narrow cards that wear a picture of
// tapering strands (people/make/hair.py). hair.gdshader blends them, so that
// hairs thinner than a pixel come out as thin as they are, without grain or a
// hard edge; that is dear, and only for who stands near. hair_far.gdshader
// (FAR) cuts them out instead.
//   picture: R tone of each strand, G how deep it lies, A cover. U runs from
//   root to tip, and the tangent with it.
//   UV2.x chance of this card, UV2.y how dense. On the vertices: R open sky,
//   G root to tip, B sway, A whether it greys.
#include "light.gdshaderinc"

#include "res://people/per_mesh.gdshaderinc"
uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_disable;
global uniform vec4 veil_wind;
PER_MESH vec4 dye_hair = vec4(0.028, 0.022, 0.02, 0.0);

// The room's light, by point: the cards are small and lie many deep.
varying vec4 room;
varying float roof;

void vertex() {
	if (COLOR.b > 0.0001) {
		vec3 w = (inverse(MODEL_MATRIX) * vec4(veil_wind.xyz, 0.0)).xyz;
		float t = TIME * 2.1 + VERTEX.y * 9.0 + UV2.x * 2.0;
		VERTEX += w * (0.006 + 0.008 * sin(t)) * COLOR.b * COLOR.b * veil_wind.w;
	}
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 out_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 env = anka_field_surface(place, out_normal);
	vec2 cover = anka_field_occlusion(env.x, env.y);
	AnkaBounce near = anka_bounce_at(place, out_normal);
	room = vec4(anka_bounce_light(near, out_normal), near.weight);
	roof = mix(cover.x, 1.0, near.weight);
}

void fragment() {
	vec4 s = texture(strands, UV);
	// Roots come out of the skin; they do not begin in a line.
	ALPHA = clamp(s.a * UV2.y * smoothstep(0.0, 0.10, UV.x + 0.03 * UV2.x) * 1.15, 0.0, 1.0);
#ifdef FAR
	ALPHA_SCISSOR_THRESHOLD = 0.32;
#else
	if (ALPHA < 0.04) discard;
#endif
	float g = dye_hair.a * COLOR.a;
	// Black hair is not one black: brown where the sun has been, and strand by
	// strand lighter or darker. Grey comes hair by hair.
	float tone = 0.55 + 0.9 * s.r + 0.35 * (UV2.x - 0.5);
	vec3 c = dye_hair.rgb * tone * mix(vec3(1.0), vec3(1.45, 1.12, 0.92), UV2.x * UV.x * 0.8);
	float white = smoothstep(-0.12, 0.12, g * 1.15 - fract(s.r * 5.3 + UV2.x * 3.7) - 0.02);
	c = mix(c, vec3(0.40, 0.385, 0.36) * (0.75 + 0.5 * s.r), white * step(0.01, g));
	ALBEDO = c;
	NORMAL = normalize(NORMAL);
	flat_n = NORMAL;
	strand = normalize(TANGENT);
	part = vec4(0.0, 1.0, 0.0, 0.0);
	float open_ = COLOR.r * mix(0.45, 1.0, s.g);
	misc = vec4(open_, (s.r - 0.5) * 2.0, 0.0, 0.0);
	wrap = vec3(0.0);
	LIGHT_VERTEX = VERTEX + NORMAL * 0.012;
	METALLIC = 0.0; SPECULAR = 0.3; ROUGHNESS = 0.5;
	IRRADIANCE = room;
	AO = roof * mix(0.2, 1.0, open_);
	AO_LIGHT_AFFECT = 0.3;
}
