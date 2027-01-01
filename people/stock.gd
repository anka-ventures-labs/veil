extends RefCounted
## What people are put together from: meshes, dyes, faces, motions. Everything
## here is shared by everyone; person.gd holds what belongs to one person.
## Made by people/make (see docs/PEOPLE.md).

const ART := "res://art/people/"
const Mobile := preload("res://game/mobile.gd")
const MEN := ["m1", "m2", "m3", "m4", "m7", "m8", "m9", "m10", "m12", "m13", "m14", "m15", "m16", "m17", "m18"]
const OLD := ["m5", "m6", "m11"]
const MASTERS := ["m3", "m7", "m9", "m10", "m5", "m11"]
const SHAVED := ["s1", "s2", "s3", "s4"]
## The women of the street. f9 to f23 are each one woman of the story (STORY).
const WOMEN := ["f1", "f2", "f3", "f4", "f5", "f6", "f8", "f24", "f25", "f26", "f27", "f28", "f29"]
## Compact generic street face pools on phones to cut VRAM and on-demand pack reads.
const MEN_PHONE := ["m1", "m2", "m3", "m4"]
const WOMEN_PHONE := ["f1", "f2", "f3"]
const OLD_PHONE := ["m5"]
const MASTERS_PHONE := ["m3", "m7"]
const SHAVED_PHONE := ["s1"]

## How bodies differ under the clothes: shares of the shapes that
## people/make/figures.gd gives every garment, and the width of the shoulders.
const FIGURES := {
	"plain": {"bust": 0.1, "waist": 0.1, "shoulder": 1.0},
	"slim": {"bust": -0.1, "waist": 0.55, "hip": -0.1, "full": -0.3, "shoulder": 0.975},
	"slight": {"bust": -0.4, "waist": 0.25, "hip": -0.35, "full": -0.45, "shoulder": 0.95},
	"curved": {"bust": 0.75, "waist": 0.75, "hip": 0.65, "full": -0.05, "shoulder": 0.985},
	"soft": {"bust": 0.6, "waist": 0.1, "hip": 0.6, "full": 0.5, "shoulder": 0.99},
	"athlete": {"bust": 0.25, "waist": 0.6, "hip": 0.15, "full": -0.2, "shoulder": 1.035},
	"stout": {"bust": 0.7, "waist": -0.3, "hip": 0.7, "full": 1.05, "shoulder": 1.02},
	"lean": {"bust": -0.2, "waist": 0.45, "hip": -0.2, "full": -0.45, "shoulder": 0.99},
	"broad": {"bust": 0.9, "waist": 0.45, "hip": 0.0, "full": 0.0, "shoulder": 1.06},
	"belly": {"bust": 0.2, "waist": -0.4, "hip": 0.4, "full": 1.1, "shoulder": 1.0},
	"burly": {"bust": 0.9, "waist": -0.1, "hip": 0.4, "full": 0.6, "shoulder": 1.05},
	"narrow": {"bust": -0.4, "waist": 0.2, "hip": -0.3, "full": -0.3, "shoulder": 0.945}}
const HER_FIGURES := ["plain", "slim", "slim", "slight", "curved", "curved", "soft", "soft", "athlete", "stout"]
const HIS_FIGURES := ["plain", "plain", "lean", "lean", "broad", "belly", "burly", "narrow"]

## The women of the story: a face, a body, a way to wear hair and clothes that
## nobody else has. paint: lips, how red they are, brow, how light the eyes.
const STORY := {
	"lan": {"head": "f9", "height": 1.63, "wide": 1.0, "figure": "athlete", "neck": 0.004, "hair": "4a3426", "red": 0.62, "paint": [0.35, 0.35, 0.25, 0.25], "dress": "ruqun", "gear": "f_plait"},
	"su": {"head": "f10", "height": 1.66, "wide": 0.955, "figure": "slim", "neck": 0.010, "hair": "2e2424", "red": 0.25, "paint": [0.85, 0.75, 0.45, 0.10], "dress": "beizi", "gear": "f_half"},
	"qing": {"head": "f11", "height": 1.68, "wide": 0.97, "figure": "athlete", "neck": 0.007, "hair": "302624", "red": 0.25, "paint": [0.45, 0.55, 0.65, 0.05], "dress": "rider_f", "gear": "f_tail"},
	"vega": {"head": "f12", "height": 1.71, "wide": 0.985, "figure": "athlete", "neck": 0.006, "hair": "5e3826", "red": 0.40, "paint": [0.40, 0.45, 0.50, 0.75], "dress": "rider_f", "gear": "f_bob"},
	"mei": {"head": "f13", "height": 1.56, "wide": 0.985, "figure": "soft", "neck": 0.0, "hair": "3c2c26", "red": 0.70, "paint": [0.75, 0.45, 0.25, 0.15], "dress": "vest_f", "gear": "f_twin"},
	"hua": {"head": "f14", "height": 1.67, "wide": 0.975, "figure": "curved", "neck": 0.008, "hair": "281f20", "red": 0.35, "paint": [1.0, 0.95, 0.60, 0.10], "dress": "robe_f", "gear": "f_cloud"},
	"yun": {"head": "f15", "height": 1.61, "wide": 0.98, "figure": "slim", "neck": 0.004, "hair": "2f2622", "red": 0.35, "paint": [0.30, 0.25, 0.15, 0.20], "dress": "ruqun", "gear": "f_nape"},
	"fen": {"head": "f16", "height": 1.58, "wide": 1.03, "figure": "soft", "neck": 0.0, "hair": "33271f", "red": 0.70, "paint": [0.35, 0.40, 0.20, 0.15], "dress": "woman", "gear": "f_plait"},
	"zhen": {"head": "f17", "height": 1.64, "wide": 0.96, "figure": "slight", "neck": 0.007, "hair": "261f1d", "red": 0.40, "paint": [0.40, 0.30, 0.20, 0.15], "dress": "vest_f", "gear": "f_half"},
	"roshan": {"head": "f18", "height": 1.70, "wide": 0.985, "figure": "curved", "neck": 0.008, "hair": "5e3a24", "red": 0.35, "paint": [0.70, 0.60, 0.70, 1.0], "dress": "robe_f", "gear": "f_waves"},
	"nara": {"head": "f19", "height": 1.75, "wide": 0.98, "figure": "athlete", "neck": 0.008, "hair": "261c18", "red": 0.85, "paint": [0.35, 0.40, 0.45, 0.35], "dress": "rider_f", "gear": "f_plaits"},
	"ning": {"head": "f23", "height": 1.65, "wide": 0.965, "figure": "slim", "neck": 0.006, "hair": "2a2322", "red": 0.25, "paint": [0.45, 0.45, 0.35, 0.10], "dress": "beizi", "gear": "f_nape"},
	"yan": {"head": "f21", "height": 1.62, "wide": 0.965, "figure": "lean", "neck": 0.004, "hair": "30241e", "red": 0.45, "paint": [0.35, 0.40, 0.50, 0.30], "dress": "rider_f", "gear": "f_twin"},
	"wen": {"head": "f20", "height": 1.60, "wide": 0.95, "figure": "slight", "neck": 0.006, "hair": "241f20", "red": 0.25, "paint": [0.40, 0.55, 0.25, 0.10], "dress": "robe_f", "gear": "f_nape"},
	"feng": {"head": "f22", "height": 1.73, "wide": 0.99, "figure": "curved", "neck": 0.008, "hair": "1c1718", "red": 0.25, "paint": [1.0, 1.0, 0.75, 0.15], "dress": "rider_f", "gear": "f_cloud"}}
