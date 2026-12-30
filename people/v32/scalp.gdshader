shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Hair colour under the V32 strands. VERTEX is in the frame of the Head bone.
// The hairline follows Squad._clean_dressing, set back so that no edge shows
// on the forehead, and breaks up over a centimetre.
varying vec3 at;
void vertex() { at = VERTEX; }

float grain(vec2 p) { return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	float line = .054 + .062 * smoothstep(-.041, .015, at.z) + .054 * smoothstep(.04, .079, at.z);
	float inside = (at.y - line) / .012;
	float roots = grain(vec2(atan(at.x, at.z) * 420., at.y * 900.));
	if (inside < roots) discard;
	vec3 hair = mix(vec3(.075, .052, .046), vec3(.13, .095, .074), roots * .5);
	ALBEDO = OUTPUT_IS_SRGB ? hair : pow(hair, vec3(2.2));
	ROUGHNESS = .8;
	SPECULAR = .12;
}
