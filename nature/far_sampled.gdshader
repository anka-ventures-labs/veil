shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
// Far trees for a view with multisampling.
#define SAMPLED
#include "res://nature/far.gdshaderinc"
