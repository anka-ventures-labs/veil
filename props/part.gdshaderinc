// Small things that hang or stand over a street give way to a camera that
// looks past them: a lantern, a tassel or a sign has nothing the boom could
// feel. They go within a metre of the lens and, in a fight, wherever they come
// between it and the player. game/player/view.gd sets where he is.
// xyz the player's middle, w: 0 all stay solid, 1 the lens alone, to 2 the line to him.
global uniform vec4 veil_part;
// 1 for what belongs to the street (world/dressing.gd). A spear in a hand stays.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
// Batches and cords share their material. Props.make overrides loose pieces.
uniform float street = 1.0;
#else
instance uniform float street = 0.0;
#endif

bool part_hides(vec2 pixel, vec3 p, vec3 eye) {
	if (veil_part.w <= 0.0) { return false; }
	vec3 d = p - eye;
	float d2 = dot(d, d);
	if (veil_part.w <= 1.0 && d2 >= 1.1025) { return false; }
	float seen = d2 < 1.1025 ? smoothstep(0.55, 1.05, sqrt(d2)) : 1.0;
	if (veil_part.w > 1.0) {
		vec3 to = veil_part.xyz - eye;
		float to2 = max(dot(to, to), 0.01);
		float t = dot(d, to) / to2;
		if (t > 0.0 && t < 0.90) {
			vec3 off = d - to * t;
			// He is taller than he is wide.
			off.y *= 0.62;
			float room = mix(0.24, 0.62, t);
			float r1 = room * 1.25;
			float o2 = dot(off, off);
			if (o2 < r1 * r1) {
				seen = min(seen, mix(1.0, smoothstep(room * 0.7, r1, sqrt(o2)), veil_part.w - 1.0));
			}
		}
	}
	if (seen >= 1.0) { return false; }
	// Interleaved noise: even, and steady under the smoothing of edges.
	return fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715)))) >= seen;
}

#define PART if (street > 0.5 && !IN_SHADOW_PASS && part_hides(FRAGCOORD.xy, at, INV_VIEW_MATRIX[3].xyz)) { discard; }
