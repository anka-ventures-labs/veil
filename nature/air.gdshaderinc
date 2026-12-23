#ifndef VEIL_AIR
#define VEIL_AIR
// The air between the eye and the country outside the walls: the rig's own
// atmosphere, and under it the haze that lies on the plain on winter
// evenings, so that hills stand with their feet in it.
// Writes FOG, which takes the place of the town's even fog.
#include "res://addons/anka_world/lighting/sky.gdshaderinc"

// x extinction a metre at the ground, y metres over which it thins to a third.
uniform vec2 lying_haze = vec2(0.0003, 90.0);

// Colour lost on the way, for ALBEDO; the light gained goes to `fog`.
vec3 veil_air(vec3 eye, vec3 at, out vec4 fog) {
	vec3 to = at - eye;
	float path = length(to);
	vec3 dir = to / max(path, 0.01);
	float a = max(eye.y, 0.0) / lying_haze.y, b = max(at.y, 0.0) / lying_haze.y;
	float layer = abs(b - a) < 0.01 ? exp(-a) : (exp(-min(a, b)) - exp(-max(a, b))) / abs(b - a);
	vec3 through = exp(-(anka_rayleigh + anka_mie) * path - lying_haze.x * path * layer);
	vec3 air = anka_atmosphere(normalize(vec3(dir.x, max(dir.y, 0.012), dir.z)));
	// Under a closed deck the air glows with the deck's light, not the sky's.
	air = mix(air, anka_overcast_light * 0.86, anka_overcast);
	float mean = dot(through, vec3(0.2126, 0.7152, 0.0722));
	fog = vec4(air * (1.0 - through) / max(1.0 - mean, 1e-4), 1.0 - mean);
	return through / max(mean, 1e-3);
}
#endif
