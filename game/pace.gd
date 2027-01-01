extends Node
## Adaptive quality ladder for phones and tablets (mobile only; desktop never
## instantiates this node). Holds a steady 60 FPS by stepping down cheapest
## for the eye first (resolution -> shadows -> crowd & far animation -> distant
## LOD & draw distance), finds whether pixels or geometry is the bottleneck,
## drops to an even 30 FPS when 60 cannot hold (retrying 60 later), watches for
## thermal slowdown over a minute, remembers the steady level in user://pace.cfg,
## and publishes status to window.veilPace on the web.

const Mobile := preload("res://game/mobile.gd")
const Person := preload("res://people/person.gd")

const SLOW := 1.0 / 45.0
const FAST := 1.0 / 56.0
const SEVERE := 1.0 / 36.0
const SLOW_30 := 1.0 / 24.0
const FAST_30 := 1.0 / 28.0
## Seconds and frames per window, and settling pause after a change.
const WINDOW := 1.0
const FRAMES := 24
const SETTLE := 0.4
const LEAST := 0.60
## Less frame time counts as real help only past this ratio.
const HELPS := 0.93
## Thermal drift: >= 20% slower after >= 45 s at the same level.
const HEAT_WINDOW := 45.0
const HEAT_RATIO := 1.20
const CACHE_PATH := "user://pace.cfg"
const SAVE_HOLD := 20.0

## Ordered cheapest-for-the-eye first. Near buildings and landmarks stay intact
## at every level (enforced by floors in city.gd and dressing.gd).
const LADDER := [
	{"scale": 1.00, "shadow": 1.00, "lod": 1.00, "dist": 1.00, "crowd": 24, "anim": 1, "lamps": 12},
	{"scale": 0.86, "shadow": 1.00, "lod": 1.00, "dist": 1.00, "crowd": 24, "anim": 1, "lamps": 12},
	{"scale": 0.74, "shadow": 0.72, "lod": 0.92, "dist": 0.90, "crowd": 20, "anim": 1, "lamps": 10},
	{"scale": 0.68, "shadow": 0.54, "lod": 0.82, "dist": 0.78, "crowd": 15, "anim": 2, "lamps": 8},
	{"scale": 0.64, "shadow": 0.42, "lod": 0.72, "dist": 0.66, "crowd": 12, "anim": 2, "lamps": 8},
	{"scale": 0.60, "shadow": 0.30, "lod": 0.62, "dist": 0.55, "crowd": 10, "anim": 3, "lamps": 6},
]

var game: Node
## Current adaptive state.
var level := 0
var detail := 0
var share := 1.0
var goal := 60
## What bottleneck was detected: "auto", "pixels", "geometry", or "locked30".
var bound := "auto"
## True while a resolution change is deferred until combat ends.
var _pending_scale := false

var _spent := 0.0
var _seen := 0
var _wait := 2.5
var _from_level := 0
var _from_detail := 0
var _from_share := 1.0
var _was := 0.0
var _before := 0.0
var _sure := false
var _probing := ""
var _floor_slow := 0
## Rise backoff (prevents seesawing at 60 or 120 Hz).
var _rise := 20.0
var _rise_next := 20.0
var _raised := false
## Hold backoff when neither pixels nor geometry helps (e.g. 30 Hz lock).
var _hold := 0.0
var _hold_next := 60.0
## 60 FPS retry timer while locked to steady 30 FPS.
var _retry_60 := 0.0
var _retry_60_next := 120.0
var _trying_60 := false
## Thermal slide tracking at the current level.
var _heat_time := 0.0
var _cool_mean := 0.0
## Stability timer before remembering the device level to user://pace.cfg.
var _steady_time := 0.0
var _saved_sig := ""
var _last := 0
var _web_clock := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last = Time.get_ticks_usec()
	if game and game.settings and game.settings.of("auto_scale"):
		load_remembered()
		_apply(true)
	_publish_web()


