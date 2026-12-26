shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 lead;
uniform vec2 opponent;
uniform vec2 contact;
uniform float focus;
uniform float hit;
uniform float warmth;
uniform vec2 shock; // elapsed fraction and strength

// Keep light on the two torsos while the rest of the street falls into shade.
// Use screen heights for distances so ultrawide displays keep the same pools.
float pool(vec2 at, vec2 p, vec2 aspect) {
	vec2 d = (at - p) * aspect * vec2(1.12, 0.82);
	return 1.0 - smoothstep(0.085, 0.44, length(d));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 ray = (uv - contact) * aspect;
	vec2 source = uv;
	float crest = 0.0;
	if (shock.y > 0.0) {
		// A narrow band of compression followed by a weaker pull. Distances
		// are in screen heights, so the wave stays round at any aspect ratio.
		float distance_to_hit = length(ray);
		float travel = shock.x * (1.5 - 0.5 * shock.x);
		float radius = 0.018 + (0.16 + 0.16 * shock.y) * travel;
		float width = mix(0.028, 0.058, travel);
		float d = (distance_to_hit - radius) / width;
		float front = 1.0 - smoothstep(0.0, 1.0, abs(d));
		float back = 1.0 - smoothstep(0.0, 1.2, abs(d + 1.05));
		float fade = smoothstep(0.0, 0.13, shock.x) * (1.0 - smoothstep(0.22, 1.0, shock.x));
		crest = (front - 0.42 * back) * fade * shock.y;
		source -= (ray / max(distance_to_hit, width)) * (0.012 * crest) / aspect;
	}
	vec3 base = textureLod(scene, source, 0.0).rgb;
	float key = max(pool(uv, lead, aspect), pool(uv, opponent, aspect));
	float bloom = exp(-dot(ray, ray) * 32.0) * hit;
	float edge = smoothstep(0.14, 0.72, length(uv - vec2(0.5)));
	float shade = (1.0 - key) * focus;
	float value = dot(base, vec3(0.2126, 0.7152, 0.0722));
	vec3 c = mix(base, vec3(value), 0.44 * shade);
	c *= vec3(1.0) - shade * vec3(0.37, 0.25, 0.14);
	c *= 1.0 - edge * (focus * 0.18 + hit * 0.14);
	vec3 tint = mix(vec3(0.94, 1.0, 1.08), vec3(1.15, 0.97, 0.84), warmth);
	c += c * (1.0 - c) * (key * focus * (tint - vec3(0.76)) + vec3(0.48, 0.34, 0.15) * bloom);
	c += (1.0 - c) * vec3(0.13, 0.073, 0.028) * bloom;
	c += vec3(0.045, 0.040, 0.032) * crest;
	COLOR = vec4(c, 1.0);
}
