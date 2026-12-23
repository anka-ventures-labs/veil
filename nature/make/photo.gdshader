shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// What a far tree's photograph records, one pass at a time.
#include "res://nature/cover.gdshaderinc"
uniform sampler2DArray bark_albedo : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2DArray bark_relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D sprig_albedo : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D sprig_relief : repeat_disable, filter_linear_mipmap;
uniform bool leaf = false;
uniform bool twig = false;
uniform int pass_ = 0;
varying flat vec2 kind;

void vertex() { kind = UV2; }

void fragment() {
	vec3 colour;
	float through = 0.0;
	if (leaf) {
		vec4 a = texture(sprig_albedo, UV);
		float level = textureQueryLod(sprig_albedo, UV).y;
		if ((twig ? a.a * 0.8 : cover_share(a.a, level, 1.0)) <= cover_noise(FRAGCOORD.xy, COLOR.g)) { discard; }
		through = texture(sprig_relief, UV).b;
		colour = a.rgb * mix(vec3(0.88, 0.96, 1.0), vec3(1.14, 1.03, 0.86), COLOR.g) * mix(0.62, 1.0, smoothstep(0.02, 0.2, through));
	} else if (kind.x < 5.5) {
		colour = texture(bark_albedo, vec3(UV, kind.x)).rgb;
		float grey = dot(colour, vec3(0.3, 0.55, 0.15));
		colour = mix(colour, mix(vec3(grey), colour, 0.6) * vec3(2.75, 1.45, 0.78), clamp(kind.y, 0.0, 1.0));
		colour = mix(colour, vec3(grey) * 0.61, clamp(-kind.y, 0.0, 1.0));
	} else if (kind.x < 6.5) {
		colour = vec3(0.58, 0.13, 0.012);
	} else {
		colour = mix(vec3(0.085, 0.125, 0.035), vec3(0.24, 0.20, 0.075), smoothstep(0.55, 1.0, kind.y));
	}
	vec3 n = FRONT_FACING || !leaf ? NORMAL : -NORMAL;
	if (dot(n, VIEW) < 0.05) { n = normalize(n + VIEW * (0.05 - dot(n, VIEW))); }
	vec3 code = pass_ == 0 ? colour : pass_ == 1 ? n * 0.5 + 0.5 : vec3(COLOR.r, through, 0.0);
	// The picture is written as sRGB; undo it for what is not a colour.
	if (pass_ > 0) { code = mix(code / 12.92, pow((code + 0.055) / 1.055, vec3(2.4)), step(0.04045, code)); }
	ALBEDO = code;
}
