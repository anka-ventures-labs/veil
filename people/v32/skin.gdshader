shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Atum dermis25 chart, V26 RGBA layout retained by Training Hall V32.
// Veil's head has chart UVs and cheek weights, no laboratory UV2 or lamp rig.
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tone : source_color;
uniform vec3 gain;
uniform vec3 correction = vec3(.997, 1.023, 1.017);
uniform bool two_channels = false;
uniform vec2 compression;
uniform vec2 flush;
varying float warmth;

void vertex() {
	VERTEX -= NORMAL * dot(COLOR.rg, compression);
	warmth = dot(COLOR.rg, flush);
}

void fragment() {
	vec4 field = texture(detail, UV);
	float mask = 1.0 - smoothstep(.985, 1., UV.x);
	vec3 skin = texture(pigment, UV).rgb * pow(gain, vec3(OUTPUT_IS_SRGB ? 1. : 2.2));
	float cavity = two_channels ? 0. : field.a * mask;
	float access = two_channels ? 0. : field.b * mask;
	float fold = clamp(.48 * cavity + .22 * access, 0., .62);
	// Lead's training-room colour correction, applied before scene lighting.
	skin *= pow(correction, vec3(OUTPUT_IS_SRGB ? 1. : 2.2));
	ALBEDO = mix(tone.rgb, skin, mask) * (1. - .45 * fold);
	ALBEDO *= vec3(1. + .13 * warmth, 1. - .16 * warmth, 1. - .18 * warmth);
	AO = 1. - fold;
	ROUGHNESS = clamp(.69 - .29 * field.r + .19 * fold, .34, .78);
	SPECULAR = .32;
	// Resolve height in screen space. This also works across a mirrored UV seam.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 u = cross(dy, NORMAL);
	vec3 v = cross(NORMAL, dx);
	float det = dot(dx, u);
	float height = .000047 * 1.47 * (field.g - .5) * mask - .000147 * fold;
	vec3 slope = dFdx(height) * u + dFdy(height) * v;
	vec3 grad = sign(det) * slope / max(abs(det), 3.e-9);
	NORMAL = normalize(NORMAL - clamp(grad, vec3(-.28), vec3(.28)));
}
