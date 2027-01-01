extends Node
## Frame-spread read-ahead for phones ("video buffer"): prepares upcoming
## actors, faces and pack pieces one tiny step per idle frame before they are
## needed, skipping combat and slow frames so play never stutters.

const Mobile := preload("res://game/mobile.gd")
const Stock := preload("res://people/stock.gd")

const STEP_GAP := 0.18
const MAX_FRAME_DT := 0.025

var game: Node
var _queue: Array[Callable] = []
var _done := {}
var _cooldown := 1.0
var _seeded_title := false
var _seeded_farm := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(dt: float) -> void:
	if not game or not Mobile.on() or DisplayServer.get_name() == "headless": return
	if game.downloading or Engine.time_scale < 0.99: return
	_seed()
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


func _seed() -> void:
	# On the title screen, trickle-prepare the practice ring actors and common
	# story faces one item per idle frame so entering Practice or Campaign
	# needs almost no synchronous pack reads.
	if not _seeded_title and game.get("title_stage"):
		_seeded_title = true
		var spar_parts: Array = game.SPAR_PARTS
		_enqueue("spar_pair", func() -> void:
			if game and game.get("_performers") and spar_parts.size() >= 2:
				game._performers.prepare_practice([spar_parts[0], spar_parts[1]]))
		for head_id: String in ["m5", "f9", "f10", "f11", "f16"]:
			var hid := head_id
			_enqueue("head_" + hid, func() -> void:
				Stock.mesh("head_" + hid)
				Stock.skin(hid))
		_enqueue("hint_town_sound", func() -> void:
			_hint_web("index.pck", range(0, 28)))
	# Once in campaign / farmhouse, read ahead key early-Act I story heads and
	# guard gear so walking into Stone Ford has them already resident.
	if not _seeded_farm and not game.get("title_stage") and not game.get("sparring"):
		_seeded_farm = true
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
		_enqueue("hint_campaign_head", func() -> void:
			_hint_web("/tmp/veil-campaign.pck", [0, 1, 2, 3, 4]))


static func _hint_web(pack_path: String, indices: Array) -> void:
	if not OS.has_feature("web"): return
	var shelf := JavaScriptBridge.get_interface("veilShelf")
	if shelf == null: return
	var arr: Variant = JavaScriptBridge.create_object("Array")
	for i in indices: arr.push(int(i))
	shelf.hint(pack_path, arr)
