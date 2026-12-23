shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// A pane of scraped horn in a hand lantern, with the flame seen through it.

uniform float lit = 1.0;
uniform vec3 flame = vec3(1.0, 0.56, 0.21);
uniform vec3 wick = vec3(0.0, 0.15, 0.0);
uniform float girth = 0.1;

varying vec3 inside;
varying vec3 eye_inside;

void vertex() {
	inside = VERTEX;
	eye_inside = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX[3]).xyz;
}

void fragment() {
	vec3 view = normalize(inside - eye_inside);
	vec3 toward = wick - eye_inside;
	float along = dot(toward, view);
	vec3 miss = (eye_inside + view * along - wick) * vec3(1.0, 0.5, 1.0);
	miss.y *= miss.y > 0.0 ? 0.8 : 1.6;
	float near = length(miss) / girth;
	float tongue = exp(-pow(near / 0.13, 2.0));
	float halo = exp(-near * 2.2);
	ALBEDO = vec3(0.35, 0.26, 0.14);
	ROUGHNESS = 0.22;
	ALPHA = clamp(0.30 + lit * (0.35 * halo + tongue), 0.0, 1.0);
	float beat = 0.9 + 0.06 * sin(TIME * 7.3 + MODEL_MATRIX[3].x * 9.0) * sin(TIME * 2.9) + 0.04 * sin(TIME * 1.1);
	EMISSION = flame * lit * beat * (halo * 0.7 + vec3(1.0, 1.25, 1.6) * tongue * 6.0);
}
