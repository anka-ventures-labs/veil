shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A ring on the ground, as wide as the thing can be done from, and another that runs out to it.
uniform vec3 hue : source_color = vec3(1.0, 0.72, 0.2);
uniform float metres = 2.0;
uniform float strong = 1.0;

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float line = 0.07 / max(metres, 0.7);
	float edge = smoothstep(1.0 - line * 2.4, 1.0 - line * 1.4, r) * (1.0 - smoothstep(1.0 - line * 0.5, 1.0, r));
	float k = fract(TIME * 0.55);
	float run = (1.0 - smoothstep(0.0, line * 1.6, abs(r - k * (1.0 - line)))) * (1.0 - k) * 0.7;
	float fill = 0.13 * smoothstep(0.0, 1.0, r) * step(r, 1.0 - line);
	ALBEDO = hue;
	ALPHA = clamp(edge * 0.95 + run + fill, 0.0, 1.0) * strong;
}
