extends Node3D
## Ghost in the Twelfth Year of Zhao. Puts the city, its people and the player together,
## runs them in order each physics frame, and holds what they all ask for:
## rays, light, who is near, and what happens when somebody dies.

const State := preload("res://game/state.gd")
const Story := preload("res://game/story.gd")
const Settings := preload("res://game/settings.gd")
const Controls := preload("res://game/controls.gd")
const Economy := preload("res://game/economy.gd")
const Saves := preload("res://game/saves.gd")
const Cues := preload("res://game/cues.gd")
const Ways := preload("res://game/people/ways.gd")
const Marks := preload("res://game/marks.gd")
const Zones := preload("res://game/zones.gd")
const Disguise := preload("res://game/disguise.gd")
const Bodies := preload("res://game/people/bodies.gd")
const Doors := preload("res://game/doors.gd")
const Player := preload("res://game/player/player.gd")
const View := preload("res://game/player/view.gd")
const Rifle := preload("res://game/player/rifle.gd")
const Throwing := preload("res://game/player/throwing.gd")
const Reach := preload("res://game/player/reach.gd")
const Bolts := preload("res://game/watch/bolts.gd")
const Training := preload("res://game/player/training.gd")
const Regard := preload("res://game/people/regard.gd")
const Crowd := preload("res://game/people/crowd.gd")
const Court := preload("res://game/people/court.gd")
const Gossip := preload("res://game/people/gossip.gd")
const Missions := preload("res://game/missions.gd")
const Legend := preload("res://game/legend.gd")
const Acts := preload("res://game/acts.gd")
const Scenes := preload("res://game/scenes.gd")
const Cinema := preload("res://game/cinema.gd")
const Brawls := preload("res://game/people/brawls.gd")
const Encounters := preload("res://game/people/encounters.gd")
const Guide := preload("res://game/guide.gd")
const Fight := preload("res://game/player/fight.gd")
const Healing := preload("res://game/healing.gd")
const Beacon := preload("res://game/beacon.gd")
const Chests := preload("res://game/chests.gd")
const Bow := preload("res://game/player/bow.gd")
const Spoils := preload("res://game/people/spoils.gd")
const Goggles := preload("res://game/goggles.gd")
const Trail := preload("res://game/trail.gd")
const Lessons := preload("res://game/lessons.gd")
const Riding := preload("res://game/riding/riding.gd")
const Remarks := preload("res://game/people/remarks.gd")
const Fx := preload("res://game/fx.gd")
const Interface := preload("res://ui/interface.gd")
const Person := preload("res://people/person.gd")
const Places := preload("res://places/places.gd")
const Travel := preload("res://places/travel.gd")
const Traces := preload("res://game/sets/traces.gd")
const Yard := preload("res://game/player/yard.gd")
const StoneFord := preload("res://game/stone_ford.gd")
const Frontier := preload("res://game/frontier.gd")
const RiverLessons := preload("res://game/river_lessons.gd")
const Winter := preload("res://game/winter.gd")
const Yunjing := preload("res://game/yunjing.gd")
const Squad := preload("res://game/sets/squad.gd")
const Mobile := preload("res://game/mobile.gd")

const WORLD := "res://world/world.gd"
const GREYBOX := "res://tests/greybox.gd"
const CELL := 4.0
const INV_CELL := 0.25
const LEARN_KINDS := ["chest", "hide", "barrel", "hideout", "drum", "ladder", "notice", "pray", "trader"]
const LEARN_PLACES := ["farm_house", "hermitage", "hamlet", "levy_post", "ferry", "roadside_shrine", "graves", "teahouse", "inn", "shop_a_001"]
## Keys that a lesson can end with. See lessons.gd.
const TAUGHT := ["use", "jump", "fire", "reload", "whistle", "throw", "takedown", "kill", "scope", "heal", "wheel", "bag", "aim", "goggles", "glass"]
## What the hands can take up, in the order of the keys 1 to 6.
const HANDS := ["", "rifle", "pistol", "knife", "sword", "spear", "crossbow", "flash", "smoke", "thunder", "stone", "cracker"]
## The same by the keys 1 to 8, and by the parts of the weapon wheel. A key
## pressed again takes the next of its kind.
const RACK := [[""], ["knife"], ["pistol"], ["rifle"], ["sword", "spear"], ["crossbow"], ["flash", "smoke", "thunder"], ["stone", "cracker"]]
## Of those with a name in the story, the only one who is an enemy.
const FOES := ["cao", "purser"]
## How far binoculars bring things, degrees of view, and seconds to mark a man.
const GLASS := [9.0, 4.5]
const MARKING := 0.55
## Seconds within which pressing and letting go of aim keeps the aim.
const TAP := 0.24
## Seconds without harm after which two thirds of the health come back by themselves.
const MENDS := 5.0
## One of each kind that is imported: letters, houses, ground and leaves.
const NEEDED := ["res://fonts/NotoSans-Regular.ttf", "res://fonts/NotoSerifDisplay-Regular.ttf", "res://art/city/city_gate.glb", "res://art/materials/albedo.webp", "res://art/nature/sprigs_albedo.webp"]
## After a scene in the middle of somebody's words: go on with the same ones.
const SAME := "="
## What of a save belongs to the place and not to him.
const LEFT := ["watch", "court", "bodies", "doors", "lamps", "chests"]

## Tests set these before the scene enters the tree.
var greybox := false
var testing := false
const PracticeRing := preload("res://game/people/practice_ring.gd")
var sparring := false
var title_stage := false
var ring: RefCounted
var practice_endless := true
var _endless := false
var _surround := false
var _pressure := false
var _pub := false
var _duel := false
const WEAPON_ROOMS := {"knife":"Knife work", "sword":"Two swords", "spear":"Spear work", "disarm":"Disarm and catch", "bolts":"Slip a bolt"}
var _weapon_room := ""
var _finish_drill := false
var _previous_saves := ""
var replaying := false
var _act_card := 0.0
var _gauntlet := false
const Performers := preload("res://people/v32/cast.gd")
var _performers: Performers
var _cast_at := 0
const SPAR_PARTS := ["p095", "p028", "p024", "p071"]
const SPAR_HATS := ["gear_scarf", "gear_sixcap", "gear_topknot", "gear_felt"]
var _pairs_left := 0

var world: Node3D
var settings := Settings.new()
var cues := Cues.new()
var ui: Control
var state: RefCounted
var story: RefCounted
var economy: RefCounted
var ways: RefCounted
var travel := Travel.new()
var zones: RefCounted
var marks: RefCounted
var disguise: RefCounted
var bodies: RefCounted
var missions: RefCounted
var acts: RefCounted
var legend: RefCounted
var scenes: Node3D
var cinema: Node3D
var traces: MeshInstance3D
var remarks: RefCounted
var brawls: RefCounted
var encounters: RefCounted
var guide: RefCounted
var trail: Node3D
var fight: Node
var bow: Node3D
var chests: Node3D
## Horses, stables and those who ride: game/riding.
var riding: Node3D
var beacon: Node3D
## The one whose lid is up.
var chest_open := {}
## Whose pockets are open.
var looting: Node3D
var _wheel_pick := {}
## The key for using things is down: {tap, long, time}.
var _using := {}
## The buttons on a touch screen, and what keeps its picture smooth. Null elsewhere.
var fingers: Control
var pace: Node
var _last_company := Vector3.INF
var _blending := 0.0
## Seconds until the knife goes away, or -1, and what the hands held before it.
var _put_away_at := -1.0
var _before_knife := ""
var healing: RefCounted
var regard: RefCounted
var training: RefCounted
var yard: RefCounted
var ford: RefCounted
var goggles: CanvasLayer
## The binoculars are up: 0, or which power. And who has been marked with them.
var glass_up := 0
var marked := {}
var _marking := 0.0
var _marked_who: Node3D
## The weapon wheel is up, and where the hand has moved on it.
var wheel_up := false
# One wall-clock timeline owns all hit pauses. Slow simulation time must
# never lengthen a hold, or a stale timer shorten the next impact.
var _impact_age := -1.0
var _hold := 0.0
var _linger := 0.0
var _release := 0.0
var _rate := 1.0
var _impact_speed := 1.0
var _reaction_speed := 1.0
var wheel_at := Vector2.ZERO
var _aimed_at := 0.0
var _hurt_at := -99.0
var lessons: RefCounted
var stage: Node3D
var player: CharacterBody3D
var view: Camera3D
var rifle: Node3D
var throwing: Node3D
var reach: Node
var doors: Node3D
var watch: Node3D
var bolts: Node3D
var crowd: Node3D
var court: Node3D
var gossip: Node3D
var fx: Node3D

## The page over the game, or "" while playing.
var page := "title"
var ward := ""
var light_on_player := 1.0
## Who is being spoken to, and where the talk stands.
var talking := {}
var reading := ""
## Words over people's heads: {who, text, left}.
var spoken: Array[Dictionary] = []
var notices: Array[Dictionary] = []
var saved_at := 0.0
## Pages of the story waiting to be told, and where the present one stands.
var tales: Array[String] = []
## Scenes that end a mission, waiting for a quiet moment. A test asks for them.
var endings: Array[String] = []
var endings_too := false
var telling := {}

var _near: Dictionary[int, Array] = {}
var _near_active: Array[Array] = []
var _near_cx := PackedInt32Array()
var _near_cz := PackedInt32Array()
var _near_pool: Array[Array] = []
var _ray_query := PhysicsRayQueryParameters3D.new()
var _space: PhysicsDirectSpaceState3D
var _country: Variant = null
var _inv_tps := 1.0 / 60.0
var _drop_marked: Array = []
var _web_meshes: Array[Mesh] = []
var _spar_pinned: Array[Resource] = []
var _frame := 0
var _sec_clock := 0.0
var _tps_seen := 60
var _taken := -1.0
## What the watch kept of him the last time. See watch.taken.
var _lost := {}
var _closing := false
var _hour_shown := -1
var _after_tale := ""
var _learn_at := Vector3.INF
var _learn_ward := ""
var _lamp_grid_world: Node3D
var _lamp_grid: Dictionary[int, PackedInt32Array] = {}


## The watch owns local chests and sound propagation. The campaign connects
## those to the other cities and to rounds with their own collision trace.
class CampaignWatch extends "res://game/watch/watch.gd":
	var _sound_only := false
	var shock_at := -INF

	func report_shot(from: Vector3, to: Vector3) -> void:
		_sound_only = true
		shot(from, to)
		_sound_only = false

	func report_impact(at: Vector3, loud: float) -> void:
		_sound_only = true
		noise(at, loud, "impact")
		_sound_only = false

	func _break_lamp(a: Vector3, b: Vector3, reach: float) -> bool:
		return not _sound_only and super(a, b, reach)

	func taken(cause := "beaten") -> Dictionary:
		var loss := super(cause)
		game._route_evidence()
		return loss

	func recover() -> Array:
		var items := super()
		game._route_evidence()
		return items


# How much of the page's wait is over when the city stands, when the people are
# in it, and when all of that has been drawn once.
const CITY := 0.18
const PEOPLE := 0.39
const DRAWN := 0.48
## There is a game to pause or to close.
var _up := false


func _ready() -> void:
	if not _artwork_ready(): return
	_performers = Performers.new()
	add_child(_performers)
	_inv_tps = 1.0 / float(Engine.physics_ticks_per_second)
	get_tree().auto_accept_quit = false
	Settings.make_buses()
	if testing: Saves.apart = "test_"
	else: settings.read(Controls)
	Controls.install()
	var first: String = Travel.asked() if Travel.asked() and not testing else Places.first()
	if OS.has_feature("web") and not testing:
		# The page is told before engine.start returns that more is to come. It
		# waits, and has to paint, so the city goes up with pictures between.
		var window := JavaScriptBridge.get_interface("window")
		window.veilWarming = true
		_mount_boot_packs()
		_still(true)
		await raise_world(first, func(much: float, next: float) -> void: window.veilProgress(much * CITY, next * CITY))
		window.veilProgress(CITY, PEOPLE)
		await get_tree().process_frame
		_still(false)
		var title := _open_game()
		_up = true
		if title and world.has_method("show_now"): _warm_web.call_deferred()
		else: window.veilCityReady()
		return
	raise_world(first)
	_open_game()
	_up = true


## Nothing of the game runs before there is a place, people and a menu.
func _still(on: bool) -> void:
	set_process(not on)
	set_physics_process(not on)
	set_process_input(not on)
	set_process_unhandled_input(not on)


## Everything but the place itself. True when the title is what opens.
func _open_game() -> bool:
	add_child(cues)
	add_child(travel)
	travel.setup(self)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	ui = Interface.new()
	ui.game = self
	canvas.add_child(ui)
	if not testing and preload("res://ui/touch.gd").wanted():
		var touch := preload("res://ui/touch.gd").new()
		touch.game = self
		canvas.add_child(touch)
		fingers = touch
		pace = preload("res://game/pace.gd").new()
		pace.game = self
		add_child(pace)
		var ahead := preload("res://game/read_ahead.gd").new()
		ahead.game = self
		add_child(ahead)
	if not testing and Mobile.on():
		Engine.max_physics_steps_per_frame = 2
	if not testing and not OS.has_feature("web"): Settings.Dense.fit(get_window(), Vector2i(1280, 720))
	settings.apply(get_viewport(), world)
	if Travel.asked() and not testing:
		travel.begin_in(Travel.asked())
		return false
	if not testing and "--opening" in OS.get_cmdline_user_args():
		replay_opening()
		return false
	if not testing and "--spar" in OS.get_cmdline_user_args():
		var round_id := "patrol"
		for option: String in ["duel", "finish", "gauntlet", "brawl", "pressure", "surround"] + WEAPON_ROOMS.keys():
			if "--" + option in OS.get_cmdline_user_args():
				round_id = option
				break
		practice(round_id, "--round" not in OS.get_cmdline_user_args())
		return false
	title_stage = not testing
	begin({})
	player.gone = true
	open("title")
	return true


## Tells the page how far it is, and how far it will be after what comes now.
func _page_told(much: float, next: float) -> void:
	if OS.has_feature("web"): JavaScriptBridge.get_interface("window").veilProgress(much, next)


## The first picture of a city makes some three hundred shaders, a minute's work
## for a phone. One kind of thing after another, and the page can draw between.
func _first_look() -> void:
	var shown: Array[Node3D] = []
	for node: Node in world.get_children():
		# Lights stay: every shader is made for the lights that are there.
		if node is VisualInstance3D or node is Node3D and node != world.lanterns and node != world.daylight:
			if (node as Node3D).visible: shown.append(node)
	if stage and stage.visible: shown.append(stage)
	for node in shown: node.visible = false
	for i in shown.size():
		_page_told(lerpf(PEOPLE, DRAWN, float(i) / shown.size()), lerpf(PEOPLE, DRAWN, float(i + 1) / shown.size()))
		await get_tree().process_frame
		shown[i].visible = true
		await RenderingServer.frame_post_draw


