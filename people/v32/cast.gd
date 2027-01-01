extends Node
## Only the closest performers need the detailed face. The same story ID
## can play several roles or change clothes, so never cast by outfit.
const Index := preload("res://people/v32/manifest.gd")
const Mobile := preload("res://game/mobile.gd")
const PRINCIPALS := {
	"lan":"p037", "su":"p056", "qing":"p039", "vega":"lucia", "feng":"p086",
	"pike":"p045", "owens":"p011", "dolan":"p013", "tian":"p100", "zhou":"p054",
	"hong":"p035", "ma":"p031", "an":"p041", "geng":"p047", "purser":"p043",
	"mei":"p078", "hua":"p082", "yun":"p042", "fen":"p084", "zhen":"p092",
	"shen":"p040", "qiao":"p019", "jin":"p057", "wu":"p069", "lin":"p050",
	"zhao":"p081", "cao":"p093", "bao":"p017", "davud":"p018", "gan":"p077",
	"tie":"p029", "ning":"p023", "keeper":"p036", "hu":"p022", "roshan":"p027",
	"nara":"p062", "meng":"p026", "driver_luo":"p053", "bai":"p073", "qian":"p055",
	"fang":"p012", "shu":"p024", "ferryman":"p063", "qi":"p065", "ping":"p046",
	"wen":"p021", "yan":"p014", "rong":"p080"
}
const CROWD := {"m": ["p034", "p051", "p067", "p049", "grant", "p028", "p015", "p020", "p038", "p071", "p059", "p061", "p075", "p083", "p085", "p087", "p089", "p091", "p096", "p098"], "f": ["p097", "nell", "p016", "bea", "mina", "imogen", "cass", "rory", "vera", "p025", "p030", "p032", "p033", "p044", "p048", "p052", "p058", "p060", "p064", "p066", "p068", "p070", "p072", "p074", "p076", "p079", "p088", "p090", "p094", "p099"]}
## Eli's squad, whose faces the owner chose. `tools/play_cast.sh --squad`
## installs these four and no others.
const SQUAD := {"owens":"p011", "pike":"p045", "dolan":"p013", "vega":"lucia"}
## The faces that ship with the game, for a copy without the private files.
## Vega's is the one that people/stock.gd draws.
const STAND_INS := {"p011":"p028", "p045":"p071", "p013":"p024"}
## What is left of each one's own hair beside a helmet or a headcloth: the dark
## of it, the light, and how grey.
const HAIR := {"p011":["171210", "2f2521", .0], "p045":["5f4229", "8f6a45", .0], "p013":["54453a", "8f7b69", .2], "lucia":["261c18", "3d2f29", .0]}
## The plain skin of neck, ears and hands, where the measured tone is lighter
## than the painted face above it.
const SKIN := {"p011":"7b594b"}
## How many people merely walking by may wear a performer at once.
const PASSING := 2
const GROUP := &"atum_performers"
var _live: Array[WeakRef] = []
var _cache := {}
var _failed := {}
var _loading := false
var _warm: Array[String] = []
var _clock := 0.0
## The squad's four stay once they are read: they are cut to again and again.
static var _kept := {}

static func assign(actor: Node3D, key: String) -> void:
	if not Index.packs.has(key) or "--legacy-moves" in OS.get_cmdline_user_args(): return
	if actor._me.sex != Index.packs[key].sex: return
	actor.cast_key = key
	if not actor.is_in_group(GROUP): actor.add_to_group(GROUP)


static func role_for(actor: Node3D) -> void:
	if Index.packs.is_empty(): return
	if actor.role in PRINCIPALS:
		assign(actor, PRINCIPALS[actor.role])
	elif actor.role in ["townsman", "townswoman", "guard", "soldier"]:
		var pool: Array = CROWD[actor._me.sex]
		if pool.is_empty(): return
		assign(actor, pool[posmod(actor.seed, pool.size())])
		actor.background_cast = true


## The performer himself, there at once and for good, for whoever is filmed as
## one of the squad. Empty without the private files, and in the browser, which
## has to send for them first.
static func own(key: String) -> Array:
	if _kept.has(key): return _kept[key]
	if not key in SQUAD.values() or not Index.packs.has(key) or OS.has_feature("web") or "--legacy-moves" in OS.get_cmdline_user_args(): return []
	var pair := unpack(key, _read(key))
	if pair.is_empty(): push_warning("Missing or invalid Veil performer " + key + ". Retaining the base costume.")
	else:
		# Every pack brings its own copy of the same two shaders.
		for mesh: ArrayMesh in [pair[0], pair[1]]:
			for i in mesh.get_surface_count():
				var mat := mesh.surface_get_material(i) as ShaderMaterial
				if not mat: continue
				for shader: Shader in [preload("res://people/v32/skin.gdshader"), preload("res://people/v32/iris.gdshader")]:
					if mat.shader.code == shader.code: mat.shader = shader
		_retouch(key, pair)
	_kept[key] = pair
	return pair


