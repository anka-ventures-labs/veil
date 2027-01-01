extends Node3D
## The guns in the player's hands, and the hands: the models with their working
## parts, two arms that hold and work them, and the glass of the scope. Made
## once and kept from campaign to campaign, since learning where each finger
## lies takes up to a second. game/player/rifle.gd says what is going on.

const Moves := preload("res://addons/anka_world/weapons/moves.gd")
const Scope := preload("res://addons/anka_world/weapons/scope.gd")
const Hands := preload("res://addons/anka_world/weapons/hands.gd")
## Bare hands in a plain rolled sleeve. The gloves without finger tips that also
## come with the engine belong to no robe, and he wears one most of the time.
const ARMS := "res://art/hands/field"
## How bright the grey cloth is on average, linear: props/make/sleeve.py.
const CLOTH := 0.18

var game: Node3D
## id: {model, moves, muzzle, port, scope, nearer}
var things := {}
var hands: Node3D
var _glass := CanvasLayer.new()
var _id := ""
var _worn := ""
var _dressed := false


## The one there is, or a new one.
static func of(where: Node3D) -> Node3D:
	var had := where.get_node_or_null("Held")
	if had: return had
	var made := new()
	made.name = "Held"
	made.game = where
	where.add_child(made)
	return made


func _init() -> void:
	# Under the words of the HUD, which are on 1.
	_glass.layer = 0
	add_child(_glass)
	hands = Hands.new()
	add_child(hands)
	hands.hide()


func _ensure_hands() -> void:
	if _dressed: return
	_dressed = true
	hands.wear(ARMS)


func thing(id: String, row: Dictionary, sheet: Dictionary) -> Dictionary:
	if things.has(id): return things[id]
	_ensure_hands()
	var model: Node3D = (load(row.model) as PackedScene).instantiate()
	add_child(model)
	var bipod := model.find_child("Bipod", true, false) as Node3D
	if bipod: bipod.hide()
	var scope: ColorRect
	if sheet.has("scope"):
		scope = Scope.new(sheet.scope)
		scope.mirage = 0.12 # winter air
		_glass.add_child(scope)
	var t := {"model": model, "moves": Moves.new(model, sheet.get("moves", {})), "scope": scope, "port": model.find_child("Ejection", true, false),
		"muzzle": Hands._within(model.find_child("SuppressedMuzzle", true, false), model).origin}
	t.nearer = hands.learn(model, sheet, id).nearer
	model.hide()
	things[id] = t
	return t


## Where cases come out, in the world.
func port(id: String) -> Transform3D:
	return things[id].port.global_transform


func _process(_dt: float) -> void:
	_glass.visible = game.page == "" and game.player.armed and not game.player.gone
	# These pages look on from a camera of their own.
	visible = game.page not in ["scene", "talk", "title"]


## After the guns and the view have moved. `head` is the player's, unshaken.
func follow(dt: float, head: Transform3D) -> void:
	var p: Node3D = game.player
	var rifle: Node3D = game.rifle
	var shown: bool = p.armed and not p.gone and rifle.glass() < 0.5 and not game.view.third()
	for id: String in things: things[id].model.visible = shown and id == rifle.which
	if not p.armed:
		hands.hide()
		_id = ""
		for id: String in things: if things[id].scope: things[id].scope.hide()
		return
	if not things.has(rifle.which): rifle.ensure_held(rifle.which)
	if not things.has(rifle.which): return
	var t: Dictionary = things[rifle.which]
	if _id != rifle.which:
		_id = rifle.which
		hands.take(t.model)
		for id: String in things: if things[id].scope and id != _id: things[id].scope.hide()
	if _worn != game.state.worn: _sleeves()
	# Comes up from below, muzzle first.
	var low := pow(1.0 - rifle.up, 2.0)
	t.model.global_transform = head * Transform3D(Basis(Vector3.RIGHT, -0.5 * low), Vector3(0.0, -0.32 * low, 0.05 * low)) * rifle.aim.gun() * hands.present(dt, rifle.gun)
	t.moves.follow(rifle.gun, rifle.pulled)
	hands.eager = p.scoped
	hands.tick(dt, head, rifle.gun, rifle.pulled)


# The sleeve is dyed as the rest of what he wears. It stays a narrow one: a wide
# sleeve would have to be tied back to work a bolt.
func _sleeves() -> void:
	_worn = game.state.worn
	var dye: Color = (game.player.person._look_.main as Color).srgb_to_linear()
	hands.look.set_shader_parameter("sleeve", Color(dye.r / CLOTH, dye.g / CLOTH, dye.b / CLOTH).linear_to_srgb())