func _warm_web() -> void:
	# Draw real material variants under the loader without entering a round,
	# advancing the campaign or firing any weapon gameplay callbacks.
	var mode := process_mode
	process_mode = Node.PROCESS_MODE_DISABLED
	await _first_look()
	_page_told(DRAWN, 0.61)
	await get_tree().process_frame
	var sample := Fx.new()
	sample.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sample)
	var actor := Person.create("player", 1)
	sample.add_child(actor)
	# Use the real uncovered V32 head and an actual V25 partner. Keep the
	# resources alive across the stage rebuild, but never retain either rig.
	actor.fit_market_actor("lead", "")
	actor.global_position = MARKET_CENTRE
	var partner := Person.create("townsman", 2)
	sample.add_child(partner)
	partner.fit_market_actor(SPAR_PARTS[0], SPAR_HATS[0])
	partner.global_position = MARKET_CENTRE + Vector3.LEFT * 1.6
	_web_meshes.assign([actor._v25_body, actor._v25_head,
		partner._v25_body, partner._v25_head])
	if actor._groom: _web_meshes.append(actor._groom.mesh)
	_web_meshes.append(preload("res://people/v25/ground.gd").sheet())
	var at := MARKET_CENTRE + Vector3.UP
	view.global_position = at + Vector3(0.8, 0.5, 3.5)
	view.look_at(at)
	world.hour = 10.15
	world.show_now(0.0)
	view._lights.update(view, actor, at, 1.0, 0.5)
	view._lights.lens.set_shader_parameter("grade", true)
	cues.prepare_combat()
	# Window light only fades in once the clock advances. Exercise its
	# omni pass (unshadowed on phones where positional shadows are disabled)
	# and the first swing without ticking the real world.
	var window := OmniLight3D.new()
	sample.add_child(window)
	window.global_position = at
	window.omni_range = 9.0
	window.shadow_enabled = not Mobile.on()
	var streak := preload("res://game/player/streak.gd").new()
	sample.add_child(streak)
	streak.add(at, at + Vector3.UP)
	streak.add(at + Vector3.LEFT, at + Vector3.LEFT + Vector3.UP)
	streak.tick(0.0, Color.WHITE)
	sample.impact_at(at, Vector3.UP, 1.25)
	sample.blood(at, Vector3.RIGHT, 1.0)
	sample.dust(at, Vector3.UP, 1.0)
	var smoke := preload("res://game/player/throwing.gd").smoke_particles()
	sample.add_child(smoke)
	smoke.global_position = at
	smoke.preprocess = 0.2
	ui.lighting.show()
	await RenderingServer.frame_post_draw
	_page_told(0.61, 0.73)
	await get_tree().process_frame
	ui.lighting.hide()
	window.hide()
	sample.blast(at)
	goggles._screen.show()
	# Cover the opposite approach and the actual practice yaw in the two
	# existing warm-up frames so turning the camera needs fewer new variants.
	for yaw: float in [-1.35, 0.78]:
		if yaw > 0.0:
			_page_told(0.73, 0.74)
			await get_tree().process_frame
		view.global_position = at + Vector3(0, 1.0, 3.5).rotated(Vector3.UP, yaw)
		view.look_at(at)
		await RenderingServer.frame_post_draw
	goggles._screen.hide()
	_page_told(0.74, 0.81)
	await get_tree().process_frame
	# Also warm countryside + farmhouse + stock NPC under sun + shadowed omni
	# so the first morning outside Stone Ford links zero shaders mid-play.
	var farm: Dictionary = world.place("farm_house")
	if not farm.is_empty():
		var stock_npc := Person.create("zhou", 101)
		sample.add_child(stock_npc)
		var farm_at: Vector3 = farm.at + Vector3(0.0, 1.2, 0.0)
		stock_npc.global_position = farm.at + Vector3(1.5, 0.0, 2.5)
		window.global_position = farm_at + Vector3(0.0, 0.6, 0.8)
		window.show()
		# Leave the market's light pool alone. A second dawn deal here
		# steals both shadow slots from the lanterns under the overlook.
		view.global_position = farm_at + Vector3(4.5, 1.6, 7.5)
		view.look_at(farm_at)
		await RenderingServer.frame_post_draw
	_page_told(0.81, 1.0)
	await get_tree().process_frame
	view._lights.disable()
	sample.free()
	view._overlook()
	_set_clock()
	world.show_now(0.0)
	if OS.has_feature("web"): await preload("res://game/web_warm.gd").warm(self)
	process_mode = mode
	await RenderingServer.frame_post_draw
	evict_world_packs()
	if OS.has_feature("web"): JavaScriptBridge.get_interface("window").veilCityReady()


## Puts a place up, in the stead of the one that stands. With `told` it takes a
## picture between its steps and says how far it is; await it then.
func raise_world(id: String, told := Callable()) -> void:
	if world:
		if world.site.id == id: return
		# Whoever is on the stage stands still until begin() takes it down.
		if stage: stage.process_mode = Node.PROCESS_MODE_DISABLED
		if stage: stage.visible = false
		cues.leave_world()
		for arr: Array in _near_active:
			arr.clear()
			_near_pool.append(arr)
		_near_active.clear()
		_near_cx.clear()
		_near_cz.clear()
		_near.clear()
		_lamp_grid.clear()
		_lamp_grid_world = null
		if "switching" in world: world.switching = true
		remove_child(world)
		world.free()
		_space = null
	# Until a place's walkable map has been baked there is only the greybox.
	var site: Dictionary = Places.row(id)
	var real: bool = not greybox and site.navigation.all(func(path: String) -> bool: return ResourceLoader.exists(path))
	world = load(WORLD if real else GREYBOX).new()
	world.site = site
	if real and told.is_valid():
		world.waits = true
		add_child(world)
		await world.build_by_steps(told)
	else: add_child(world)
	zones = Zones.new(world)
	marks = Marks.new(world)
	# People are placed at once, so the first answer cannot wait for a frame.
	NavigationServer3D.map_set_use_async_iterations(world.navigation_map, false)
	NavigationServer3D.map_force_update(world.navigation_map)
	ways = Ways.new(world.navigation_map, Places.box(site.inside))
	if not greybox and not site.ground.is_empty(): ways.lay_out(load(site.navigation[0]))
	_country = world.get("country")
	if ui: settings.apply(get_viewport(), world)
	if pace: pace.arrived(true)


## Started before Godot has imported everything, the game would show an empty
## plain and no menu, since the menu's own letters are missing too. Say so.
func _artwork_ready() -> bool:
	# The exported pack is already imported. Don't upload and immediately
	# discard the city's meshes and texture arrays before building the world.
	if OS.has_feature("web"): return true
	if NEEDED.all(func(path: String) -> bool: return load(path) != null): return true
	set_process(false)
	set_physics_process(false)
	set_process_input(false)
	set_process_unhandled_input(false)
	var words := Label.new()
	words.text = "The artwork is not ready yet.\n\nClose this window and let Godot finish importing, then start again.\nOr run  sh tools/play.sh  in the project's folder: it prepares everything and starts the game."
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.add_theme_font_size_override("font_size", 24)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	canvas.add_child(words)
	push_error("Artwork not imported. Run: sh tools/play.sh")
	return false


# ---------------------------------------------------------------- campaigns

## Sets the stage for a new campaign, or for the one in a save.
func begin(data: Dictionary) -> void:
	if ui: ui.reset_hub()
	if cinema != null and is_instance_valid(cinema): cinema.abort()
	if stage:
		# A damage arrow can still point at a living guard in the old
		# world until the end of the frame that restores this save.
		ui.hud.reset()
		remove_child(stage)
		stage.queue_free()
		stage = null
	raise_world(data.state.get("place", Places.first()) if data.has("state") else Places.first())
	ways.forget_all()
	for i in world.lamps.size():
		if not world.lamps[i].lit: set_lamp(i, true)
	stage = Node3D.new()
	add_child(stage)
	state = State.new()
	if not data.is_empty(): state.unpack(data.state)
	saved_at = state.elapsed
	_unlink_story()
	for w: String in world.site.wards: if not state.trust.has(w): state.trust[w] = 0
	story = Story.new()
	story.state = state
	story.settle()
	story.noted.connect(note)
	story.fated.connect(_fated)
	story.deed.connect(_deed)
	economy = Economy.new(story)
	economy.at_home = func() -> bool: return at_home() and state.tier > 0
	disguise = Disguise.new()
	bodies = Bodies.new(self)
	missions = Missions.new(story)
	_route_evidence()
	acts = Acts.new(self)
	legend = Legend.new(self)
	guide = Guide.new(self)
	wheel_up = false
	_reset_combat_time()
	_hurt_at = -99.0
	lessons = Lessons.new(self)
	story.missions = missions
	story.legend = legend
	story.ask = _ask
	missions.stays = func(id: String) -> Array: return scenes.stay(id)
	missions.began.connect(_mission_began)
	missions.ended.connect(_mission_ended)
	missions.stepped.connect(_mission_stepped)
	story.grew.connect(_grew)
	tales.clear()
	endings.clear()
	telling = {}
	_after_tale = ""
	spoken.clear()
	notices.clear()
	for arr: Array in _near_active:
		arr.clear()
		_near_pool.append(arr)
	_near_active.clear()
	_near_cx.clear()
	_near_cz.clear()
	_near.clear()
	chest_open = {}
	talking = {}
	reading = ""
	_marked_who = null
	_drop_marked.clear()
	_learn_at = Vector3.INF
	_learn_ward = ""
	_taken = -1.0
	_set_clock()
	fx = _stage(Fx.new())
	player = Player.new()
	doors = Doors.new()
	watch = CampaignWatch.new()
	bolts = Bolts.new()
	crowd = Crowd.new()
	court = Court.new()
	gossip = Gossip.new()
	view = InputView.new()
	rifle = Rifle.new()
	throwing = Throwing.new()
	reach = Reach.new()
	scenes = Scenes.new()
	cinema = Cinema.new()
	traces = Traces.new()
	stage.add_child(traces)
	traces.game = self
	remarks = Remarks.new(self)
	brawls = Brawls.new(self)
	encounters = Encounters.new(self)
	bolts.game = self
	trail = Trail.new()
	fight = Fight.new()
	fight.game = self
	bow = Bow.new()
	bow.game = self
	chests = Chests.new()
	riding = Riding.new()
	beacon = Beacon.new()
	_put_away_at = -1.0
	_before_knife = ""
	looting = null
	_wheel_pick.clear()
	_using = {}
	healing = Healing.new(self)
	training = Training.new(self)
	yard = Yard.new(self)
	ford = StoneFord.new(self)
	missions.frontier = Frontier.new(self)
	missions.city_lesson = RiverLessons.new(self)
	missions.winter = Winter.new(self)
	if not state.missions.get("original_capital", false):
		missions.capital = Yunjing.new(self)
	regard = Regard.new()
	regard.setup(self)
	goggles = Goggles.new()
	goggles.game = self
	glass_up = 0
	marked.clear()
	for part: Node in [fight, bow, chests, riding, beacon, goggles, player, doors, watch, court, crowd, gossip, view, rifle, throwing, reach, bolts, scenes, cinema, trail]: stage.add_child(part)
	trail.game = self
	player.struck.connect(func(_from: Vector3) -> void: _hurt_at = state.elapsed)
	player.setup(self)
	var start := wake_at()
	player.global_position = start.at
	player.yaw = start.yaw
	player.pitch = -0.08
	for part: Node in [doors, watch, chests, beacon, court, crowd, gossip, view, rifle, throwing, reach, scenes, cinema, riding]: part.setup(self)
	player.struck.connect(func(from: Vector3) -> void: ui.struck(from))
	player.fell.connect(_captured)
	if data.get("prototype", false):
		for f: Node3D in court.six:
			if state.office_held(f.row.id): continue
			story.apply(f.row.fates.dead.get("then", []))
			f.go_down(true, Vector3.ZERO)
			bodies.hide(bodies.row_of(f))
		if state.know("martial"): watch.martial()
	elif not data.is_empty(): _restore(data)
	missions.resume()
	traces.refresh()
	# The end of an Act that nobody saw to its last page comes again.
	if not testing or endings_too:
		# Autosaves may land between mission completion and its first shot.
		for id: String in data.get("pending_story", []):
			if cinema.has(id) or story.tales.has(id): endings.append(id)
		for id: String in acts.closing():
			if id not in endings: endings.append(id)
	_sort_near()
	_weigh()
	# He has just accepted the bowl. Face her when the camera passes
	# back to the player. A restored camera still belongs to the player.
	if data.is_empty():
		var host: Node3D = court.who("zhou")
		if host and host.global_position.distance_to(player.global_position) < 3.5:
			var to: Vector3 = host.global_position - player.global_position
			# Bring both faces into the shot, clear of his shoulder.
			player.person.rotation.y = atan2(-to.x, -to.z)
			player.yaw = player.person.rotation.y + .565
			host.rotation.y = atan2(to.x, to.z)


## Where a campaign begins, and where somebody carries him back to while he has
## no place of his own.
func wake_at() -> Dictionary:
	var bed: Dictionary = world.place("farm_house")
	if bed.is_empty(): return marks.of("start")[0]
	return {"at": spot("farm_house", [0.4, 0, -0.6]) + Vector3(0, 0.05, 0), "yaw": float(bed.yaw) + PI}


func _stage(node: Node3D) -> Node3D:
	stage.add_child(node)
	return node


## Everything there is to know of this moment.
func packed() -> Dictionary:
	rifle.store()
	var unlit: Array = []
	for i in world.lamps.size():
		if not world.lamps[i].lit: unlit.append(i)
	return {"version": State.VERSION, "pending_story": endings + tales, "state": state.pack(), "player": player.pack(), "watch": watch.pack(), "court": court.pack(), "bodies": bodies.pack(),
		"doors": doors.pack(), "lamps": unlit, "described": disguise.described, "chests": chests.pack(), "riding": riding.pack(),
		"headline": {"ending": missions.done("weather"), "last_call": state.missions.get("last_call", ""), "day": state.day, "hour": state.hour, "ward": ward, "elapsed": state.elapsed, "vacant": state.fates.size(), "written": Time.get_unix_time_from_system()}}


## The part of it that stays behind when he leaves.
func left_here(data: Dictionary) -> Dictionary:
	var out := {}
	for part: String in LEFT: out[part] = data[part]
	return out


func save(slot: String) -> bool:
	if sparring or replaying: return false
	var well := Saves.write(slot, packed())
	if well: saved_at = state.elapsed
	if not well: note("The campaign could not be saved. Is the disk full?")
	return well


# Web builds keep unaltered first-person models and region-specific city
# meshes outside the opening pack. No simulation advances into a missing area.
var _mounted := {}
var downloading := false


func _mount_boot_packs() -> void:
	if not OS.has_feature("web") or _mounted.has("lingzhou"): return
	var path := "/tmp/veil-lingzhou.pck"
	if FileAccess.file_exists(path) and ProjectSettings.load_resource_pack(path, false):
		_mounted["lingzhou"] = true


## Releases static world packs from Emscripten MEMFS once their meshes and
## textures are cached in Godot. Re-hydrated from Cache Storage on travel.
func evict_world_packs() -> void:
	if not OS.has_feature("web") or testing: return
	var window = JavaScriptBridge.get_interface("window")
	if not window: return
	for id: String in ["lingzhou", "regions", "border", "capital"]:
		if _mounted.has(id): window.veilEvictVolume(id)


func needs_pack(id: String) -> bool:
	if not OS.has_feature("web") or _mounted.has(id): return false
	return JavaScriptBridge.get_interface("window").veilHasVolume(id)


func prepare_packs(place: String) -> bool:
	if not OS.has_feature("web"): return true
	if downloading: return false
	var window = JavaScriptBridge.get_interface("window")
	var ids: Array[String] = []
	if needs_pack("campaign"): ids.append("campaign")
	var switching: bool = world == null or world.site.id != place
	if switching:
		if window.veilHasVolume("lingzhou"): ids.append("lingzhou")
		if place != Places.first():
			if window.veilHasVolume("regions"): ids.append("regions")
			if window.veilHasVolume(place): ids.append(place)
	if ids.is_empty(): return true
	downloading = true
	var mounted_campaign := false
	for id: String in ids:
		while not window.veilFetchVolume(id): await get_tree().process_frame
		if not _mounted.has(id):
			if not ProjectSettings.load_resource_pack("/tmp/veil-" + id + ".pck", false):
				downloading = false
				note("Unable to open the downloaded " + id + " pack. Reload to retry.")
				return false
			_mounted[id] = true
			if id == "campaign": mounted_campaign = true
	downloading = false
	if mounted_campaign:
		cues.open_guns()
		if world and world.get("dressing") and world.dressing.has_method("populate_deferred"):
			world.dressing.populate_deferred()
	return true


func load_save(slot: String) -> bool:
	var data := Saves.bring_up(Saves.read(slot), State.VERSION)
	if data.is_empty(): return false
	var there: String = data.state.get("place", Places.first())
	if downloading: return false
	if not testing and (world.site.id != there or needs_pack("campaign")):
		_load_there(data, there)
		return true
	_resume_here(data)
	return true


func _resume_here(data: Dictionary) -> void:
	title_stage = false
	begin(data)
	rifle.never_lost()
	open("")


