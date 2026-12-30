extends RefCounted
## The shared scanned surfaces. Everything built uses surface(); a shader of
## your own that includes surface.gdshaderinc goes through dress().

const TABLE := "res://art/materials/materials.json"
static var _surface: ShaderMaterial
static var _table: Array
static var _rows: PackedVector4Array

static func table() -> Array:
	if _table.is_empty():
		_table = JSON.parse_string(FileAccess.get_file_as_string(TABLE)).layers
	return _table

## Slice number of a named surface, for meshes made in code.
static func slice(name: String) -> int:
	for row in table():
		if row.name == name: return int(row.slice)
	push_error("No surface called " + name)
	return 0

static func surface() -> ShaderMaterial:
	if _surface == null:
		_surface = dress(preload("res://world/surface.gdshader"))
	return _surface

static func clear_cache() -> void:
	_surface = null

static func dress(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("surface_albedo", load("res://art/materials/albedo.webp"))
	material.set_shader_parameter("surface_relief", load("res://art/materials/relief.webp"))
	material.set_shader_parameter("surface_stain", load("res://art/materials/cloud.png"))
	if _rows.is_empty():
		for row in table(): _rows.append(Vector4(row.metres, row.metallic, 0, 0))
		_rows.resize(24)
	material.set_shader_parameter("surface_table", _rows)
	return material
