shader_type spatial;
#include "res://props/part.gdshaderinc"
#include "res://props/made.gdshaderinc"

void vertex() {
	SURFACE_VERTEX
}

void fragment() {
	PART
	Surface s = made_read(UV, UV2, COLOR, FRONT_FACING);
	ALBEDO = min(s.albedo, vec3(0.92));
	ROUGHNESS = s.roughness;
	METALLIC = s.metallic;
	SPECULAR = s.specular;
	NORMAL_MAP = s.normal;
	AO = s.open;
	AO_LIGHT_AFFECT = 0.0;
}