## Their colours. band: ribbons and flowers in the hair.
const COLOURS := {
	"lan": {"main": Color("e6d8b8"), "trim": Color("a8483a"), "legs": Color("6a8fae"), "sash": Color("c25a44"), "extra": Color("4a6a86"), "band": Color("d98a78"), "worn": 0.45, "dirt": 0.2},
	"su": {"main": Color("efe6dc"), "trim": Color("5a3550"), "legs": Color("b08aa0"), "sash": Color("d4b268"), "extra": Color("9a6a88"), "band": Color("c4a05a"), "worn": 0.05, "dirt": 0.02},
	"qing": {"main": Color("4a7476"), "trim": Color("a83a30"), "legs": Color("3a444a"), "sash": Color("a83a30"), "extra": Color("2c4446"), "band": Color("8f2f28"), "worn": 0.25, "dirt": 0.15},
	"mei": {"main": Color("e4d5b4"), "trim": Color("c0703a"), "legs": Color("3f7a68"), "sash": Color("d98a4a"), "extra": Color("4b8a76"), "band": Color("e07a58"), "worn": 0.05, "dirt": 0.03},
	"hua": {"main": Color("a83248"), "trim": Color("1f1820"), "legs": Color("3a2430"), "sash": Color("d0a24c"), "extra": Color("8c2437"), "band": Color("e6c6b0"), "worn": 0.03, "dirt": 0.02},
	"yun": {"main": Color("c3ccd0"), "trim": Color("4a606c"), "legs": Color("6a8290"), "sash": Color("a85a34"), "extra": Color("6f7f86"), "band": Color("dfe3e0"), "worn": 0.4, "dirt": 0.25},
	"fen": {"main": Color("b56a44"), "trim": Color("4a3026"), "legs": Color("5c4636"), "sash": Color("e0c890"), "extra": Color("8a5236"), "band": Color("e0a060"), "worn": 0.6, "dirt": 0.5},
	"zhen": {"main": Color("dcd8bd"), "trim": Color("5a6e44"), "legs": Color("7f8f62"), "sash": Color("a08a4c"), "extra": Color("6f8a56"), "band": Color("e8e0c8"), "worn": 0.5, "dirt": 0.35},
	"roshan": {"main": Color("2f8494"), "trim": Color("c98a3a"), "legs": Color("2a3438"), "sash": Color("b8482e"), "extra": Color("a4602a"), "band": Color("2f8a9a"), "worn": 0.2, "dirt": 0.2},
	"nara": {"main": Color("a4553a"), "trim": Color("d0a24c"), "legs": Color("4a3a2c"), "sash": Color("2f5f6a"), "extra": Color("5a3a2a"), "band": Color("2f7a80"), "worn": 0.4, "dirt": 0.35},
	"ning": {"main": Color("e6e2d8"), "trim": Color("3a4656"), "legs": Color("56687c"), "sash": Color("8a93a0"), "extra": Color("7f8fa2"), "band": Color("c8d4dc"), "worn": 0.15, "dirt": 0.05},
	"yan": {"main": Color("6a737e"), "trim": Color("c2602f"), "legs": Color("2f3136"), "sash": Color("c2602f"), "extra": Color("3a4148"), "band": Color("d8763c"), "worn": 0.5, "dirt": 0.4},
	"wen": {"main": Color("93a58c"), "trim": Color("e9e2cf"), "legs": Color("4c5348"), "sash": Color("32414e"), "extra": Color("7f8f7a"), "band": Color("e9e2cf"), "worn": 0.12, "dirt": 0.03},
	"feng": {"main": Color("7a2434"), "trim": Color("d2a548"), "legs": Color("1c191d"), "sash": Color("17151a"), "extra": Color("6b1f2a"), "band": Color("d2a548"), "worn": 0.08, "dirt": 0.04},
	"vega": {"main": Color("8f9484"), "trim": Color("3f423c"), "legs": Color("4a4840"), "sash": Color("8d7a58"), "extra": Color("6e7268"), "band": Color("55504a"), "worn": 0.5, "dirt": 0.3}}
