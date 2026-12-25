shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A shaft of light over the spot, strongest at the ground, and nothing at its top.
uniform vec3 hue : source_color = vec3(1.0, 0.72, 0.2);
uniform float strong = 1.0;

void fragment() {
	float up = 1.0 - UV.y;
	// Through the thick of it one sees more than along its edges.
	float body = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float stripe = 0.85 + 0.15 * sin(up * 22.0 - TIME * 2.4);
	// Paint and not light: against a bright sky added light is nothing.
	ALBEDO = mix(hue, vec3(1.0), 0.18 * body);
	ALPHA = clamp((0.30 + 0.45 * body) * stripe * strong * pow(1.0 - up, 1.5), 0.0, 0.85);
}