## A save that lies in another place: it is put up behind a card, as on a journey.
func _load_there(data: Dictionary, there: String) -> void:
	if not await prepare_packs(there): return
	if world.site.id == there:
		_resume_here(data)
		return
	title_stage = false
	travel.trip = {"from": "", "to": there, "hours": 0.0, "done": 0.0}
	open("journey")
	for i in 3: await get_tree().process_frame
	await raise_world(there, func(much: float, _next: float) -> void: travel.trip.done = much)
	begin(data)
	evict_world_packs()
	travel.trip = {}
	open("")


func _restore(data: Dictionary) -> void:
	disguise.described = data.get("described", {})
	disguise.clear_wanted()
	# Somebody who comes for the first time finds nothing of his.
	if not data.has("watch"):
		if data.has("player"): player.unpack(data.player)
		# The horse that came along with him, where the game has horses.
		var horses: Variant = get("riding")
		if horses is Object: horses.unpack(data.get("riding", {}))
		return
	for i in world.lamps.size(): set_lamp(i, not i in data.lamps)
	watch.unpack(data.watch)
	court.unpack(data.court)
	# Earlier saves knew a guard by his uniform.
	disguise.described.erase("watchman")
	doors.unpack(data.doors)
	var people := {}
	for who: Node3D in watch.guards + court.six + court.folk: people[who.id] = who
	# Court bodies are known by their stage number, not their name.
	bodies.unpack(data.bodies, people)
	chests.unpack(data.get("chests", []), people)
	crowd.fill()
	player.unpack(data.player)
	riding.unpack(data.get("riding", {}))
	if data.player.carrying >= 0 and people.has(data.player.carrying): reach.carry(people[data.player.carrying])


func autosave() -> void:
	if not sparring and not player.gone and watch.calm(): save("auto")


# -------------------------------------------------------------------- frame

func _physics_process(dt: float) -> void:
	if replaying and page == "tale" and not _closing:
		_act_card += dt
		if _act_card >= 4.5: turn_tale()
		return
	var cur_tps := Engine.physics_ticks_per_second
	if cur_tps != _tps_seen:
		_tps_seen = cur_tps
		_inv_tps = 1.0 / float(maxi(1, cur_tps))
	if _impact_age >= 0.0: _advance_impact(_inv_tps)
	if page == "talk" and not _closing: view.tick(dt)
	# Leave room for the landing and for the partner to clear the
	# marks before an ending replaces them with the cast of the film.
	if page == "" and not endings.is_empty() and not yard.live() and not bolts.lesson.live() and not fight.busy() and not watch.hunted() and not player.gone and (player.doing == "" or player.doing == "sit" or player.doing == "ride"):
		for i in range(endings.size() - 1, -1, -1): tales.push_front(endings[i])
		endings.clear()
	# The title of an Act does not come before the end of the last.
	if page == "" and not tales.is_empty() and (endings.is_empty() or not tales[0].begins_with("act_")): _next_tale()
	if _closing or (page != "" and page != "title"): return
	_frame += 1
	state.elapsed += dt
	training.tick(dt)
	if not ring: state.pass_time(dt / 60.0)
	var mobile := Mobile.on()
	var step6 := 3 if _tps_seen <= 35 else 6
	var step10 := 5 if _tps_seen <= 35 else 10
	if _frame % step10 == 0: _set_clock()
	ways.tick()
	if _frame % (step6 if mobile else 3) == 0: _sort_near()
	_keep_using(dt)
	yard.tick(dt)
	bolts.lesson.tick(dt)
	fight.tick(dt)
	bow.tick(dt)
	_put_away(dt)
	player.tick(dt)
	fight.after_move(dt)
	riding.tick(dt)
	_look_through(dt)
	if _frame % step6 == 0: _weigh()
	story.calm = watch.calm()
	watch.tick(dt)
	brawls.tick(dt)
	fight.read_attack()
	if sparring and _frame % step6 == 0:
		if ring: ring.tick()
		elif _pairs_left > 0: _relieve_guards()
	crowd.tick(dt)
	court.tick(dt)
	if not sparring:
		gossip.tick(dt)
		scenes.tick(dt)
		remarks.tick(dt)
		encounters.tick(dt)
	if not mobile or _frame % 3 == 0: doors.tick(dt * (3.0 if mobile else 1.0))
	bolts.tick(dt)
	_reaction_time(_inv_tps)
	rifle.tick(dt)
	throwing.tick(dt)
	view.tick(dt)
	if not mobile or fight.busy() or _frame % 2 == 0: reach.tick(dt * (2.0 if (mobile and not fight.busy()) else 1.0))
	if not mobile or _frame % step6 == 0: chests.tick()
	if not mobile or _frame % 3 == 0: beacon.tick(dt * (3.0 if mobile else 1.0))
	fx.tick(dt, view.global_position)
	if page == "": guide.tick(dt)
	if not sparring and page == "" and _frame % step6 == 0:
		var dt6 := dt * float(step6)
		ford.tick(dt6)
		missions.city_lesson.tick()
		missions.winter.tick()
		missions.frontier.tick()
		if missions.capital: missions.capital.tick()
		_teach(dt6)
		lessons.tick(dt6)
		legend.tick(dt6)
		missions.tick(dt6)
	_sec_clock += dt
	if _sec_clock >= 1.0:
		_sec_clock -= 1.0
		_second()
	if _taken > 0.0:
		_taken -= dt
		if _taken <= 0.0:
			if ring: ring.resume_after_fall()
			elif sparring: open("pause")
			elif ford.can_retry(): ford.retry()
			else: _wake_up()


func _process(dt: float) -> void:
	for i in range(spoken.size() - 1, -1, -1):
		var s := spoken[i]
		s.left -= dt
		if s.left <= 0.0 or not is_instance_valid(s.who): spoken.remove_at(i)
	# Nobody reads about a mission while guards are on him: the card waits.
	if page == "" and guide and not watch.hunted(): guide.turn(dt)
	# Let a reward survive the conversation and any scenes that follow it.
	if page == "" and not notices.is_empty() and tales.is_empty() and endings.is_empty() and not yard.live() and not bolts.lesson.live() and not training.on():
		notices[0].left -= dt
		if notices[0].left <= 0.0: notices.pop_front()


func _second() -> void:
	regard.tick()
	healing.tick()
	fx.bloody = settings.of("blood")
	# The practice roster owns the fallen until their exit. The watch
	# cannot wake them mid-session or send them back to their post.
	if not sparring: bodies.tick()
	court.tidy()
	watch.lanterns(world.night)
	for r: Dictionary in missions.under_way():
		if not missions.here(r.id): continue
		# One of the ways to do it may have a stage of its own.
		var on_stage: String = missions.step_of(r.id).get("mark", {}).get("stage", missions.now(r.id).get("mark", {}).get("stage", ""))
		if on_stage == "" or player.gone or page != "": continue
		# Nobody stands there outside his hours, unless it would be seen how he goes.
		if missions.opens_in(r.id) > 0.0: scenes.dismiss(on_stage)
		else: scenes.needed(on_stage)
	cues.ambience(state.hour, world.night, world.rain, ward)
	cues.mood("done" if page == "title" else ("hunted" if watch.hunted() else ("calm" if watch.calm() else "watched")))
	cues.strain(1.0 - player.stamina)
	var shown := int(state.hour)
	if shown != _hour_shown:
		if _hour_shown >= 0: _strike_hour(shown)
		_hour_shown = shown
	_learn_places()
	travel.show_stops()
	story.run_late()
	legend.fade(1.0 / 60.0)
	if state.elapsed - saved_at > 75.0 and page == "": autosave()


func _set_clock() -> void:
	world.hour = state.hour
	if world.get("day") != null: world.day = state.day


func _strike_hour(h: int) -> void:
	match h:
		5:
			cues.play("dawn_drum")
			note("5:00. Curfew is over and the gates are open.")
			state.facts.erase("lantern_pass")
		19:
			cues.play("dawn_drum")
			note("19:00." + (" Curfew: guards stop anybody without a pass." if curfew() else ""))
		22, 0, 2: cues.play("watch_beat")


func _sort_list(list: Array, at: Vector3, framed: bool, focus: Vector3, zoomed: bool, phase: int) -> void:
	for who: Variant in list:
		if not is_instance_valid(who) or who.is_queued_for_deletion(): continue
		var pos: Vector3 = who.global_position
		var away: float = pos.distance_to(at)
		who.away = away
		if not who.visible: continue
		var cx: int = floori(pos.x * INV_CELL) + 32768
		var cz: int = floori(pos.z * INV_CELL) + 32768
		var key: int = (cx << 16) + cz
		var bucket: Variant = _near.get(key)
		if bucket != null:
			(bucket as Array).append(who)
		else:
			var arr: Array = _near_pool.pop_back() if not _near_pool.is_empty() else []
			arr.append(who)
			_near[key] = arr
			_near_active.append(arr)
			_near_cx.append(cx)
			_near_cz.append(cz)
		if framed and pos.distance_squared_to(focus) < 64.0:
			who.person.detail(0)
		elif (phase + who.id) % 10 == 0 or (Mobile.on() and who.person._level == 0 and away > 18.0):
			var mobile := Mobile.on()
			var tight: bool = mobile and Person.far_anim_mult >= 3
			var d0 := (2.8 if tight else 4.5) if mobile else 22.0
			var d1 := (12.0 if tight else 20.0) if mobile else 70.0
			who.person.detail(0 if away < d0 or (zoomed and away < 130.0) else (1 if away < d1 else 2))


func _sort_near() -> void:
	for arr: Array in _near_active:
		arr.clear()
		_near_pool.append(arr)
	_near_active.clear()
	_near_cx.clear()
	_near_cz.clear()
	_near.clear()
	var framed: bool = player.scoped and ford != null and ford.on_ridge()
	var focus: Vector3 = world.place("farm_yard").at if framed else Vector3.ZERO
	var at: Vector3 = player.global_position
	var zoomed: bool = player.scoped or glass_up > 0
	var phase: int = _frame / 3
	_sort_list(watch.guards, at, framed, focus, zoomed, phase)
	_sort_list(crowd.people, at, framed, focus, zoomed, phase)
	_sort_list(court.six, at, framed, focus, zoomed, phase)
	_sort_list(court.folk, at, framed, focus, zoomed, phase)
	if not scenes.stages.is_empty() or not scenes.leaving.is_empty():
		_sort_list(scenes.people(), at, framed, focus, zoomed, phase)
	if not riding.folk.is_empty():
		_sort_list(riding.folk, at, framed, focus, zoomed, phase)


func _weigh() -> void:
	ward = world.district(player.global_position)
	light_on_player = light_at(player.chest())
	disguise.weigh(self)
	if _frame % (9 if _tps_seen <= 35 else 18) == 0: watch.count_eyes()


## What the opening waits for, written down as it happens.
func _teach(dt := 0.1) -> void:
	var p_pos: Vector3 = player.global_position
	var facts: Dictionary = state.facts
	# Entering the city once, hearing unrelated chatter or hiding earlier
	# in a field cannot stand in for either half of the queue lesson.
	if missions.step_of("barrow").get("id", "") == "crowd" and disguise.blended and not player.armed and player.wields == "" and player.velocity.length_squared() < .4 and player.doing == "":
		var at: Variant = gossip.place_of("market_queue")
		if at != null and p_pos.distance_squared_to(at) <= 14.44:
			_blending += dt
			if _blending >= 1.4: facts["market.hidden"] = true
		else: _blending = 0.0
	else: _blending = 0.0
	if player.scoped:
		facts["did.scoped"] = true
		var who: Node3D = view.who_in_sight()
		if who and who.up():
			facts["did.named"] = true
			if who.is_in_group("figures"): facts["seen." + who.row.id] = true
			scenes.looked_at(who)
	if "townsman" in state.clothes: facts["did.coat"] = true
	if state.worn != "field":
		if not player.armed: facts["did.stowed"] = true
		if disguise.blended: facts["did.blended"] = true
		if disguise.offence < 0.1 and not state.know("did.passed"):
			var p_chest: Vector3 = player.chest()
			for g: Node3D in around(p_pos, 7.0):
				if g.is_in_group("watch") and g.up() and clear(g.eye(), p_chest):
					facts["did.passed"] = true
					break
	if p_pos.y < 2.0: facts["did.down"] = true
	if not state.heard.is_empty(): facts["did.listened"] = true
	if state.know("shrine.told"):
		var stone: Dictionary = world.place("roadside_shrine")
		if not stone.is_empty() and stone.at.distance_squared_to(p_pos) < 36.0: facts["shrine.found"] = true


func _learn_places() -> void:
	if player.gone: return
	var found: Dictionary = state.found
	if not found.has(ward):
		found[ward] = true
		ui.enter_ward(ward)
	var at: Vector3 = player.global_position
	if ward == _learn_ward and _learn_at != Vector3.INF and at == _learn_at:
		return
	_learn_ward = ward
	_learn_at = at
	for kind: String in LEARN_KINDS:
		var r: float = 45.0 if (kind == "hide" or kind == "barrel") else 22.0
		var near_idx: PackedInt32Array = marks.near_indices(kind, at, r)
		for idx: int in near_idx:
			var k := "%s %d" % [kind, idx]
			if not found.has(k): found[k] = true
	for m: Dictionary in marks.near("perch", at, 14.0):
		if (m.at as Vector3).distance_squared_to(at) < 196.0:
			var pk := "perch " + str(m.id)
			if not found.has(pk):
				found[pk] = true
				note("Sniping spot found: %s. It is on your map." % m.name)
	for id: String in LEARN_PLACES:
		var pk := "place " + id
		if found.has(pk): continue
		var p: Dictionary = world.place(id)
		if not p.is_empty() and (p.at as Vector3).distance_squared_to(at) < 1225.0: found[pk] = true


# ----------------------------------------------------------- asked for by all

## Metres over the ground there: the streets lie at 0, the country does not.
func over(p: Vector3) -> float:
	return p.y - (_country.height(p.x, p.z) if _country else 0.0)


func ray(a: Vector3, b: Vector3, mask: int) -> Dictionary:
	if _space == null:
		_space = get_world_3d().direct_space_state
	_ray_query.from = a
	_ray_query.to = b
	_ray_query.collision_mask = mask
	return _space.intersect_ray(_ray_query)


func clear(a: Vector3, b: Vector3) -> bool:
	return ray(a, b, 1).is_empty()


## Share of the player that can be seen from a point.
func exposure(from: Vector3) -> float:
	var at: Vector3 = player.global_position
	var much := 0.0
	if clear(from, player.eye()): much += 0.4
	if clear(from, player.chest()): much += 0.4
	if clear(from, at + Vector3(0, 0.3, 0)): much += 0.2
	return much


func light_at(p: Vector3) -> float:
	var light: float = world.light_at(p)
	if world.night < 0.4 or light >= 0.9: return light
	var max_d: float = minf(7.0, (0.9 - light) * 8.0)
	if max_d <= 0.0: return light
	var max_d2: float = max_d * max_d
	for g: Node3D in around(p, max_d):
		if not g.is_in_group("watch") or not g.lantern or not g.lantern.visible: continue
		var d2: float = g.global_position.distance_squared_to(p)
		if d2 >= max_d2: continue
		var carried: float = 0.9 - sqrt(d2) * 0.125
		if carried > light and clear(g.lantern.global_position, p):
			light = carried
			max_d = (0.9 - light) * 8.0
			max_d2 = max_d * max_d
	return light


func around(at: Vector3, reach_: float) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var active_n := _near_active.size()
	if active_n == 0: return out
	var n: int = ceili(reach_ * INV_CELL)
	var cx: int = floori(at.x * INV_CELL) + 32768
	var cz: int = floori(at.z * INV_CELL) + 32768
	# Keep the extra cells: walkers may have moved since the last sort.
	var squared: float = reach_ * reach_
	var span := 2 * n + 1
	if span * span > active_n:
		for i in active_n:
			if absi(_near_cx[i] - cx) > n or absi(_near_cz[i] - cz) > n: continue
			for who: Variant in _near_active[i]:
				if is_instance_valid(who) and not who.is_queued_for_deletion() and who.global_position.distance_squared_to(at) <= squared: out.append(who)
		return out
	for x: int in range(cx - n, cx + n + 1):
		var row_key: int = x << 16
		for z: int in range(cz - n, cz + n + 1):
			var bucket: Variant = _near.get(row_key + z)
			if bucket == null: continue
			for who: Variant in (bucket as Array):
				if is_instance_valid(who) and not who.is_queued_for_deletion() and who.global_position.distance_squared_to(at) <= squared: out.append(who)
	return out


