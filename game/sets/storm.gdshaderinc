// Noise for the sand, the same in the air and on the ground.
float chance(vec2 p) { return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.5453); }
float puff(vec2 p) {
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(chance(p), chance(p + vec2(1.0, 0.0)), f.x), mix(chance(p + vec2(0.0, 1.0)), chance(p + vec2(1.0)), f.x), f.y);
}
float puffs(vec2 p) {
	float sum = 0.0;
	float share = 0.5;
	for (int i = 0; i < 5; i++) {
		sum += puff(p) * share;
		p = p * 2.03 + vec2(17.3, 9.1);
		share *= 0.5;
	}
	return sum;
}
