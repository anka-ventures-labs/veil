extends RefCounted
## The water of the river for the evening at the pier (pier.gd).
const CODE := """shader_type spatial;
// The river of world/water.gdshader for one evening at the pier. The engine's
// own mirror of a low sun on still water is one hard upright bar. Here that sun
// lies on the water as evening light does: a soft path, broken across by the
// ripples, thin at the far bank and wide at the near end.
#include "res://addons/anka_world/water/surface.gdshaderinc"
#include "res://addons/anka_world/environment/field.gdshaderinc"

uniform sampler2D ripples : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 body = vec3(0.034, 0.036, 0.022);
// Towards the sun, and its colour on the water at the brightest.
uniform vec3 sun = vec3(0.0, 0.1, 1.0);
uniform vec3 path = vec3(1.0, 0.6, 0.3);
global uniform vec4 veil_wind;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float grain(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 19.19 + p.y * 7.31);
}

float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(i + vec2(1, 0)), f.x), mix(grain(i + vec2(0, 1)), grain(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float wind = 0.4 + 3.0 * veil_wind.z;
	float gust = texture(ripples, at.xz / 90.0 + veil_wind.xy * TIME * 0.006).x;
	float slope = anka_water_slope(wind) * mix(0.18, 0.75, smoothstep(0.35, 0.65, gust));
	vec2 a = texture(ripples, at.xz / 2.3 + vec2(TIME * 0.021, TIME * 0.013)).xy * 2.0 - 1.0;
	vec2 b = texture(ripples, at.xz.yx / 0.83 - vec2(TIME * 0.034, TIME * -0.027)).xy * 2.0 - 1.0;
	vec2 tilt = (a + b * 0.7) * slope * 1.6;
	float span = max(length(dFdx(at)), length(dFdy(at)));
	float hidden = anka_water_hidden(slope, span);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - at);
	vec3 n = anka_water_visible(normalize(vec3(-tilt.x, 1.0, -tilt.y)), eye, hidden);
	ALBEDO = body;
	SPECULAR = 0.255;
	ROUGHNESS = clamp(0.02 + hidden * 1.4, 0.02, 0.4);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AO = clamp(anka_field(at).x, 0.2, 1.0);

	// How far a ripple must lean here to throw the sun into the lens.
	vec3 h = eye + normalize(sun);
	vec2 ahead = normalize(sun.xz);
	vec2 across = vec2(-ahead.y, ahead.x);
	vec2 need = vec2(dot(h.xz, across), dot(h.xz, ahead)) / max(h.y, 0.02);
	float much = exp(-need.x * need.x / 0.045 - need.y * need.y / 0.06);
	// Strokes lying across the path, as large on the picture as waves there are.
	vec2 off = at.xz - CAMERA_POSITION_WORLD.xz;
	vec2 p = vec2(dot(off, across) * 0.8, log(max(dot(off, ahead), 0.5)) * 15.0);
	float waves = soft(p + vec2(TIME * 0.35, TIME * 0.55)) * 0.6 + soft(p * vec2(1.9, 2.3) + vec2(-TIME * 0.6, TIME * 0.4)) * 0.4;
	float lit = much * (0.16 + 0.84 * smoothstep(0.80 - 0.45 * much, 1.0 - 0.30 * much, waves));
	EMISSION = path * lit;
}

// The body of the water takes the light; the mirror of the sun is the path above.
void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
}
"""
