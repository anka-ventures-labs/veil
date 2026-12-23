#ifndef VEIL_DUSK
#define VEIL_DUSK
// The shade of one hill on another, past the reach of any shadow map: the
// height of the skyline round each place, in eight bearings that the winter
// sun goes through low. make/hills.py measures them.
uniform sampler2D dusk_a : repeat_enable, filter_linear;
uniform sampler2D dusk_b : repeat_enable, filter_linear;
uniform vec2 rim = vec2(185.0, 15500.0);
varying vec4 east;
varying vec4 west;

vec2 dusk_place(vec2 p) {
	return vec2(atan(p.x, -p.y) / 6.2831853, log(max(length(p), rim.x) / rim.x) / log(rim.y / rim.x));
}

vec4 dusk_angles(vec4 code) { return code * code * 1.2; }

// to: toward the light, in the world.
float dusk_open(vec3 to, vec4 am, vec4 pm) {
	const float BEARING[8] = { 116.0, 125.0, 136.0, 152.0, 208.0, 224.0, 234.0, 243.0 };
	float bearing = mod(degrees(atan(to.x, -to.z)) + 360.0, 360.0);
	float line = bearing < 116.0 ? am.x : pm.w;
	for (int k = 0; k < 7; k++) {
		if (bearing >= BEARING[k] && bearing < BEARING[k + 1]) {
			float a = k < 4 ? am[k] : pm[k - 4], b = k < 3 ? am[k + 1] : pm[k - 3];
			line = mix(a, b, (bearing - BEARING[k]) / (BEARING[k + 1] - BEARING[k]));
		}
	}
	return smoothstep(-0.014, 0.014, asin(clamp(to.y, -1.0, 1.0)) - line);
}
#endif
