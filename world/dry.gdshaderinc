#ifndef VEIL_DRY
#define VEIL_DRY
// What the ground of a dry country is made of, near and far. Linear light.
// The colours are read off photographs of the plain round Jiayuguan and of the
// sand by Dunhuang (Wikimedia Commons, looked at, nothing copied): a grey-brown
// skin of small stones, sand near 10YR 6/4, and red beds in the low hills.
const vec3 DRY_SAND = vec3(0.400, 0.285, 0.172);
const vec3 DRY_CLAY = vec3(0.300, 0.228, 0.155);
const vec3 DRY_STONES = vec3(0.168, 0.143, 0.115);
const vec3 DRY_RED = vec3(0.235, 0.128, 0.082);
// Colour of lit sand in the wind, and how much of the air it is.
uniform vec4 flying_sand = vec4(0.5, 0.4, 0.3, 0.0);

vec4 dry_air(vec4 fog) {
	// It is lit from behind as air is, or a red evening would end in a brown wall.
	vec3 dusty = (fog.rgb * 0.65 + flying_sand.rgb * 0.35) * vec3(1.10, 0.93, 0.70);
	return vec4(mix(fog.rgb, dusty, flying_sand.a), fog.a);
}

// Beds of sandstone and mudstone, red and buff by turns, level through a hill.
vec3 dry_beds(vec3 where_, float along, float grain) {
	float bed = where_.y + (surface_cloud(where_.xz * 0.011) - 0.5) * 9.0;
	float thick = surface_cloud(vec2(bed * 0.11, 3.0));
	float beds = surface_cloud(vec2(bed * 0.55 + 20.0, along * 0.01));
	float thin = surface_cloud(vec2(bed * 2.4 + 60.0, along * 0.05));
	vec3 c = mix(DRY_RED, vec3(0.330, 0.232, 0.150), smoothstep(0.42, 0.62, thick));
	c = mix(c, vec3(0.225, 0.175, 0.140), smoothstep(0.60, 0.72, surface_cloud(vec2(bed * 0.07, 40.0))));
	c *= mix(0.68, 1.26, beds) * mix(1.0, mix(0.84, 1.16, thin), 1.0 - smoothstep(0.4, 1.4, grain));
	return c;
}
#endif
