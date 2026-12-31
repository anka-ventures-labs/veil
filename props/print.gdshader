shader_type spatial;
render_mode cull_disabled;
// Ink on silk or paper: hanging scrolls, screens, written sheets, notices.
// One atlas, art/props/prints_albedo.webp. UV in the atlas, UV2 metres.
#include "res://props/part.gdshaderinc"
#include "res://world/surface.gdshaderinc"
uniform sampler2D prints : source_color, filter_linear_mipmap_anisotropic;
global uniform vec4 veil_wind;

void vertex() {
	// COLOR.r is how loose the sheet hangs.
	vec3 root = MODEL_MATRIX[3].xyz;
	float t = TIME * 1.3 + dot(root, vec3(1.7, 0.3, 2.3));
	VERTEX += NORMAL * COLOR.r * veil_wind.z * 0.03 * (sin(t + VERTEX.y * 2.1) + 0.4 * sin(t * 2.3 + VERTEX.x * 5.0));
	SURFACE_VERTEX
}

void fragment() {
	PART
	vec3 ink = texture(prints, UV).rgb;
	vec4 weave = texture(surface_relief, vec3(UV2 * 6.0, 15.0));
	float broad = surface_cloud(UV2 * 3.0);
	ALBEDO = ink * (0.9 + 0.2 * broad);
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
	NORMAL_MAP = vec3(mix(vec2(0.5), weave.rg, 0.35), 1.0);
	BACKLIGHT = ink * 0.18;
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.0;
}
