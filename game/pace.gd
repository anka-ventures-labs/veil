extends Node
## Finds the sharpness at which a phone or a tablet keeps up, as Mirasa's tours
## do. Only the 3D picture changes. Words and buttons keep every pixel of the
## panel. It goes down where the picture is slow and comes back where there is room.

const SLOW := 1. / 42.
const FAST := 1. / 56.
const FRAMES := 75
## Left out after a change, while the new buffers are made.
const SETTLE := 20
const STEP := .86
const LEAST := .6

var game: Node
## Multiplies the sharpness that suits this screen.
var share := 1.
var _spent := 0.
var _seen := -150
var _before := 0.
var _quick := 0
## Quick measurements in a row before it dares to go up. Doubles when that was wrong.
var _patience := 6
var _raised := false
## Windows to go in which it leaves the sharpness alone, because less did not help.
var _stuck := 0
## The last measurement was slow as well. One alone may be half of something else.
var _sure := false
var _last := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	var took := (now - _last) / 1e6
	_last = now
	# Pages hold the city still, and a journey loads.
	if game.page != "" or game.downloading or not game.settings.of("auto_scale"):
		_rest()
		return
	if frame(took): game.settings.pace(game.get_viewport(), share)


func _rest() -> void:
	_seen = mini(_seen, -SETTLE)
	_spent = 0.


## A new place draws at its own speed.
func arrived() -> void:
	_stuck = 0
	_sure = false
	_before = 0.
	_quick = 0
	_patience = 6
	_rest()


## One frame took so long. True when the share has changed.
func frame(took: float) -> bool:
	# A long gap is a hidden tab or a load, not a slow picture.
	if took > .25: return false
	_seen += 1
	if _seen <= 0: return false
	_spent += took
	if _seen < FRAMES: return false
	var mean := _spent / _seen
	_seen = -SETTLE
	_spent = 0.
	_stuck = maxi(0, _stuck - 1)
	if mean > SLOW:
		_quick = 0
		if _raised: _patience = mini(_patience * 2, 96)
		_raised = false
		if _stuck > 0 or share <= LEAST: return false
		if not _sure:
			_sure = true
			return false
		if _before > 0. and mean > _before * .95:
			# Fewer pixels did not help: something else sets the pace, such as a
			# phone that saves power. Give back the last step.
			_stuck = 30
			_sure = false
			_before = 0.
			share = minf(1., share / STEP)
			return true
		_before = mean
		share = maxf(LEAST, share * STEP)
		return true
	_before = 0.
	_sure = false
	_quick = _quick + 1 if mean < FAST else 0
	if _quick < _patience or share >= 1.: return false
	_quick = 0
	_raised = true
	share = minf(1., share / STEP)
	return true
