shader_type spatial;
// A scanned prop: two textures of its own.
#include "res://props/part.gdshaderinc"
#include "res://addons/anka_world/environment/field.gdshaderinc"

// rgb colour, a metallic
uniform sampler2D albedo_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
// rg normal, b roughness, a occlusion
uniform sampler2D relief_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform float gloss : hint_range(0.0, 1.0) = 0.0;
// Pale panels lit from inside, for lanterns with paper of their own.
uniform float lit = 0.0;
uniform vec3 flame = vec3(1.0, 0.52, 0.18);
// Its neutral, pale parts are paper: warmer than they were photographed.
uniform float paper = 0.0;
uniform vec3 wick = vec3(0.0, 0.3, 0.0);
uniform float girth = 0.3;
global uniform float veil_wet;
global uniform float veil_night;

varying vec3 at;
varying vec3 facing;
varying vec3 inside;
varying vec3 own_normal;
varying vec3 eye_inside;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	inside = VERTEX;
	own_normal = NORMAL;
	if (paper > 0.0) {
		eye_inside = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX[3]).xyz;
	}
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	PART
	vec4 a = texture(albedo_map, UV);
	vec4 r = texture(relief_map, UV);
	vec3 n = normalize(facing);
	vec2 env = anka_field_surface(at, n);
	vec2 cover = anka_field_occlusion(env.x, env.y);
	ALBEDO = a.rgb * tint;
	METALLIC = a.a;
	ROUGHNESS = clamp(r.b * (1.0 - 0.7 * gloss), 0.05, 1.0);
	float reached = veil_wet * clamp(env.x * 1.3 - 0.2, 0.0, 1.0) * clamp(0.35 + n.y, 0.0, 1.0);
	ALBEDO *= mix(1.0, 0.58, reached * (1.0 - a.a));
	ROUGHNESS = mix(ROUGHNESS, 0.16 + 0.2 * r.b, reached * 0.8);
	NORMAL_MAP = vec3(r.rg, 1.0);
	AO = r.a * min(cover.x, 1.0);
	AO_LIGHT_AFFECT = 0.0;
	if (paper > 0.0) {
		// Read from a coarser level: compressed blocks show in a hard mask.
		vec4 c = texture(albedo_map, UV, 2.5);
		float sheet = smoothstep(0.05, 0.13, c.b) * smoothstep(0.45, 0.72, c.b / max(c.r, 0.01)) * (1.0 - c.a);
		vec3 warm = a.rgb * mix(vec3(1.0), vec3(2.3, 1.95, 1.4), sheet);
		ALBEDO = warm * (1.0 - 0.7 * sheet * min(lit, 1.0) * veil_night);
		vec3 toward = wick - inside;
		float far = length(toward);
		float ahead = max(dot(normalize(inside - eye_inside), toward / far), 0.0);
		float fall = girth * girth / (far * far);
		EMISSION = warm * flame * lit * 2.2 * sheet * (fall * (0.35 + 0.8 * pow(ahead, 9.0)) + 0.1);
		// Whatever looks at the flame from inside is lit by it.
		float facing_in = max(dot(own_normal, toward / far), 0.0) * (FRONT_FACING ? 1.0 : 0.0);
		EMISSION += a.rgb * flame * lit * (1.0 - sheet) * facing_in * min(fall * 1.6, 5.0) * (0.15 + 0.85 * veil_night);
	}
}