func lamps_near(at: Vector3, radius: float) -> PackedInt32Array:
	if _lamp_grid_world != world:
		_lamp_grid_world = world
		_lamp_grid.clear()
		var lamps: Array = world.lamps
		for i in lamps.size():
			var lat: Vector3 = lamps[i].at
			var key: int = ((floori(lat.x * 0.0625) + 32768) << 16) + (floori(lat.z * 0.0625) + 32768)
			var arr: PackedInt32Array = _lamp_grid.get(key, PackedInt32Array())
			arr.append(i)
			_lamp_grid[key] = arr
	var out := PackedInt32Array()
	var x0: int = floori((at.x - radius) * 0.0625) + 32768
	var x1: int = floori((at.x + radius) * 0.0625) + 32768
	var z0: int = floori((at.z - radius) * 0.0625) + 32768
	var z1: int = floori((at.z + radius) * 0.0625) + 32768
	for cx in range(x0, x1 + 1):
		var row_key: int = cx << 16
		for cz in range(z0, z1 + 1):
			var bucket: Variant = _lamp_grid.get(row_key + cz)
			if bucket == null: continue
			out.append_array(bucket as PackedInt32Array)
	return out


## What something solid is made of.
func stuff_of(hit: Dictionary) -> String:
	if world.has_method("stuff_at"): return world.stuff_at(hit)
	return hit.collider.get_meta("stuff", "brick")


func make_person(role: String, seed_: int) -> Node3D:
	var p: Node3D = Person.create(role, seed_)
	Performers.role_for(p)
	# Recognise the man from the back seat when he turns up downriver.
	if role == "pike" and "--legacy-moves" not in OS.get_cmdline_user_args():
		p.fit_market_actor("p071", "gear_scarf")
	return p


## The live character and his stand-ins share one wardrobe. Keep the cloth
## over the stitches through the first day, including saves made mid-lesson.
func dress_tang(p: Node3D, outfit: String) -> void:
	if sparring or "--legacy-moves" in OS.get_cmdline_user_args():
		p.wear(outfit)
		return
	var m: Dictionary = state.missions
	var wrapped: bool = not m.get("before_field_ride", false) and not missions.done("open_hand") and not state.know("has.rifle") and not missions.done("thunder")
	Squad.on_road(p, outfit, wrapped)


func set_lamp(i: int, lit: bool) -> void:
	world.lamps[i].lit = lit
	if world.has_method("set_lamp"): world.set_lamp(i, lit)


func level() -> Dictionary:
	return Settings.LEVELS[state.difficulty]


func curfew() -> bool:
	return not State.between(state.hour, 5.0, 19.0) and not story.holds(["fate zhao persuaded"])


## Where a place in the story data is. With no name, `off` is a point of the city.
func spot(place: String, off: Variant, snap := true) -> Vector3:
	var at: Vector3
	if off is String:
		for m: Dictionary in marks.of(off):
			if m.get("place", "") == place and at == Vector3.ZERO: at = m.at
		# A house that nobody can enter has a bench on its porch, or a door.
		for other: String in ["seat", "door"]:
			if at == Vector3.ZERO: for m: Dictionary in world.marks(other):
				if m.get("place", "") == place and at == Vector3.ZERO: at = m.at
		if at == Vector3.ZERO: at = world.place(place).at
	elif place == "": at = Vector3(off[0], off[1], off[2])
	else:
		var p: Dictionary = world.place(place)
		assert(not p.is_empty(), "No place called " + place)
		at = p.at + Basis(Vector3.UP, p.yaw) * Vector3(off[0], off[1], off[2])
	# What floats is not on the map of ways: there it is whatever is under him.
	if snap and world.place(place).get("kind", "") in world.site.afloat:
		var deck := ray(at + Vector3(0, 3.0, 0), at - Vector3(0, 2.0, 0), 1)
		return deck.position if deck else at
	if snap: return ways.nearest(at)
	# Something lying there rests on whatever is under it.
	var under := ray(at + Vector3(0, 1.7, 0), at - Vector3(0, 0.6, 0), 1)
	return under.position + Vector3(0, 0.02, 0) if under else at


func home_at() -> Vector3:
	return marks.of("hideout")[state.base].at if state.base >= 0 else Vector3.INF


## Among the Tians, in the yard or in the house.
func at_the_farm() -> bool:
	var yard: Dictionary = world.place("farm_yard")
	return not yard.is_empty() and not state.know("farm.broken") and player.global_position.distance_squared_to(yard.at) < 324.0


func at_home() -> bool:
	return state.base >= 0 and player.global_position.distance_squared_to(home_at()) < 49.0


func note(text: String) -> void:
	if "{" in text:
		for action: String in Controls.ACTIONS:
			if "{" + action + "}" in text:
				text = text.replace("{" + action + "}", Controls.hint(action))
	for n: Dictionary in notices:
		if n.text == text: return
	notices.append({"text": text, "left": 2.4 + text.length() * 0.035})
	if notices.size() > 10: notices.pop_front()


func say(who: Node3D, text: String, carries: float) -> void:
	if who.is_in_group("watch") and who.shouting_shock: carries = 45.0
	if player.gone or who.global_position.distance_squared_to(player.global_position) > carries * carries: return
	for i in range(spoken.size() - 1, -1, -1):
		if spoken[i].who == who: spoken.remove_at(i)
	spoken.append({"who": who, "text": text, "left": 1.4 + text.length() * 0.055})
	if spoken.size() > 3: spoken.pop_front()


# ---------------------------------------------------------------- what is done

## One who has stolen and runs. To stop him is no crime; to kill him is.
static func culprit(who: Variant) -> bool:
	return is_instance_valid(who) and who.has_meta("runs") and not who.is_in_group("watch")


func killed(who: Node3D, push: Vector3, how: String) -> void:
	if ford.visitor(who):
		knocked(who, push)
		return
	if how == "knife": done_with_knife()
	if how != "blast" and how != "fall" and how != "drowned": watch.witnessed(who, true, how)
	var running: bool = who.is_in_group("watch") and who.runner
	legend.killed(who, how)
	who.go_down(true, push)
	scenes.fell(who, true)
	state.tally.killed += 1
	var where: String = world.district(who.global_position)
	if who.is_in_group("watch"):
		state.tally.guards += 1
		if running: note("You stopped him. No alarm.")
	elif who.is_in_group("figures"):
		if court.six.has(who): story.apply(["fate %s dead" % who.row.id])
		story.apply(who.row.get("death", []))
	else: state.shift_trust(where, -2)
	if not who.is_in_group("watch") and not court.six.has(who) and not culprit(who): regard.shame()
	if how == "shot": state.facts["cracked"] = true
	if how == "shot": court.alarm(who.global_position, 45.0)
	crowd.fright(who.global_position, 14.0, false)


func knocked(who: Node3D, push: Vector3) -> void:
	if who.is_in_group("brawlers"):
		if not who.is_in_group("figures") or friendly(who):
			brawls.knocked(who, push)
			return
		# A campaign target keeps the normal witness, capture and story rules.
		brawls.contact(who, false)
		brawls.release(who)
	watch.witnessed(who, false, "hand")
	var running: bool = who.is_in_group("watch") and who.runner
	who.go_down(false, push)
	scenes.fell(who, false)
	if who.is_in_group("figures"): story.apply(who.row.get("knockout", []))
	state.tally.knocked += 1
	if running: note("You stopped him. No alarm.")


## A great one laid down at the hideout is a captive.
func captive(who: Node3D) -> void:
	if not court.six.has(who) or who.life != who.Life.OUT or not at_home(): return
	if not who.row.fates.has("ransomed") or not state.office_held(who.row.id): return
	bodies.hide(bodies.row_of(who))
	state.facts["captive." + who.row.id] = true
	note("%s will cooperate now." % who.title)


func _fated(id: String, how: String) -> void:
	var row: Dictionary = story.noble(id)
	note(row.fates[how].note)
	story.apply(row.fates[how].get("then", []))
	if state.tracked == id: state.tracked = ""
	if how == "dead" and id in ["zhao", "wu"]: watch.raise_city()
	if how == "dead" and id == "zhao": watch.martial()
	cues.play("learnt")
	call_deferred("autosave")


func _deed(line: String) -> void:
	match line:
		"do trade": open("trade")
		"do crossing home": missions.winter.decision("home")
		"do crossing stay": missions.winter.decision("stay")
		"do pass":
			state.facts["lantern_pass"] = true
			note("You have a night pass. It is valid until 5:00.")
		"do boat":
			state.facts["boat.leaving"] = true
			call_deferred("leave")
		"do home": open("hideout")
		"do travel": call_deferred("open", "places")
		"do coats":
			disguise.described.clear()
			disguise.clear_wanted()
		"do evening": ford.evening()
		"do levy_told": _levy_told()
		"do gang_told": note("The village boys are safe.")
		"do court":
			if state.fates.get("zhao", "") == "persuaded": tales.append("court_opens")
			elif state.fates.get("zhao", "") == "dead": tales.append("court_falls")
		"do palace_shout":
			watch.raise("Jade Palace", player.global_position)
			player.want_run = true
		"do aid":
			state.shift_trust(ward, 1)
			state.tally.helped += 1
		_:
			var w := line.split(" ")
			match w[0]:
				"cue": cues.play(w[1])
				"tell": tales.append(w[1])
				"do" when w.size() > 2 and w[1] == "horse": riding.deed(Array(w.slice(2)))
				"do" when w.size() > 2 and w[1] == "care": call_deferred("_care", w[2])
				"do" when w.size() > 2 and w[1] == "drill": fight.practise(w[2], w.size() > 3 and w[3] == "free")
				"do" when w.size() > 2 and w[1] == "blackout":
					var spot_info: Dictionary = world.place(w[2])
					if not spot_info.is_empty():
						var rad := float(w[3]) if w.size() > 3 else 22.0
						for i in world.lamps.size():
							var lamp: Dictionary = world.lamps[i]
							if lamp.lit and lamp.get("kind", "") != "window" and lamp.at.distance_to(spot_info.at) <= rad: set_lamp(i, false)
						for o: Dictionary in watch.oddities.duplicate():
							if o.kind == "lamp" and o.at.distance_to(spot_info.at) <= rad:
								o.erase("undo")
								watch.oddities.erase(o)
						cues.play("lamp_out", spot_info.at)
				"scene": scenes.set_up(w[1])
				"strike": scenes.strike(w[1])
				"with": scenes.walk_with(w[1])
				"lead": scenes.walk_with(w[1], w[2])
				"home": scenes.go_home(w[1])
				"wear":
					state.worn = w[1]
					player.dress(w[1])
				"until": wait_until(w[1].to_float(), true)
				_:
					if line.begins_with("do read "): call_deferred("read_paper", w[2])
					else: push_error("Unknown deed: " + line)


# ----------------------------------------------------------------- the story

func _mission_began(row: Dictionary) -> void:
	acts.mission_began(row)
	# What was taken is wanted back before anything else.
	if row.id == "taken_back" and missions.followed().get("id", "") != row.id:
		state.missions.before = missions.followed().get("id", "")
		missions.follow(row.id)
		state.tracked = ""
	guide.card("begun", row.title, missions.said(row.why))
	guide.cards[-1].side = row.get("side", false)
	guide.cards[-1].mission = row.id
	if acts.final(row.id): guide.cards[-1].act = acts.row(acts.final(row.id)).name
	cues.play("learnt")
	ui.objective()


func _mission_stepped(row: Dictionary, step: Dictionary) -> void:
	if ford: ford.entering(row.id, step.id)
	acts.stepped(row)
	if row.id in ["red_thread","first_horse"]: traces.refresh()
	# A change of objective can carry a scene of its own. Use the same
	# outcome, cast and pursuit checks as a mission's closing film.
	if step.has("milestone") and (not testing or endings_too):
		endings.append_array(cinema.ending(step.milestone))
	if step != row.steps[0]:
		guide.retire(row.id)
		if row.id == missions.followed().get("id", "") and row.id not in ["warm_room","roll_call"]:
			guide.card("step", missions.said(step.text))
	# The guide must see the horse at the meeting place, even if
	# this step began immediately after the stables' last update.
	if riding and step.get("horse", {}).get("bring", false):
		riding.call_deferred("meet",row.id,step.id)
	guide.call_deferred("look")
	ui.objective()


## It ends with a scene, as soon as nobody is after him, and then with what it
## has brought.
func _mission_ended(row: Dictionary) -> void:
	if row.id == "open_hand": player.dress(state.worn)
	if riding: riding.return_cloud_to_stable(false)
	guide.retire(row.id)
	var got := _brought(row.get("then", []))
	if missions.caught.erase(row.id): got = "They caught you on the way out, but the work is done." + ("   ·   " + got if got != "" else "")
	guide.card("done", row.title, got)
	# A "begin" result runs before ended is emitted. Keep its announcement
	# behind the reward, without disturbing older cards or the boss verdict.
	var slot: int = guide.cards.size() - 1
	while slot > 0 and ("begin " + guide.cards[slot - 1].get("mission", "")) in row.get("then", []): slot -= 1
	if slot < guide.cards.size() - 1:
		guide.cards.insert(slot, guide.cards.pop_back())
	if not testing or endings_too:
		endings.append_array(cinema.ending(row.id))
		if not row.get("side", false): endings.append_array(acts.closing())
	if row.id == "taken_back" and missions.doing(state.missions.get("before", "")): missions.follow(state.missions.before)
	cues.play("learnt")
	ui.objective()
	if not telling and tales.is_empty(): call_deferred("autosave")


## What a mission has brought, in words.
func _brought(lines: Array) -> String:
	var out: Array[String] = []
	for l: String in lines:
		var w := l.split(" ")
		match w[0]:
			"give": out.append("+%s %s" % [w[2], "coins" if w[1] == "coin" else story.goods.items.get(w[1], {}).get("name", w[1]).to_lower()])
			"bond":
				if court.who(w[1]): out.append("%s   +%s trust" % [court.who(w[1]).title, w[2]])
			"trust": out.append("%s trusts you %s" % [l.substr(6, l.length() - 6 - w[-1].length()).strip_edges(), "less" if w[-1].begins_with("-") else "more"])
			"fame", "fear": if not "More people talk about the Ghost" in out: out.append("More people talk about the Ghost")
			"paper": out.append(story.papers.get(w[1], {}).get("title", w[1]))
	return "   ·   ".join(out)


func _grew(who: String, by: int) -> void:
	var f: Node3D = court.who(who)
	if f and by < 0: note("%s will remember that." % f.title)
	if regard and regard.loved(who): regard.tick()


## What was done in the farmyard, as the village will tell it.
func _levy_told() -> void:
	if state.know("levy.paid"): scenes.leave("levy", 1.3)
	if state.know("levy.ran"):
		if state.know("levy.jar.down"): tales.append("after_shot")
		elif state.know("levy.captain.dead"): tales.append("after_shot_dead")
	if state.know("levy.captain.dead"): story.apply(["fear 6", "trust Stone Ford 1"])
	elif state.know("levy.spared"): story.apply(["fear 8", "trust Stone Ford 2"])
	elif state.know("levy.clear"): story.apply(["fear 3", "trust Stone Ford 2"])
	# Paid, he left too, and without the grain.
	elif state.know("levy.paid"): story.apply(["trust Stone Ford 1"])
	elif state.know("levy.left"): story.apply(["trust Stone Ford -1", "fact farm.robbed"])