func _process(dt: float) -> void:
	var now := Time.get_ticks_usec()
	var took := (now - _last) / 1e6
	_last = now
	if not game: return
	_web_clock += dt
	if _web_clock >= 2.0:
		_web_clock = 0.0
		_publish_web()
	if not game.settings.of("auto_scale"):
		if level != 0 or detail != 0 or share < 0.999 or goal != 60:
			arrived()
		_rest()
		return
	# Apply any deferred scale change once a fight is over.
	if _pending_scale and not _in_fight():
		_pending_scale = false
		game.settings.pace(game.get_viewport(), share)
		_publish_web()
	# Pages hold the city still, hit-stop slows time, and a journey loads.
	if game.page != "" or game.downloading or Engine.time_scale < 0.99:
		_rest()
		return
	if frame(took):
		_apply(false)
		_publish_web()


func _in_fight() -> bool:
	return game != null and game.get("fight") != null and game.fight.busy()


## Short human-readable state string published to window.veilPace on the web.
func status_text() -> String:
	var eff: float = float(game.settings.effective_scale()) if (game and game.settings) else share
	return "level=%d scale=%.2f goal=%d" % [level, eff, goal]


func _publish_web() -> void:
	if not OS.has_feature("web"): return
	var win := JavaScriptBridge.get_interface("window")
	if win != null: win.veilPace = status_text()


## What was measured before a page says nothing about after it.
func _rest() -> void:
	_wait = maxf(_wait, SETTLE)
	_spent = 0.0
	_seen = 0
	_before = 0.0
	_sure = false
	_probing = ""


## A new place, or another manual quality, starts clean.
func arrived(keep_remembered := false) -> void:
	level = 0
	detail = 0
	share = 1.0
	goal = 60
	bound = "auto"
	_pending_scale = false
	_rise = 20.0
	_rise_next = 20.0
	_raised = false
	_hold = 0.0
	_hold_next = 60.0
	_retry_60 = 0.0
	_retry_60_next = 120.0
	_trying_60 = false
	_floor_slow = 0
	_heat_time = 0.0
	_cool_mean = 0.0
	_steady_time = 0.0
	_rest()
	_wait = 2.5
	if keep_remembered and game and game.settings and game.settings.of("auto_scale"):
		load_remembered()
	if game:
		_apply(true)
		_publish_web()


func reset_saved(path := CACHE_PATH) -> void:
	_saved_sig = ""
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func save_remembered(path := CACHE_PATH) -> void:
	if game and game.get("testing"): return
	var sig := "%d:%d:%.2f:%d" % [level, detail, share, goal]
	if sig == _saved_sig: return
	var cfg := ConfigFile.new()
	cfg.set_value("pace", "level", level)
	cfg.set_value("pace", "detail", detail)
	cfg.set_value("pace", "share", share)
	cfg.set_value("pace", "goal", goal)
	cfg.set_value("pace", "bound", bound)
	if cfg.save(path) == OK: _saved_sig = sig


func load_remembered(path := CACHE_PATH) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK: return false
	level = clampi(int(cfg.get_value("pace", "level", 0)), 0, LADDER.size() - 1)
	detail = clampi(int(cfg.get_value("pace", "detail", level)), 0, LADDER.size() - 1)
	share = clampf(float(cfg.get_value("pace", "share", LADDER[level].scale)), LEAST, 1.0)
	goal = 30 if int(cfg.get_value("pace", "goal", 60)) == 30 else 60
	bound = str(cfg.get_value("pace", "bound", "auto"))
	if goal == 30: _retry_60 = _retry_60_next
	_saved_sig = "%d:%d:%.2f:%d" % [level, detail, share, goal]
	return true


## Applies current ladder values without recompiling shaders or reallocating
## renderbuffers during an active fight.
func _apply(allow_scale_now: bool) -> void:
	if not game: return
	if DisplayServer.get_name() != "headless":
		Engine.max_fps = 30 if (goal == 30 and game.settings.of("auto_scale")) else 0
	var row: Dictionary = LADDER[clampi(detail, 0, LADDER.size() - 1)]
	if game.get("world") and game.world.has_method("set_adaptive"):
		game.world.set_adaptive(float(row.shadow), float(row.lod), float(row.dist), int(row.lamps))
	if game.get("crowd") and game.crowd.has_method("set_adaptive"):
		game.crowd.set_adaptive(int(row.crowd))
	Person.far_anim_mult = int(row.anim)
	if allow_scale_now or not _in_fight():
		_pending_scale = false
		game.settings.pace(game.get_viewport(), share)
	else:
		_pending_scale = true


