shader_type spatial;
// Canal water behind city walls: hardly moving, brown with loess silt, seen
// into for half a metre at most. Slopes and mean Fresnel are the engine's.
#include "res://addons/anka_world/water/surface.gdshaderinc"
#include "res://addons/anka_world/environment/field.gdshaderinc"

uniform sampler2D ripples : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Light a silty canal gives back, linear. Secchi depth under half a metre.
uniform vec3 body = vec3(0.034, 0.036, 0.022);
global uniform vec4 veil_wind;
global uniform float veil_wet;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Walls and willows leave a breath of the wind over the roofs.
	float wind = 0.4 + 3.0 * veil_wind.z;
	float gust = texture(ripples, at.xz / 90.0 + veil_wind.xy * TIME * 0.006).x;
	float slope = anka_water_slope(wind) * mix(0.18, 0.75, smoothstep(0.35, 0.65, gust));
	vec2 a = texture(ripples, at.xz / 2.3 + vec2(TIME * 0.021, TIME * 0.013)).xy * 2.0 - 1.0;
	vec2 b = texture(ripples, at.xz.yx / 0.83 - vec2(TIME * 0.034, TIME * -0.027)).xy * 2.0 - 1.0;
	vec2 tilt = (a + b * 0.7) * slope * 1.6;
	if (veil_wet > 0.001) {
		vec2 rainy = texture(ripples, at.xz / 0.31 + fract(TIME * vec2(3.1, 1.7))).xy * 2.0 - 1.0;
		tilt += rainy * 0.16 * veil_wet;
	}
	float span = max(length(dFdx(at)), length(dFdy(at)));
	float hidden = anka_water_hidden(slope, span);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - at);
	vec3 n = anka_water_visible(normalize(vec3(-tilt.x, 1.0, -tilt.y)), eye, hidden);
	vec4 env = anka_field(at);
	ALBEDO = body;
	SPECULAR = 0.255;
	ROUGHNESS = clamp(0.02 + hidden * 1.4, 0.02, 0.4);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AO = clamp(env.x, 0.2, 1.0);
}
