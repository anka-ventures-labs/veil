shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
// Bare twigs, for a view with multisampling. leaf.gdshader draws them without.
#define TWIGS
#include "res://nature/leaf.gdshaderinc"
