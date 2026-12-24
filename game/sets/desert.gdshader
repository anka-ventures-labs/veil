shader_type spatial;
// Desert that runs past under a car which stands still.
#include "res://game/sets/storm.gdshaderinc"
uniform float gone = 0.0;
varying vec2 at;

void vertex() { at = VERTEX.xz + vec2(0.0, gone); }

void fragment() {
	float far = smoothstep(20.0, 160.0, length(VERTEX));
	float dunes = puffs(at * 0.045);
	float grit = puffs(at * vec2(2.2, 1.3));
	vec3 sand = mix(vec3(0.42, 0.27, 0.15), vec3(0.62, 0.44, 0.27), dunes);
	sand *= mix(0.72 + 0.5 * grit, 1.0, far);
	// Two ruts, and the packed strip that others have driven.
	float road = 1.0 - smoothstep(2.0, 3.4, abs(at.x + (puff(vec2(at.y * 0.05, 3.0)) - 0.5) * 1.4));
	float rut = exp(-pow((abs(at.x) - 0.92) / 0.2, 2.0)) * road;
	sand = mix(sand, sand * vec3(0.86, 0.84, 0.82), road * 0.7);
	sand *= 1.0 - 0.32 * rut * (0.7 + 0.3 * puff(at * vec2(8.0, 4.0)));
	ALBEDO = sand * sand * 1.25;
	ROUGHNESS = 0.96;
	SPECULAR = 0.15;
	float e = 0.08;
	vec2 slope = vec2(puffs((at + vec2(e, 0.0)) * vec2(2.2, 1.3)) - grit, puffs((at + vec2(0.0, e)) * vec2(2.2, 1.3)) - grit) / e;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x, 9.0 + far * 60.0, -slope.y)), 0.0)).xyz);
}