## Answers what the words `near`, `armed`, `scoped`, `alone`, `home`,
## `indoors` and `low` ask.
func _ask(w: PackedStringArray) -> bool:
	var at := player.global_position
	match w[0]:
		"invite": return regard.visits.invitation(w[1])
		"astride": return riding.mounted() and (w.size()==1 or riding.on.title==w[1])
		"in_saddle": return riding.mounted() and riding.on.title == "Cloud"
		"armed": return player.armed
		"scoped": return player.scoped
		"home": return at_home()
		"indoors": return world.indoors(at) if world.has_method("indoors") else false
		"low": return player.low()
		"dark": return light_at(player.chest()) < 0.25
		"blackout":
			if w.size() < 2: return false
			var place: Dictionary = world.place(w[1])
			if place.is_empty(): return false
			var radius := w[2].to_float() if w.size() > 2 else 22.0
			var found := false
			for lamp: Dictionary in world.lamps:
				if lamp.get("kind", "") in ["window", "lamps"]: continue
				if world.has_method("indoors") and world.indoors(lamp.at): continue
				if lamp.at.distance_to(place.at) > radius: continue
				if lamp.lit: return false
				found = true
			return found
		"alone":
			for o: Node3D in around(at, 25.0):
				if o.up(): return false
			return true
	if player.gone: return false
	if w.size() == 4 and w[0] == "near":
		var dx: float = at.x - w[1].to_float()
		var dz: float = at.z - w[2].to_float()
		var r: float = w[3].to_float()
		return dx * dx + dz * dz < r * r
	if w[1] == "evidence":
		var chest: Variant = find({"evidence": true})
		var r: float = w[2].to_float()
		return chest != null and at.distance_squared_to(chest) < r * r
	if w[0] == "vantage": return _overlooks(w[1], w[2])
	if w[0] == "above" or w[0] == "aboard":
		var under: Dictionary = world.place(w[1])
		if under.is_empty(): return false
		if w[0] == "above" and w[1] == "roof_deck_1" and missions.capital and not missions.capital.on_deck(): return false
		if w[0] == "above":
			var dx: float = at.x - under.at.x
			var dz: float = at.z - under.at.z
			var r: float = w[2].to_float()
			return dx * dx + dz * dz < r * r and at.y - under.at.y > 2.4
		var on: Vector3 = Basis(Vector3.UP, under.yaw).inverse() * (at - under.at)
		return absf(on.x) < 1.9 and absf(on.z) < 8.0 and at.y > -0.8 and at.y < 2.6
	# Knocked out and not awake again, on his shoulder, or his captive already.
	if w[0] == "out" or w[0] == "carrying":
		var whom: Node3D = court.who(w[1])
		if whom == null: return false
		return state.know("captive." + w[1]) or player.carrying == whom or w[0] == "out" and whom.life == whom.Life.OUT
	var to: Variant = find({"who": w[1]} if court.who(w[1]) else ({"perch": w[1]} if not perch(w[1]).is_empty() else {"place": w[1]}))
	var r_to: float = w[2].to_float()
	return to != null and at.distance_squared_to(to) < r_to * r_to


func perch(id: String) -> Dictionary:
	for m: Dictionary in marks.of("perch"):
		if m.get("id", "") == id: return m
	return {}


## The middle of the nearest so many people who stand together.
func _company(many: int) -> Variant:
	var best: Variant = null
	var least := INF
	var p_pos: Vector3 = player.global_position
	for who: Node3D in crowd.people:
		if not who.up() or who.walking(): continue
		var count := 0
		var mid := Vector3.ZERO
		for o: Node3D in around(who.global_position, 3.0):
			if o.up() and o.is_in_group("townsfolk") and not o.walking():
				count += 1
				mid += o.global_position
		if count < many: continue
		mid /= float(count)
		var d: float = mid.distance_to(p_pos)
		# Not from one to the next all the time.
		if _last_company != Vector3.INF and mid.distance_squared_to(_last_company) < 16.0: d -= 15.0
		if d < least:
			least = d
			best = mid
	_last_company = best if best != null else Vector3.INF
	return best


## The point a mission's mark means now, or null.
## Is he where one shoots from: on the very spot, or anywhere with a clear line
## to what is meant? A few steps off, a wall may be in the way.
func _overlooks(from: String, whom: String) -> bool:
	var spot_: Dictionary = perch(from)
	if not spot_.is_empty() and player.global_position.distance_squared_to(spot_.at) < 9.0: return true
	var p_eye: Vector3 = player.eye()
	var who: Node3D = court.who(whom)
	if who and who.up() and who.visible:
		var at: Vector3 = who.global_position + Vector3(0, 1.3, 0)
		var d2: float = at.distance_squared_to(p_eye)
		if d2 < 102400.0 and d2 > 625.0 and _open_line(at): return true
	var stage_row: Dictionary = scenes.stages.get(whom, {})
	for w: Variant in stage_row.get("who", {}).values():
		if is_instance_valid(w) and w.up():
			var at: Vector3 = w.global_position + Vector3(0, 1.3, 0)
			var d2: float = at.distance_squared_to(p_eye)
			if d2 < 102400.0 and d2 > 625.0 and _open_line(at): return true
	for t: Variant in stage_row.get("things", {}).values():
		if is_instance_valid(t):
			var at: Vector3 = t.global_position + Vector3(0, 0.3, 0)
			var d2: float = at.distance_squared_to(p_eye)
			if d2 < 102400.0 and d2 > 625.0 and _open_line(at): return true
	return false


func _open_line(at: Vector3) -> bool:
	var hit := ray(player.eye(), at, 1)
	return hit.is_empty() or hit.position.distance_squared_to(at) < 0.36


func find(mark: Dictionary) -> Variant:
	if mark.has("horse"): return riding.mark()
	if mark.has("stable"): return riding.front(mark.stable)
	if mark.has("spot"): return Vector3(mark.spot[0], mark.spot[1], mark.spot[2])
	if mark.has("who"):
		var f: Node3D = court.who(mark.who)
		if f and not f.gone_away and (f.up() or f.life == f.Life.OUT and not bodies.row_of(f).get("hidden", false)): return f.global_position
		if not mark.has("place"): return null
	if mark.has("listen"): return gossip.place_of(mark.listen)
	if mark.has("group"): return _company(3)
	if mark.has("talkers"): return gossip.nearest_talk()
	if mark.has("stop"): return travel.nearest_stop()
	if mark.has("home"): return home_at() if state.base >= 0 else (spot("farm_house", [0.8, 0, -0.2]) if not world.place("farm_house").is_empty() else wake_at().at)
	if mark.has("hideout"):
		for m: Dictionary in marks.of("hideout"): if m.get("place", "") == mark.hideout: return m.at
		return guide._shelter()
	if mark.has("shelter"): return guide._shelter()
	if mark.has("notice"):
		# The nearest of them.
		var best: Variant = null
		var best_d2 := INF
		var p_pos: Vector3 = player.global_position
		for m: Dictionary in marks.of("notice"):
			var d2: float = m.at.distance_squared_to(p_pos)
			if d2 < best_d2:
				best_d2 = d2
				best = m.at
		return best
	if mark.has("evidence"): return state.evidence.get("at")
	if mark.has("perch"): return perch(mark.perch).get("at")
	if mark.has("paper"):
		var at: Vector3 = reach.paper_at(mark.paper)
		return at if at != Vector3.INF else null
	if mark.has("stage"):
		var one: Node3D = scenes.actor("%s.%s" % [mark.stage, mark.get("tag", "")])
		if one and one.up(): return one.global_position
		var mid: Variant = scenes.middle(mark.stage)
		if mid != null or not mark.has("place"): return mid
	if mark.has("place") and not world.place(mark.place).is_empty(): return task_position(mark)
	return null


## The climbing lesson ends at a prop above the street navigation mesh.
## A marker, an interaction and the player reaching for it must all use
## the same physical location, including the height.
func task_position(mark: Dictionary) -> Vector3:
	var on_roof: bool = mark.get("lock",false)
	if on_roof:
		var props: Array = scenes.stages.get("iron_box",{}).get("about",[])
		if not props.is_empty() and is_instance_valid(props[0]): return props[0].global_position
	return spot(mark.place, mark.get("off",[0,0,0]), not on_roof)


## What the missions under way let the hands do here.
func errands(at: Vector3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row: Dictionary in missions.under_way():
		if not missions.here(row.id) or missions.opens_in(row.id) > 0.0: continue
		for u: Dictionary in missions.step_of(row.id).get("use", []):
			var to: Vector3 = task_position(u)
			if u.get("lock", false) and absf(to.y - at.y) > 1.15: continue
			var reach_r: float = float(u.get("reach", 3.0))
			var dx: float = to.x - at.x
			var dz: float = to.z - at.z
			if dx * dx + dz * dz > reach_r * reach_r or absf(to.y - at.y) > 3.0: continue
			if not u.get("lock", false) and at.distance_squared_to(player.global_position) < 4.0 and not reach.can_reach(to, 0.45): continue
			if u.has("when") and not story.holds(u.when): continue
			out.append({"label": u.label, "act": _errand.bind(u, row.id), "at": at + Vector3(0, 0.6, 0), "weight": 0.6})
	if missions.frontier and missions.frontier.missing_coat():
		var spare: Dictionary = missions.frontier.COAT
		var r: float = float(spare.reach)
		if at.distance_squared_to(task_position(spare)) < r * r:
			out.append({"label": spare.label, "act": _errand.bind(spare), "at": at + Vector3.UP * .6, "weight": .6})
	out.append_array(encounters.offers(at))
	out.append_array(travel.offers(at))
	return out


func _errand(u: Dictionary, id := "") -> void:
	if id != "" and (not missions.doing(id) or missions.opens_in(id) > 0.0): return
	if u.get("lock",false):
		doors.work_lock(task_position(u), func() -> void: story.apply(u.do))
		return
	if not u.has("seconds"):
		story.apply(u.do)
		return
	player.armed = false
	player.begin("busy", float(u.seconds), func() -> void:
		if story.holds(u.get("when", [])): story.apply(u.do))
	if u.has("pose"): player.person.pose(u.pose)


## The next thing to be told: a scene that is watched, or words on a page.
func _next_tale() -> void:
	while not cinema.fits(tales[0]):
		tales.pop_front()
		if tales.is_empty():
			scene_over()
			return
	var id: String = tales.pop_front()
	if id == "stay" and state.know("farm.broken"): id = "stay_after"
	if cinema.has(id):
		open("scene")
		cinema.play(id)
		return
	telling = {"id": id, "at": 0}
	open("tale")


## The next line, and after the last back to whatever it broke into.
func turn_tale() -> void:
	telling.at += 1
	ui.page.aged()
	if telling.at < story.tales[telling.id].lines.size(): return
	acts.turned(telling.id)
	var final_page: bool = story.tales[telling.id].get("epilogue", false)
	telling = {}
	if final_page: ui.page.pages.show_epilogue()
	else: scene_over()


## Back to whatever was broken into: more to tell, the talk, or the game.
func scene_over() -> void:
	if not tales.is_empty(): _next_tale()
	elif replaying: to_title()
	elif talking.is_empty(): open("")
	elif _after_tale == SAME: open("talk")
	else:
		page = "talk"
		speak(_after_tale)
	_after_tale = _after_tale if page in ["tale", "scene"] else ""


func read_paper(id: String) -> void:
	story.learn(id)
	cues.play("paper")
	reading = id
	open("read")


## By boat. It takes half an hour, and nobody looks at the water.
func sail(place: String, off: Array) -> void:
	cues.play("splash", player.global_position)
	state.elapsed += 30.0
	state.pass_time(0.5)
	_expire_pass(0.5)
	_set_clock()
	player.velocity = Vector3.ZERO
	player.global_position = ways.nearest(spot(place, off)) + Vector3(0, 0.1, 0)
	court.settle()
	note("Half an hour later.")
	autosave()


func cut_drum(m: Dictionary) -> void:
	player.begin("take", 3.0, func() -> void:
		state.facts["cut." + str(m.at)] = true
		watch.silence(m)
		note("Drum cut. They cannot raise the alarm with it."))


func bribe(g: Node3D) -> void:
	state.give("coin", -3)
	cues.play("coin")
	g.turn_to(g.Mind.RETURN)
	note("He looks the other way.")


func talk(who: Node3D) -> void:
	# He has found whom he looked for.
	if who.is_in_group("figures") and state.tracked == who.row.id and not court.six.has(who): state.tracked = ""
	who.halt()
	who.face(player.global_position)
	who.watch_point(player.eye())
	talk_about(who.talk_id(), who)


func read_board() -> void:
	talk_about("board", null)


func talk_about(id: String, who: Node3D) -> void:
	# People of another place have other things to say.
	if story.talks.has("%s_%s" % [id, state.place]): id = "%s_%s" % [id, state.place]
	var street := id.begins_with("street")
	var t: Dictionary = story.talks[id]
	var fit: Array = t.open.filter(func(node: String) -> bool: return story.holds(t.nodes[node].get("when", [])))
	if fit.is_empty(): return
	if street: state.facts["did.listened"] = true
	var node: String = fit.pick_random() if t.get("any", false) else fit[0]
	# Keep promises, discoveries and difficult news together. Routine
	# favours and courtship can wait until the next conversation.
	var entry: Dictionary = t.nodes[node]
	var focus: bool = entry.get("quiet",false) or entry.get("when",[]).any(func(word: String)->bool: return word.begins_with("doing "))
	talking = {"id": id, "who": who, "name": who.title.capitalize() if who and street else t.name, "story": focus}
	if not focus and who and who.is_in_group("figures") and regard.opening(who.row.id): return
	speak(node)


## Something said that no story has written down, with what can be answered.
func say_own(line: String, own: Array) -> void:
	talking.node = "@"
	talking.say = line
	talking.own = own
	if tales.is_empty(): open("talk")
	else:
		_after_tale = SAME
		_next_tale()


## Goes to a line of the talk. An empty name ends it.
func speak(node: String) -> void:
	if node == "":
		if talking.get("who") and is_instance_valid(talking.who):
			talking.who.watch_point(null)
			talking.who.face(null)
		talking = {}
		if page == "talk": open("")
		return
	talking.node = node
	var n: Dictionary = story.talks[talking.id].nodes[node]
	talking.say = n.say[randi() % n.say.size()] if n.say is Array else n.say
	open("talk")
	story.apply(n.get("do", []))
	if page == "talk" and not tales.is_empty():
		_after_tale = SAME
		_next_tale()


func choices() -> Array:
	if talking.is_empty(): return []
	if talking.get("node", "") == "@": return talking.own
	var talk_row: Dictionary = story.talks.get(talking.get("id", ""), {})
	var node_row: Dictionary = talk_row.get("nodes", {}).get(talking.get("node", ""), {})
	if node_row.is_empty(): return []
	var out: Array = node_row.get("choices", []).filter(func(c: Dictionary) -> bool: return story.holds(c.get("when", [])))
	# Some old dialogue trees also offered a ribbon on the first
	# screen. Keep the named response, but make every gift go through
	# the same Personal menu, including in an older saved story.
	if talking.id in ["su","lan"]:
		out = out.filter(func(c: Dictionary)->bool: return not "take ribbon 1" in c.get("do",[]))
	if talking.id == "mei" and talking.node in ["ask","settle"]:
		out = out.duplicate(true)
		for c: Dictionary in out:
			if "take coin 6" in c.get("do",[]):
				c.say = "Pay his six coins · You’ll have %d left" % (int(state.bag.get("coin",0)) - 6)
	# Whoever would look after him can be asked, on the first page of the talk.
	var who: Variant = talking.get("who")
	if not talking.get("story",false) and who and is_instance_valid(who) and who.is_in_group("figures") and talking.node in story.talks[talking.id].open: return healing.offers(who.row.id) + out.slice(0, -1) + regard.offers(who.row.id) + training.offers(who.row.id) + out.slice(-1)
	return out


func choose(c: Dictionary) -> void:
	if c.has("act"):
		c.act.call()
		return
	story.apply(c.get("do", []))
	if page != "talk": return
	if tales.is_empty(): speak(c.get("to", ""))
	else:
		_after_tale = c.get("to", "")
		_next_tale()


func has_building_supplies() -> bool:
	return state.tier == 0 and state.know("camp.stores")


func check_building_supplies() -> void:
	if not has_building_supplies() or state.know("camp.counted"): return
	state.facts["camp.counted"] = true
	note("Four timber and two salvage. Enough to build a shelter.")


func at_first_build() -> bool:
	return state.tier == 0 and missions.doing("camp") and missions.step_of("camp").id != "build"


func open_hideout(i: int) -> void:
	if at_first_build():
		note("Check Shelter supplies in your bag first." if has_building_supplies() else "Take the materials from the carpenter’s chest at the shrine first.")
		return
	if state.base >= 0 and state.base != i:
		note("You already have a hideout.")
		return
	if watch.hunted():
		note("Not while guards are chasing you.")
		return
	talking = {"site": i}
	open("hideout")


func build() -> bool:
	if state.tier >= 3 or at_first_build(): return false
	if has_building_supplies():
		if not state.know("camp.counted"): return false
		state.facts.erase("camp.stores")
	else:
		var need: Dictionary = story.goods.hideout[state.tier].takes
		for item: String in need:
			if not state.has(item, int(need[item])): return false
		for item: String in need: state.give(item, -int(need[item]))
	state.base = talking.site
	state.tier += 1
	state.facts["camp.%d" % state.tier] = true
	cues.play("build")
	autosave()
	open("")
	if not testing: player.begin("busy", 3.0, func() -> void: note("%s." % ["", "Your shelter is ready. Sleep and craft here", "Your workshop is ready", "Your cellar is ready"][state.tier]))
	if not testing: player.person.pose("hammer")
	return true


## Sleeps or waits. Everyone is then where the new hour has them.
func wait_until(hour: float, asleep: bool, day := 0) -> void:
	var hours: float = state.until(hour)
	if day > 0:
		hours = (day - state.day) * 24.0 + hour - state.hour
		if hours <= 0.0:
			open("")
			return
	elif is_zero_approx(hours): hours = 24.0
	if asleep:
		healing.add(hours * state.full() * 0.25)
		healing.add_energy(hours * 25.0)
		# By morning nobody goes looking for a coat.
		disguise.described.clear()
		disguise.clear_wanted()
		state.tally.nights += 1
	else:
		healing.add(hours * Healing.WAITING)
		state.energy = maxf(5.0, state.energy - hours * 2.5)
	state.elapsed += hours * 60.0
	state.pass_time(hours)
	story.run_late()
	legend.fade(hours)
	hours_gone(hours)
	open("")
	autosave()


## The place after so many hours in which he did nothing to it: the hunt has
## gone home and everybody is where the clock has them.
func hours_gone(hours: float) -> void:
	_expire_pass(hours)
	_set_clock()
	_hour_shown = int(state.hour)
	watch.pass_hours(hours)
	bodies.tick()
	court.settle()
	crowd.fill()
	doors.unpack(doors.rows.map(func(r: Dictionary) -> Array: return [(0.0 if doors._night() else 1.0) if doors._keeps_hours(r) else r.want, false]))
	watch.settle()
	if riding and hours >= 1.0: riding.return_cloud_to_stable(false)


## The clock already shows the arrival time. Was the most recent dawn
## strictly after departure, including on a voyage lasting several days?
func _expire_pass(hours: float) -> void:
	if fposmod(state.hour - 5.0, 24.0) < hours: state.facts.erase("lantern_pass")


func _captured() -> void:
	player.gone = true
	player.scoped = false
	if sparring or ford.can_retry():
		_taken = 1.13
		ui.fall()
		return
	_lost = watch.taken("beaten")
	missions.busted()
	chests.put_down(true)
	player.armed = false
	if player.carrying: reach.put_down()
	_taken = 3.4
	state.tally.taken += 1
	ui.fall()


## Where he is brought: the nearest of the farm, his hideout and his safehouses.
func _nearest_bed(from: Vector3) -> Dictionary:
	var all: Array = [{"at": wake_at().at, "name": "the Tians' farm", "farm": true}]
	if state.base >= 0: all.append({"at": ways.nearest(home_at() + Vector3(1.6, 0, 1.6)) + Vector3(0, 0.05, 0), "name": "your hideout", "farm": false})
	for r: Dictionary in chests.rows:
		if chests.is_stash(r): all.append({"at": _by_the_chest(r.at), "name": "your safehouse in %s" % world.district(r.at), "farm": false})
	if healing.su_closet_open():
		var closet: Variant = healing.su_closet_at()
		if closet != null: all.append({"at": _by_the_chest(closet), "name": "Su Yin's teahouse", "farm": false})
	var best: Dictionary = all[0]
	for b: Dictionary in all: if b.at.distance_to(from) < best.at.distance_to(from): best = b
	return best


## Room to stand next to a chest, on the same floor: it may be up on a tower.
func _by_the_chest(at: Vector3) -> Vector3:
	for i in 8:
		var to := at + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 8.0) * 0.95
		var floor_: Dictionary = ray(to + Vector3(0, 1.2, 0), to - Vector3(0, 0.5, 0), 1)
		if floor_ and floor_.normal.y > 0.8 and clear(at + Vector3(0, 1.0, 0), to + Vector3(0, 1.0, 0)): return floor_.position + Vector3(0, 0.05, 0)
	return ways.nearest(at) + Vector3(0, 0.05, 0)


