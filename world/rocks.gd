extends "res://addons/anka_world/stones/stones.gd"
## The loose stones of the country: scans of boulders laid where the plan has
## them, in the grey of the range's limestone, with their own hulls to stand on.

const Country := preload("res://world/country.gd")
const Field := preload("res://addons/anka_world/environment/field.gd")
const Mobile := preload("res://game/mobile.gd")
const PACK := "res://art/stones"
# Ordovician limestone of the southern Taihang, weathered: greys that lean to buff.
const TONES := [Color("76736c"), Color("88827a"), Color("625f59"), Color("7d7466")]
const CELL := 64.0


## `own` may name other tones and another reach than the first country has.
func build(rows: Array, country: Country, field: Field, own := {}) -> void:
	if rows.is_empty() or not open(PACK): return
	lay(rows, country.height, {"tones": own.tones.map(func(c: String) -> Color: return Color(c)) if own.has("tones") else TONES, "hue": 0.22, "cell": 80.0, "reach": 340.0, "detail": 0.25})
	for material in materials: field.bind(material)
	var shapes := {}
	var bodies := {}
	for stone: Array in laid:
		var at: Transform3D = stone[0]
		var kind: String = stone[1]
		if not shapes.has(kind):
			var s := ConvexPolygonShape3D.new()
			s.points = _kinds[kind].hull as PackedVector3Array
			shapes[kind] = s
		var cell := Vector2i(floori(at.origin.x / CELL), floori(at.origin.z / CELL))
		if not bodies.has(cell):
			var body := StaticBody3D.new()
			body.collision_mask = 0
			body.set_meta("stuff", "stone")
			add_child(body)
			bodies[cell] = body
		var holder: int = bodies[cell].create_shape_owner(self)
		bodies[cell].shape_owner_add_shape(holder, shapes[kind])
		bodies[cell].shape_owner_set_transform(holder, at)
	laid.clear()
	for child in get_children():
		if child is MultiMeshInstance3D:
			(child as MultiMeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED


var _base_reach := 180.0
var _base_lod := 0.18


func set_quality(level: int) -> void:
	var mobile := Mobile.on()
	_base_reach = ([80.0, 120.0, 180.0, 240.0] if mobile else [140.0, 210.0, 280.0, 340.0])[level]
	_base_lod = ([0.08, 0.12, 0.18, 0.25] if mobile else [0.14, 0.20, 0.25, 0.35])[level]
	var shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ((level >= 3) if mobile else (level >= 2)) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in get_children():
		if child is MultiMeshInstance3D:
			var mm := child as MultiMeshInstance3D
			mm.visibility_range_end = _base_reach
			mm.lod_bias = _base_lod
			mm.cast_shadow = shadow


func set_adaptive(lod_mult: float, dist_mult: float) -> void:
	var reach := maxf(45.0, _base_reach * dist_mult)
	var lod := maxf(0.06, _base_lod * lod_mult)
	for child in get_children():
		if child is MultiMeshInstance3D:
			var mm := child as MultiMeshInstance3D
			mm.visibility_range_end = reach
			mm.lod_bias = lod


## Register stone cell batches with the Web occlusion mask on phones.
func add_static_batches(visuals: Array[GeometryInstance3D]) -> void:
	for child in get_children():
		if child is MultiMeshInstance3D:
			var mm := child as MultiMeshInstance3D
			if mm.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: continue
			if mm.multimesh == null or mm.multimesh.instance_count <= 0: continue
			var box: AABB = mm.custom_aabb if mm.custom_aabb.has_volume() else mm.get_aabb()
			if not box.has_volume(): continue
			mm.set_meta("web_whole", true)
			visuals.append(mm)


static func clear_cache() -> void:
	_read.clear()
