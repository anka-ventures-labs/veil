shader_type spatial;
// One material for everything built: every wall, roof, floor and beam reads
// the same two arrays of scanned surfaces, so a building is a single surface.
//
// UV      metres along and up the face
// UV2.x   slice in art/materials/materials.json
// UV2.y   finish: 0 as scanned, up to 1 glazed or lacquered, -1 to 0 rougher
// COLOR   rgb tint in linear light, a = share of sky the vertex sees
#include "res://world/surface.gdshaderinc"

void vertex() {
	surface_vertex(MODEL_MATRIX, VERTEX, NORMAL);
}

void fragment() {
	Surface s = surface_read(UV, UV2, COLOR, FRONT_FACING);
	ALBEDO = s.albedo;
	ROUGHNESS = s.roughness;
	METALLIC = s.metallic;
	SPECULAR = s.specular;
	NORMAL_MAP = s.normal;
	NORMAL_MAP_DEPTH = 1.0;
	AO = s.open;
	AO_LIGHT_AFFECT = 0.0;
}