func _wake_up() -> void:
	var bed: Dictionary = _nearest_bed(player.global_position)
	# At the farm there is somebody who sits up with him.
	var nursed: bool = bed.farm and court.who("lan") != null and court.who("lan").up()
	state.health = state.full() * (1.0 if nursed else 0.7)
	player.doing = ""
	player.hidden = false
	player.velocity = Vector3.ZERO
	player.global_position = bed.at
	player.gone = false
	bolts.clear()
	wait_until(state.hour, false)
	state.energy = 80.0
	disguise.clear_wanted()
	disguise.described.clear()
	watch.forget_all()
	if riding: riding.return_cloud_to_stable(true)
	note("You were beaten and lost %d coins. Somebody carried you to %s." % [_lost.coin, bed.name])
	if nursed: tales.append("nursed")
	if _lost.items:
		note("Your weapons are locked up in %s." % _lost.name)
		state.facts["evidence.held"] = true
	if _lost.get("uniform", false): note("They took the guard's uniform. Take another one off a guard.")


func leave() -> void:
	open("leave")


## The end, by choice. What is said of the city comes from what was done to it.
func finish() -> Array[String]:
	state.facts["tally.clean"] = state.tally.killed == 0
	state.facts["tally.many"] = state.tally.killed >= 10
	var out: Array[String] = []
	var told := {}
	for row: Dictionary in story.epilogue:
		if told.has(row.group) or not story.holds(row.when): continue
		told[row.group] = true
		out.append(row.text)
	return out


# ------------------------------------------------------------- pages and keys

func open_book(leaf: int) -> void:
	ui.book.leaf = leaf
	open("map")


func open(to: String) -> void:
	var was := page
	page = to
	if to == "practice" or was == "practice":
		_performers.prepare_practice(SPAR_PARTS if to == "practice" else [])
	# Cinematics and conversations pause the tick that normally updates
	# the objective. Remove the light before the very first cut.
	if beacon and to != "" and to != "pause": beacon.hide()
	if to != "":
		_reset_combat_time()
		if brawls: brawls.marked = null
	if wheel_up: _wheel(false)
	if to != "":
		_lower_glass()
		fight.lock(false)
		player.scoped = false
		throwing.cancel()
	if DisplayServer.get_name() != "headless" and not testing:
		# A cutscene or load can finish outside a browser user gesture.
		# On Web the first gameplay click below requests pointer lock.
		if to != "": Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif not OS.has_feature("web"): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	ui.show_page(to, was)


## Use the same cut and act card as a new game. Never create a save,
## even if the window is closed while the opening is playing.
func replay_opening() -> void:
	_act_card = 0.0
	new_campaign("marksman", true)


func new_campaign(difficulty: String, preview := false) -> void:
	if not await prepare_packs(Places.first()): return
	title_stage = false
	_spar_pinned.clear()
	replaying = preview
	begin({})
	state.difficulty = difficulty
	state.hour = 7.2
	_set_clock()
	if testing and not preview:
		open("")
		return
	tales.append_array(["storm", "found", "wake", "act_1"])
	missions.begin("warm_room")
	_next_tale()


const MARKET_CENTRE := Vector3(13.15, 0, -1.55)


# Enter from either the title or the command line. Keep practice
# disposable, even when returning from a round through the pause menu.
func practice(which: String, endless := true) -> void:
	title_stage = false
	practice_endless = endless
	_endless = endless
	if not sparring: _previous_saves = Saves.apart
	Saves.apart = "spar_"
	sparring = true
	_weapon_room = which if which in WEAPON_ROOMS else ""
	_finish_drill = which == "finish"
	_duel = which == "duel" or _finish_drill
	_gauntlet = which == "gauntlet"
	_pub = _duel or which in ["brawl", "gauntlet"]
	_pressure = which == "pressure"
	_surround = which == "surround"
	_market_fight()


# Only the one-on-one drill grants free charge. Every partner is a
# live fighter. Wait for him to approach to work on the close finish.
func _prime_finish(partner: Node3D) -> void:
	if not sparring or not _finish_drill: return
	fight.charge = fight.FULL
	fight.flow_at = state.elapsed
	partner.busy = 1.12
	partner._reload = 2.1


func round_left() -> int:
	var left := 2 * _pairs_left
	for g: Node3D in watch.guards + brawls.fighters:
		if is_instance_valid(g) and g.up(): left += 1
	return left


## --spar starts a disposable round with the regular combat controller.
## No scripted attacks, assists or story prerequisites.
func _market_fight(after_fall := false) -> void:
	if sparring: ring = (ring if after_fall else PracticeRing.new(self)) if _endless else null
	begin({})
	state.difficulty = "marksman"
	state.hour = 13.25 if _pressure else 10.15
	_set_clock()
	for g: Node3D in watch.guards.duplicate(): watch.stand_down(g)
	crowd.shut = true
	for who: Node3D in crowd.people.duplicate(): crowd.dismiss(who)
	state.facts["has.vest"] = true
	state.facts["has.knife"] = true
	state.armor = 100.0
	for lesson: Dictionary in lessons.rows: state.facts["lesson." + lesson.id] = true
	for move: Dictionary in fight.moves: state.facts["move." + move.id] = true
	state.give("sword", 2)
	guide.cards.clear()
	state.worn = "townsman"
	if state.worn not in state.clothes: state.clothes.append(state.worn)
	player.dress(state.worn)
	equip("")
	var centre := MARKET_CENTRE
	player.global_position = centre + Vector3.UP * 0.05
	player.yaw = 0.78
	player.pitch = -.277 if settings.of("fight_view") else -.48
	player.person.rotation.y = PI * 0.5
	# Offset the arrivals. The player can rush the group or wait for a counter.
	# Offset X/Z, initial cooldown, delay before running, captain.
	var lineup := [
		[-2.9, -0.65, 0.65, 0.0, false],
		[0.0, 2.35, 3.4, 1.75, false],
		[-7.2, -2.85, 4.0, 1.14, false],
		[-24.6, 0.4, 0.0, 1.15, true],
	]
	_cast_at = 0
	_pairs_left = 0 if ring else (6 if _gauntlet else (5 if _pressure else 0))
	cues.prepare_combat()
	fight._falls.clear()
	fight.form = ""
	fight.landed_form = ""
	if not player.person._flow: player.person.fit_market_actor("lead", "")
	if OS.has_feature("web") and not testing: _warm_practice()
	if _weapon_room != "":
		player.yaw = PI*.5 if _weapon_room=="bolts" else .24
		if _weapon_room=="bolts": player.pitch=-.154
		if _weapon_room == "spear": state.give("spear", 1)
		if _weapon_room not in ["disarm","bolts"]: equip(_weapon_room)
		var gap: float = {"knife":1.40, "sword":1.91, "spear":2.47, "disarm":1.42, "bolts":16.5}[_weapon_room]
		lineup = [[-gap, -.24, 2.31, 1.29, _weapon_room == "disarm"]]
	elif _pub:
		player.yaw = 0.2
		lineup = []
		var group: Array = brawls.party(centre, centre + Vector3.LEFT * 12.0, 1 if _duel else 4)
		var offsets := [Vector3(-1.8, 0, -0.65), Vector3(1.96, 0, -0.2), Vector3(-0.4, 0, -2.95), Vector3(1.3, 0, 2.9)]
		if _finish_drill: offsets[0] = Vector3(-3.2, 0, -.28)
		for i in group.size():
			group[i].person.fit_market_actor(SPAR_PARTS[i], SPAR_HATS[i])
			group[i].jump_to(_market_floor(centre + offsets[i]))
			group[i].rotation.y = atan2(offsets[i].x, offsets[i].z)
		brawls.start(group[0], false)
		if _duel:
			group[0].title = "Practice partner"
			if _finish_drill: _prime_finish(group[0])
		_cast_at = group.size()
	elif _pressure:
		player.yaw = 0.20
		view._left_alone = 0.0
		lineup = [
			[-1.95, -0.45, 0.74, 0.0, false],
			[1.96, 0.25, 0.24, 0.0, false],
			[-0.24, -2.8, 0.5, 0.0, true],
			[-4.3, 1.48, 0.0, 0.42, false],
			[5.1, -1.6, 0.0, 0.6, false],
			[-7.4, -0.8, 0.0, 0.85, true],
		]
	elif _surround:
		# A guard at either shoulder for the opening reversal. A second
		# pair closes from the right as the first exchange ends.
		player.yaw = 0.33
		view._left_alone = 0.0
		lineup = [
			[-1.95, -0.48, 0.65, 0.0, false],
			[1.84, 0.06, 3.4, 1.75, false],
			[0.07, -3.15, 4.0, 1.14, false],
			[-6.4, 0.45, 0.0, 1.15, true],
			[11.0, -0.8, 0.0, 2.0, false],
			[13.1, -1.5, 2.0, 2.55, true],
		]
	for row: Array in lineup:
		var at := centre + Vector3(row[0], 0, row[1])
		_market_guard(at, row[4], row[2], row[3])
	if ring: ring.start()
	_sort_near()
	evict_world_packs()
	open("")
	var mode := "Sixteen fighters" if _gauntlet else ("Market brawl" if _pub else "Market practice")
	if _duel: mode = "Finishing moves" if _finish_drill else "Duel"
	if _weapon_room != "": mode = WEAPON_ROOMS[_weapon_room]
	if _surround: mode = "Surrounded"
	if _pressure: mode = "Palace guards"
	if ring and _gauntlet: mode = "Market gauntlet"
	if after_fall: return
	elif ring: note(mode + "  ·  Endless  ·  %s  Fighting moves" % Controls.hint("help"))
	else: note(mode + "  ·  " + ("Tap Restart" if Controls.touch else ("Press A to restart" if Controls.pad else "Press Enter to restart")))


func _market_floor(nav_point: Vector3) -> Vector3:
	# The navigation surface is above the stones. Set both the root
	# and the planted feet on the visible surface before the entrance.
	var floor_hit:=ray(nav_point+Vector3.UP*.47,nav_point-Vector3.UP*1.029,1)
	return nav_point if floor_hit.is_empty() else floor_hit.position


func _market_guard(at: Vector3, captain: bool, reload_time: float, delay: float) -> void:
	at=_market_floor(at)
	var centre := player.global_position
	var firing:=_weapon_room=="bolts"
	var g: Node3D = watch._enlist({"kind": "post", "at": at, "yaw": PI * 0.5}, at, firing, captain and not firing)
	g.rotation.y = atan2(at.x - centre.x, at.z - centre.z)
	if g.person._me.sex == "m":
		g.person.fit_market_actor(SPAR_PARTS[_cast_at % 4], "gear_helmet_captain" if captain else "gear_helmet")
		g.person._flow.opponent = player.person
		_cast_at += 1
	g.meter = 1.0
	g._know(centre)
	g.turn_to(g.Mind.HUNT)
	g._reload = reload_time
	g.busy = delay


