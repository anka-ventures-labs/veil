extends Node3D
## Trees, low plants and blown leaves where the plan has them, with the stems
## to bump into and the shade of the crowns that keep their needles.

const Trees := preload("res://nature/trees.gd")
const Field := preload("res://addons/anka_world/environment/field.gd")
const Country := preload("res://world/country.gd")
const DENSE := ["pine", "juniper", "bamboo"]

var leaves: MultiMeshInstance3D
var _country: Country


func build(plan: Dictionary, field: Field, country: Country) -> void:
	_country = country
	Trees.bind(field.bind)
	var records := []
	var crowns := PackedFloat32Array()
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.set_meta("stuff", "wood")
	for t: Dictionary in plan.trees:
		var at := Vector3(t.at[0], t.at[1], t.at[2])
		records.append({"kind": t.species, "variant": int(t.variant), "at": at, "yaw": t.yaw, "scale": t.size})
		var stem := CollisionShape3D.new()
		stem.shape = Trees.solid(t.species, int(t.variant))
		stem.position = at + Vector3.UP * 1.2
		body.add_child(stem)
		if t.species in DENSE:
			var row := Trees.row(t.species, int(t.variant))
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
	var floor_ := _country.height(eye.x, eye.z)
	leaves.visible = eye.y - floor_ < 9.0
	var n := _country.normal(eye.x, eye.z, 3.0)
	Trees.gather(leaves, Vector3(eye.x, floor_, eye.z), Vector2(-n.x, -n.z) / n.y)