## What suits the women of the street, as a set: main, trim, skirt, sash, coat.
const SETS := [["d8cdb6", "8c4038", "8a4a40", "c9a65c", "9c5a4c"], ["b9c4bd", "3f5d6c", "49687a", "d3c39a", "5d7c86"], ["e0d3bd", "5c6f52", "667a58", "a0542f", "7f8f68"], ["cfa79c", "6a2e3a", "6d3a47", "d8c08a", "8f5561"],
	["8fa3ad", "2e3e52", "34485f", "b8893f", "4a637a"], ["d9c48e", "7a4a2a", "7c5236", "4a5f4e", "a47c42"], ["a9b08c", "4b4430", "5b5340", "b7603a", "6d7a52"], ["c7b3c2", "4c3b55", "5a4766", "cfae6a", "7c6587"],
	["9a4f42", "2f2a30", "3b3942", "c79a4e", "5a4048"], ["5f7f86", "d6c7a4", "35505a", "b5623e", "3f646c"], ["c98f6b", "4f5a48", "4d5b4c", "e0cfa4", "6b7560"], ["7d5f7a", "d4bd8a", "3c3348", "c0803f", "594463"]]

## By stuff, in the order of people/make/weave.py:
## metres a tile, roughness, fuzz, light let through
const STUFFS: Array[Vector4] = [Vector4(.045, .92, .45, .10), Vector4(.045, .90, .50, .08), Vector4(.05, .62, .20, .06), Vector4(.26, .66, .22, .05),
	Vector4(.21, .88, .50, 0), Vector4(.20, .86, .35, 0), Vector4(.24, .5, 0, 0), Vector4(.14, .60, 0, 0), Vector4(.09, .95, .9, 0),
	Vector4(.16, .74, .1, .10), Vector4(.04, .66, .2, .2), Vector4(.16, .85, 1.0, 0), Vector4(.22, .58, 0, 0), Vector4(.16, .36, 0, 0),
	Vector4(.03, .80, .15, .02), Vector4(.11, .32, 0, 0), Vector4(.08, .6, 0, 0), Vector4(.05, .55, 0, 0), Vector4(.24, .82, .35, .06), Vector4(.10, .6, .2, 0)]
## strength of relief, metal, tint of the pattern, darkening in gaps
const HABITS: Array[Vector4] = [Vector4(1.0, 0, .5, .5), Vector4(.8, 0, .35, .4), Vector4(.5, 0, .2, .2), Vector4(.6, 0, 0, .2),
	Vector4(1, 0, 0, .5), Vector4(1, 0, 0, .5), Vector4(1, 0, 0, .8), Vector4(.8, 0, .2, .5), Vector4(1, 0, .2, .3),
	Vector4(1, 0, .5, .7), Vector4(.6, 0, 0, .3), Vector4(1, 0, .6, .7), Vector4(.7, 0, .4, .4), Vector4(.6, 1, 0, .5),
	Vector4(.6, 0, .15, .3), Vector4(.5, 1, 0, .5), Vector4(.5, 0, 0, .5), Vector4(.5, 0, 0, .2), Vector4(1, 0, 0, .6), Vector4(.6, 0, 0, .3)]

## Colours the period could dye: indigo from pale to near black, madder and
## sappan reds, walnut and acorn browns, gardenia and pagoda-tree yellows,
## indigo over yellow for green, gall and iron for black, and cloth as woven.
const DYES := {
	"hemp": ["b8a988", "a89a7c", "c4b698", "9d8f73"], "cotton": ["cbc0a8", "d6ccb6", "bcb198"],
	"indigo": ["93a7b2", "6f8c9f", "557390", "3f5d7c", "304a66", "28394f"],
	"brown": ["846648", "6e543d", "5b4737", "8f7355", "9c825f"], "grey": ["8d8a83", "77746e", "63615d", "4e4c4a"],
	"red": ["9c4a39", "873c31", "a85444", "72332d"], "yellow": ["b0904a", "9c8149"], "green": ["6b7c5a", "556b5b", "7f885f", "45594e"],
	"black": ["343132", "2c2a2d", "3c3838"], "plum": ["65454f", "704d53", "553d4b"]}
const HAIR := ["342b26", "3a2f28", "2d2624"]
const IRON := "8a8782"
const BRASS := "b08d4f"

const Fight := preload("res://people/fight.gd")
static var facts: Dictionary
static var motions: AnimationLibrary
static var cloth: ShaderMaterial
static var hair: ShaderMaterial
static var hair_far: ShaderMaterial
static var _heads := {}
static var _dots: ImageTexture
static var _listeners: Array[Callable] = []
static var _web_copies: Array[WeakRef] = []
static var _is_compat := false
static var _joined := {}
static var _meshes := {}
static var _skins := {}
static var _rig_rests := {}
static var _upper := {}
const _FIELD_KEYS := ["anka_field_sun", "anka_field_near", "anka_field_near_frame", "anka_field_far", "anka_field_far_frame"]


static func open() -> void:
	if cloth: return
	_is_compat = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	facts = load(ART + "facts.res").get_meta("facts")
	motions = load(ART + "motion.res")
	var template := skeleton("m")
	Fight.teach(motions, template, facts.hands)
	template.free()
	facts.motion.crouch_walk = {"speed": 2.0 * Fight.STEP / Fight.LOW_ROUND, "length": Fight.LOW_ROUND, "phase": 0.0}
	facts.motion.erase("crouch")
	cloth = ShaderMaterial.new()
	cloth.shader = load("res://people/dress.gdshader")
	# The shaders' noise: chance on a grid, smooth enough to take slopes of.
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var vals := PackedFloat32Array()
	vals.resize(256 * 256)
	for i in 256 * 256: vals[i] = rng.randf()
	var chance := Image.create_from_data(256, 256, false, Image.FORMAT_RF, vals.to_byte_array())
	chance.convert(Image.FORMAT_RH)
	_dots = ImageTexture.create_from_image(chance)
	hair = ShaderMaterial.new()
	hair.shader = load("res://people/hair.gdshader")
	hair_far = ShaderMaterial.new()
	hair_far.shader = load("res://people/hair_far.gdshader")
	for m: ShaderMaterial in [hair, hair_far]:
		m.set_shader_parameter("strands", load(ART + "hair/strands.webp"))
		_tell(m)
	_tell(cloth)
	cloth.set_shader_parameter("weave", load(ART + "cloth/weave.webp"))
	cloth.set_shader_parameter("badges", load(ART + "cloth/badges.webp"))
	cloth.set_shader_parameter("stuffs", PackedVector4Array(STUFFS))
	cloth.set_shader_parameter("habits", PackedVector4Array(HABITS))
	for clip in facts.motion:
		if facts.motion[clip].speed > 0.0 and not facts.motion[clip].has("phase"): facts.motion[clip].phase = _lead(clip)


