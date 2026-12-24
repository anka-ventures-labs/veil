extends Node3D
## Stones, firecrackers and thunder charges, thrown along an arc that is shown
## while the arm is back.

const KINDS := ["stone", "cracker", "thunder"]
const NAMES := {"stone": "Stone", "cracker": "Firecrackers", "thunder": "Thunder charge"}
const SPEED := {"stone": 15.0, "cracker": 13.0, "thunder": 12.0}
const DOWN := 9.8
## Metres within which a thunder charge kills.
const REACH := 6.5

var game: Node3D
var kind := "stone"
var aiming := false
## Held in the hand, so that the fire button throws it.
var held := false
var _air: Array[Dictionary] = []
var _arc := MeshInstance3D.new()
var _line := ImmediateMesh.new()
var _lit: Array[Dictionary] = []


func setup(of: Node3D) -> void:
	game = of
	_arc.mesh = _line
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.96, 0.78, 0.46, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_arc.material_override = m
	_arc.top_level = true
	add_child(_arc)


func choose(i: int) -> void:
	kind = KINDS[i]
	game.cues.play("focus")


func begin() -> void:
	var p: Node3D = game.player
	if p.doing != "" or p.carrying or p.scoped: return
	if not game.state.has(kind):
		game.note("No %s left." % NAMES[kind].to_lower())
		held = false
		return
	aiming = true


func cancel() -> void:
	aiming = false
	_line.clear_surfaces()


func start() -> Vector3:
	return game.player.eye() + game.player.forward() * 0.35


func speed() -> Vector3:
	var p: Node3D = game.player
	return Basis.from_euler(Vector3(clampf(p.pitch + 0.22, -1.2, 1.3), p.yaw, 0)) * Vector3.FORWARD * float(SPEED[kind])


func release() -> void:
	if not aiming: return
	cancel()
	game.state.give(kind, -1)
	if not game.state.has(kind): held = false
	if not game.player.armed: game.player.person.act("throw")
	game.cues.play("throw", start())
	launch(kind, start(), speed())


func launch(what: String, from: Vector3, v: Vector3) -> void:
	var node := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.035 if what == "stone" else 0.06
	ball.height = ball.radius * 2.0
	node.mesh = ball
	add_child(node)
	node.global_position = from
	_air.append({"node": node, "at": from, "v": v, "kind": what, "bounces": 0, "left": 6.0})


func tick(dt: float) -> void:
	if aiming: _draw_arc()
	for t in _air.duplicate():
		t.v.y -= DOWN * dt
		t.left -= dt
		var next: Vector3 = t.at + t.v * dt
		var hit: Dictionary = game.ray(t.at, next, 3)
		if hit:
			if t.bounces == 0: _lands(t, hit)
			t.bounces += 1
			t.v = t.v.bounce(hit.normal) * 0.32
			t.at = hit.position + hit.normal * 0.05
			if t.bounces > 3 or t.kind != "stone": t.left = 0.0
		else: t.at = next
		t.node.global_position = t.at
		if t.left <= 0.0:
			_air.erase(t)
			t.node.queue_free()
	for f in _lit.duplicate():
		f.left -= dt
		f.next -= dt
		if f.next <= 0.0 and f.kind == "cracker":
			f.next = 0.55
			game.watch.noise(f.at, 48.0, "cracker")
			game.fx.spark(f.at, 0.4)
		if f.left <= 0.0:
			_lit.erase(f)
			if f.kind == "thunder": blast(f.at)


func _lands(t: Dictionary, hit: Dictionary) -> void:
	if t.kind == "stone":
		game.cues.play("stone", hit.position)
		game.watch.noise(hit.position, 17.0, "stone")
		return
	_lit.append({"kind": t.kind, "at": hit.position + hit.normal * 0.1, "left": 1.8 if t.kind == "thunder" else 5.0, "next": 0.0 if t.kind == "cracker" else 9.0})
	if t.kind == "cracker": game.cues.play("cracker", hit.position)


func blast(at: Vector3) -> void:
	game.cues.play("boom", at)
	game.fx.blast(at)
	game.view.blast(at, REACH * 2.0)
	game.watch.noise(at, 260.0, "boom")
	game.crowd.fright(at, 60.0, true)
	for who: Node3D in game.around(at, REACH):
		if who.up() and (who.global_position.distance_to(at) < 1.5 or game.clear(at + Vector3(0, 0.3, 0), who.eye())):
			game.killed(who, (who.global_position - at).normalized() * 5.0, "blast")
	var d: float = game.player.chest().distance_to(at)
	if d < 7.0 and game.clear(at + Vector3(0, 0.3, 0), game.player.chest()): game.player.hurt(90.0 * (1.0 - d / 7.0), at)


func _draw_arc() -> void:
	_line.clear_surfaces()
	_line.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	var at := start()
	var v := speed()
	for i in 60:
		_line.surface_add_vertex(at)
		v.y -= DOWN * 0.04
		var next := at + v * 0.04
		var hit: Dictionary = game.ray(at, next, 1)
		if hit:
			_line.surface_add_vertex(hit.position)
			break
		at = next
	_line.surface_end()