## One frame took so long. True when level, detail, share or goal changed.
func frame(took: float) -> bool:
	# A long gap is a hidden tab or a load, not a slow picture.
	if took > 0.25: return false
	if _wait > 0.0:
		_wait -= took
		return false
	_seen += 1
	_spent += took
	if _spent < WINDOW or _seen < FRAMES: return false
	var mean := _spent / _seen
	var long := _spent
	_seen = 0
	_spent = 0.0
	_hold = maxf(0.0, _hold - long)

	var old_level := level
	var old_detail := detail
	var old_share := share
	var old_goal := goal

	var slow_cut := SLOW if goal == 60 else SLOW_30
	if mean > slow_cut:
		_slow(mean)
	else:
		_well(mean, long)

	var changed := level != old_level or detail != old_detail or not is_equal_approx(share, old_share) or goal != old_goal
	if changed:
		_wait = SETTLE
		_heat_time = 0.0
		_cool_mean = 0.0
		_steady_time = 0.0
		return true

	# Remember a level once it holds steady for SAVE_HOLD seconds.
	_steady_time += long
	if game and not game.get("testing") and _steady_time >= SAVE_HOLD:
		save_remembered()
	return false


func _set_state(new_level: int, new_detail: int, new_share: float) -> void:
	level = clampi(new_level, 0, LADDER.size() - 1)
	detail = clampi(new_detail, 0, LADDER.size() - 1)
	share = clampf(new_share, LEAST, 1.0)


func _slow(mean: float) -> void:
	_rise = _rise_next
	_heat_time = 0.0
	_cool_mean = 0.0

	# If we just tried going back up to 60 FPS and immediately missed, return to
	# a cool, steady 30 FPS and wait longer before trying 60 again.
	if _trying_60:
		_trying_60 = false
		goal = 30
		_retry_60_next = minf(_retry_60_next * 2.0, 600.0)
		_retry_60 = _retry_60_next
		_set_state(3, 3, LADDER[3].scale)
		_before = 0.0
		_probing = ""
		_floor_slow = 0
		return

	if _raised:
		# One step back up was too much. Step back at once and double wait.
		_raised = false
		_rise_next = minf(_rise_next * 2.0, 600.0)
		_rise = _rise_next
		_step_down_one()
		_before = 0.0
		_probing = ""
		return

	# Evaluate an active probe to determine whether pixels or geometry is slow.
	if _probing == "pixels" and _before > 0.0:
		if mean <= _before * HELPS:
			bound = "pixels"
			_probing = ""
			_before = mean
			_step_down_one()
			return
		# Fewer pixels did NOT help: restore resolution and probe geometry
		# (shadows, crowd, far animation, distant LOD) instead of giving up.
		_probing = "geometry"
		_before = mean
		_set_state(maxi(2, detail + 2), maxi(2, detail + 2), _from_share)
		return

	if _probing == "geometry" and _before > 0.0:
		if mean <= _before * HELPS:
			bound = "geometry"
			_probing = ""
			_before = mean
			if detail < LADDER.size() - 1:
				var nd := detail + 1
				_set_state(nd, nd, share)
			return
		# Neither pixels nor geometry reduced frame time.
		_probing = ""
		_before = 0.0
		_sure = false
		if mean <= 0.0385 and goal == 60:
			# Hovering around 30 Hz regardless of cuts (display / power cap):
			# keep full pixels and back off instead of thrashing.
			bound = "locked30"
			_set_state(_from_level, _from_detail, _from_share)
			_hold = _hold_next
			_hold_next = minf(_hold_next * 2.0, 900.0)
			return
		# Genuinely overloaded (< 26 FPS): drop to steady 30 FPS at level 3.
		if goal == 60:
			_drop_to_30()
			return

	if _hold > 0.0: return

	# Already at the bottom of the ladder: if 60 cannot hold, switch to even 30.
	if _at_bottom():
		_floor_slow += 1
		if goal == 60 and _floor_slow >= 2:
			_drop_to_30()
		return
	_floor_slow = 0

	# Confirm mild drops for one extra window; react within ~1 s on clear drops.
	if _before <= 0.0:
		if not _sure and mean < SEVERE:
			_sure = true
			return
		_sure = false
		_from_level = level
		_from_detail = detail
		_from_share = share
		_was = mean
		_before = mean
		if bound == "geometry" and detail < LADDER.size() - 1:
			var nd := detail + 1
			_set_state(nd, nd, share)
		elif level == 0 and detail == 0 and share >= 0.99:
			_probing = "pixels"
			_set_state(1, 0, LADDER[1].scale)
		else:
			_step_down_one()
		return

	# Ongoing descent: if the last step helped, keep going; if not and we were
	# only cutting pixels, try geometry next.
	if mean > _before * HELPS:
		if bound != "geometry" and detail < LADDER.size() - 1:
			bound = "geometry"
			_probing = "geometry"
			_before = mean
			var nd := mini(LADDER.size() - 1, maxi(detail + 1, 2))
			_set_state(nd, nd, share)
			return
		if goal == 60 and mean > 0.0385:
			_drop_to_30()
			return
		_before = 0.0
		_hold = _hold_next
		_hold_next = minf(_hold_next * 2.0, 900.0)
		return

	_before = mean
	_step_down_one()