## Reinforce from the ends of the street. A slow round never piles a
## second group on top of the first, and a fast one never waits on a timer.
func _relieve_guards() -> void:
	if player.gone or _pairs_left <= 0: return
	if _gauntlet:
		if brawls.fighters.size() > 2 or state.health <= 1.: return
		var off := Vector3(1., 0., (1. if _pairs_left % 2 else -1.)*.23).normalized()
		var group: Array = brawls.party(MARKET_CENTRE, MARKET_CENTRE + off * 9., 2)
		for i in 2:
			var member: Node3D = group[i]
			var where := MARKET_CENTRE + off * (1. if i else -1.) * (6.4 + .36 * (_pairs_left % 3))
			if where.distance_to(player.global_position) < 4.3: where += off * (4.85 if i else -4.85)
			where = ways.nearest(where)
			var away := where - player.global_position
			member.person.fit_market_actor(SPAR_PARTS[_cast_at % 4], SPAR_HATS[(_cast_at + _pairs_left) % 4])
			member.jump_to(_market_floor(where))
			member.rotation.y = atan2(away.x, away.z)
			brawls._join(member)
			if _pairs_left == 1: member.grit = 258.
			_cast_at += 1
		_pairs_left -= 1
		return
	var standing := 0
	for g: Node3D in watch.guards:
		if g.up(): standing += 1
		if standing > 4: return
	for sign_: int in [-1, 1]:
		var at := MARKET_CENTRE + Vector3(sign_ * 11.0, 0, sign_ * (0.9 if _pairs_left % 2 else -0.85))
		if at.distance_to(player.global_position) < 7.0: at.x += sign_ * 11.0
		_market_guard(at, sign_ == (1 if _pairs_left % 2 else -1), 0.0, 0.0)
	_pairs_left -= 1


func _warm_practice() -> void:
	if not _spar_pinned.is_empty(): return
	var Stock := preload("res://people/stock.gd")
	var Tailor := preload("res://people/v25/tailor.gd")
	var Headwear := preload("res://people/v25/headwear.gd")
	var Cast32 := preload("res://people/v32/cast.gd")
	var BlendBake := preload("res://people/blend_bake.gd")
	var work := Stock.mesh("dress_labour") as ArrayMesh
	for style: String in ["labour", "padded", "towns"]:
		Tailor.cloth(style, Stock.mesh("dress_" + style) as ArrayMesh, work)
	for hat: String in SPAR_HATS + ["gear_helmet", "gear_helmet_captain"]:
		Headwear.mesh_for(hat, Stock.mesh(hat) as ArrayMesh)
	var head_local := Transform3D()
	if player and player.person and player.person._flow:
		var skin: Skin = player.person._flow.body.skin
		var head_id: int = player.person._id.Head
		for i in skin.get_bind_count():
			if skin.get_bind_bone(i) == head_id:
				head_local = skin.get_bind_pose(i)
				break
	if player and player.person:
		if player.person._v25_body: _spar_pinned.append(BlendBake.merge_surfaces(player.person._v25_body, false))
		if player.person._v25_head: _spar_pinned.append(BlendBake.merge_surfaces(player.person._v25_head, true))
	for part_id: String in SPAR_PARTS:
		var own: Array = Cast32.own(part_id)
		var body_mesh: ArrayMesh
		var face_mesh: ArrayMesh
		if own.is_empty():
			var sid: String = Cast32.STAND_INS.get(part_id, part_id)
			body_mesh = load("res://people/v25/" + sid + "_body.res")
			face_mesh = load("res://people/v25/" + sid + "_face.res")
		else:
			body_mesh = own[0]
			face_mesh = own[1]
		if body_mesh:
			_spar_pinned.append(body_mesh)
			_spar_pinned.append(BlendBake.merge_surfaces(body_mesh, false))
		if face_mesh:
			_spar_pinned.append(face_mesh)
			_spar_pinned.append(BlendBake.merge_surfaces(face_mesh, true))
			if head_local != Transform3D():
				var actor: String = body_mesh.get_meta("actor", part_id) if body_mesh else part_id
				Headwear.nape(face_mesh, head_local, Cast32.HAIR.get(actor, []), true)


func to_title() -> void:
	replaying = false
	_spar_pinned.clear()
	if sparring:
		sparring = false
		ring = null
		_endless = false
		_surround = false
		_pressure = false
		_pub = false
		_gauntlet = false
		_pairs_left = 0
		_duel = false
		_finish_drill = false
		_weapon_room = ""
		Saves.apart = _previous_saves
	if not testing and world.site.id != Places.first():
		if not await prepare_packs(Places.first()): return
		travel.trip = {"from": "", "to": Places.first(), "hours": 0.0, "done": 0.0}
		open("journey")
		for i in 3: await get_tree().process_frame
		await raise_world(Places.first(), func(much: float, _next: float) -> void: travel.trip.done = much)
		travel.trip = {}
	title_stage = not testing
	begin({})
	evict_world_packs()
	player.gone = true
	open("title")


func _unhandled_input(e: InputEvent) -> void:
	if _closing or downloading: return
	Controls.notice(e)
	if page != "" and ui.page.visible and ui.page.catching != "":
		ui.input(e)
		return
	if OS.has_feature("web") and page == "" and e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if e.is_action_pressed("fullscreen") and page == "" and not OS.has_feature("web"):
		settings.change("fullscreen", not settings.of("fullscreen"))
		settings.apply(get_viewport(), null)
		return
	if page != "":
		ui.input(e)
		return
	if sparring and ((e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER, KEY_KP_ENTER]) or (player.gone and e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A)):
		_market_fight()
		return
	if e is InputEventMouseMotion and wheel_up:
		wheel_at = (wheel_at + e.relative).limit_length(120.0)
		return
	if e is InputEventMouseMotion:
		view.turn(e.relative * 0.0021)
		return
	if sparring:
		if e.is_action_pressed("pause"): open("pause")
		elif not player.gone:
			if e.is_action_pressed("help"): open("forms")
			elif e.is_action_pressed("bag"): open("bag")
			elif e.is_action_pressed("manual"): open_book(5)
			else: _play_key(e)
		return
	if player.gone: return
	if training.on():
		training.input(e)
		return
	if e.is_action_pressed("pause"): ui.resume_hub()
	elif e.is_action_pressed("map"): open_book(0)
	elif e.is_action_pressed("missions"): open_book(1)
	elif e.is_action_pressed("manual"): open_book(5)
	elif e.is_action_pressed("bag"):
		lessons.did("bag")
		open("bag")
	elif e.is_action_pressed("help"):
		lessons.did("help")
		open("controls")
	elif e.is_action_pressed("craft"):
		lessons.did("craft")
		open("craft")
	elif e.is_action_pressed("wait"):
		lessons.did("wait")
		if watch.hunted() and watch.cooling() < watch.HIDDEN: note("Not while guards are chasing you. Get out of sight and hide first.")
		else: open("wait")
	elif e.is_action_pressed("save"):
		if save("1"): note("Saved in the first slot.")
	else: _play_key(e)


func _play_key(e: InputEvent) -> void:
	if yard.refuses(e) or bolts.lesson.input(e) or ford.refuses(e): return
	if missions.capital and missions.capital.refuses(e): return
	var p := player
	for action: String in TAUGHT: if e.is_action_pressed(action): lessons.did(action)
	if e.is_action_released("counter"): brawls.marked = null
	if e.is_action_pressed("wheel") and not p.scoped:
		brawls.marked = null
		_wheel(true)
	elif e.is_action_released("wheel"): _wheel(false)
	if wheel_up:
		var by := 1 if e.is_action_pressed("zoom_out") else (-1 if e.is_action_pressed("zoom_in") else 0)
		var part := wheel_choice()
		if by != 0 and part >= 0:
			_wheel_pick[part] = int(_wheel_pick.get(part, maxi(0, RACK[part].filter(has_hand).find(wheel_item(part))))) + by
			cues.play("focus")
		return
	if riding.key(e): return
	if not p.scoped: for i in RACK.size(): if e.is_action_pressed("slot%d" % (i + 1)): _from_rack(i)
	# LT shares the two actions. Only the melee context takes it away from aim.
	if e.is_action_pressed("counter") and _melee_guard() and brawls.select(): return
	if e.is_action_pressed("counter") and _melee_guard() and (not e.is_action("aim") or fight.in_exchange()):
		_guard_down()
	elif e.is_action_pressed("aim"): _aim_down()
	elif e.is_action_released("aim"): _aim_up()
	elif e.is_action_released("counter"): fight.lock(false)
	if (e.is_action_pressed("fire") or e.is_action_pressed("reload")) and brawls.challenge(e.is_action_pressed("reload")): return
	if e.is_action_pressed("fire"): _strike()
	elif e.is_action_released("fire"):
		rifle.let_go()
		if throwing.aiming: throwing.release()
	elif e.is_action_pressed("scope"): _scope_step()
	elif e.is_action_pressed("heal"): heal()
	elif e.is_action_pressed("draw"):
		draw_rifle(not p.armed)
		if not rifle.choose(): note("You have no gun yet.")
	elif e.is_action_pressed("swap") and not p.scoped and riding.on == null: rifle.swap()
	elif e.is_action_pressed("reload"):
		if p.armed: rifle.reload()
		elif p.wields == "crossbow": bow.wind()
		elif not p.scoped and not reach.grab.on() and not throwing.held:
			_hands_free()
			fight.strike(true)
	elif e.is_action_pressed("jump"): p.jump()
	elif e.is_action_pressed("crouch") and not settings.of("hold_crouch"): p.crouch(not p.crouched)
	elif e.is_action_pressed("takedown"): _grapple()
	elif e.is_action_released("takedown"): fight.release_grab()
	elif e.is_action_pressed("glass"):
		lessons.did("glass")
		_raise_glass()
	elif e.is_action_pressed("goggles"):
		if state.know("has.goggles"): goggles.on = not goggles.on
		else: note("You do not have your night vision goggles yet.")
	elif e.is_action_pressed("kill") and not p.scoped:
		_knife()
	elif e.is_action_pressed("dress"): open("clothes")
	elif not p.scoped and (e.is_action_pressed("zoom_in") or e.is_action_pressed("zoom_out")): _next_weapon(1 if e.is_action_pressed("zoom_out") else -1)
	elif e.is_action_pressed("zero_up"): rifle.turn_dial(1)
	elif e.is_action_pressed("zero_down"): rifle.turn_dial(-1)
	elif p.scoped and e.is_action_pressed("zoom_in"): rifle.zoom(1)
	elif p.scoped and e.is_action_pressed("zoom_out"): rifle.zoom(-1)
	elif e.is_action_pressed("throw") and p.knife: bow.throw_knife()
	elif e.is_action_pressed("throw") and not p.scoped: throwing.begin()
	elif e.is_action_released("throw"): throwing.release()
	elif e.is_action_pressed("use") and not p.scoped:
		if fight.snatch.recovering() or fight.snatch.take(fight) or fight.end_it(): return
		# Where holding the key means something else, it waits to see which.
		if reach.use.has("hold"): _using = {"tap": reach.use.act, "long": reach.use.hold[1], "time": 0.0}
		elif not reach.use.is_empty(): _use(reach.use.act)
	elif e.is_action_released("use") and not _using.is_empty(): _use(_using.tap)


## Uses one thing that a finger points at. What refuses the key refuses this too,
## but a finisher that waits for the key does not come instead.
func use_this(act: Callable) -> void:
	if page != "" or player.gone or wheel_up or glass_up > 0 or sparring or training.on(): return
	var e := InputEventAction.new()
	e.action = "use"
	e.pressed = true
	if yard.refuses(e) or bolts.lesson.input(e) or ford.refuses(e): return
	if missions.capital and missions.capital.refuses(e): return
	lessons.did("use")
	_use(act)


func _use(act: Callable) -> void:
	_using = {}
	act.call()
	reach.look()


func _keep_using(dt: float) -> void:
	if _using.is_empty(): return
	_using.time += dt
	if player.gone or (not player.able() and player.doing != "hide") or page != "": _using = {}
	elif _using.time >= reach.HOLD: _use(_using.long)


## Whoever has a body on his shoulder and wants to fight lets it fall first.
func _hands_free() -> void:
	if player.carrying: reach.put_down()
	chests.put_down(true)


# --------------------------------------------------- what the hands hold

## What is in the hands now: "", a gun, or something to throw.
func in_hand() -> String:
	if player.armed: return rifle.which
	if player.wields != "": return player.wields
	return throwing.kind if throwing.held else ""


## A gun remains in the city that took it. Pistol ammunition uses "pistol"
## in a chest, while the pistol itself is filed as "sidearm".
func evidence_city(id := "") -> String:
	var item: String = CampaignWatch.GUN_IN_CHEST.get(id, id)
	if not state.evidence.is_empty() and (id == "" or state.evidence.items.has(item)): return state.place
	for city: String in state.elsewhere:
		var chest: Dictionary = state.elsewhere[city].get("evidence", {})
		if not chest.is_empty() and (id == "" or chest.items.has(item)): return city
	return ""


func _route_evidence() -> void:
	var city := evidence_city()
	var previous: String = state.missions.get("evidence_city", "")
	if city != "":
		state.facts["evidence.held"] = true
		if previous != "" and previous != city and missions.doing("taken_back"):
			state.missions.at.taken_back = 0
		state.missions.evidence_city = city
	elif not missions.doing("taken_back"):
		state.missions.erase("evidence_city")
		return
	# The final escape still belongs to the city whose chest was just opened.
	missions.row("taken_back").land = state.missions.get("evidence_city", state.place)


func has_hand(id: String) -> bool:
	if id == "": return true
	if id == "knife": return state.know("has.knife") and not bow.knife_out
	return rifle.have(id) if id in ["rifle", "pistol"] else state.has(id)


func equip(id: String) -> void:
	if id in ["crossbow", "spear", "sword"] and not missions.needs_lesson(id).is_empty():
		note(missions.needs_lesson(id))
		return
	if not riding.handy(id): return
	if id != "": chests.put_down(true)
	if not has_hand(id):
		var city := evidence_city(id)
		if city != "": note("Locked up in %s. Get it back from the evidence chest there." % (state.evidence.name if city == state.place else Places.row(city).name))
		else: note({"rifle": "You do not have the rifle yet.", "pistol": "You do not have a pistol yet.", "knife": "You do not have your knife." if state.know("has.knife") else "You do not have your knife yet."}.get(id, "You have none left."))
		return
	if id == "knife" and in_hand() != "knife": _before_knife = in_hand()
	throwing.held = false
	if not id in ["knife", "sword", "spear", "crossbow"]: player.wields = ""
	if id in ["rifle", "pistol"]:
		if rifle.which != id: rifle.swap()
		if not player.armed: draw_rifle(true)
		return
	if player.armed: draw_rifle(false)
	if id in ["knife", "sword", "spear", "crossbow"]:
		player.wields = id
		cues.play("sword_draw" if id != "crossbow" else "cloth", player.eye(), 8.0 if id == "sword" else 14.0)
		if id == "crossbow": bow.wind()
	elif id != "":
		throwing.choose(throwing.KINDS.find(id))
		throwing.held = true


func _next_weapon(way: int) -> void:
	var mine: Array = HANDS.filter(has_hand)
	equip(mine[posmod(mine.find(in_hand()) + way, mine.size())])


func _wheel(on: bool) -> void:
	if on == wheel_up or (on and (player.gone or player.carrying or player.holding)): return
	wheel_up = on
	_reset_combat_time()
	if not testing: Engine.time_scale = 0.2 if on else 1.0
	if on:
		_wheel_pick.clear()
		wheel_at = Vector2.ZERO
		throwing.cancel()
		return
	var i := wheel_choice()
	if i >= 0:
		var id := wheel_item(i)
		if id != in_hand(): equip(id)


## What a part of the wheel offers: what was chosen with the mouse wheel, or
## the first of its kind that he has.
func rack_first(i: int, mine: Array) -> int:
	var preferred: String = settings.of("quick").get(i, "")
	return maxi(0, mine.find(preferred))


