shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;
// The front of the storm: a cliff of dust that boils upwards.
#include "res://game/sets/storm.gdshaderinc"
uniform float near = 0.0;
uniform float flash = 0.0;
uniform vec3 lit : source_color = vec3(0.80, 0.52, 0.29);
uniform vec3 deep : source_color = vec3(0.26, 0.14, 0.07);

void fragment() {
	vec2 p = vec2(UV.x * 44.0, (1.0 - UV.y) * 7.5);
	float t = TIME * 0.16;
	float big = puffs(p * 0.7 + vec2(t * 0.6, -t));
	float small = puffs(p * 2.4 + vec2(big * 2.0, -t * 2.2));
	float high = 1.0 - UV.y;
	float edge = 0.60 + 0.34 * big - 0.08 * small;
	float body = 1.0 - smoothstep(edge - 0.10, edge + 0.03, high);
	// Rolls stand out where the low sun catches their upper sides.
	float roll = clamp((puffs(p * 0.7 + vec2(t * 0.6, -t + 0.16)) - big) * 5.0 + 0.45, 0.0, 1.0);
	vec3 c = mix(deep, lit, roll * (0.35 + 0.65 * high) + 0.12 * small);
	ALBEDO = c * mix(1.0, 0.75, near) + vec3(0.65, 0.68, 0.9) * flash * smoothstep(0.45, 0.8, big);
	ALPHA = body * smoothstep(0.0, 0.04, UV.x) * smoothstep(1.0, 0.96, UV.x);
}
