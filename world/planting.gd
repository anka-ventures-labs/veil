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


## Leaves blow about the eye, on the ground under it.
func update(eye: Vector3) -> void:
	var floor_ := _country.height(eye.x, eye.z)
	leaves.visible = eye.y - floor_ < 9.0
	var n := _country.normal(eye.x, eye.z, 3.0)
	Trees.gather(leaves, Vector3(eye.x, floor_, eye.z), Vector2(-n.x, -n.z) / n.y)