## Calls back with every material people wear, now and as they are made, so
## that the world can hand them its light field.
static func bind(tell: Callable) -> void:
	open()
	_listeners = _listeners.filter(func(c: Callable) -> bool: return c.is_valid())
	_listeners.append(tell)
	tell.call(cloth)
	tell.call(hair)
	tell.call(hair_far)
	for m: ShaderMaterial in _heads.values(): tell.call(m)
	sync_web_copies()


## One value of one mesh. A browser holds them for 256 meshes only, so there
## each mesh wears a copy of the material instead. Keep WeakRefs so freed
## characters release their copies instead of leaking in field._followers.
static func tint(m: MeshInstance3D, key: String, value: Variant) -> void:
	if not _is_compat:
		m.set_instance_shader_parameter(key, value)
		return
	if not m.has_meta("own"):
		m.set_meta("own", true)
		var copy: ShaderMaterial = m.material_override.duplicate()
		m.material_override = copy
		copy.set_shader_parameter("dots", _dots)
		if cloth:
			copy.set_shader_parameter("anka_field_contact", cloth.get_shader_parameter("anka_field_contact"))
			for fk: String in _FIELD_KEYS:
				copy.set_shader_parameter(fk, cloth.get_shader_parameter(fk))
		_web_copies.append(weakref(copy))
	m.material_override.set_shader_parameter(key, value)


## Keeps live WebGL 2 per-mesh material copies in step with the light field
## without holding strong references to freed characters.
static func sync_web_copies() -> void:
	if not _is_compat or cloth == null or _web_copies.is_empty(): return
	var vals: Array = []
	for fk: String in _FIELD_KEYS: vals.append(cloth.get_shader_parameter(fk))
	var keep: Array[WeakRef] = []
	for w: WeakRef in _web_copies:
		var mat: ShaderMaterial = w.get_ref()
		if mat == null: continue
		for i in _FIELD_KEYS.size():
			mat.set_shader_parameter(_FIELD_KEYS[i], vals[i])
		keep.append(w)
	_web_copies = keep


static func _tell(m: ShaderMaterial) -> void:
	m.set_shader_parameter("dots", _dots)
	for c in _listeners:
		if c.is_valid(): c.call(m)


static func mesh(item: String) -> Mesh:
	if not _meshes.has(item): _meshes[item] = load(ART + "meshes/%s.res" % item)
	return _meshes[item]


static func skin_res(sex: String) -> Skin:
	var s: Variant = _skins.get(sex)
	if s == null:
		s = load(ART + "meshes/skin_%s.res" % sex)
		_skins[sex] = s
	return s


## Skin of one face, or of bare hands ("hands_m").
static func skin(of: String) -> ShaderMaterial:
	if not _heads.has(of):
		var m := ShaderMaterial.new()
		var hands := of.begins_with("hands")
		m.shader = load("res://people/skin.gdshader")
		m.set_shader_parameter("picture", load(ART + ("skin/%s_color.webp" if hands else "heads/%s_color.webp") % of))
		# f19 and f25 share identical relief maps; reuse f25_relief so exports don't ship two copies.
		var relief_of := "f25" if of == "f19" else of
		m.set_shader_parameter("relief", load(ART + ("skin/%s_relief.webp" if hands else "heads/%s_relief.webp") % relief_of))
		m.set_shader_parameter("weave", load(ART + "cloth/weave.webp"))
		m.set_shader_parameter("is_ratio", hands)
		_tell(m)
		_heads[of] = m
	return _heads[of]


## A beard in strands, grown on that very face: gear_beard_mid on m3.
static func beard(gear: String, face: String) -> String:
	return "hair_%s_%s" % [gear.trim_prefix("gear_beard_") if gear != "gear_moustache" else "lip", face]


## Lashes, hairline, and the loose hairs of what is worn on the head with the
## beard, in one draw.
static func strands(face: String, gear: Array) -> Mesh:
	var items := ["hair_own_" + face]
	for g: String in gear:
		if is_beard(g): items.append(beard(g, face))
		elif ResourceLoader.exists(ART + "meshes/%s.res" % g.replace("gear_", "hair_")): items.append(g.replace("gear_", "hair_"))
	return joined(items, 0)


static func is_beard(item: String) -> bool:
	return item == "gear_moustache" or item.begins_with("gear_beard")


## Several things as one mesh, to show them with one draw. Level 0 takes the
## near meshes, tangents and all.
static func joined(items: Array, level: int, figure := "") -> Mesh:
	if level != 1: figure = ""
	var key := "%d %s %s" % [level, " ".join(items), figure]
	if _joined.has(key): return _joined[key]
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	for item: String in items:
		var a := worn(item, figure) if figure != "" and item.begins_with("dress_") else mesh("%s_%d" % [item, level] if level > 0 else item).surface_get_arrays(0)
		var before: int = 0 if all[Mesh.ARRAY_VERTEX] == null else all[Mesh.ARRAY_VERTEX].size()
		if before > 0:
			var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in index.size(): index[i] += before
			a[Mesh.ARRAY_INDEX] = index
		for k in Mesh.ARRAY_MAX:
			if a[k] == null or k == Mesh.ARRAY_TANGENT and level > 0: continue
			if all[k] == null: all[k] = a[k]
			else: all[k].append_array(a[k])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	_joined[key] = m
	return m


