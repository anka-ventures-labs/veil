shader_type spatial;
// Dry country to the edge of sight: gravel plain, sand seas, bare ranges, and
// snow on the highest of them. Heights and slopes come from the mesh.
#include "res://nature/air.gdshaderinc"
#include "res://world/surface.gdshaderinc"
#include "res://world/dry.gdshaderinc"

uniform float rock = 0.0;
varying flat vec3 eye;

void vertex() {
	SURFACE_VERTEX
	eye = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
}

void fragment() {
	vec2 p = at.xz;
	float far = distance(at, eye);
	float grain = max(length(dFdx(at)), length(dFdy(at)));
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (n.y < 0.0) { n = -n; }
	float steep = length(n.xz) / max(n.y, 0.05);
	vec2 down = n.xz / max(length(n.xz), 1e-3);
	float broad = surface_cloud(p * 0.0021 + 3.0);
	float mid = surface_cloud(p * 0.013 + 11.0);
	float fine = surface_cloud(p * 0.11 + 29.0);
	// Plain: stones, with tongues of sand that the wind has drawn out south-east.
	vec2 drawn = vec2(dot(p, vec2(0.82, 0.57)) * 0.0011, dot(p, vec2(-0.57, 0.82)) * 0.0065);
	float tongue = smoothstep(0.50, 0.66, surface_cloud(drawn + 7.0) * 0.7 + mid * 0.3);
	vec3 albedo = mix(DRY_STONES, DRY_CLAY, smoothstep(0.35, 0.7, mid)) * mix(0.85, 1.12, broad);
	albedo = mix(albedo, DRY_SAND * 0.92, tongue * (1.0 - smoothstep(0.12, 0.3, steep)));
	// Camel thorn: dark dots no larger than a man.
	albedo *= 1.0 - 0.25 * smoothstep(0.58, 0.72, fine) * (1.0 - smoothstep(4.0, 14.0, grain));
	// Low hills are red beds, the great range grey rock.
	float bare = smoothstep(0.16, 0.42, steep + (mid - 0.5) * 0.2);
	float along = dot(p, vec2(-down.y, down.x));
	vec3 low = dry_beds(at, along, grain);
	float gully = surface_cloud(vec2(along * 0.012, at.y * 0.0018) + 12.0);
	vec3 high = vec3(0.135, 0.125, 0.122) * mix(0.55, 1.35, gully) * mix(0.8, 1.2, surface_cloud(vec2(along * 0.05, at.y * 0.008)));
	vec3 stone = mix(low, high, smoothstep(160.0, 420.0, at.y + (broad - 0.5) * 160.0));
	albedo = mix(albedo, stone * mix(0.78, 1.15, gully), bare);
	n = normalize(n + vec3(-down.y, 0.0, down.x) * (gully - 0.5) * 1.3 * bare);
	// The Qilian keep snow above some 4500 m all year; the plain here is at 1700.
	float line = at.y + (mid - 0.5) * 420.0 + (gully - 0.5) * 500.0 + n.z * -170.0;
	float snow = smoothstep(980.0, 1240.0, line) * smoothstep(0.35, 0.72, n.y + (fine - 0.5) * 0.2);
	albedo = mix(albedo, vec3(0.70, 0.74, 0.80), snow * 0.92);

	vec4 fog;
	vec3 lost = veil_air(eye, at, fog);
	FOG = dry_air(fog);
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