func _well(mean: float, long: float) -> void:
	_before = 0.0
	_sure = false
	_probing = ""
	_raised = false
	_floor_slow = 0
	if _trying_60:
		_trying_60 = false
		_retry_60_next = 120.0

	# Heat watch: detect a gradual thermal slide over ~1 minute at the same level
	# and step down proactively before FPS drops to 15.
	_heat_time += long
	if _heat_time >= 10.0:
		if _cool_mean <= 0.0:
			_cool_mean = mean
		elif mean < _cool_mean:
			_cool_mean = mean
	var warm_floor := (1.0 / 52.0) if goal == 60 else (1.0 / 28.0)
	if _heat_time >= HEAT_WINDOW and _cool_mean > 0.0 and mean >= _cool_mean * HEAT_RATIO and mean > warm_floor:
		_heat_time = 0.0
		_cool_mean = 0.0
		_rise = maxf(_rise, 120.0)
		if _at_bottom():
			if goal == 60: _drop_to_30()
		else:
			_step_down_one()
		return

	# While holding steady 30 FPS, try 60 again after a cooldown.
	if goal == 30:
		if mean <= FAST_30:
			_retry_60 -= long
			if _retry_60 <= 0.0:
				goal = 60
				_trying_60 = true
				_set_state(4, 4, LADDER[4].scale)
		return

	if mean >= FAST or (level == 0 and detail == 0 and share >= 0.999):
		return
	_rise -= long
	if _rise > 0.0: return
	_rise = _rise_next
	_raised = true
	_step_up_one()


func _at_bottom() -> bool:
	var last := LADDER.size() - 1
	if bound == "geometry": return detail >= last
	return level >= last and detail >= last and share <= LEAST + 0.001


func _drop_to_30() -> void:
	goal = 30
	_retry_60 = _retry_60_next
	_floor_slow = 0
	_probing = ""
	_before = 0.0
	_sure = false
	# Give back a little visual quality for a crisp, cool, steady 30 FPS.
	var target := mini(level, 3)
	var target_detail := mini(detail, 3)
	var target_share := share if bound == "geometry" else maxf(share, LADDER[target].scale)
	_set_state(target, target_detail, target_share)


func _step_down_one() -> void:
	var last := LADDER.size() - 1
	if bound == "geometry":
		var nd := mini(last, detail + 1)
		_set_state(maxi(level, nd), nd, share)
		return
	var nl := mini(last, level + 1)
	var row: Dictionary = LADDER[nl]
	_set_state(nl, maxi(detail, nl if nl >= 2 else detail), minf(share, float(row.scale)))


func _step_up_one() -> void:
	if bound == "geometry" and detail > 0:
		var nd := detail - 1
		var nl := nd if nd >= 2 else 0
		_set_state(nl, nd, share)
		return
	var nl := maxi(0, level - 1)
	var row: Dictionary = LADDER[nl]
	_set_state(nl, mini(detail, nl), float(row.scale))
