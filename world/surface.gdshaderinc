#ifndef VEIL_SURFACE
#define VEIL_SURFACE
#include "res://addons/anka_world/environment/field.gdshaderinc"

uniform sampler2DArray surface_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray surface_relief : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_stain : hint_default_white, repeat_enable, filter_linear_mipmap;
// x metres a tile, y metallic
uniform vec4 surface_table[24];
// How strongly dirt climbs from the ground and age shows, one value a place.
uniform float wear : hint_range(0.0, 1.0) = 0.6;
// The clay of the country, over the scan of rammed earth: grey loess where it is one.
uniform vec3 surface_clay = vec3(1.0);
// Where the ground is level at 0: x and z, from and to.
uniform vec4 surface_level = vec4(-190.0, -210.0, 190.0, 210.0);
global uniform float veil_wet;

varying vec3 at;
varying vec3 facing;
varying flat float slice;
varying float finish;

struct Surface {
	vec3 albedo;
	vec3 normal;
	float roughness;
	float metallic;
	float specular;
	float open;
};

// Stains and wear, 0 to 1, a feature or so a unit. Baked by tools/cloud.py.
float surface_cloud(vec2 p) {
	return texture(surface_stain, p / 32.0).r;
}

// The same at its finest, for pits and specks.
float surface_noise(vec2 p) {
	return clamp((texture(surface_stain, p / 227.0).r - 0.5) * 1.7 + 0.5, 0.0, 1.0);
}

// Varyings may only be written in vertex() itself, so a shader that uses this
// file starts its vertex() with SURFACE_VERTEX.
#define SURFACE_VERTEX at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; facing = normalize(MODEL_NORMAL_MATRIX * NORMAL); slice = UV2.x; finish = UV2.y;

vec3 surface_unpack(vec4 relief) {
	return vec3(relief.xy, 1.0);
}

Surface surface_read(vec2 uv, vec2 uv2, vec4 tint, bool front) {
	Surface s;
	float layer = floor(uv2.x + 0.5);
	vec4 row = surface_table[int(layer)];
	vec2 p = uv / row.x;
	vec4 a = texture(surface_albedo, vec3(p, layer));
	if (layer == 12.0) { a.rgb *= surface_clay; }
	vec4 r = texture(surface_relief, vec3(p, layer));
	vec3 n = normalize(facing);
	// Metres on the wall or floor, for stains that do not repeat with the scan.
	vec2 wide = abs(n.y) > 0.6 ? at.xz : vec2(dot(at.xz, vec2(-n.z, n.x)), at.y);
	float broad = surface_cloud(wide * 0.23);
	float fine = surface_cloud(wide * 1.7 + 31.0);
	s.albedo = a.rgb * mix(vec3(1.0), tint.rgb, a.a);
	s.albedo *= 1.0 + (broad - 0.5) * 0.34 * wear;
	s.roughness = r.z;
	s.normal = surface_unpack(r);
	s.metallic = row.y;
	s.specular = 0.5;
	float gloss = clamp(uv2.y, 0.0, 1.0);
	s.roughness = mix(s.roughness, 0.16 + 0.2 * fine, gloss);
	s.roughness = clamp(s.roughness - min(uv2.y, 0.0) * 0.3, 0.05, 1.0);
	float cavity = r.w;

	// Splash and dust at the foot of a wall, runs under its top.
	float ground = at.y;
	// The town is level. Outside it the field knows how high the ground lies.
	if (any(lessThan(at.xz, surface_level.xy)) || any(greaterThan(at.xz, surface_level.zw))) { ground -= anka_field(at + vec3(n.x, 0.0, n.z) * 0.6).w; }
	vec2 env = anka_field_surface(at, n);
	float upright = 1.0 - smoothstep(0.3, 0.7, abs(n.y));
	float foot = upright * (1.0 - smoothstep(0.0, 0.9 + 0.8 * broad, ground)) * wear * step(-0.5, ground);
	s.albedo = mix(s.albedo, s.albedo * vec3(0.55, 0.49, 0.42) + vec3(0.018, 0.014, 0.009), foot * 0.75);
	s.roughness = mix(s.roughness, 0.95, foot * 0.7);
	// Dust and lichen where rain does not run off.
	float lie = smoothstep(0.55, 0.95, n.y) * wear * smoothstep(0.35, 0.75, fine);
	s.albedo = mix(s.albedo, vec3(0.15, 0.135, 0.105), lie * 0.35 * (1.0 - gloss * 0.7));

	// Rain darkens what is porous and shines on what lies open.
	float reached = veil_wet * clamp(env.x * 1.3 - 0.2, 0.0, 1.0) * clamp(0.35 + n.y, 0.0, 1.0);
	s.albedo *= mix(1.0, 0.55, reached * (1.0 - s.metallic) * (1.0 - gloss));
	s.roughness = mix(s.roughness, 0.14 + 0.2 * r.z, reached * 0.85);

	vec2 cover = anka_field_occlusion(env.x, env.y);
	s.open = min(cover.x, 1.0) * tint.a * mix(1.0, cavity, 0.8);
	return s;
}
#endif
