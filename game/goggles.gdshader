shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;

float grain(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + TIME * 61.7) * 43758.5453); }

void fragment() {
	vec2 at = SCREEN_UV - 0.5;
	at.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float light = dot(c, vec3(0.30, 0.59, 0.11));
	light = pow(light, 0.72) * 1.15 + (grain(floor(FRAGCOORD.xy / 1.5)) - 0.5) * 0.07;
	float edge = 1.0 - smoothstep(0.50, 0.86, length(at));
	COLOR = vec4(vec3(0.16, 1.0, 0.42) * light * mix(0.12, 1.0, edge) + vec3(0.6) * smoothstep(0.85, 1.2, light), 1.0);
}
