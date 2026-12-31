shader_type spatial;
// world/surface.gdshader for the cords that carry lanterns over a street. They
// give way to the camera with what hangs on them.
#include "res://props/part.gdshaderinc"
#include "res://world/surface.gdshaderinc"

void vertex() {
	SURFACE_VERTEX
}

void fragment() {
	PART
	Surface s = surface_read(UV, UV2, COLOR, FRONT_FACING);
	ALBEDO = s.albedo;
	ROUGHNESS = s.roughness;
	METALLIC = s.metallic;
	SPECULAR = s.specular;
	NORMAL_MAP = s.normal;
	AO = s.open;
	AO_LIGHT_AFFECT = 0.0;
}
