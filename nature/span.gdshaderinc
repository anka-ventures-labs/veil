#ifndef VEIL_SPAN
#define VEIL_SPAN
// Distances a level of detail fades in over (xy) and out over (zw), metres.
uniform vec4 level_span = vec4(-2.0, -1.0, 1.0e6, 1.0e6);
// A scope brings the far plants near: distances are divided by this.
uniform float zoom = 1.0;

float span_share(vec3 root, vec3 eye) {
	float far = distance(root, eye) / zoom;
	return smoothstep(level_span.x, level_span.y, far) * (1.0 - smoothstep(level_span.z, level_span.w, far));
}

// One level's pixels are the other's holes: the level that fades in takes the
// low end of the noise, the one that fades out the high end.
bool span_hides(vec2 pixel, vec3 root, vec3 eye) {
	float far = distance(root, eye) / zoom;
	float noise = fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
	return noise > smoothstep(level_span.x, level_span.y, far) || noise < smoothstep(level_span.z, level_span.w, far);
}
#endif
