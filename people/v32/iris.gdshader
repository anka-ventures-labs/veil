shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The fitted cap already turns round the optical centre. Recover radius
// from its bind position; the original Training Hall iris UVs are absent.
uniform vec3 dye = vec3(0.22666667, 0.13882353, 0.07803922);

void fragment() {
	vec2 disc = UV * 2. - 1.;
	float r = length(disc);
	float theta = atan(disc.y, disc.x);
	float fibres = sin(57. * theta + 3. * sin(17. * theta) + r * 4.);
	float stroma = smoothstep(.305, .38, r) * (1. - smoothstep(.79, 1., r));
	vec3 tint = mix(vec3(.046, .035, .032), dye * (1. + .105 * fibres), stroma);
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint, vec3(2.2));
	ROUGHNESS = .17;
	SPECULAR = .36;
}