## A garment's middle level on one of the FIGURES. Near by the engine blends
## the shapes; what is drawn farther off, and in the shadow, is made once.
static func worn(dress: String, figure: String) -> Array:
	var m := mesh(dress + "_1") as ArrayMesh
	var a := m.surface_get_arrays(0)
	var count := m.get_blend_shape_count()
	if count == 0: return a
	var blends := m.surface_get_blend_shape_arrays(0)
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normal: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var at0 := at.duplicate()
	var normal0 := normal.duplicate()
	for s in count:
		var share: float = FIGURES[figure].get(String(m.get_blend_shape_name(s)), 0.0)
		if share == 0.0: continue
		var at1: PackedVector3Array = blends[s][Mesh.ARRAY_VERTEX]
		var normal1: PackedVector3Array = blends[s][Mesh.ARRAY_NORMAL]
		for i in at.size():
			at[i] += (at1[i] - at0[i]) * share
			normal[i] += (normal1[i] - normal0[i]) * share
	for i in normal.size(): normal[i] = normal[i].normalized()
	a[Mesh.ARRAY_VERTEX] = at
	a[Mesh.ARRAY_NORMAL] = normal
	return a


static func skeleton(sex: String) -> Skeleton3D:
	var rig: Dictionary = facts["rig_" + sex]
	var rests: Array = _rig_rests.get(sex, [])
	if rests.is_empty():
		var count: int = rig.names.size()
		rests.resize(count)
		for i in count:
			# The motions give the hips' height from the ground, so the root stays there.
			rests[i] = Transform3D.IDENTITY if i == 0 else (Transform3D(Basis.IDENTITY, rig.rests[0].origin + rig.rests[1].origin) if i == 1 else rig.rests[i])
		_rig_rests[sex] = rests
	var s := Skeleton3D.new()
	s.name = "Skeleton3D"
	var names: Array = rig.names
	var parents: Array = rig.parents
	for i in names.size():
		s.add_bone(names[i])
		s.set_bone_parent(i, parents[i])
		s.set_bone_rest(i, rests[i])
	s.reset_bone_poses()
	# Steps are recorded for the men's hips; hers stand a little differently.
	s.motion_scale = rig.rests[0].origin.y / facts.rig_m.rests[0].origin.y
	return s


## The turns above the waist in a clip: [[bone, track], ...].
static func upper(clip: String, s: Skeleton3D) -> Array:
	if not _upper.has(clip):
		var a := motions.get_animation(clip)
		var list := []
		for t in a.get_track_count():
			if a.track_get_type(t) != Animation.TYPE_ROTATION_3D: continue
			var bone: String = a.track_get_path(t).get_concatenated_subnames()
			for start in ["Spine1", "Spine2", "Neck", "Head", "L Cl", "L Up", "L Fo", "L Ha", "L Fi", "R Cl", "R Up", "R Fo", "R Ha", "R Fi", "Sleeve", "Cuff"]:
				if bone.begins_with(start) and bone != "L Foot" and bone != "R Foot":
					list.append([s.find_bone(bone), t]); break
		_upper[clip] = list
	return _upper[clip]


# The moment in a gait when the left leg is farthest forward, 0 to 1.
static func _lead(clip: String) -> float:
	var a := motions.get_animation(clip)
	var l := a.find_track(NodePath("Skeleton3D:L Thigh"), Animation.TYPE_ROTATION_3D)
	var r := a.find_track(NodePath("Skeleton3D:R Thigh"), Animation.TYPE_ROTATION_3D)
	if l < 0 or r < 0: return 0.0
	var most := -INF
	var at := 0.0
	for i in 24:
		var t := a.length * i / 24.0
		var gap := (a.rotation_track_interpolate(l, t) * Vector3.DOWN).z - (a.rotation_track_interpolate(r, t) * Vector3.DOWN).z
		if gap > most: most = gap; at = i / 24.0
	return at


static func dye(rng: RandomNumberGenerator, kinds: Array) -> Color:
	var list: Array = DYES[kinds[rng.randi() % kinds.size()]]
	var c := Color(list[rng.randi() % list.size()])
	# No two vats come out the same.
	c = Color.from_hsv(fposmod(c.h + rng.randf_range(-0.012, 0.012), 1.0), c.s * rng.randf_range(0.85, 1.12), clampf(c.v * rng.randf_range(0.88, 1.1), 0.0, 0.9))
	return c


# No two vats come out the same.
static func _vat(rng: RandomNumberGenerator, c: Color) -> Color:
	return Color.from_hsv(fposmod(c.h + rng.randf_range(-0.015, 0.015), 1.0), c.s * rng.randf_range(0.85, 1.12), clampf(c.v * rng.randf_range(0.88, 1.08), 0.0, 0.9))


static func one(rng: RandomNumberGenerator, list: Array) -> Variant:
	return list[rng.randi() % list.size()]


