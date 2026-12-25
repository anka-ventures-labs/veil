shader_type spatial;
render_mode cull_disabled;
// Saddle, straps and bit. COLOR.a: 0 leather, 0.33 cloth, 0.66 wood, 1 metal.
#include "res://people/per_mesh.gdshaderinc"
PER_MESH vec4 cloth : source_color = vec4(1.0, 1.0, 1.0, 0.0);
varying vec3 at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { at = VERTEX; }

void fragment() {
	int what = int(COLOR.a * 3.0 + 0.5);
	vec3 c = COLOR.rgb;
	float n = noise(at.zy * 45.0 + at.x * 20.0);
	float rough = 0.55;
	if (what == 1) {
		c = mix(c, cloth.rgb * (0.4 + 2.0 * dot(COLOR.rgb, vec3(0.33))), cloth.a);
		c *= 0.86 + 0.22 * noise(at.zy * 420.0) + 0.10 * n;
		rough = 0.92;
	} else if (what == 3) {
		METALLIC = 0.85;
		rough = 0.36 + 0.25 * n;
	} else {
		c *= 0.75 + 0.5 * n;
		rough = what == 2 ? 0.42 : 0.58 + 0.2 * n;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = what == 1 ? 0.15 : 0.4;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
