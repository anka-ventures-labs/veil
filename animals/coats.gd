extends RefCounted
## What colour an animal has, by kind and number. Colours are sRGB, chosen from
## photographs of horses in summer coat; genetics decide what goes together:
## bay and dun have black points, a chestnut has none, a grey turns white with age.

const COATS := {
	"bay": {"dye": "6b3f22", "points": "17120f", "belly": "8f6440", "mane": "15110f", "tips": "2a1c14"},
	"dark_bay": {"dye": "3d2416", "points": "120e0c", "belly": "6a4a31", "mane": "110e0d", "tips": "22170f"},
	"chestnut": {"dye": "7a4120", "points": "6a3519", "belly": "9c663c", "mane": "7d4a28", "tips": "a5754a"},
	"black": {"dye": "1c1715", "points": "110f0e", "belly": "2e241e", "mane": "100e0d", "tips": "1d1815"},
	"grey": {"dye": "9d9a94", "points": "3f3c3a", "belly": "c4c0b8", "mane": "7f7b75", "tips": "c2beb5", "dapples": 0.75},
	"white": {"dye": "c9c4b9", "points": "8d877e", "belly": "d8d3c8", "mane": "cbc5b8", "tips": "ddd8cc", "dapples": 0.12},
	"dun": {"dye": "a2824f", "points": "2b211a", "belly": "c2a878", "mane": "221a15", "tips": "57432d", "stripe": 1.0},
	"brown": {"dye": "4a3324", "points": "1e1713", "belly": "a08567", "mane": "1b1512", "tips": "33261c", "stripe": 0.5},
	"yellow": {"dye": "8f5c30", "points": "71461f", "belly": "b58a5c", "mane": "3a2616", "tips": "3a2616"},
	"dark_ox": {"dye": "4a2f1c", "points": "2b1c12", "belly": "7a5a3c", "mane": "1d140e", "tips": "1d140e"},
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
