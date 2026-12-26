shader_type spatial;
// Farmed country to the edge of sight: strips of ploughland, copses, wooded
// hills. Heights and slopes come from the mesh.
#include "res://nature/air.gdshaderinc"
#include "res://world/surface.gdshaderinc"
#include "res://nature/fields.gdshaderinc"

varying flat vec3 eye;

void vertex() {
	SURFACE_VERTEX
	eye = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
}

void fragment() {
	vec2 p = at.xz;
	float grain = max(length(dFdx(at)), length(dFdy(at)));
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (n.y < 0.0) { n = -n; }
	float steep = length(n.xz) / max(n.y, 0.05);
	float broad = surface_cloud(p * 0.0021 + 3.0);
	float mid = surface_cloud(p * 0.013 + 11.0);
	float fine = surface_cloud(p * 0.11 + 29.0);
	vec3 albedo = field_strips(p, grain, mid, fine).albedo * mix(0.85, 1.12, broad);
	// Villages and copses: dark patches on the plain, whole slopes on the hills.
	float wood = max(smoothstep(0.60, 0.70, mid * 0.75 + broad * 0.3), smoothstep(9.0, 40.0, at.y + (mid - 0.5) * 30.0) * smoothstep(0.03, 0.10, steep));
	albedo = mix(albedo, vec3(0.088, 0.078, 0.050) * mix(0.7, 1.3, fine), wood * 0.85);
	// Sand and reeds where the river runs.
	albedo = mix(albedo, vec3(0.215, 0.180, 0.125), smoothstep(-0.1, -0.8, at.y));
	vec4 fog;
	vec3 lost = veil_air(eye, at, fog);
	FOG = fog;
	ALBEDO = albedo * mix(1.0, 0.62, veil_wet) * lost;
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AO_LIGHT_AFFECT = 0.0;
}

void light() {
	float to = max(dot(NORMAL, LIGHT), 0.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * mix(to, sqrt(to) * 0.72, 0.3) / PI;
}