func wheel_item(i: int) -> String:
	var kind: Array = RACK[i]
	var mine: Array = kind.filter(has_hand)
	if mine.is_empty(): return kind[0]
	return mine[posmod(int(_wheel_pick.get(i, mine.find(in_hand()) if in_hand() in mine else rack_first(i, mine))), mine.size())]


func _from_rack(i: int) -> void:
	var mine: Array = RACK[i].filter(has_hand)
	equip(RACK[i][0] if mine.is_empty() else mine[(mine.find(in_hand()) + 1) % mine.size() if in_hand() in mine else rack_first(i, mine)])


## Which part of the wheel the hand points at, or -1 while it has not moved.
func wheel_choice() -> int:
	if wheel_at.length() < 26.0: return -1
	return posmod(roundi((wheel_at.angle() + PI * 0.5) / (TAU / RACK.size())), RACK.size())


func _melee_guard() -> bool:
	return not player.armed and player.wields != "crossbow" and not throwing.held and fight.able()


func _guard_down() -> void:
	# An analog trigger produces more events as it travels. Only the first
	# can parry. Outside a fight a keyboard press never draws a weapon.
	if fight.locked: return
	if fight.counter():
		fight.locked = true
		lessons.did("counter")
	else: fight.lock(true)
	if fight.locked: lessons.did("guarded")


## Holding aims for as long as it is held. A quick press keeps the aim until
## the next one, for whoever plays on a trackpad.
func _aim_down() -> void:
	_aimed_at = Time.get_ticks_msec() / 1000.0
	if throwing.aiming:
		throwing.cancel()
		return
	if player.scoped:
		player.scoped = false
		_aimed_at = -9.0
	elif player.wields == "crossbow":
		if player.drawn:
			bow.raise(false)
			_aimed_at = -9.0
		else: bow.raise(true)
	elif not player.armed:
		# With the hands free it is for whoever there is to fight, and else for the gun.
		fight.lock(true)
		if fight.locked: lessons.did("guarded")
		elif player.wields == "": _raise_rifle()
	else: _raise_rifle()


func _aim_up() -> void:
	if player.wields == "crossbow":
		if Time.get_ticks_msec() / 1000.0 - _aimed_at > TAP: bow.raise(false)
		return
	if fight.locked:
		fight.lock(false)
		return
	if settings.of("hold_aim") and Time.get_ticks_msec() / 1000.0 - _aimed_at > TAP: player.scoped = false


## One key for the scope: up to the eye, closer, closer still, and down.
func _scope_step() -> void:
	if player.wields == "crossbow":
		bow.look_closer()
		return
	if not player.scoped:
		if glass_up > 0: _lower_glass()
		if rifle.have("rifle") and rifle.which != "rifle" and not player.armed: rifle.swap()
		_raise_rifle()
		if player.scoped: rifle.zoom_to(0)
		return
	if not rifle.zoom_on(): player.scoped = false


func _strike() -> void:
	_hands_free()
	if player.armed: rifle.pull()
	elif player.wields == "crossbow": bow.loose()
	elif throwing.held: throwing.begin()
	elif reach.grab.on(): reach.grab.finish(false)
	elif reach.grip.has("who") and reach.grip.how == "ladder": reach.take(blade())
	# A blow is a blow and never anything else, whoever stands there and however.
	else: fight.strike()


## What is in the hands says whether he dies.
func blade() -> bool:
	return player.wields in ["knife", "sword", "spear"]


## Takes hold of somebody: always, if he does not know it, and with luck if he
## does. With somebody in his arms it throws him.
func _grapple() -> void:
	_hands_free()
	if reach.grab.on(): reach.grab.shove()
	elif fight.chain_grab(): return
	elif not brawls.fighters.is_empty(): return
	elif reach.grip.has("who"):
		if reach.grip.how in ["hay", "ledge"]: reach.take(blade())
		else: reach.seize()
	elif reach.next: reach.take(blade())
	else:
		var whom: Node3D = fight.pick(2.4)
		if whom and whom.is_in_group("watch"): reach.grab.reach_for(whom)


## Q: a cut with the knife, out of whatever he does. With somebody in his arms
## it kills him.
func _knife() -> void:
	# With somebody in his arms it is what the knife is for.
	if reach.grab.on():
		reach.grab.finish(true)
		return
	if not has_hand("knife"):
		note("Your knife is locked up in %s." % state.evidence.name if watch.seized("knife") else "You do not have your knife.")
		return
	# During a live melee the free hand can draw the short blade.
	# A buffered cut must not detach the weapon mid-swing.
	var keep:bool = player.person._flow != null and player.wields in ["sword","spear"] and (fight.on() or fight.busy() or fight.in_exchange())
	if not keep and (player.armed or player.wields in ["sword", "spear", "crossbow"] or throwing.held): equip("")
	fight.slash()


## After a kill the knife goes back by itself, and what was in the hands before
## comes out again, once nobody is near who would need another.
func done_with_knife() -> void:
	if player.wields == "knife": _put_away_at = 1.1


func _put_away(dt: float) -> void:
	if _put_away_at < 0.0: return
	if player.wields != "knife" or player.gone: _put_away_at = -1.0
	elif fight.hot() or reach.next or player.doing != "" or player.holding: _put_away_at = 1.1
	else:
		_put_away_at -= dt
		if _put_away_at < 0.0: equip(_before_knife if _before_knife != "knife" and has_hand(_before_knife) else "")


func heal() -> void:
	if healing.at_patient(): healing.tend()
	else: healing.use()


## Nobody lifts a hand against these, whatever is pressed.
func friendly(who: Node3D) -> bool:
	return who != null and is_instance_valid(who) and who.is_in_group("figures") and court.folk.has(who) and not who.row.id in FOES


func _care(id: String) -> void:
	healing.care(id)


# ------------------------------------------------------------- how it feels

## Enter only while the indicated defence works. With the ramp, a 600 ms
## counter lasts about one second and a 340 ms dodge about 850 ms.
## A hit freeze is allowed to slow the fight further, never to speed it up.
func _reaction_time(real_dt: float) -> void:
	if wheel_up: return
	var target := 1.0
	if not testing and page == "" and settings.of("slow"):
		if is_instance_valid(fight.cue): target = 0.38 if fight.cue.red else 0.58
		if fight.snatch.ready(fight): target = minf(target, .46)
		elif fight.aiming_throw():
			# Only while holding F. A tap keeps the quick double-tap throw.
			target = minf(target, .38 if yard.live() else .55)
		if bolts.can_slip():
			# A close release has much less flight time. Settle into
			# its read quickly enough for the player to see the cue.
			target=minf(target,clampf(float(bolts.cue.first)/.88,.096,.315))
			if bolts.eta<.171:_reaction_speed=minf(_reaction_speed,target+.035)
		# Ease into the last extension. The start stays quick, so that
		# E still answers the button even at the far edge of a lunge.
		target = minf(target, lerpf(1.0, .39, fight.finishing_beat()))
	if target == _reaction_speed: return
	var speed := 8.0 if target < _reaction_speed else 5.0
	_reaction_speed = move_toward(_reaction_speed, target, speed * real_dt)
	Engine.time_scale = minf(_reaction_speed, _impact_speed)


func _impact_time(speed: float) -> void:
	_impact_speed = speed
	Engine.time_scale = minf(_reaction_speed, _impact_speed)


func _reset_combat_time() -> void:
	_impact_age = -1.0
	_reaction_speed = 1.0
	_impact_time(1.0)
	if is_instance_valid(fight): fight.cue = null
	if is_instance_valid(view): view.reset_beat()


## A short compression at contact, then let the recoil play before the
## next step. Finishers and the last knockout get a longer beat.
func hit_pulse(weight: float, last := false) -> void:
	if testing or wheel_up or page != "" or not settings.of("slow"): return
	var power := smoothstep(0.65, 2.1, weight)
	# Impacts on a crowd share a single accent. Don't restart the hold.
	if _impact_age >= 0.0 and not last and _rate <= lerpf(0.70, 0.27, power): return
	_hold = 0.062 if last else lerpf(0.025, 0.057, power)
	_rate = 0.26 if last else lerpf(0.70, 0.27, power)
	_linger = 0.115 if last else 0.042 * power
	_release = 0.31 if last else lerpf(0.076, 0.173, power)
	_impact_age = 0.0
	_impact_time(lerpf(0.17, 0.045, power))


func _advance_impact(real_dt: float) -> void:
	_impact_age += real_dt
	if _impact_age < _hold: return
	var t := _impact_age - _hold - _linger
	if t >= _release:
		_impact_age = -1.0
		_impact_time(1.0)
	elif t <= 0.0:
		_impact_time(_rate)
	else:
		_impact_time(lerpf(_rate, 1.0, smoothstep(0.0, _release, t)))


# Story and missions hold each other. Release the last round on quit
# as well as on restart, including when booting straight into practice.
func _unlink_story() -> void:
	if story:
		story.missions = null
		story.legend = null
		story.ask = Callable()


func _exit_tree() -> void:
	_reset_combat_time()
	_unlink_story()


## Hard stops for falls, grabs, and the player's own hit reaction.
func stop_short(seconds: float) -> void:
	if testing or wheel_up or Engine.time_scale < 0.9: return
	_hold = seconds
	_linger = 0.0
	_release = 0.0
	_rate = 0.04
	_impact_age = 0.0
	_impact_time(_rate)


func hold_breath(last: bool) -> void:
	if last: hit_pulse(2.1, true)


# ------------------------------------------------------------------- looting

## Searching somebody who is down takes everything that he has.
func loot(who: Node3D) -> void:
	reach.at_it(who.global_position, 0.6, "search", 1.1, "frisk", func() -> void:
		if not is_instance_valid(who): return
		# All of it, in one go. What it was stands on the screen.
		looting = who
		take_spoils()
		looting = null)
	cues.play("pick")


func drop_weapon(id: String) -> void:
	if id not in ["sword", "spear", "crossbow"] or not state.has(id): return
	if player.wields == id: equip("")
	state.give(id, -1)
	if id == "crossbow" and not state.has("crossbow"): state.wound = false
	cues.play("cloth")
	note("Dropped %s." % story.goods.items[id].name.to_lower())


## One thing, or with "" all of it.
func take_spoils(item := "") -> void:
	if looting == null or not is_instance_valid(looting): return
	var all: Dictionary = Spoils.of(looting)
	var got: Array = []
	var arms: Array = []
	for i: String in ([item] if item != "" else all.keys()):
		if i in ["sword", "spear", "crossbow"] and not missions.needs_lesson(i).is_empty():
			all.erase(i)
			continue
		if i in ["sword", "spear", "crossbow"] and not state.has(i): arms.append("%s: press %s." % [Spoils.title(i, story.goods), Controls.hint("slot6" if i == "crossbow" else "slot5")])
		got.append(Spoils.title(i, story.goods) + (" x%d" % all[i] if int(all[i]) > 1 else ""))
		Spoils.take(looting, i, self)
	cues.play("coin" if item == "coin" else "pick")
	if not got.is_empty(): note("Took: " + ", ".join(got) + "." + ("  " + "  ".join(arms) if arms else ""))
	if all.is_empty():
		var r: Dictionary = bodies.row_of(looting)
		if not r.is_empty(): r.stripped = true


# --------------------------------------------------------------- binoculars

func _raise_glass() -> void:
	if glass_up == GLASS.size(): _lower_glass()
	elif not state.know("has.glass"): note("You do not have your binoculars yet.")
	elif glass_up > 0 or (player.doing == "" and not player.carrying and not player.holding):
		if player.armed: draw_rifle(false)
		player.scoped = false
		glass_up += 1
		cues.play("focus")


func _lower_glass() -> void:
	glass_up = 0
	_marked_who = null


## Whoever stands in the middle of the glass for a moment is marked: he shows
## on the map and through walls until he is down.
func _look_through(dt: float) -> void:
	if not marked.is_empty():
		for who: Variant in marked:
			if not is_instance_valid(who) or not who.up(): _drop_marked.append(who)
		if not _drop_marked.is_empty():
			for who: Variant in _drop_marked: marked.erase(who)
			_drop_marked.clear()
	if glass_up == 0: return
	if player.armed or player.doing != "" or player.gone or player.running:
		_lower_glass()
		return
	var best: Node3D
	var least := deg_to_rad(0.9)
	var v_pos: Vector3 = view.global_position
	var v_fwd: Vector3 = -view.global_basis.z
	for list_idx: int in 2:
		var list: Array = watch.guards if list_idx == 0 else court.six
		for g: Node3D in list:
			if not g.up() or not g.visible or marked.has(g) or (list_idx == 1 and g.is_in_group("figures") and state.know("seen." + g.row.id)): continue
			var g_pos: Vector3 = g.global_position
			var to: Vector3 = g_pos + Vector3(0, 1.1, 0) - v_pos
			var d2: float = to.length_squared()
			if d2 > 176400.0: continue
			var off: float = v_fwd.angle_to(to)
			if off < maxf(least, 0.9 / sqrt(d2)) and clear(v_pos, g_pos + Vector3(0, 1.4, 0)):
				best = g
				least = off
	if best == null or best != _marked_who: _marking = 0.0
	_marked_who = best
	if best == null: return
	_marking += dt
	if _marking >= MARKING:
		if not best.is_in_group("figures"): marked[best] = true
		scenes.looked_at(best)
		_marking = 0.0
		cues.play("learnt", null, 6.0)


func draw_rifle(on: bool) -> void:
	if on: chests.put_down(true)
	if on and (not player.able() or player.carrying or player.holding): return
	# In the saddle there is one hand for it.
	if on and riding.on: if rifle.have("pistol"): rifle._take("pistol")
	elif rifle.have("rifle"):
		riding.handy("rifle")
		return
	if on and not rifle.choose():
		if not state.evidence.is_empty(): note("Your weapons are locked up in %s." % state.evidence.name)
		return
	player.armed = on
	player.scoped = false
	throwing.cancel()
	throwing.held = false
	if on: player.wields = ""
	cues.play("draw_rifle" if rifle.which == "rifle" else "cloth", player.eye())
	watch.noise(player.global_position, 2.5, "draw")


func _raise_rifle() -> void:
	if rifle.gun.doing == "reload" or not player.able() or player.carrying: return
	if not player.armed: draw_rifle(true)
	player.scoped = player.armed


func change_clothes(to: String) -> void:
	open("")
	if to == state.worn: return
	var lesson: String = missions.needs_lesson(to)
	if not lesson.is_empty():
		note(lesson)
		return
	if player.carrying or player.holding or player.laden():
		note("Free your hands before changing clothes.")
		return
	var covered: bool = player.doing == "hide"
	if not covered and player.doing != "":
		note("Dismount to change clothes." if riding.mounted() else "Finish what you’re doing before changing clothes.")
		return
	player.armed = false
	cues.play("cloth", player.global_position)
	if covered: ui.hud.tell("Changing clothes. Stay in cover.", false)
	player.begin("hide" if covered else "dress", 2.6, func() -> void:
		var was: String = state.worn
		state.worn = to
		player.dress(to)
		if covered:
			player.person.visible = false
			note("Changed into %s." % story.goods.clothes[to].name.to_lower())
		# Changing where a watcher can see is no change at all.
		for g: Node3D in ([] if covered else watch.watchers):
			if g.up() and g.away < 40.0 and clear(g.eye(), player.chest()):
				disguise.describe(to, state.elapsed)
				note("Somebody watched you change.")
				break
		state.facts["did.changed"] = true
		if was == "field": state.facts["passed"] = true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _up: close()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and _up and page == "" and not testing: open("pause")


func close() -> void:
	if _closing: return
	_closing = true
	if page != "title" and not player.gone: autosave()
	cues.stop()
	await get_tree().create_timer(0.12).timeout
	get_tree().quit()


## View reads the original right stick directly before calling _by_keys.
## With an edited stick, InputMap supplies all four directions there instead.
class InputView extends View:
	var _direct_stick := false

	func tick(dt: float) -> void:
		_direct_stick = Controls.custom_look
		super.tick(dt)
		_direct_stick = false

	func turn(by: Vector2) -> void:
		if not _direct_stick: super.turn(by)

	func _by_keys(dt: float) -> void:
		_direct_stick = false
		super._by_keys(dt)
