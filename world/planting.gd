extends Node3D
## Trees, low plants and blown leaves where the plan has them, with the stems
## to bump into and the shade of the crowns that keep their needles.

const Trees := preload("res://nature/trees.gd")
const Field := preload("res://addons/anka_world/environment/field.gd")
const Country := preload("res://world/country.gd")
const Mobile := preload("res://game/mobile.gd")
const DENSE := ["pine", "juniper", "bamboo"]

var leaves: MultiMeshInstance3D
var _country: Country
var _shadow_nodes: Array = []
var _plant_nodes: Array = []
var _mid_nodes: Array = []
var _quality := 2
var _base_shade_cap := 60.0
var _base_plant_scale := 0.5


func build(plan: Dictionary, field: Field, country: Country) -> void:
	_country = country
	Trees.bind(field.bind)
	var records := []
	var crowns := PackedFloat32Array()
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.set_meta("stuff", "wood")
	var stems := {}
	for t: Dictionary in plan.trees:
		var at := Vector3(t.at[0], t.at[1], t.at[2])
		var v := int(t.variant)
		records.append({"kind": t.species, "variant": v, "at": at, "yaw": t.yaw, "scale": t.size})
		var which := Trees.key(t.species, v)
		if not stems.has(which): stems[which] = Trees.solid(t.species, v)
		var stem := CollisionShape3D.new()
		stem.shape = stems[which]
		stem.position = at + Vector3.UP * 1.2
		body.add_child(stem)
		if t.species in DENSE:
			var row := Trees.row(t.species, v)
			var tall: float = row.height * t.size
			crowns.append_array([at.x, at.y + tall * (0.12 if t.species != "pine" else 0.45), at.z, at.y + tall, row.spread * t.size * 0.42])
	add_child(body)
	_wood(plan.get("wood", {}), crowns)
	field.add_canopy(crowns)
	for kind: String in plan.plants:
		var climbs := kind.begins_with("creeper")
		for p: Array in plan.plants[kind]:
			var row := {"kind": kind, "at": Vector3(p[0], p[1], p[2]), "yaw": p[3], "scale": p[4]}
			if climbs: row.up = Vector3(sin(p[3]), 0, cos(p[3]))
			records.append(row)
	Trees.scatter(self, records)
	leaves = Trees.drift()
	add_child(leaves)
	_index_nodes()


func _index_nodes() -> void:
	_shadow_nodes.clear()
	_plant_nodes.clear()
	_mid_nodes.clear()
	var stack: Array[Node] = [self]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children(): stack.append(c)
		if n == leaves: continue
		if n is MeshInstance3D and n.name.begins_with("plant_batch_"):
			var mi := n as MeshInstance3D
			_plant_nodes.append([mi, mi.visibility_range_end])
			continue
		if not (n is MultiMeshInstance3D): continue
		var mm := n as MultiMeshInstance3D
		if mm.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			_shadow_nodes.append([mm, mm.visibility_range_end])
		elif mm.visibility_range_end > 0.0 and mm.name.begins_with("@"):
			_plant_nodes.append([mm, mm.visibility_range_end])
		elif mm.visibility_range_end > 0.0 and "_mid_" in mm.name:
			_mid_nodes.append([mm, mm.visibility_range_end])


func set_quality(level: int, shadow_dist: float) -> void:
	_quality = level
	var mobile := Mobile.on()
	_base_shade_cap = (shadow_dist * 0.85) if mobile else (shadow_dist + 32.0)
	_base_plant_scale = ([0.35, 0.48, 0.65, 0.85] if mobile else [0.60, 0.80, 1.0, 1.15])[level]
	set_adaptive(1.0, 1.0)
	if leaves:
		leaves.visible = (level >= 2) if mobile else (level > 0)


