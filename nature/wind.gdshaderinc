#ifndef VEIL_WIND
#define VEIL_WIND
// xy: where the wind blows to, z: strength 0 to 1, w: seconds between gusts.
global uniform vec4 veil_wind;

// A gust front crosses the town at a walking pace, so neighbours follow one
// another instead of nodding together.
float wind_gust(vec2 at) {
	float along = dot(at, veil_wind.xy);
	float pace = 6.2831853 / max(veil_wind.w * 4.0, 1.0);
	float a = sin(TIME * pace - along * 0.11 + 0.7 * sin(at.x * 0.037 + at.y * 0.029));
	float b = sin(TIME * pace * 2.3 - along * 0.31 + 1.7);
	return clamp(0.5 + 0.38 * a + 0.2 * b, 0.0, 1.0);
}

// Moves a plant's vertex, in its own space. give: 0 on the stem to 1 at the
// end of the thinnest twig. flutter: 0 where a leaf is held, 1 at its tip.
vec3 wind_bend(vec3 v, mat4 model, float phase, float give, float flutter) {
	vec3 root = model[3].xyz;
	float force = veil_wind.z * (0.35 + 0.65 * wind_gust(root.xz + v.xz * 0.4));
	vec3 to = (vec4(veil_wind.x, 0.0, veil_wind.y, 0.0) * model).xyz;
	float seed = fract(dot(root.xz, vec2(0.173, 0.291)));
	float rise = max(v.y, 0.0);
	float slow = sin(TIME * 0.9 + seed * 6.3);
	v += to * force * rise * rise * 0.0011 * (1.0 + 0.6 * slow);
	float p = (phase + seed) * 6.2831853;
	float t = TIME * 1.55;
	vec3 swing = to * (0.55 + 0.6 * sin(t + p)) + vec3(0.0, 0.45, 0.0) * sin(t * 1.31 + p * 2.0) + to.zyx * vec3(-1.0, 0.0, 1.0) * 0.35 * sin(t * 0.77 + p * 3.0);
	v += swing * force * give * 0.16;
	float quick = TIME * 5.3 + dot(v, vec3(3.1, 2.3, 2.7)) + p;
	v += (vec3(sin(quick), sin(quick * 1.37 + 1.0) * 0.7, sin(quick * 0.83 + 2.0)) * 0.016 + to * 0.03) * force * flutter;
	return v;
}
#endif
