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

// The nearest of the balls of dust round a point: 1 at its middle, 0 at the crease.
float ball(vec2 p) {
	vec2 cell = floor(p);
	float best = 9.;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 at = cell + vec2(float(x), float(y));
			vec2 mid = at + .5 + .42 * (vec2(chance(at + .5), chance(at + 71.5)) * 2. - 1.);
			vec2 d = p - mid;
			best = min(best, dot(d, d));
		}
	}
	return 1. - clamp(best * 1.15, 0., 1.);
}

// Heads upon heads, each half the size of the one it grows from.
float bulk(vec2 p, float t) {
	vec2 bend = vec2(puffs(p * .7 + vec2(t, 3.)), puffs(p * .7 + vec2(8.2, -t))) - .5;
	vec2 q = p * .62 + bend * .55 + vec2(t * .25, -t * .6);
	float sum = ball(q) * .56;
	sum += ball(q * 2.15 + bend * .5 + vec2(3.7, -t * .5)) * .27;
	sum += ball(q * 4.6 + bend + vec2(1.3, -t * .9)) * .12;
	return sum + puffs(q * 9. - vec2(0., t * 2.)) * .09;
}

void fragment() {
	vec2 m = vec2((UV.x - .5) * span, (1. - UV.y) * tall);
	vec2 p = m / 62.;
	float t = clock * .11;
	float high = 1. - UV.y;
	float b = bulk(p, t);
	float e = .06;
	// Relief from the two neighbours, lit from low on one side and above.
	vec2 slope = vec2(bulk(p + vec2(e, 0.), t) - b, bulk(p + vec2(0., e), t) - b) / e;
	vec3 n = normalize(vec3(-slope * .62, 1.));
	float sun = clamp(dot(n, normalize(vec3(-.52, .50, .69))), 0., 1.);
	// Hollows between two heads see no sky.
	float hollow = smoothstep(.22, .84, b);
	float fine = puffs(p * 5.2 + vec2(t * 2., -t * 5.));
	// The crest rolls: long swells of it, and the heads along the top.
	float crest = .60 + .17 * (puffs(vec2(m.x / 420. + 2.3, t * .3)) - .5) + .24 * (b - .6) + .05 * (fine - .5);
	float body = 1. - smoothstep(crest - .05, crest + .03, high);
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
	#ifdef FAR_OFF
	// Drawn with what is solid, so a lens can leave it out of focus.
	if (body < .5) { discard; }
	#else
	ALPHA = max(body, veil_) * smoothstep(0.0, 0.03, UV.x) * smoothstep(1.0, 0.97, UV.x);
	#endif
}
