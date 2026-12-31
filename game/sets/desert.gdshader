shader_type spatial;
render_mode diffuse_burley;
// Desert that runs past under a car which stands still.
#include "res://game/sets/storm.gdshaderinc"
uniform sampler2DArray surface_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray surface_relief : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float gone = 0.0;
uniform float road_end = 1000.0;
uniform float stubble = 0.0;
// Sand that snakes over the road once the wind has risen.
uniform float drift = 0.0;
varying vec2 at;

void vertex() { at = VERTEX.xz + vec2(0.0, gone); }

vec4 earth(vec2 p, float layer) { return texture(surface_albedo, vec3(p, layer)); }

void fragment() {
	float away = length(VERTEX);
	float far = smoothstep(20.0, 160.0, away);
	float near = 1.0 - smoothstep(8.0, 55.0, away);
	float dunes = puffs(at * 0.045);
	float grit = puffs(at * vec2(2.2, 1.3));
	// Cracked loess and gravel, twice over at sizes that never line up.
	vec3 mean = textureLod(surface_albedo, vec3(.5, .5, 10.), 9.).rgb;
	vec3 a = earth(at / 3.7, 10.).rgb / max(mean, vec3(.02));
	vec3 b = earth(at.yx / 11.3 + .37, 10.).rgb / max(mean, vec3(.02));
	vec3 scan = mix(a * mix(vec3(1.), b, .55), b, far * .7);
	vec4 ra = texture(surface_relief, vec3(at / 3.7, 10.));
	vec4 rb = texture(surface_relief, vec3(at.yx / 11.3 + .37, 10.));
	// Wind ripples, a hand from crest to crest, on the open sand only.
	float open = smoothstep(.42, .62, dunes);
	float x = at.x + 1.84;
	float fwx = fwidth(x);
	float breakup = (puff(at*5.17)-.5)*.19;
	float edge = abs(x) + breakup;
	float asphalt = (1.-smoothstep(3.57,3.98,edge))*(1.-smoothstep(road_end-0.18, road_end, at.y-gone+breakup));
	float comb = 0.;
	float ripple = 0.;
	if (open * near > .001 && asphalt < .999) {
		comb = at.y * 7.2 + at.x * 2.4 + puff(at * .6) * 4.6;
		ripple = sin(comb) * open * near;
	}
	vec3 sand = mix(vec3(0.41, 0.265, 0.16), vec3(0.60, 0.425, 0.265), dunes);
	sand *= mix(0.72 + 0.5 * grit, 1.0, far);
	sand *= mix(vec3(1.), scan, .75);
	sand *= 1. + ripple * .07;
	// Two ruts, and the packed strip that others have driven.
	float road = 1.0 - smoothstep(2.0, 3.4, abs(at.x + (puff(vec2(at.y * 0.05, 3.0)) - 0.5) * 1.4));
	float rut = exp(-pow((abs(at.x) - 0.92) / 0.2, 2.0)) * road;
	sand = mix(sand, sand * vec3(0.86, 0.84, 0.82), road * 0.7);
	sand *= 1.0 - 0.32 * rut * (0.7 + 0.3 * puff(at * vec2(8.0, 4.0)));
	vec3 ground = sand * sand * 1.3;
	// A road with an actual vanishing point. The unpainted length
	// passes under the front wheels at the same rate as the stones.
	vec3 tar = ground;
	vec4 rs = vec4(.5, .5, .5, 1.);
	float lane = 0.;
	float blown = 0.;
	if (asphalt > .001) {
		vec3 stone_mean = textureLod(surface_albedo, vec3(.5, .5, 6.), 9.).rgb;
		vec3 stone = earth(at / 1.15, 6.).rgb / max(stone_mean, vec3(.02));
		rs = texture(surface_relief, vec3(at / 1.15, 6.));
		float chips = puff(at * 61.) * near;
		// Tyres have polished two lanes, oil dropped between them, frost cracked it all.
		lane = exp(-pow((abs(abs(x) - 1.72) - .82) / .3, 2.0));
		float oil = exp(-pow((abs(x) - 1.72) / .34, 2.0));
		float vein = abs(puff(at * vec2(.9, .55) + puffs(at * 1.7) * 1.3) - .5);
		float crack = (1. - smoothstep(.0, .012 + fwidth(vein), vein)) * (1. - far);
		tar = vec3(.052,.054,.057) * stone * (.8 + grit * .42 + chips * .5);
		tar *= 1. - oil * .3 * grit;
		tar = mix(tar, tar * 1.35 + .008, lane * .5);
		tar *= 1. - crack * .7;
		// Patched where a pipe went through.
		float patched = step(.86, chance(vec2(floor(at.y / 9.), 4.))) * step(abs(fract(at.y / 9.) - .5), .17) * step(0., x);
		tar = mix(tar, tar * .62, patched);
		float paint = 1.-smoothstep(.055,.07 + fwx,min(abs(abs(x)-3.26),abs(x)));
		paint *= smoothstep(.23,.52,puff(at*12.4) * .8 + stone.r * .2);
		tar = mix(tar, vec3(.70,.655,.56) * (.7 + .3 * stone), paint*.86);
		// Sand comes in from both sides, and lies in the cracks.
		blown = smoothstep(2.5,4.3,edge + (dunes - .5) * 1.6) * .8 + (.10+far*.2)*dunes + crack * .3;
		float snakes = drift > .001 ? smoothstep(.55, .78, puffs(vec2(at.x * .8 + at.y * .22 + TIME * 6., at.y * .10 - TIME * .8))) * drift : 0.;
		tar = mix(tar, ground * 1.05, clamp(blown + snakes * .75, 0., .96));
	}
	vec3 colour = mix(ground, tar, asphalt);
	colour = mix(colour, vec3(.099,.068,.035)*scan*(.62+grit*.84), stubble);
	ALBEDO = colour;
	// The road shines toward a low sun. The desert does not.
	float slick = asphalt * (1. - clamp(blown, 0., 1.)) * (1. - stubble);
	ROUGHNESS = mix(.96, mix(.74, .52, lane) + (rs.z - .5) * .3, slick);
	SPECULAR = mix(.15, .42, slick);
	float e = 0.08;
	vec2 slope = vec2(puffs((at + vec2(e, 0.0)) * vec2(2.2, 1.3)) - grit, puffs((at + vec2(0.0, e)) * vec2(2.2, 1.3)) - grit) / e;
	slope *= mix(1., .25, asphalt) / (9. + far * 60.);
	vec2 fine = (ra.xy * 2. - 1.) * .9 + (rb.yx * 2. - 1.) * .5;
	fine = mix(fine, (rs.xy * 2. - 1.) * .55, asphalt);
	slope -= fine * (1. - far * .8);
	slope += vec2(2.4, 7.2) * cos(comb) * .035 * open * near * (1. - asphalt);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x, 1., -slope.y)), 0.0)).xyz);
	AO = mix(ra.w, rs.w, asphalt);
	AO_LIGHT_AFFECT = .4;
}
