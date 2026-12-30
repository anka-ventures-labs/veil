extends Node3D
## What stands round the walkable land of a place out to where the air ends it:
## a sheet of rings and bearings whose heights are in <folder>horizon.bin, made
## by the place's own land script. Its book may name another shader than dry country's. It meets the land at its edge a little below
## it and under it, so no crack shows. nature/hills.gd does the same for the
## first country, with fields and woods on it.

const Materials := preload("res://world/materials.gd")
const Trees := preload("res://nature/trees.gd")
const SHADER := "res://world/horizon.gdshader"

static var _books := {}
var material: ShaderMaterial
var rig: Node
var _with: Array[ShaderMaterial] = []
var _last_density := -1.0
var _last_fog_color := Color(-1.0, -1.0, -1.0, -1.0)
var _last_aerial := -1.0


static func book(folder: String) -> Dictionary:
	if not _books.has(folder): _books[folder] = JSON.parse_string(FileAccess.get_file_as_string(folder + "horizon.json"))
	return _books[folder]


static func clear_cache() -> void:
	_books.clear()


## How high the land stands before the sky toward a direction, in radians.
static func skyline(toward: Vector3, folder: String) -> float:
	var line: Array = book(folder).skyline
	var bearing := fposmod(rad_to_deg(atan2(toward.x, -toward.z)), 360.0)
	var i := int(bearing)
	return deg_to_rad(lerpf(line[i % 360], line[(i + 1) % 360], bearing - i))


static func make(folder: String) -> Node3D:
	var made: Node3D = (load("res://world/horizon.gd") as GDScript).new()
	made.name = "horizon"
	made._make(folder)
	return made


func _make(folder: String) -> void:
	var row := book(folder)
	material = Materials.dress(load(row.get("shader", SHADER)))
	material.set_shader_parameter("rock", float(Materials.slice("rock")))
	var n: int = row.bearings
	var m: int = row.rings
	var points := FileAccess.get_file_as_bytes(folder + "horizon.bin").decompress(n * m * 24, FileAccess.COMPRESSION_GZIP).to_float32_array()
	# x, y, z and the way it faces, ring by ring from the inside.
	var parts := 12
	var each := n / parts
	for p in parts:
		var wide := each + 1
		var at := PackedVector3Array()
		var up := PackedVector3Array()
		var index := PackedInt32Array()
		at.resize(m * wide)
		up.resize(m * wide)
		index.resize((m - 1) * each * 6)
		var v := 0
		for k in m:
			var row_off := k * n
			var p_off := p * each
			for i in wide:
				var q := (row_off + (p_off + i) % n) * 6
				at[v] = Vector3(points[q], points[q + 1], points[q + 2])
				up[v] = Vector3(points[q + 3], points[q + 4], points[q + 5])
				v += 1
		var idx := 0
		for k in m - 1:
			var row_a := k * wide
			for i in each:
				var a := row_a + i
				index[idx] = a
				index[idx + 1] = a + wide
				index[idx + 2] = a + 1
				index[idx + 3] = a + 1
				index[idx + 4] = a + wide
				index[idx + 5] = a + wide + 1
				idx += 6
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = at
		arrays[Mesh.ARRAY_NORMAL] = up
		arrays[Mesh.ARRAY_INDEX] = index
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, material)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(node)


## The sky, the air and the sun's colour, from the world's light rig.
func bind(to: Node, with: Array = []) -> void:
	rig = to
	_with.assign([material] + with)
	for each in _with: rig.bind(each)
	rig.bind(Trees.far_out())
	rig.update_sky()
	_last_density = -1.0
	_last_fog_color = Color(-1.0, -1.0, -1.0, -1.0)
	_last_aerial = -1.0
	_process(0.0)


func _process(_delta: float) -> void:
	if rig == null or rig.environment == null: return
	var env: Environment = rig.environment
	var density: float = env.fog_density
	var col: Color = env.fog_light_color
	var aerial: float = env.fog_aerial_perspective
	var haze_dirty := absf(density - _last_density) > 0.00001
	var sand_dirty := absf(aerial - _last_aerial) > 0.0005 or absf(col.r - _last_fog_color.r) > 0.0005 or absf(col.g - _last_fog_color.g) > 0.0005 or absf(col.b - _last_fog_color.b) > 0.0005
	if not haze_dirty and not sand_dirty: return
	if haze_dirty:
		_last_density = density
		# Dry air is clear, and sand keeps to the ground until much of it flies.
		var air := Vector2(density * 0.28, 45.0 + 260.0 * smoothstep(0.0015, 0.005, density))
		for each: ShaderMaterial in _with:
			each.set_shader_parameter("lying_haze", air)
		Trees.far_out().set_shader_parameter("lying_haze", air)
	if sand_dirty:
		_last_fog_color = col
		_last_aerial = aerial
		var sand: Color = col.srgb_to_linear()
		var flying := Vector4(sand.r, sand.g, sand.b, (1.0 - aerial) * 2.0)
		for each: ShaderMaterial in _with:
			each.set_shader_parameter("flying_sand", flying)