## Who this is under the clothes: the same in every disguise.
static func body(role: String, seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([role, seed, "body"])
	var mobile := Mobile.on()
	var men_pool: Array = MEN_PHONE if mobile else MEN
	var women_pool: Array = WOMEN_PHONE if mobile else WOMEN
	var old_pool: Array = OLD_PHONE if mobile else OLD
	var master_pool: Array = MASTERS_PHONE if mobile else MASTERS
	var shaved_pool: Array = SHAVED_PHONE if mobile else SHAVED
	var b := {"sex": "m", "head": one(rng, men_pool), "beard": "", "grey": 0.0, "old": false, "red": rng.randf_range(0.1, 0.6), "stubble": 0.0}
	b.height = clampf(rng.randfn(1.675, 0.04), 1.59, 1.77)
	b.wide = rng.randf_range(0.96, 1.07)
	var beards := ["", "", "", "gear_moustache", "gear_beard_short", "gear_beard_mid"]
	match role:
		"player": b.head = "m1"; b.height = 1.78; b.wide = 1.0; beards = [""]
		"soldier": b.height = clampf(b.height + 0.09, 1.72, 1.86); b.wide = rng.randf_range(1.02, 1.08); beards = ["", "gear_beard_short"]
		"guard": b.height += 0.03; beards = ["", "", "gear_moustache", "gear_beard_short"]
		"guard_captain": b.height += 0.04; b.wide = 1.06; beards = ["gear_beard_full", "gear_beard_short"]
		"imperial": b.height = rng.randf_range(1.73, 1.79); beards = ["", "gear_moustache"]
		# Taller than the men he leads, straight-backed, and one in three is grey.
		"palace_master":
			b.head = one(rng, master_pool); b.height = rng.randf_range(1.79, 1.84); b.wide = rng.randf_range(1.01, 1.05)
			beards = ["gear_beard_long", "gear_beard_mid"] if b.head in OLD else ["", "gear_moustache", "gear_beard_mid"]
		"monk": b.head = one(rng, shaved_pool); beards = [""]
		"merchant": b.wide = rng.randf_range(1.02, 1.1); beards = ["gear_moustache", "gear_beard_mid", "gear_beard_short", ""]
		"servant": b.height -= 0.02; beards = ["", "", "", "gear_moustache"]
		"elder":
			b.old = true; b.head = one(rng, old_pool); b.height -= 0.05
			beards = ["gear_beard_long", "gear_beard_mid", "gear_beard_long"]
			if rng.randf() < 0.35: b.sex = "f"; b.head = "f7"; b.height = rng.randf_range(1.48, 1.54); beards = [""]
		"townswoman": b.sex = "f"; b.head = one(rng, women_pool); b.height = clampf(rng.randfn(1.56, 0.035), 1.49, 1.64); b.wide = rng.randf_range(0.97, 1.06); beards = [""]
		"noble_0": b.head = "m5"; b.height = 1.69; beards = ["gear_beard_long"]; b.old = true
		"noble_1": b.sex = "f"; b.head = "f7"; b.height = 1.57; beards = [""]; b.old = true
		"noble_2": b.head = "m12"; b.height = 1.66; b.wide = 1.1; beards = ["gear_beard_short"]
		"noble_3": b.head = "m11"; b.height = 1.78; b.wide = 1.08; beards = ["gear_beard_full"]
		"noble_4": b.sex = "f"; b.head = "f4"; b.height = 1.63; b.wide = 1.0; beards = [""]
		"noble_5": b.head = "m2"; b.height = 1.74; b.wide = 1.05; beards = ["gear_beard_mid"]
		# People of the story. All of them are grown: Lan is 26, Wu Qing 28, Mei
		# 29, Hua 31, Yun 28, Fen 30, Zhen 27, Roshan 31, Nara 28, Doctor Ning 33,
		# Yan 26, Wen 29, Sai Feng 35. What the women look like is in STORY.
		"zhou": b.sex = "f"; b.head = "f7"; b.height = 1.53; b.wide = 1.05; beards = [""]; b.old = true
		"tian": b.old = true; b.head = OLD[0]; b.height = 1.62; b.wide = 0.98; beards = ["gear_beard_mid"]
		"lan", "su", "qing", "vega", "mei", "hua", "yun", "fen", "zhen", "roshan", "nara", "ning", "yan", "wen", "feng": b.sex = "f"; beards = [""]
		"pike": b.head = "m9"; b.height = 1.77; b.wide = 1.06; beards = ["gear_beard_short"]
		"cao": b.old = true; b.head = OLD[-1]; b.height = 1.66; b.wide = 1.04; beards = [""]
	b.beard = one(rng, beards)
	# Drawn apart, so that whoever was here before keeps what was drawn above.
	var more := RandomNumberGenerator.new()
	more.seed = hash([role, seed, "figure"])
	b.figure = one(more, HER_FIGURES if b.sex == "f" else HIS_FIGURES)
	b.neck = more.randf_range(-0.004, 0.006)
	b.paint = Vector4(more.randf_range(0.1, 0.6), more.randf(), more.randf_range(0.0, 0.4), more.randf_range(0.0, 0.3)) if b.sex == "f" else Vector4(0, 0, 0, more.randf_range(0.0, 0.25))
	b.hair = Color("2d2624").lerp(Color(one(more, ["3f2e25", "1d1a1b", "35271f", "2b2321"])), more.randf_range(0.3, 1.0))
	b.face = {}
	# Beards grow on the face as it was made.
	if b.beard == "":
		for part: String in ["jaw", "long", "nose", "lips"]: b.face[part] = clampf(more.randfn(0.0, 0.45), -0.9, 0.9)
	match role:
		"townswoman": b.height = clampf(b.height + more.randfn(0.015, 0.03), 1.49, 1.72)
		"townsman", "servant", "farmer", "trader", "merchant", "monk": b.height = clampf(b.height + more.randfn(0.01, 0.03), 1.57, 1.83)
		"player", "soldier", "imperial", "palace_master", "pike": b.figure = "broad"; b.face = {}
		"guard": b.figure = one(more, ["broad", "plain", "burly", "lean"])
		"guard_captain", "noble_3": b.figure = "burly"
		"noble_2": b.figure = "belly"
		"elder": b.figure = one(more, ["plain", "narrow", "belly", "lean"] if b.sex == "m" else ["plain", "soft", "slight", "stout"])
	if b.old: b.paint = Vector4()
	var tale: Dictionary = STORY.get(role, {})
	for k: String in ["head", "height", "wide", "figure", "neck", "red"]:
		if tale.has(k): b[k] = tale[k]
	if not tale.is_empty(): b.face = {}; b.paint = Vector4(tale.paint[0], tale.paint[1], tale.paint[2], tale.paint[3])
	b.grey = float(facts["head_" + b.head].grey)
	if b.sex == "m": b.stubble = rng.randf_range(0.0, 0.6) if b.beard == "" else 1.0
	var usual := Color(one(rng, HAIR))
	b.hair = Color(tale.hair) if tale.has("hair") else (usual if role == "player" else b.hair)
	# Heads were measured against the body; the recorded bodies carry smaller
	# ones, hers most of all (people/make/shape.py, SHOWN).
	b.skull = clampf(rng.randfn(1.03 if b.sex == "m" else 1.09, 0.012), 1.0, 1.12)
	return b


## What they wear: dress and headgear, dyes, wear and dirt.
static func look(outfit: String, seed: int, b: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([outfit, seed, "look"])
	var her: bool = b.sex == "f"
	var w := {"dress": "scholar", "gear": [], "main": dye(rng, ["indigo", "brown", "grey"]), "under": dye(rng, ["cotton"]), "trim": dye(rng, ["black", "indigo"]),
		"sash": dye(rng, ["brown", "indigo", "grey"]), "legs": dye(rng, ["cotton", "brown", "indigo"]), "shoe": dye(rng, ["black"]), "metal": Color(IRON), "extra": dye(rng, ["brown", "indigo"]),
		"hat": dye(rng, ["black"]), "band": dye(rng, ["black", "grey"]), "worn": rng.randf_range(0.25, 0.7), "dirt": rng.randf_range(0.15, 0.5), "badge": 0, "head": b.head, "beard": b.beard, "hands": true}
	var hats := []
	var more := RandomNumberGenerator.new()
	more.seed = hash([outfit, seed, "wardrobe"])
	if her:
		w.dress = "woman"
		w.main = dye(rng, ["indigo", "red", "green", "plum", "cotton"]); w.legs = dye(rng, ["indigo", "cotton", "brown", "red"])
		w.trim = dye(rng, ["indigo", "black", "red"]); w.metal = Color(BRASS); w.hat = dye(rng, ["indigo", "brown", "hemp"])
		hats = ["f_high", "f_low", "f_mid", "f_scarf"] if not b.old else ["f_low", "f_scarf", "f_nape"]
		w.dress = one(more, ["woman", "ruqun", "ruqun", "vest_f", "vest_f", "robe_f", "beizi"] if not b.old else ["woman", "woman", "vest_f", "robe_f"])
		if outfit in ["townswoman", "merchant"] and not b.old:
			hats = ["f_high", "f_low", "f_mid", "f_scarf", "f_plait", "f_twin", "f_tail", "f_half", "f_cloud", "f_nape", "f_nape", "f_half"]
			var set_: Array = one(more, SETS)
			var kinds := ["main", "trim", "legs", "sash", "extra"]
			for i in kinds.size(): w[kinds[i]] = _vat(more, Color(set_[i]))
			w.band = _vat(more, Color(one(more, ["d98a78", "e8dcc8", "c4a05a", "8fb0a8", "c8485a", "7d93b8"])))
			w.worn = more.randf_range(0.1, 0.55); w.dirt = more.randf_range(0.05, 0.35)
	match outfit:
		"player", "soldier":
			w.merge({"dress": "player", "main": Color("7c7965"), "under": Color("3a3a35"), "trim": Color("4d4a3c"), "sash": Color("a3201a"), "legs": Color("857d62"),
				"shoe": Color("2b2721"), "metal": Color("3a3b3c"), "extra": Color("6f684f"), "hat": Color("7c7965"), "band": Color("26251f"), "worn": 0.25, "dirt": 0.35, "hands": false}, true)
			hats = ["hood"]
		"townsman":
			if not her:
				w.dress = one(rng, ["scholar", "towns", "towns", "padded", "padded"])
				w.main = dye(rng, ["indigo", "indigo", "brown", "grey", "cotton", "green"])
				hats = {"scholar": ["scholar", "sixcap", "scholar"], "towns": ["scarf", "sixcap", "topknot", "felt"], "padded": ["felt", "furhat", "scarf", "sixcap"]}[w.dress]
		"merchant":
			w.dress = one(rng, ["scholar", "padded", "coat"] if not her else ["woman"])
			w.main = dye(rng, ["plum", "indigo", "brown", "green"]); w.extra = dye(rng, ["black", "plum", "brown"]); w.worn = 0.15; w.dirt = 0.12
			hats = ["sixcap", "sixcap", "furhat"]
		"trader":
			w.dress = one(rng, ["towns", "labour", "padded"]); w.main = dye(rng, ["indigo", "brown", "grey", "hemp"])
			hats = ["scarf", "felt", "straw", "scarf"]
		"servant":
			w.dress = one(rng, ["towns", "labour"]); w.main = dye(rng, ["grey", "indigo"]); w.sash = dye(rng, ["black", "brown"]); w.worn = rng.randf_range(0.5, 0.9)
			hats = ["scarf", "topknot"]; w.hat = dye(rng, ["grey", "black"])
		"farmer":
			w.dress = one(rng, ["labour", "labour", "padded"]); w.main = dye(rng, ["hemp", "brown", "indigo", "grey"]); w.legs = dye(rng, ["hemp", "brown"]); w.worn = 0.95; w.dirt = 0.85
			hats = ["straw", "scarf", "felt", "straw"]; w.hat = dye(rng, ["hemp", "indigo", "brown"])
		"elder":
			if not her:
				w.dress = one(rng, ["padded", "scholar", "padded"]); w.main = dye(rng, ["brown", "grey", "indigo"]); hats = ["felt", "scholar", "furhat", "topknot"]
			else: w.main = dye(rng, ["indigo", "grey", "brown"]); w.legs = dye(rng, ["brown", "grey"])
		"monk":
			var fallback_shaved: String = SHAVED_PHONE[0] if Mobile.on() else "s4"
			var shaved_set: Array = SHAVED_PHONE if Mobile.on() else SHAVED
			w.merge({"dress": "monk", "main": one(rng, [Color("77716a"), Color("6f6252"), Color("857a63")]), "extra": one(rng, [Color("7d4a22"), Color("8a5a2a"), Color("6e3826")]), "sash": Color("3a2417"), "trim": Color("5a5148"), "head": b.head if b.head in shaved_set else fallback_shaved, "beard": ""}, true)
		"guard":
			w.merge({"dress": "guard", "main": Color("8a3a2f").lerp(Color("6a352d"), rng.randf()), "extra": one(rng, [Color("56708c"), Color("4c6480"), Color("5f6e7a")]), "under": Color("b9ad95"), "legs": Color("4a4038"),
				"trim": Color("2a211b"), "sash": Color("33261c"), "shoe": Color("201c1a"), "band": Color("2a211b"), "badge": 0, "dirt": rng.randf_range(0.3, 0.6)}, true)
			hats = ["helmet"]
		"guard_captain":
			w.merge({"dress": "captain", "main": Color("5b1f1c"), "extra": Color("58201c"), "trim": Color("2a1c16"), "sash": Color("8f2a20"), "legs": Color("3a3230"), "shoe": Color("1d1a19"), "band": Color("2a1c16"), "worn": 0.3, "dirt": 0.3}, true)
			hats = ["helmet_captain"]
		"imperial":
			w.merge({"dress": "imperial", "main": Color("7d2a22"), "extra": Color("3a2a22"), "trim": Color("6e1f1a"), "sash": Color("7d221c"), "metal": Color("a3946c"), "legs": Color("32291f"), "shoe": Color("1a1817"), "band": Color("6e1f1a"), "worn": 0.1, "dirt": 0.08}, true)
			hats = ["helmet_captain"]
		# The inner court's own: a robe black as lacquer over crimson, beasts in
		# gold thread, a gilt belt and the tall cap. No armour, no helmet.
		"palace_master":
			w.merge({"dress": "master", "main": Color("1f1114"), "under": Color("8a1c20"), "extra": Color("6a1519"), "trim": Color("8a1c20"), "sash": Color("6a1519"), "metal": Color("d0a552"), "legs": Color("181416"), "shoe": Color("121012"),
				"hat": Color("141114"), "band": Color("c0913c"), "badge": 2, "worn": 0.0, "dirt": 0.02}, true)
			hats = ["scholar"]
		"noble_0": w.merge({"dress": "official", "main": Color("7a201c"), "trim": Color("7a201c"), "sash": Color("2c1c14"), "metal": Color(BRASS), "badge": 3, "worn": 0.05, "dirt": 0.05}, true); hats = ["winged"]
		"noble_1": w.merge({"dress": "abbess", "main": Color("6c6760"), "trim": Color("55504a"), "sash": Color("35221a"), "hat": Color("5b5650"), "worn": 0.35, "dirt": 0.1}, true); hats = ["f_cap"]
		"noble_2": w.merge({"dress": "coat", "main": Color("5a4a22"), "extra": Color("2d2430"), "trim": Color("4a3626"), "hat": Color("1c1a1e"), "band": Color("4a3020"), "metal": Color(BRASS), "worn": 0.05, "dirt": 0.05}, true); hats = ["furhat"]
		"noble_3": w.merge({"dress": "general", "main": Color("2b2f3a"), "extra": Color("6d1d18"), "trim": Color("7a1f1a"), "sash": Color("8a241c"), "metal": Color("a3926c"), "legs": Color("2a2624"), "band": Color("7a1f1a"), "worn": 0.15, "dirt": 0.2}, true); hats = ["helmet_general"]
		"noble_4": w.merge({"dress": "censor", "main": Color("24405a"), "trim": Color("24405a"), "sash": Color("2c1c14"), "metal": Color(BRASS), "badge": 1, "worn": 0.05, "dirt": 0.05}, true); hats = ["f_winged"]
		"noble_5": w.merge({"dress": "emperor", "main": Color("c9a336"), "trim": Color("c9a336"), "sash": Color("5a1a14"), "metal": Color("c4a86e"), "hat": Color("171517"), "badge": 2, "worn": 0.0, "dirt": 0.0}, true); hats = ["crown"]
		"zhou": w.merge({"main": Color("5c4a3a"), "trim": Color("2f3540"), "legs": Color("3c3a3c"), "sash": Color("6b5a48"), "worn": 0.9, "dirt": 0.4}, true); hats = ["f_scarf"]; w.hat = Color("6e675c")
		"tian": w.merge({"dress": "padded", "main": Color("6d6048"), "extra": Color("4a4238"), "legs": Color("5a5140"), "worn": 1.0, "dirt": 0.75}, true); hats = ["felt"]
		"pike": w.merge({"dress": "labour", "main": Color("3e3a35"), "legs": Color("33302c"), "sash": Color("241d18"), "worn": 0.7, "dirt": 0.9}, true); hats = ["scarf"]; w.hat = Color("2a2826")
		"cao": w.merge({"dress": "official", "main": Color("2c2a3a"), "trim": Color("1d1c26"), "sash": Color("7d6a3a"), "metal": Color(BRASS), "badge": 1, "worn": 0.0, "dirt": 0.0}, true); hats = ["winged"]
	if STORY.has(outfit) and her:
		w.merge(COLOURS[outfit], true)
		w.dress = STORY[outfit].dress
		w.shoe = Color("2a2322")
		hats = [STORY[outfit].gear]
	if not hats.is_empty(): w.gear.append("gear_" + one(rng, hats))
	if w.gear.has("gear_straw"): w.hat = Color("b59a62"); w.band = Color("4a3a28")
	if w.gear.has("gear_furhat"): w.band = Color(one(rng, ["4a3424", "2c241f", "6a5238"]))
	if w.gear.has("gear_felt"): w.hat = Color(one(rng, ["5d5a55", "4a3b2e", "2e2b2a", "6b6152"]))
	if w.beard != "": w.gear.append(w.beard)
	return w


static func linear(c: Color, a := 1.0) -> Color:
	var l := c.srgb_to_linear()
	l.a = a
	return l
