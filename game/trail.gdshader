shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// x metres along the way, y how near
varying flat vec2 mark;

void vertex() { mark = INSTANCE_CUSTOM.xy; }

void fragment() {
	float wave = 0.5 + 0.5 * sin(mark.x * 1.1 - TIME * 4.5);
	ALBEDO = vec3(1.0, 0.70, 0.22) * mix(1.0, 2.0, wave);
	ALPHA = mix(0.5, 0.95, wave) * smoothstep(0.0, 0.35, mark.y);
}
