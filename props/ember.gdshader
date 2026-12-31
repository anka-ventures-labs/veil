shader_type spatial;
// Charcoal with fire in it: ash on top, heat in the cracks that breathes with
// the draught. COLOR.r is how hot the piece is, UV metres.
#include "res://props/part.gdshaderinc"
#include "res://world/surface.gdshaderinc"
uniform float lit = 1.0;
global uniform float veil_night;

void vertex() {
	SURFACE_VERTEX
}

void fragment() {
	PART
	float cell = surface_cloud(UV * 60.0);
	float crack = 1.0 - smoothstep(0.02, 0.2, abs(surface_noise(UV * 90.0) - 0.5));
	float draught = 0.65 + 0.35 * sin(TIME * 0.9 + at.x * 31.0 + at.z * 23.0) * sin(TIME * 0.37 + at.z * 11.0);
	float heat = COLOR.r * clamp(crack * 0.9 + smoothstep(0.45, 0.8, cell), 0.0, 1.0) * draught * lit;
	float ash = smoothstep(0.3, 0.9, normalize(facing).y) * smoothstep(0.35, 0.6, cell);
	ALBEDO = mix(vec3(0.012, 0.011, 0.01), vec3(0.32, 0.30, 0.28), ash * 0.8);
	ROUGHNESS = 0.95;
	heat *= 0.6 + 0.4 * veil_night;
	EMISSION = mix(vec3(0.7, 0.035, 0.002), vec3(3.2, 0.95, 0.12), heat * heat) * heat * 2.6;
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.0;
}
