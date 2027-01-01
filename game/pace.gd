extends Node
## Finds the sharpness at which a phone or a tablet keeps up, as Mirasa's tours
## do. Only the 3D picture changes. Words and buttons keep every pixel of the
## panel. It goes down where the picture is slow and comes back where there is room.

const SLOW := 1. / 42.
const FAST := 1. / 56.
## Seconds and frames in one measurement, and left out after a change.
const WINDOW := 1.5
const FRAMES := 30
const SETTLE := .4
const STEP := .86
const LEAST := .6
## Less counts as help only from here on.
const HELPS := .93

var game: Node
## Multiplies the sharpness that suits this screen.
var share := 1.
var _spent := 0.
var _seen := 0
var _wait := 2.5
## Where a row of steps down began: how sharp, and how long a frame took.
var _from := 1.
var _was := 0.
## And the last measurement in it, 0 while none is going on.
var _before := 0.
## The last one was slow as well. One alone may be half of something else.
var _sure := false
## Seconds in which it does not try again, and how long the next time. A screen
## never draws faster than it can show, so only trying tells whether there is room.
var _rise := 20.
var _rise_next := 20.
var _raised := false
var _hold := 0.
var _hold_next := 60.
var _last := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	var took := (now - _last) / 1e6
	_last = now
	# Pages hold the city still, hit-stop slows time, and a journey loads.
	# Avoid reallocating WebGL renderbuffers during brief combat pauses.
	if game.page != "" or game.downloading or Engine.time_scale < 0.99 or not game.settings.of("auto_scale"):
		_rest()
		return
	if frame(took): game.settings.pace(game.get_viewport(), share)


## What was measured before a page says nothing about after it.
func _rest() -> void:
	_wait = maxf(_wait, SETTLE)
	_spent = 0.
	_seen = 0
	_before = 0.
	_sure = false


## A new place, or another quality, draws at its own speed.
func arrived() -> void:
	share = 1.
	_rise = 20.
	_rise_next = 20.
	_raised = false
	_hold = 0.
	_hold_next = 60.
	_rest()
	_wait = 2.5
	if game: game.settings.pace(game.get_viewport(), share)


## One frame took so long. True when the share has changed.
func frame(took: float) -> bool:
	# A long gap is a hidden tab or a load, not a slow picture.
	if took > .25: return false
	if _wait > 0.:
		_wait -= took
		return false
	_seen += 1
	_spent += took
	if _spent < WINDOW or _seen < FRAMES: return false
	var mean := _spent / _seen
	var long := _spent
	_seen = 0
	_spent = 0.
	_hold = maxf(0., _hold - long)
	var old := share
	if mean > SLOW: _slow(mean)
	else: _well(mean, long)
	if share == old: return false
	_wait = SETTLE
	return true


func _slow(mean: float) -> void:
	_rise = _rise_next
	if _raised:
		# That was one step too many. Back at once, and longer until the next try.
		_raised = false
		_rise_next = minf(_rise_next * 2., 600.)
		_rise = _rise_next
		share = maxf(LEAST, share * STEP)
		return
	if _before > 0. and mean > _before * HELPS:
		# Fewer pixels did not help: something else sets the pace, such as a phone
		# that saves power. Give back what was for nothing.
		share = _from if mean > _was * HELPS else minf(1., share / STEP)
		_before = 0.
		_sure = false
		_hold = _hold_next
		_hold_next = minf(_hold_next * 2., 900.)
		return
	if _hold > 0. or share <= LEAST: return
	if _before <= 0.:
		if not _sure:
			_sure = true
			return
		_from = share
		_was = mean
	_before = mean
	share = maxf(LEAST, share * STEP)


func _well(mean: float, long: float) -> void:
	_before = 0.
	_sure = false
	# It has held for a whole measurement.
	_raised = false
	if mean >= FAST or share >= 1.: return
	_rise -= long
	if _rise > 0.: return
	_rise = _rise_next
	_raised = true
	share = minf(1., share / STEP)
