shader_type spatial;
render_mode cull_disabled;
// Mane and tail. UV2.x is 0 at the root and 1 at the tip.
uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_disable;
#include "res://people/per_mesh.gdshaderinc"
PER_MESH vec4 dye = vec4(0.012, 0.01, 0.009, 1.0);
PER_MESH vec4 tips = vec4(0.03, 0.02, 0.015, 1.0);
// xyz where the air takes it, in the animal's own axes, w how much it flutters.
PER_MESH vec4 air = vec4(0.0);

void vertex() {
	float t = UV2.x * UV2.x;
	float beat = TIME * (5.0 + 3.0 * UV2.y) + UV2.y * 40.0 + VERTEX.y * 7.0 + VERTEX.z * 5.0;
	VERTEX += (air.xyz + vec3(sin(beat), 0.35 * cos(beat * 1.3), sin(beat * 0.7)) * air.w) * t;
}

void fragment() {
	vec2 q = UV;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// WebGL 2 has derivatives but no textureQueryLod (as in nature/leaf).
	vec2 extent = vec2(textureSize(strands, 0));
	vec2 dx = dFdx(q) * extent;
	vec2 dy = dFdy(q) * extent;
	float lod = 0.5 * log2(max(max(dot(dx, dx), dot(dy, dy)), 1e-8));
#else
	float lod = textureQueryLod(strands, q).x;
#endif
	vec4 s = texture(strands, vec2(q.x, 1.0 - q.y));
	float shade = mix(s.r, 0.5, clamp(lod * 0.4, 0.0, 0.8)) * 0.8 + UV2.y * 0.25 + 0.08;
	vec3 c = mix(dye.rgb, tips.rgb, clamp(UV2.x * 0.9 + (shade - 0.6) * 0.7, 0.0, 1.0)) * (0.55 + 0.8 * shade);
	c *= mix(0.55, 1.0, smoothstep(0.0, 0.35, UV2.x));
	ALBEDO = c;
	// Far off a strip has shrunk to nothing between its hairs: keep its weight.
	ALPHA = clamp(s.a * (1.0 + max(lod, 0.0) * 0.8), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.38;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	// Hair shines across its length.
	vec3 lean = normalize(NORMAL + vec3(0.0, (shade - 0.6) * 0.5, 0.0));
	NORMAL = lean;
	ROUGHNESS = 0.56;
	SPECULAR = 0.24 * smoothstep(0.0, 0.3, UV2.x);
}
