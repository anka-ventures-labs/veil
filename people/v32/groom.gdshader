shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Atum hair25/lead26_close: paired shaft vertices, tangent in NORMAL,
// signed strand diameter (mm) and progress in UV, octahedral scalp in UV2.
// Widen in view space so a turning head cannot turn the ribbons edge-on.
uniform bool wrapped;
varying float below_wrap;
void vertex() {
	vec3 p = VERTEX;
	below_wrap = 0.;
	if (wrapped) {
		// Squad._wrap_strip sits on an 82 x 103 mm ellipse, higher
		// across the forehead. Tuck long temple strands under the wrap.
		vec2 origin = vec2(0., .016);
		vec2 radial = (p.xz - origin) / vec2(.082, .103);
		float radius = max(.001, length(radial));
		float rim = .158 + .019 * radial.y / radius;
		below_wrap = rim - .014 - p.y;
		float below = 1. - smoothstep(rim, rim + .021, p.y);
		p.xz = origin + (p.xz - origin) * mix(1., min(1., .94 / radius), below);
	}
	vec3 eye = transpose(mat3(MODEL_MATRIX)) * (INV_VIEW_MATRIX[3].xyz - (MODEL_MATRIX * vec4(p, 1.)).xyz);
	vec3 across = cross(NORMAL, normalize(eye));
	float depth = max(.01, -(MODELVIEW_MATRIX * vec4(p, 1.)).z);
	float pixel = 2. * depth / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]));
	float width = max(abs(UV.x) * .00087, min(.00145, pixel * 1.28));
	VERTEX = p + .5 * sign(UV.x) * width * across / max(length(across), .0002);
	vec3 n = vec3(UV2, 1. - abs(UV2.x) - abs(UV2.y));
	if (n.z < 0.) n.xy = (1. - abs(n.yx)) * sign(n.xy);
	NORMAL = normalize(n);
}

void fragment() {
	if (below_wrap > 0.) discard;
	float pigment = COLOR.r * .73 + COLOR.b * .27;
	vec3 hair = mix(vec3(.075,.052,.046), vec3(.245,.182,.135), pigment);
	hair *= .64 + .43 * COLOR.g;
	ALBEDO = OUTPUT_IS_SRGB ? hair : pow(hair, vec3(2.2));
	ROUGHNESS = .48 + .19 * COLOR.a;
	SPECULAR = .21 * COLOR.g;
}