func set_adaptive(shadow_mult: float, dist_mult: float) -> void:
	var shadows_on := shadow_mult > 0.01
	var shade_cap := maxf(12.0, _base_shade_cap * shadow_mult)
	for entry: Array in _shadow_nodes:
		var mm: MultiMeshInstance3D = entry[0]
		mm.visible = shadows_on
		if shadows_on:
			mm.visibility_range_end = minf(float(entry[1]), shade_cap)
	var plant_scale := maxf(0.18, _base_plant_scale * dist_mult)
	for entry: Array in _plant_nodes:
		var gi: GeometryInstance3D = entry[0]
		gi.visibility_range_end = float(entry[1]) * plant_scale
	if Mobile.on():
		var mid_scale := clampf(dist_mult, 0.55, 1.0)
		var mid_lod := maxf(0.08, 0.14 * dist_mult)
		for entry: Array in _mid_nodes:
			var mm: MultiMeshInstance3D = entry[0]
			mm.visibility_range_end = float(entry[1]) * mid_scale
			mm.lod_bias = mid_lod


## Register visual tree and plant cell batches with the Web occlusion mask on phones.
## Shadow-only batches stay unoccluded so behind-wall trees still cast sun shadows.
func add_static_batches(visuals: Array[GeometryInstance3D]) -> void:
	var stack: Array[Node] = [self]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children(): stack.append(c)
		if n == leaves: continue
		if n is MeshInstance3D and n.name.begins_with("plant_batch_"):
			var mi := n as MeshInstance3D
			var box := mi.get_aabb()
			if box.has_volume():
				mi.set_meta("web_whole", true)
				visuals.append(mi)
			continue
		if not (n is MultiMeshInstance3D): continue
		var mm := n as MultiMeshInstance3D
		if mm.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
		if mm.multimesh == null or mm.multimesh.instance_count <= 0: continue
		var box: AABB = mm.custom_aabb if mm.custom_aabb.has_volume() else mm.get_aabb()
		if not box.has_volume(): continue
		mm.set_meta("web_whole", true)
		visuals.append(mm)


## The wood on the hill: [x, y, z, yaw, size, variant] by species. A body
## for each square of it holds its stems.
func _wood(wood: Dictionary, crowns: PackedFloat32Array) -> void:
	var records := []
	var bodies := {}
	var stems := {}
	for kind: String in wood:
		for t: Array in wood[kind]:
			var at := Vector3(t[0], t[1], t[2])
			var v := int(t[5])
			records.append({"kind": kind, "variant": v, "at": at, "yaw": t[3], "scale": t[4]})
			var cell := Vector2i(floori(at.x / 64.0), floori(at.z / 64.0))
			if not bodies.has(cell):
				var body := StaticBody3D.new()
				body.collision_mask = 0
				body.set_meta("stuff", "wood")
				add_child(body)
				bodies[cell] = body
			var which := Trees.key(kind, v)
			if not stems.has(which): stems[which] = Trees.solid(kind, v)
			var holder: int = bodies[cell].create_shape_owner(self)
			bodies[cell].shape_owner_add_shape(holder, stems[which])
			bodies[cell].shape_owner_set_transform(holder, Transform3D(Basis.IDENTITY, at + Vector3.UP * 1.2))
			var row := Trees.row(kind, v)
			var tall: float = row.height * t[4]
			crowns.append_array([at.x, at.y + tall * (0.12 if kind != "pine" else 0.45), at.z, at.y + tall, row.spread * t[4] * 0.42])
	if not records.is_empty(): Trees.scatter(self, records, true)


## Leaves blow about the eye, on the ground under it.
func update(eye: Vector3) -> void:
	if _quality == 0 or (Mobile.on() and _quality < 2):
		if leaves: leaves.visible = false
		return
	var floor_ := _country.height(eye.x, eye.z)
	leaves.visible = eye.y - floor_ < 9.0
	if not leaves.visible: return
	var n := _country.normal(eye.x, eye.z, 3.0)
	Trees.gather(leaves, Vector3(eye.x, floor_, eye.z), Vector2(-n.x, -n.z) / n.y)