static func _retouch(key: String, pair: Array) -> void:
	if SKIN.has(key): _match_skin(pair, Color(SKIN[key]))
	_clear_mouth(pair[0])


## Of the lower teeth the fitting kept only two, one of them far to the side.
## They stand apart as white blocks in an open mouth: better none. Palate and
## tongue are matt: they shone with the lamp behind the head.
static func _clear_mouth(body: ArrayMesh) -> void:
	for i in range(body.get_surface_count() - 1, -1, -1):
		var mat := body.surface_get_material(i) as StandardMaterial3D
		if not mat: continue
		if mat.albedo_color.is_equal_approx(Color("4a2221")):
			mat.roughness = .95
			mat.metallic_specular = .08
		elif mat.albedo_color.is_equal_approx(Color("d4c4ab")) and body.surface_get_arrays(i)[Mesh.ARRAY_BONES][0] == 7: body.surface_remove(i)


static func _match_skin(pair: Array, colour: Color) -> void:
	var tone: Color = pair[0].get_meta("tone")
	for i in pair[0].get_surface_count():
		var mat := pair[0].surface_get_material(i) as StandardMaterial3D
		if mat and mat.albedo_color.is_equal_approx(tone): mat.albedo_color = colour
	# The painted face runs out into the same tone at its edge.
	pair[1].surface_get_material(0).set_shader_parameter("tone", colour)


## Whether this one can be had at all, asked before anything is read.
static func ready(key: String) -> bool:
	return Index.packs.has(key) and "--legacy-moves" not in OS.get_cmdline_user_args() and (OS.has_feature("web") or FileAccess.file_exists(_path(key)))


## Off the list of those who are dressed and undressed by distance.
static func release(actor: Node3D) -> void:
	actor.cast_key = ""
	actor.background_cast = false
	if actor.is_in_group(GROUP): actor.remove_from_group(GROUP)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Index.packs.is_empty(): set_process(false)


# Practice rotates four rigs. Decode them while the player chooses a
# drill, one at a time. Bail out of speculative work on leaving the menu.
func prepare_practice(keys: Array) -> void:
	_warm.clear()
	if not OS.has_feature("web") or "--legacy-moves" in OS.get_cmdline_user_args(): return
	for key: String in keys:
		if key in Index.packs: _warm.append(key)


func _process(dt: float) -> void:
	_clock -= dt
	if _clock > 0.0: return
	_clock = 0.2
	if not _warm.is_empty():
		if _loading: return
		while not _warm.is_empty():
			var id: String = _warm.pop_front()
			if not _cache.has(id) and not _failed.has(id):
				_request(id)
				return
	var camera := get_viewport().get_camera_3d()
	if not camera: return
	var cam_pos := camera.global_position
	var selected: Array[Node3D] = []
	var scores := {}
	for actor: Node3D in get_tree().get_nodes_in_group(GROUP):
		if not actor.is_visible_in_tree() or actor._level != 0 or actor.cast_key in _failed: continue
		var point := actor.global_position + Vector3.UP * 1.35
		var dist2 := point.distance_squared_to(cam_pos)
		# Passers-by are dressed up only within ten metres, and stay so to
		# thirteen, so that nobody is unpacked twice at the edge.
		var passing: bool = actor.background_cast and actor._held != "talk" and not actor._in_combat
		if passing and (OS.has_feature("web") or dist2 > (169.0 if actor.cast_mesh else 100.0)): continue
		# Vega keeps her face through a cut away from her and back.
		var ours: bool = actor.cast_key in SQUAD.values() and not OS.has_feature("web")
		if dist2 > 484.0 or not ours and (camera.is_position_behind(point) or not camera.is_position_in_frustum(point)): continue
		scores[actor] = (-30.0 if ours else 0.0) + sqrt(dist2) - (5.0 if actor._held == "talk" else 0.0) - (1.0 if actor.cast_mesh else 0.0) + (6.0 if passing else 0.0)
		selected.append(actor)
	selected.sort_custom(func(a, b): return scores[a] < scores[b])
	selected.resize(mini(selected.size(), 2 if OS.has_feature("web") else 6))
	# Two of the six at most, whoever talks or fights coming first.
	var strangers := 0
	for actor in selected.duplicate():
		if not actor.background_cast or actor._held == "talk" or actor._in_combat: continue
		strangers += 1
		if strangers > PASSING: selected.erase(actor)
	for ref in _live:
		var actor = ref.get_ref()
		if actor and not selected.has(actor): actor.remove_cast()
	_live.clear()
	for actor in selected:
		_live.append(weakref(actor))
		var key: String = actor.cast_key
		if actor.cast_mesh: continue
		if _cache.has(key):
			var pair: Array = _cache[key]
			_cache.erase(key)
			_cache[key] = pair
			actor.apply_cast(pair)
		elif not _loading and not _failed.has(key):
			_request(key)


