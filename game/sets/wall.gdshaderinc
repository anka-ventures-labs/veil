// The front of the storm: a cliff of dust that boils upwards. Its heads are
// round like cauliflower, each lit by the low sun and shaded by the next.
#include "res://game/sets/storm.gdshaderinc"
uniform float near = 0.0;
uniform float flash = 0.0;
uniform float clock = 0.0;
// How large one unit of the pattern is: the same front, a kilometre off or over the car.
uniform float span = 3600.0;
uniform float tall = 420.0;
uniform vec3 lit : source_color = vec3(0.88, 0.60, 0.36);
uniform vec3 deep : source_color = vec3(0.24, 0.125, 0.065);
uniform vec3 air : source_color = vec3(.80, .58, .39);

// The nearest of the balls of dust round a point: x is 1 at its middle, 0 at
// the crease; yz is its analytical gradient so slope needs no extra loops.
// They run into each other softly: with sharp creases it is a heap of stones.
vec3 ball_g(vec2 p) {
	vec2 cell = floor(p);
	float all = 0.;
	vec2 way = vec2(0.);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 at = cell + vec2(float(x), float(y));
			vec2 mid = at + .5 + .42 * (vec2(chance(at + .5), chance(at + 71.5)) * 2. - 1.);
			vec2 d = p - mid;
			float share = exp(-7.5 * dot(d, d));
			all += share;
			way += d * share;
		}
	}
	float k = max(0., -log(max(all, 1e-5)) / 7.5 + .06) * 1.15;
	return vec3(1. - min(k, 1.), k < 1. ? -2.3 * way / max(all, 1e-5) : vec2(0.));
}

// Heads upon heads, each half the size of the one it grows from.
vec3 bulk_g(vec2 p, float t) {
	vec2 bend = vec2(puffs(p * .7 + vec2(t, 3.)), puffs(p * .7 + vec2(8.2, -t))) - .5;
	vec2 q = p * .62 + bend * .55 + vec2(t * .25, -t * .6);
	vec3 b0 = ball_g(q);
	vec3 b1 = ball_g(q * 2.15 + bend * .5 + vec2(3.7, -t * .5));
	vec3 b2 = ball_g(q * 4.6 + bend + vec2(1.3, -t * .9));
	float sum = b0.x * .56 + b1.x * .27 + b2.x * .12 + puffs(q * 9. - vec2(0., t * 2.)) * .09;
	vec2 grad = (b0.yz * .56 + b1.yz * (.27 * 2.15) + b2.yz * (.12 * 4.6)) * .62;
	return vec3(sum, grad);
}

void fragment() {
	float high = 1. - UV.y;
	#ifdef FAR_OFF
	if (high > .85) { discard; }
	#endif
	if (high > .99) {
		ALBEDO = vec3(0.);
		#ifndef FAR_OFF
		ALPHA = 0.;
		#endif
	} else {
		vec2 m = vec2((UV.x - .5) * span, high * tall);
		vec2 p = m / 62.;
		float t = clock * .11;
		vec3 bg = bulk_g(p, t);
		float b = bg.x;
		vec2 slope = bg.yz;
		vec3 n = normalize(vec3(-slope * .62, 1.));
		float sun = clamp(dot(n, normalize(vec3(-.52, .50, .69))), 0., 1.);
		// Hollows between two heads see no sky.
		float hollow = smoothstep(.22, .84, b);
		float fine = puffs(p * 5.2 + vec2(t * 2., -t * 5.));
		// The crest rolls: long swells of it, and the heads along the top.
		float crest = .60 + .17 * (puffs(vec2(m.x / 420. + 2.3, t * .3)) - .5) + .24 * (b - .6) + .05 * (fine - .5);
		float body = 1. - smoothstep(crest - .05, crest + .03, high);
		#ifdef FAR_OFF
		// Drawn with what is solid, so a lens can leave it out of focus.
		if (body < .5) { discard; }
		#endif
		float veil_ = (1. - smoothstep(crest - .02, crest + .17, high)) * .34 * puffs(p * 1.3 - vec2(0., t * 2.));
		vec3 c = mix(deep, lit, sun * (.30 + .70 * hollow));
		c = mix(c, lit * 1.32, pow(sun, 6.) * hollow * .5 * smoothstep(.05, .5, high));
		c *= .86 + .28 * fine;
		// Its foot is black with its own shadow, and drags sand along the ground.
		c *= mix(.46, 1., smoothstep(.0, .42, high));
		float skirt = 1. - smoothstep(.0, .055 + .05 * puffs(vec2(m.x / 50. - clock * .4, 1.)), high);
		c = mix(c, lit * .62, skirt * .7);
		c = mix(c, air, (1. - near) * .34);
		ALBEDO = c * mix(1.0, 0.72, near) + vec3(0.55, 0.66, 1.0) * flash * smoothstep(0.45, 0.8, b) * (.4 + .6 * high);
		#ifndef FAR_OFF
		ALPHA = max(body, veil_) * smoothstep(0.0, 0.03, UV.x) * smoothstep(1.0, 0.97, UV.x);
		#endif
	}
}
