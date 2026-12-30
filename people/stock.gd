extends RefCounted
## What people are put together from: meshes, dyes, faces, motions. Everything
## here is shared by everyone; person.gd holds what belongs to one person.
## Made by people/make (see docs/PEOPLE.md).

const ART := "res://art/people/"
const MEN := ["m1", "m2", "m3", "m4", "m7", "m8", "m9", "m10", "m12"]
const OLD := ["m5", "m6", "m11"]
const MASTERS := ["m3", "m7", "m9", "m10", "m5", "m11"]
const SHAVED := ["s1", "s2", "s3", "s4"]
const WOMEN := ["f1", "f2", "f3", "f4", "f5", "f6", "f8"]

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
		m.set_shader_parameter("relief", load(ART + ("skin/%s_relief.webp" if hands else "heads/%s_relief.webp") % of))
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
static func joined(items: Array, level: int) -> Mesh:
	var key := "%d %s" % [level, " ".join(items)]
	if _joined.has(key): return _joined[key]
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	for item: String in items:
		var a := mesh("%s_%d" % [item, level] if level > 0 else item).surface_get_arrays(0)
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


static func one(rng: RandomNumberGenerator, list: Array) -> Variant:
	return list[rng.randi() % list.size()]


## Who this is under the clothes: the same in every disguise.
static func body(role: String, seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([role, seed, "body"])
	var b := {"sex": "m", "head": one(rng, MEN), "beard": "", "grey": 0.0, "old": false, "red": rng.randf_range(0.1, 0.6), "stubble": 0.0}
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
			b.head = one(rng, MASTERS); b.height = rng.randf_range(1.79, 1.84); b.wide = rng.randf_range(1.01, 1.05)
			beards = ["gear_beard_long", "gear_beard_mid"] if b.head in OLD else ["", "gear_moustache", "gear_beard_mid"]
		"monk": b.head = one(rng, SHAVED); beards = [""]
		"merchant": b.wide = rng.randf_range(1.02, 1.1); beards = ["gear_moustache", "gear_beard_mid", "gear_beard_short", ""]
		"servant": b.height -= 0.02; beards = ["", "", "", "gear_moustache"]
		"elder":
			b.old = true; b.head = one(rng, OLD); b.height -= 0.05
			beards = ["gear_beard_long", "gear_beard_mid", "gear_beard_long"]
			if rng.randf() < 0.35: b.sex = "f"; b.head = "f7"; b.height = rng.randf_range(1.48, 1.54); beards = [""]
		"townswoman": b.sex = "f"; b.head = one(rng, WOMEN); b.height = clampf(rng.randfn(1.56, 0.035), 1.49, 1.64); b.wide = rng.randf_range(0.97, 1.06); beards = [""]
		"noble_0": b.head = "m5"; b.height = 1.69; beards = ["gear_beard_long"]; b.old = true
		"noble_1": b.sex = "f"; b.head = "f7"; b.height = 1.57; beards = [""]; b.old = true
		"noble_2": b.head = "m12"; b.height = 1.66; b.wide = 1.1; beards = ["gear_beard_short"]
		"noble_3": b.head = "m11"; b.height = 1.78; b.wide = 1.08; beards = ["gear_beard_full"]
		"noble_4": b.sex = "f"; b.head = "f4"; b.height = 1.63; b.wide = 1.0; beards = [""]
		"noble_5": b.head = "m2"; b.height = 1.74; b.wide = 1.05; beards = ["gear_beard_mid"]
		# People of the story. All of them are grown: Lan is 26, Wu Qing 28.
		"zhou": b.sex = "f"; b.head = "f7"; b.height = 1.53; b.wide = 1.05; beards = [""]; b.old = true
		"tian": b.old = true; b.head = OLD[0]; b.height = 1.62; b.wide = 0.98; beards = ["gear_beard_mid"]
		"lan": b.sex = "f"; b.head = "f2"; b.height = 1.61; b.wide = 1.0; beards = [""]
		"su": b.sex = "f"; b.head = "f5"; b.height = 1.60; b.wide = 1.0; beards = [""]
		"qing": b.sex = "f"; b.head = "f3"; b.height = 1.64; b.wide = 1.0; beards = [""]
		# Mei is 29, Hua 31, Yun 28.
		"mei": b.sex = "f"; b.head = "f1"; b.height = 1.58; b.wide = 1.0; beards = [""]
		"hua": b.sex = "f"; b.head = "f4"; b.height = 1.62; b.wide = 1.0; beards = [""]
		"yun": b.sex = "f"; b.head = "f6"; b.height = 1.60; b.wide = 1.01; beards = [""]
		# Fen is 30, Zhen 27. There are eight faces of women: they share theirs with Yun and Mei.
		"fen": b.sex = "f"; b.head = "f6"; b.height = 1.57; b.wide = 1.05; beards = [""]
		"zhen": b.sex = "f"; b.head = "f1"; b.height = 1.63; b.wide = 0.98; beards = [""]
		# Roshan is 31, Nara 28, Doctor Ning 33.
		"roshan": b.sex = "f"; b.head = "f4"; b.height = 1.66; b.wide = 1.01; beards = [""]
		"nara": b.sex = "f"; b.head = "f3"; b.height = 1.60; b.wide = 1.02; beards = [""]
		"ning": b.sex = "f"; b.head = "f5"; b.height = 1.62; b.wide = 0.99; beards = [""]
		# Yan is 26, Wen 29, Sai Feng 35.
		"yan": b.sex = "f"; b.head = "f2"; b.height = 1.61; b.wide = 0.96; beards = [""]
		"wen": b.sex = "f"; b.head = "f1"; b.height = 1.59; b.wide = 0.97; beards = [""]
		"feng": b.sex = "f"; b.head = "f8"; b.height = 1.69; b.wide = 1.01; beards = [""]
		"vega": b.sex = "f"; b.head = "f8"; b.height = 1.63; b.wide = 1.02; beards = [""]
		"pike": b.head = "m9"; b.height = 1.77; b.wide = 1.06; beards = ["gear_beard_short"]
		"cao": b.old = true; b.head = OLD[-1]; b.height = 1.66; b.wide = 1.04; beards = [""]
	b.beard = one(rng, beards)
	b.grey = float(facts["head_" + b.head].grey)
	if b.sex == "m": b.stubble = rng.randf_range(0.0, 0.6) if b.beard == "" else 1.0
	b.hair = Color(one(rng, HAIR))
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
	if her:
		w.dress = "woman"
		w.main = dye(rng, ["indigo", "red", "green", "plum", "cotton"]); w.legs = dye(rng, ["indigo", "cotton", "brown", "red"])
		w.trim = dye(rng, ["indigo", "black", "red"]); w.metal = Color(BRASS); w.hat = dye(rng, ["indigo", "brown", "hemp"])
		hats = ["f_high", "f_low", "f_mid", "f_scarf"] if not b.old else ["f_low", "f_scarf"]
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
			w.merge({"dress": "monk", "main": one(rng, [Color("77716a"), Color("6f6252"), Color("857a63")]), "extra": one(rng, [Color("7d4a22"), Color("8a5a2a"), Color("6e3826")]), "sash": Color("3a2417"), "trim": Color("5a5148"), "head": b.head if b.head in SHAVED else "s4", "beard": ""}, true)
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
			w.merge({"dress": "emperor", "main": Color("1f1114"), "under": Color("8a1c20"), "extra": Color("6a1519"), "trim": Color("8a1c20"), "sash": Color("6a1519"), "metal": Color("d0a552"), "legs": Color("181416"), "shoe": Color("121012"),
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
		"lan": w.merge({"main": Color("3d5a74"), "trim": Color("a8483a"), "legs": Color("6a5a48"), "sash": Color("a8483a"), "worn": 0.7, "dirt": 0.35}, true); hats = ["f_low"]
		"su": w.merge({"main": Color("5a3348"), "trim": Color("1f1d22"), "legs": Color("2b2a33"), "sash": Color("b08a4a"), "worn": 0.12, "dirt": 0.05}, true); hats = ["f_high"]
		"qing": w.merge({"main": Color("28393a"), "trim": Color("7a2a22"), "legs": Color("2a2c30"), "sash": Color("7a2a22"), "worn": 0.35, "dirt": 0.25}, true); hats = ["f_mid"]
		"mei": w.merge({"main": Color("3f6b5c"), "trim": Color("d9c9a2"), "legs": Color("2f3a3a"), "sash": Color("c0703a"), "worn": 0.05, "dirt": 0.05}, true); hats = ["f_mid"]
		"hua": w.merge({"main": Color("8c2f3c"), "trim": Color("2a1c24"), "legs": Color("3a2430"), "sash": Color("d0a24c"), "worn": 0.05, "dirt": 0.03}, true); hats = ["f_high"]
		"yun": w.merge({"main": Color("6f7f86"), "trim": Color("3a4850"), "legs": Color("4a4a48"), "sash": Color("a85a34"), "worn": 0.7, "dirt": 0.35}, true); hats = ["f_low"]
		"fen": w.merge({"main": Color("8a5236"), "trim": Color("3a2a22"), "legs": Color("4a3c34"), "sash": Color("d8c49a"), "worn": 0.75, "dirt": 0.6}, true); hats = ["f_scarf"]; w.hat = Color("b08a5a")
		"zhen": w.merge({"main": Color("5f7a4a"), "trim": Color("2f3a2a"), "legs": Color("6a604a"), "sash": Color("a08a4c"), "worn": 0.8, "dirt": 0.45}, true); hats = ["f_low"]
		"roshan": w.merge({"main": Color("a4602a"), "trim": Color("1f3b4a"), "legs": Color("2a3438"), "sash": Color("2f7a86"), "worn": 0.45, "dirt": 0.45}, true); hats = ["f_scarf"]; w.hat = Color("2f6f7c")
		"nara": w.merge({"main": Color("5a3a2a"), "trim": Color("c9a24c"), "legs": Color("3a322a"), "sash": Color("8a2f26"), "worn": 0.7, "dirt": 0.5}, true); hats = ["f_low"]
		"ning": w.merge({"main": Color("8a93a0"), "trim": Color("2c3440"), "legs": Color("3c444c"), "sash": Color("d8d2c2"), "worn": 0.35, "dirt": 0.12}, true); hats = ["f_mid"]
		"yan": w.merge({"main": Color("3a4148"), "trim": Color("b5532e"), "legs": Color("2b2d31"), "sash": Color("b5532e"), "worn": 0.7, "dirt": 0.45}, true); hats = ["f_low"]
		"wen": w.merge({"main": Color("7f8f7a"), "trim": Color("e3dcc8"), "legs": Color("4c5348"), "sash": Color("2f3b46"), "worn": 0.25, "dirt": 0.05}, true); hats = ["f_mid"]
		"feng": w.merge({"main": Color("6b1f2a"), "trim": Color("d2a548"), "legs": Color("1f1c20"), "sash": Color("1f1c20"), "worn": 0.15, "dirt": 0.05}, true); hats = ["f_high"]
		"vega": w.merge({"main": Color("7b776f"), "trim": Color("55504a"), "legs": Color("5d5850"), "sash": Color("8d8473"), "worn": 0.6, "dirt": 0.35}, true); hats = ["f_scarf"]; w.hat = Color("85806f")
		"pike": w.merge({"dress": "labour", "main": Color("3e3a35"), "legs": Color("33302c"), "sash": Color("241d18"), "worn": 0.7, "dirt": 0.9}, true); hats = ["scarf"]; w.hat = Color("2a2826")
		"cao": w.merge({"dress": "official", "main": Color("2c2a3a"), "trim": Color("1d1c26"), "sash": Color("7d6a3a"), "metal": Color(BRASS), "badge": 1, "worn": 0.0, "dirt": 0.0}, true); hats = ["winged"]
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