func _request(key: String) -> void:
	_loading = true
	var row: Dictionary = Index.packs[key]
	var file := key + "-" + str(row.sha256).left(12) + ".zip"
	var bytes: PackedByteArray
	var pair := own(key)
	if OS.has_feature("web"):
		var request := HTTPRequest.new()
		request.body_size_limit = int(row.bytes)
		request.timeout = 30
		add_child(request)
		var url: String = JavaScriptBridge.eval("location.origin") + "/cast/" + file
		if request.request(url) == OK:
			var response: Array = await request.request_completed
			if response[0] == HTTPRequest.RESULT_SUCCESS and response[1] == 200:
				bytes = response[3]
		request.queue_free()
	elif pair.is_empty():
		bytes = _read(key)
	if pair.is_empty():
		pair = unpack(key, bytes)
		if key in SQUAD.values() and not pair.is_empty(): _retouch(key, pair)
	if pair.is_empty():
		_failed[key] = true
		push_warning("Missing or invalid Veil performer " + key + ". Retaining the base costume.")
	else:
		_cache[key] = pair
		var cap := 2 if Mobile.on() else (4 if OS.has_feature("web") else 8)
		if _cache.size() > cap: _cache.erase(_cache.keys()[0])
	_loading = false


static func _path(key: String) -> String:
	var dir := OS.get_environment("VEIL_CAST_DIR")
	if dir.is_empty(): dir = "res://build/cast32/packs"
	return dir.path_join(key + "-" + str(Index.packs[key].sha256).left(12) + ".zip")


static func _read(key: String) -> PackedByteArray:
	var path := _path(key)
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


# PCK mounts persist for the process. Read the three resources out of a
# digest-pinned ZIP instead, then unlink the temporary bytes immediately.
static func unpack(key: String, bytes: PackedByteArray) -> Array:
	if not Index.packs.has(key): return []
	var row: Dictionary = Index.packs[key]
	if bytes.size() != row.bytes: return []
	var sha := HashingContext.new()
	sha.start(HashingContext.HASH_SHA256)
	sha.update(bytes)
	if sha.finish().hex_encode() != row.sha256: return []
	var path := "user://cast-" + key + "-" + str(Time.get_ticks_usec())
	var zip := ZIPReader.new()
	if not _write(path + ".zip", bytes): return []
	var err := zip.open(path + ".zip")
	var items := []
	if err == OK:
		for name in ["body", "face", "run"]:
			var temp: String = path + "-" + name + ".res"
			if not _write(temp, zip.read_file(name + ".res")): break
			items.append(ResourceLoader.load(temp, "", ResourceLoader.CACHE_MODE_IGNORE))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
		zip.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ".zip"))
	if items.size() != 3 or not items[0] is ArrayMesh or not items[1] is ArrayMesh or not items[2] is AnimationLibrary: return []
	for mesh in [items[0], items[1]]:
		if mesh.get_meta("actor", "") != key or mesh.get_meta("cast_version", 0) != 32: return []
	if items[0].get_meta("sex") != row.sex or items[1].get_blend_shape_count() != 5: return []
	if items[1].blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE: items[1] = _whole_shapes(items[1])
	return items


## The packs keep each expression as a difference, its normals all zero. Godot
## cannot store a normal of no length: it comes back with length one, and the
## face turned to glass as its mouth opened. Whole positions beside the normals
## of the face at rest give the same movement and the right light.
static func _whole_shapes(face: ArrayMesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for i in face.get_blend_shape_count(): out.add_blend_shape(face.get_blend_shape_name(i))
	for s in face.get_surface_count():
		var a := face.surface_get_arrays(s)
		var rest: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var shapes: Array[Array] = []
		for shape: Array in face.surface_get_blend_shape_arrays(s):
			var moved: PackedVector3Array = shape[Mesh.ARRAY_VERTEX]
			for j in moved.size(): moved[j] += rest[j]
			var row := []
			row.resize(Mesh.ARRAY_MAX)
			row[Mesh.ARRAY_VERTEX] = moved
			row[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL]
			shapes.append(row)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, shapes)
		out.surface_set_material(s, face.surface_get_material(s))
	for tag in face.get_meta_list(): out.set_meta(tag, face.get_meta(tag))
	return out


static func _write(path: String, data: PackedByteArray) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file: return false
	var ok := file.store_buffer(data)
	file.close()
	return ok
