// Cards from the sprig atlas. UV2 = (light let through, flutter).
// COLOR = sky seen, warmth, phase, give.
#include "res://nature/wind.gdshaderinc"
#include "res://nature/span.gdshaderinc"
#include "res://nature/cover.gdshaderinc"
#include "res://addons/anka_world/environment/foliage.gdshaderinc"

uniform sampler2D sprig_albedo : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D sprig_relief : repeat_disable, filter_linear_mipmap_anisotropic;
uniform float gain = 1.0;
// Needles in a dry winter wood are duller than those that somebody waters.
uniform vec3 dull = vec3(1.0);
// About one over the samples a pixel has.
uniform float grain = 0.3;
global uniform float veil_wet;

varying vec3 at;
varying flat vec3 root;
varying flat vec3 eye;

void vertex() {
	eye = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
#ifdef MERGED
	// Many plants in one mesh: each vertex says where its own plant stands,
	// for the distance it fades at and the height the wind bends it by.
	root = (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz;
	mat4 own = MODEL_MATRIX;
	own[3] = vec4(root, 1.0);
	VERTEX = CUSTOM0.xyz + wind_bend(VERTEX - CUSTOM0.xyz, own, COLOR.b, COLOR.a, UV2.y);
	// Out of sight altogether: fold it up, so that no pixel is worked on.
	if (distance(root, eye) / zoom > level_span.w) { VERTEX = CUSTOM0.xyz; }
#else
	root = MODEL_MATRIX[3].xyz;
	VERTEX = wind_bend(VERTEX, MODEL_MATRIX, COLOR.b, COLOR.a, UV2.y);
#endif
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (span_hides(FRAGCOORD.xy, root, eye)) { discard; }
	vec4 a = texture(sprig_albedo, UV);
	float level;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// WebGL has no textureQueryLod.
	{
		vec2 across = dFdx(UV) * vec2(textureSize(sprig_albedo, 0));
		vec2 down = dFdy(UV) * vec2(textureSize(sprig_albedo, 0));
		level = max(0.5 * log2(max(max(dot(across, across), dot(down, down)), 1e-8)), 0.0);
	}
#else
	level = textureQueryLod(sprig_albedo, UV).y;
#endif
	float noise = cover_noise(FRAGCOORD.xy, COLOR.g);
#ifdef TWIGS
	// Cards behind one another fill the same samples, so each counts for more.
	float share = cover_share(a.a, level, gain * (1.6 + 0.18 * clamp(level, 0.0, 3.0)));
	share = clamp(share + (noise - 0.5) * grain, 0.0, 1.0);
	if (share < 0.06) { discard; }
	COVER_SAMPLES(share)
#else
	if (cover_share(a.a, level, gain) <= noise) { discard; }
#endif
	vec4 r = texture(sprig_relief, UV);
	// The normals were bent to the crown's own shape; keep them on both sides.
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	// A bent normal may point away from the eye, where every surface shines.
	NORMAL = normalize(NORMAL + VIEW * max(0.25 - dot(NORMAL, VIEW), 0.0));
	NORMAL_MAP = vec3(r.rg, 1.0);
	NORMAL_MAP_DEPTH = 0.8;
	vec3 colour = a.rgb * mix(vec3(0.88, 0.96, 1.0), vec3(1.14, 1.03, 0.86), COLOR.g) * dull;
#ifdef TWIGS
	// Twigs too fine for the sun's shadow lie in one another's shade.
	colour *= mix(0.62, 1.0, smoothstep(0.02, 0.2, r.b));
#endif
	vec2 light = anka_foliage_light(at, 1.0, 1.0);
	float open = COLOR.r * mix(1.0, r.a, 0.6) * light.x;
	colour *= mix(1.0, 0.7, veil_wet * light.x);
	ALBEDO = colour;
	ROUGHNESS = mix(0.72, 0.35, veil_wet * light.x);
	SPECULAR = 0.12;
	BACKLIGHT = colour * r.b * 0.9 * (0.35 + 0.65 * COLOR.r);
	AO = mix(0.32, 1.0, open);
	AO_LIGHT_AFFECT = 0.25;
}
