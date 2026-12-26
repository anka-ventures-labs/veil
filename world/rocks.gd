extends "res://addons/anka_world/stones/stones.gd"
## The loose stones of the country: scans of boulders laid where the plan has
## them, in the grey of the range's limestone, with their own hulls to stand on.

const Country := preload("res://world/country.gd")
const Field := preload("res://addons/anka_world/environment/field.gd")
const PACK := "res://art/stones"
# Ordovician limestone of the southern Taihang, weathered: greys that lean to buff.
const TONES := [Color("76736c"), Color("88827a"), Color("625f59"), Color("7d7466")]
const CELL := 64.0


## `own` may name other tones and another reach than the first country has.
func build(rows: Array, country: Country, field: Field, own := {}) -> void:
	if rows.is_empty() or not open(PACK): return
	lay(rows, country.height, {"tones": own.tones.map(func(c: String) -> Color: return Color(c)) if own.has("tones") else TONES, "hue": 0.22, "cell": 52.0, "reach": 340.0, "detail": 0.25})
	for material in materials: field.bind(material)
	var hulls := {}
	var bodies := {}
	for stone: Array in laid:
		var at: Transform3D = stone[0]
		if not hulls.has(stone[1]): hulls[stone[1]] = mesh(stone[1]).create_convex_shape(true, true).points
		var cell := Vector2i(floori(at.origin.x / CELL), floori(at.origin.z / CELL))
		if not bodies.has(cell):
			var body := StaticBody3D.new()
			body.collision_mask = 0
			body.set_meta("stuff", "stone")
			add_child(body)
			bodies[cell] = body
		var shape := ConvexPolygonShape3D.new()
		shape.points = Transform3D(at.basis, Vector3.ZERO) * (hulls[stone[1]] as PackedVector3Array)
		var holder: int = bodies[cell].create_shape_owner(self)
		bodies[cell].shape_owner_add_shape(holder, shape)
		bodies[cell].shape_owner_set_transform(holder, Transform3D(Basis.IDENTITY, at.origin))
