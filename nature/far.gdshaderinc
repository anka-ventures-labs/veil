// Far trees: one card each, turned to the eye about the stem, showing the
// nearer two of eight photographs taken round the tree by make/photograph.gd.
// INSTANCE_CUSTOM = (layer, half side of the photograph in metres, warmth).
#ifdef AIR
#include "res://nature/air.gdshaderinc"
#include "res://nature/dusk.gdshaderinc"
#endif
#include "res://nature/span.gdshaderinc"
#include "res://nature/cover.gdshaderinc"
#include "res://nature/wind.gdshaderinc"

uniform sampler2DArray far_albedo : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2DArray far_relief : repeat_disable, filter_linear_mipmap;
global uniform float veil_wet;

varying flat vec3 root;
varying flat vec3 eye;
varying flat vec4 card;
varying flat vec2 frames;
varying flat float between;

void vertex() {
	card = INSTANCE_CUSTOM;
	root = MODEL_MATRIX[3].xyz;
	eye = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
#ifdef AIR
	east = dusk_angles(textureLod(dusk_a, dusk_place(root.xz), 0.0));
	west = dusk_angles(textureLod(dusk_b, dusk_place(root.xz), 0.0));
#endif
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 to = eye - root;
	to.y = 0.0;
	to = normalize(to + vec3(1e-4, 0.0, 0.0));
	vec3 across = normalize(cross(vec3(0.0, 1.0, 0.0), to));
	// The eye's bearing in the tree's own frame picks the photographs.
	vec3 own = normalize((vec4(to, 0.0) * MODEL_MATRIX).xyz);
	float turn = fract(atan(own.x, own.z) / 6.2831853 + 1.0) * 8.0;
	float first = floor(turn);
	frames = vec2(mod(first, 8.0), mod(first + 1.0, 8.0));
	between = smoothstep(0.35, 0.65, turn - first);
	float half_ = card.y * size;
	float high = VERTEX.y * 0.5 + 0.5;
	vec3 world = root + across * VERTEX.x * half_ + vec3(0.0, high * 2.0 * half_ - 0.02 * half_, 0.0);
	world.xz += veil_wind.xy * veil_wind.z * wind_gust(root.xz) * high * high * half_ * 0.02;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	NORMAL = normalize((vec4(to, 0.0) * MODEL_MATRIX).xyz);
	TANGENT = normalize((vec4(across, 0.0) * MODEL_MATRIX).xyz);
	BINORMAL = normalize((vec4(0.0, 1.0, 0.0, 0.0) * MODEL_MATRIX).xyz);
}

vec3 place(vec2 uv, float frame) {
	vec2 cell = vec2(mod(frame, 4.0), floor(frame / 4.0));
	return vec3((cell + clamp(uv, 0.004, 0.996)) / vec2(4.0, 2.0), card.x);
}

void fragment() {
	if (span_hides(FRAGCOORD.xy, root, eye)) { discard; }
	vec4 a0 = texture(far_albedo, place(UV, frames.x));
	vec4 a1 = texture(far_albedo, place(UV, frames.y));
	float share = mix(a0.a, a1.a, between);
#ifdef SAMPLED
	if (share < 0.04) { discard; }
	COVER_SAMPLES(clamp(share * 1.1, 0.0, 1.0))
#else
	if (share <= cover_noise(FRAGCOORD.xy, card.z) * 0.94 + 0.03) { discard; }
#endif
	float side = clamp(between * a1.a / max(share, 0.001), 0.0, 1.0);
	vec4 r = mix(texture(far_relief, place(UV, frames.x)), texture(far_relief, place(UV, frames.y)), side);
	vec3 colour = mix(a0.rgb, a1.rgb, side) * mix(vec3(0.95, 0.99, 1.02), vec3(1.05, 1.0, 0.93), card.z);
	vec2 n = r.rg * 2.0 - 1.0;
	vec3 normal = vec3(n, sqrt(max(1.0 - dot(n, n), 0.05)));
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	NORMAL = normalize(TANGENT * normal.x + BINORMAL * normal.y + NORMAL * normal.z);
	// One card casts no shadow on itself, as the crown did.
	colour *= card.w * mix(0.7, 1.0, r.b);
	NORMAL = normalize(NORMAL + VIEW * max(0.15 - dot(NORMAL, VIEW), 0.0));
	ALBEDO = colour * mix(1.0, 0.7, veil_wet);
#ifdef AIR
	vec4 fog;
	ALBEDO *= veil_air(eye, root, fog);
	FOG = fog;
#endif
	ROUGHNESS = 0.8;
	SPECULAR = 0.12;
	BACKLIGHT = colour * r.a * 0.6;
	AO = r.b;
	AO_LIGHT_AFFECT = 0.45;
}

#ifdef AIR
void light() {
	float open = LIGHT_IS_DIRECTIONAL ? dusk_open((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz, east, west) : 1.0;
	float to = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * open * (vec3(max(to, 0.0)) + BACKLIGHT * max(-to, 0.0)) / PI;
}
#endif
