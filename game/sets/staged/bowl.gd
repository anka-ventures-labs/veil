extends RefCounted
## A bowl of the country kilns, as on the first morning (shelter.gd) but a size
## smaller, full of porridge or empty, and how two hands hold one.
const Props := preload("res://game/sets/props.gd")
const Hands := preload("res://game/sets/hands.gd")
const S := .78


## The bowl, and what is in it: a part of it that can be hidden.
static func make(parent: Node3D, tint: String, full := true) -> Array:
	var cup := Props.new()
	cup.dusty = .05 if full else .3
	var size := func(rows: Array) -> Array: return rows.map(func(r: Array) -> Array: return [r[0] * S, r[1] * S])
	cup.of = "soil"
	cup.lathe(size.call([[.0, -.002], [.046, -.002], [.052, .0], [.053, .012], [.050, .016]]), Vector3.ZERO, "8a6446", Basis.IDENTITY, 36)
	cup.of = "glaze"
	cup.lathe(size.call([[.050, .014], [.068, .022], [.092, .041], [.112, .066], [.1235, .092], [.1265, .103], [.1262, .1062], [.1240, .1072], [.1222, .1055]]), Vector3.ZERO, tint, Basis.IDENTITY, 48)
	cup.lathe(size.call([[.1262, .1050], [.1252, .1078], [.1228, .1074]]), Vector3.UP * .0004, "a9784a", Basis.IDENTITY, 48)
	cup.lathe(size.call([[.1228, .1062], [.1205, .098], [.110, .070], [.07, .035], [.0, .028]]), Vector3.ZERO, "6b4a30", Basis.IDENTITY, 48)
	var bowl := cup.build(parent)
	if not full: return [bowl, null]
	var fill := Props.new()
	fill.dusty = .05
	fill.of = "paper"
	var chance := RandomNumberGenerator.new()
	chance.seed = tint.hash()
	fill.lathe([[.0925, .0752], [.088, .0742], [.05, .0748], [.02, .0756], [.0, .0750]], Vector3.ZERO, "b3aa97", Basis.IDENTITY, 40)
	for i in 330:
		var az := chance.randf_range(0., TAU)
		var r := sqrt(chance.randf()) * .088
		var at := Vector3(cos(az) * r, .0752 + chance.randf_range(-.0005, .0006), sin(az) * r)
		if i % 24 == 0:
			fill.of = "straw"
			fill.disc(at + Vector3.UP * .0012, chance.randf_range(.0026, .0038), .0009, "66803a" if i % 48 else "4d6630", Vector3(chance.randf_range(-.4, .4), 0, chance.randf_range(-.4, .4)))
		else:
			fill.of = "paper"
			var q := chance.randf_range(.0016, .0022)
			fill.oval(at, Vector3(q * 1.9, q * .72, q), ["d8d0bd", "cdc4af", "e0d9c8", "c5bca6"][i % 4], Vector3(0, chance.randf() * TAU, 0), 6)
	var soup := fill.build(bowl)
	soup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return [bowl, soup]


## Its outside, for the fingers. `f` is where it stands, without any size.
static func wall(f: Transform3D) -> Dictionary:
	return {"kind": 2, "at": Transform3D(f.basis.scaled(Vector3.ONE * S), f.origin), "r": 0.}


## The axes of a bowl in front of somebody: x to him, y up, z to his left.
static func axes(b: Basis) -> Basis:
	return Basis(b.z, b.y, -b.x)


## One of two hands round it, from the side: the palm on its flank, the fingers
## forward and under, the thumb up along the wall.
static func hold(p: Node3D, s: String, bowl: Node3D, memo: Dictionary, w := 1.) -> float:
	var z := 1. if s == "L" else -1.
	var f: Transform3D = bowl.global_transform.orthonormalized()
	var on := (Vector3(.22, 0, z * .975) * .104 + Vector3.UP * .050) * S
	var out := Vector3(.20, -.62, z * .78).normalized()
	return Hands.lay(p, s, f * on + f.basis * out * .003, f.basis * out, f.basis * Vector3(-.86, -.16, -.42 * z), wall(f), 1., Vector3(z * .55, -.8, -.3), memo, w)


## Wide sleeves turned back from the wrist, so that they do not hang into what
## she holds. `on` false lets them fall again.
static func turn_back(p: Node3D, on := true, cuff := .48) -> void:
	for s: String in ["L", "R"]:
		for row: Array in [["Cuff ", cuff], ["Sleeve ", .84]]:
			p._bones.set_bone_pose_scale(p._bones.find_bone(row[0] + s), Vector3.ONE * (float(row[1]) if on else 1.))
