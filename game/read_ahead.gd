extends Node
## Frame-spread read-ahead for phones ("video buffer"): prepares upcoming
## actors and pack pieces asynchronously one tiny step at a time while idle,
## skipping cutscenes, combat and slow frames so play never triggers sync stalls.

const Mobile := preload("res://game/mobile.gd")
const Stock := preload("res://people/stock.gd")

const STEP_GAP := 0.25
const MAX_FRAME_DT := 0.025

var game: Node
var _queue: Array[Callable] = []
var _done := {}
var _cooldown := 1.2
var _seeded_title := false
var _seeded_calm := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(dt: float) -> void:
	if not game or not Mobile.on() or DisplayServer.get_name() == "headless": return
	if game.downloading or Engine.time_scale < 0.99: return
	# Never run speculative loads during cutscenes, menus or active combat.
	var page: String = str(game.get("page"))
	if page != "" and page != "title": return
	_seed(page)
	if _queue.is_empty(): return
	if game.get("fight") and game.fight.busy(): return
	if dt > MAX_FRAME_DT:
		_cooldown = maxf(_cooldown, 0.35)
		return
	_cooldown -= dt
	if _cooldown > 0.0: return
	_cooldown = STEP_GAP
	var job: Callable = _queue.pop_front()
	if job.is_valid(): job.call()


func _enqueue(tag: String, job: Callable) -> void:
	if _done.has(tag): return
	_done[tag] = true
	_queue.append(job)


func _seed(page: String) -> void:
	var on_web := OS.has_feature("web")
	# On the title screen, asynchronously warm the first two practice rigs
	# (HTTPRequest, non-blocking) and hint hot town sound pieces to shelf.js.
	if not _seeded_title and page == "title" and game.get("title_stage"):
		_seeded_title = true
		var spar_parts: Array = game.SPAR_PARTS
		_enqueue("spar_pair", func() -> void:
			if game and game.get("_performers") and spar_parts.size() >= 2:
				game._performers.prepare_practice([spar_parts[0], spar_parts[1]]))
		if on_web:
			_enqueue("hint_town_sound", func() -> void:
				_hint_web("index.pck", range(0, 28)))
		else:
			for head_id: String in ["m5", "f9", "f10", "f11", "f16"]:
				var hid := head_id
				_enqueue("head_" + hid, func() -> void:
					Stock.mesh("head_" + hid)
					Stock.skin(hid))
	# Once in calm campaign play (never during cutscenes or practice), warm
	# upcoming campaign pack pieces asynchronously on web, or meshes on native.
	if not _seeded_calm and page == "" and not game.get("title_stage") and not game.get("sparring"):
		_seeded_calm = true
		if on_web:
			_enqueue("hint_campaign_head", func() -> void:
				_hint_web("/tmp/veil-campaign.pck", [0, 1, 2, 3, 4]))
		else:
			for head_id: String in ["f13", "f14", "f15", "m7"]:
				var hid := head_id
				_enqueue("act1_" + hid, func() -> void:
					Stock.mesh("head_" + hid)
					Stock.skin(hid))
			for dress_id: String in ["dress_guard", "dress_captain", "dress_scholar", "dress_monk"]:
				var did := dress_id
				_enqueue("dress_" + did, func() -> void:
					Stock.mesh(did)
					Stock.mesh(did + "_1"))


static func _hint_web(pack_path: String, indices: Array) -> void:
	if not OS.has_feature("web"): return
	var shelf := JavaScriptBridge.get_interface("veilShelf")
	if shelf == null: return
	var arr: Variant = JavaScriptBridge.create_object("Array")
	for i in indices: arr.push(int(i))
	shelf.hint(pack_path, arr)
