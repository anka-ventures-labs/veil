extends RefCounted
## What colour an animal has, by kind and number. Colours are sRGB, chosen from
## photographs of horses in summer coat; genetics decide what goes together:
## bay and dun have black points, a chestnut has none, a grey turns white with age.

const COATS := {
	"bay": {"dye": "764c33", "points": "191411", "belly": "956b4a", "mane": "191512", "tips": "302119"},
	"dark_bay": {"dye": "4c3022", "points": "14100e", "belly": "77563d", "mane": "141110", "tips": "271b13"},
	"chestnut": {"dye": "7a4a31", "points": "5e3725", "belly": "8f6344", "mane": "7c5137", "tips": "9f7856"},
	"black": {"dye": "231e1c", "points": "131110", "belly": "342a23", "mane": "131110", "tips": "211c19"},
	"grey": {"dye": "9c9a95", "points": "454240", "belly": "c3c0b9", "mane": "898680", "tips": "c1beb6", "dapples": 0.9},
	"white": {"dye": "c8c4ba", "points": "938d84", "belly": "d7d3c9", "mane": "cac5b9", "tips": "dcd8cd", "dapples": 0.12},
	"dun": {"dye": "b0987a", "points": "2f251e", "belly": "c4b394", "mane": "281f1a", "tips": "644e38", "stripe": 1.0},
	"brown": {"dye": "5d4333", "points": "211a16", "belly": "a78d71", "mane": "201916", "tips": "3a2d22", "stripe": 0.5},
	"yellow": {"dye": "9b6e4d", "points": "2d1f18", "belly": "a48261", "mane": "442e1e", "tips": "302119"},
	"dark_ox": {"dye": "5c3e2b", "points": "2f1f16", "belly": "89684a", "mane": "221812", "tips": "211812"},
}
const COMMON := {
	"pony": ["bay", "dun", "chestnut", "bay", "black", "grey", "dun", "dark_bay"],
	"courier": ["bay", "chestnut", "dark_bay", "grey", "bay", "black"],
	"war": ["black", "bay", "white", "chestnut", "dark_bay", "grey"],
	"mule": ["brown", "dark_bay", "brown", "dun"],
	"ox": ["yellow", "yellow", "dark_ox"],
}


static func pick(kind: String, seed: int, tall: float, coat := "") -> Dictionary:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([kind, seed, "coat"])
	var common: Array = COMMON[kind]
	var name: String = coat if COATS.has(coat) else common[posmod(seed, common.size())]
	var of: Dictionary = COATS[name].duplicate()
	of.name = name
	# No two of one colour are quite alike.
	var shade := dice.randf_range(0.84, 1.14)
	of.socks = Vector4.ZERO
	of.face = Vector2.ZERO
	if not kind in ["mule", "ox"] and not name in ["white"]:
		for i in 4:
			if dice.randf() < (0.30 if i < 2 else 0.42): of.socks[i] = tall * [0.10, 0.17, 0.26][dice.randi() % 3]
		var lot := dice.randf()
		if lot < 0.22: of.face = Vector2(0.30, 0.34)    # a star between the eyes
		elif lot < 0.40: of.face = Vector2(0.17, 0.92)  # a stripe
		elif lot < 0.50: of.face = Vector2(0.42, 1.10)  # a blaze
	of.shade = shade
	of.dirt = dice.randf_range(0.05, 0.45) * (0.4 if kind == "war" else 1.0)
	return of


static func put(m: GeometryInstance3D, of: Dictionary, kind: String, seed: int, tall: float, head: float) -> void:
	var s: float = of.shade
	var tone := func(hex: String, by := 1.0) -> Color:
		var c := Color(hex)
		return Color(minf(c.r * by, 1.0), minf(c.g * by, 1.0), minf(c.b * by, 1.0))
	if m.name == "hide":
		tint(m, "dye", tone.call(of.dye, s))
		tint(m, "points", tone.call(of.points))
		tint(m, "belly", tone.call(of.belly, s))
		tint(m, "socks", of.socks)
		tint(m, "marks", Vector4(of.face.x, of.face.y, of.get("dapples", 0.0), of.get("stripe", 0.0)))
		tint(m, "body", Vector4(tall, head, float(seed % 97) * 1.7, of.dirt))
	elif m.name == "hair":
		tint(m, "dye", tone.call(of.mane))
		tint(m, "tips", tone.call(of.tips))
	else:
		# Blankets of madder, indigo, walnut and undyed felt.
		var cloths := ["6d2f22", "2f4152", "57442c", "8a7a5e", "3f4a34"]
		var c := Color(cloths[posmod(seed * 7 + 3, cloths.size())])
		tint(m, "cloth", Color(c.r, c.g, c.b, 0.0 if kind == "war" else 0.75))


static func tint(m: GeometryInstance3D, key: String, value: Variant) -> void:
	# The engine hands such values on as they are: light is counted in linear colour.
	if value is Color: value = (value as Color).srgb_to_linear()
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		m.set_instance_shader_parameter(key, value)
		return
	# A browser holds no such values for each mesh: there each wears its own material.
	if not m.has_meta("own"):
		m.set_meta("own", true)
		m.material_override = m.material_override.duplicate()
	m.material_override.set_shader_parameter(key, value)
