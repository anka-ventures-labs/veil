shader_type spatial;
render_mode cull_disabled;
// Bark on tubes. UV2 = (layer, tone). COLOR = sky seen, warmth, phase, give.
// tone: 0 as scanned; to 1 the flaking orange of a pine's upper stem; below
// 0 darker and greyer.
#include "res://nature/wind.gdshaderinc"
#include "res://nature/span.gdshaderinc"
#include "res://addons/anka_world/environment/foliage.gdshaderinc"

uniform sampler2DArray bark_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray bark_relief : repeat_enable, filter_linear_mipmap_anisotropic;
// Metres the surface is drawn in, for the mesh that only throws shadow.
uniform float shrink = 0.0;
// Metres from the eye within which bark gives way, so that a trunk beside a
// camera over the shoulder does not fill the picture. 0: solid.
uniform float part = 0.0;
global uniform float veil_wet;

varying vec3 at;
varying flat float layer;
varying float tone;
varying flat vec3 root;
varying flat vec3 eye;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	layer = UV2.x;
	tone = UV2.y;
	root = MODEL_MATRIX[3].xyz;
	eye = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	VERTEX -= NORMAL * shrink * step(0.02, shrink);
	VERTEX = wind_bend(VERTEX, MODEL_MATRIX, COLOR.b, COLOR.a, 0.0);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (span_hides(FRAGCOORD.xy, root, eye)) { discard; }
	if (part > 0.0 && hash(floor(FRAGCOORD.xy)) > smoothstep(part * 0.6, part, distance(at, eye))) { discard; }
	float kind = floor(layer + 0.5);
	vec3 colour;
	float rough;
	float open = COLOR.r;
	if (kind < 5.5) {
		vec4 a = texture(bark_albedo, vec3(UV, kind));
		vec4 r = texture(bark_relief, vec3(UV, kind));
		colour = a.rgb;
		float grey = dot(colour, vec3(0.3, 0.55, 0.15));
		vec3 flaked = mix(vec3(grey), colour, 0.6) * vec3(2.75, 1.45, 0.78);
		colour = mix(colour, flaked, clamp(tone, 0.0, 1.0));
		colour = mix(colour, vec3(grey) * vec3(0.62, 0.60, 0.60), clamp(-tone, 0.0, 1.0));
		rough = r.z;
		NORMAL_MAP = vec3(r.rg, 1.0);
		NORMAL_MAP_DEPTH = 1.3;
		open *= mix(1.0, r.w, 0.85);
	} else if (kind < 6.5) {
		// A persimmon: waxy orange, paler shoulder, brown calyx.
		float up = UV.y / max(fwidth(UV.y), 1e-5) > 0.0 ? UV.y : 0.0;
		colour = mix(vec3(0.62, 0.17, 0.014), vec3(0.55, 0.09, 0.010), tone);
		rough = 0.38;
	} else {
		// A bamboo culm, green to straw, with bloom under each joint.
		float line = fract(UV.y * 1.9);
		vec3 green = mix(vec3(0.085, 0.125, 0.035), vec3(0.24, 0.20, 0.075), smoothstep(0.55, 1.0, tone));
		colour = green * (0.9 + 0.2 * hash(floor(UV * vec2(9.0, 60.0))));
		colour = mix(colour, vec3(0.30, 0.31, 0.24), 0.25 * (1.0 - smoothstep(0.0, 0.2, line)));
		rough = 0.42;
	}
	colour *= mix(vec3(0.93, 0.97, 1.02), vec3(1.08, 1.02, 0.92), COLOR.g);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 env = anka_field_surface(at, n);
	vec2 cover = anka_field_occlusion(env.x, env.y);
	float reached = veil_wet * clamp(env.x * 1.3 - 0.2, 0.0, 1.0);
	colour *= mix(1.0, 0.55, reached);
	rough = mix(rough, 0.35, reached * 0.6);
	ALBEDO = colour;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	AO = open * min(cover.x, 1.0);
	AO_LIGHT_AFFECT = 0.15;
}
