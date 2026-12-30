shader_type spatial;
// Window paper and lantern silk. By day dull and translucent, by night lit
// from inside. Each pane has its own lamp, some have none.
//
// UV        metres on the pane
// COLOR.r   seed of the pane
// COLOR.g   0 window paper, 1 red lantern silk
// COLOR.b   window: 0 a room behind, above 0 always lit, as a lantern's pane
// COLOR.a   share of sky, as on every built surface
global uniform float veil_night;
uniform sampler2D noise : hint_default_white, repeat_enable, filter_linear_mipmap;
// Radiance of a well lit pane. A paper window by oil lamp is dim: far below the lamp.
uniform float glow = 1.4;

varying flat vec3 pane;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + 1.0), f.x), f.y);
}

void vertex() {
	pane = COLOR.rgb;
}

void fragment() {
	float seed = pane.r;
	bool silk = pane.g > 0.5;
	float lamp = pane.b;
	vec2 p = UV + seed * 37.0;
	// Long fibres of mulberry paper, patches, age spots.
	float fibre = cloud(p * vec2(38.0, 210.0)) * 0.5 + cloud(p * vec2(170.0, 52.0)) * 0.5;
	float blotch = cloud(p * 3.1) * 0.6 + cloud(p * 9.0) * 0.4;
	vec3 body = silk ? vec3(0.42, 0.035, 0.018) : mix(vec3(0.31, 0.285, 0.235), vec3(0.20, 0.17, 0.125), blotch);
	body *= 0.86 + 0.28 * fibre;
	ALBEDO = body;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.0;
	// Light through from behind: day sky is little, a lamp is warm and falls off up the pane.
	if (veil_night > 0.001) {
		float level = fract(seed * 91.7);
		bool dark = lamp <= 0.0 && !silk && fract(seed * 47.3) < 0.38;
		float lit = silk ? 0.42 + 0.16 * level : lamp > 0.0 ? 0.34 + 0.12 * level : (dark ? 0.008 : 0.05 + 0.27 * level * level);
		vec3 warm = mix(vec3(1.0, 0.36, 0.075), vec3(1.0, 0.47, 0.15), fract(seed * 13.1));
		if (silk) warm = vec3(1.0, 0.13, 0.035);
		float shade = 1.0;
		if (!silk) {
			// What stands behind: soft uprights and a shelf line, one sill to look over.
			float things = smoothstep(0.42, 0.62, cloud(vec2(UV.x * 1.9 + seed * 60.0, UV.y * 0.55 + seed * 9.0)));
			shade = mix(1.0, 0.42, things * (lamp > 0.0 ? 0.0 : 1.0));
			shade *= 0.72 + 0.5 * cloud(vec2(UV.x * 0.8 + seed * 20.0, UV.y * 1.1));
		}
		shade *= 0.82 + 0.3 * fibre;
		EMISSION = warm * lit * shade * glow * veil_night;
	} else {
		EMISSION = vec3(0.0);
	}
	BACKLIGHT = silk ? vec3(0.10, 0.008, 0.004) : vec3(0.10, 0.075, 0.045);
}
