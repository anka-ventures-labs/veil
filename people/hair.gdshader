shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
// A cool lamp close behind a head lit grey beards and black buns pure blue,
// while the warm skin beside them stayed neutral. Hair nearby keeps warm
// light as it is and takes cool light as pale grey. The hook sits on the
// last line of light(), where both sums are still in hand; the lamp's own
// highlight strength is traded for a common one.
vec3 hair_pale(vec3 v) {
	v.g = min(v.g, v.r * 1.12);
	v.b = min(v.b, v.g * 1.02);
	return v;
}
#define SPECULAR_AMOUNT 0.0; DIFFUSE_LIGHT += hair_pale(diffuse) - diffuse; SPECULAR_LIGHT += hair_pale(shine) * 0.4
#include "hair.gdshaderinc"
