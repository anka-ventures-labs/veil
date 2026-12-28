extends CanvasLayer
## Night vision: what little light there is, many times over, on a green
## screen with its grain. By day it only dazzles. A scene can be shown through it too.

const GAIN := 5.5

var game: Node3D
var on := false: set = _switch
var _screen := ColorRect.new()
var _gain := CameraAttributesPractical.new()


func _ready() -> void:
	# Over the world and the scope, under the words.
	layer = 0
	var m := ShaderMaterial.new()
	m.shader = load("res://game/goggles.gdshader")
	_screen.material = m
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen)
	_screen.hide()


func _switch(to: bool) -> void:
	on = to
	if game: game.cues.play("click")


func _process(_dt: float) -> void:
	if game == null: return
	var told: bool = game.page == "scene" and game.cinema.goggles_on
	var show_: bool = on and game.page == "" and not game.player.gone
	_screen.visible = show_ or told
	if told: _gain.exposure_multiplier = lerpf(1.0, GAIN, game.world.night)
	elif show_: _gain.exposure_multiplier = lerpf(1.0, GAIN, game.world.night) if not (game.world.has_method("indoors") and game.world.indoors(game.player.global_position)) else lerpf(3.0, GAIN, game.world.night)
	game.view.attributes = _gain if show_ else null
	game.cinema.lens(_gain if told else null)
