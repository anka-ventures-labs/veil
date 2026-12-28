extends Node3D
## Arrowheads on the ground along the way to the target, from a step ahead of
## the player to as far as he would look for a path. Can be turned off.
## Among doubles it ends in the midst of them, and does not say which is the real one.

const ActCard := preload("res://ui/act_card.gd")
const STEP := 1.5
const FROM := 2.2
const TO := 30.0

var game: Node3D
var _marks := MultiMeshInstance3D.new()
var _paint := ShaderMaterial.new()
var _clock := 0.0


func _ready() -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Points along -Z, flat on the ground.
	for v: Vector3 in [Vector3(0, 0, -0.24), Vector3(0.25, 0, 0.10), Vector3(0.25, 0, 0.24), Vector3(0, 0, -0.24), Vector3(0.25, 0, 0.24), Vector3(0, 0, -0.08),
		Vector3(0, 0, -0.24), Vector3(-0.25, 0, 0.24), Vector3(-0.25, 0, 0.10), Vector3(0, 0, -0.24), Vector3(0, 0, -0.08), Vector3(-0.25, 0, 0.24)]: s.add_vertex(v)
	_paint.shader = load("res://game/trail.gdshader")
	_marks.multimesh = MultiMesh.new()
	_marks.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_marks.multimesh.use_custom_data = true
	_marks.multimesh.mesh = s.commit()
	_marks.multimesh.instance_count = int((TO - FROM) / STEP) + 1
	_marks.multimesh.visible_instance_count = 0
	_marks.material_override = _paint
	_marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marks.top_level = true
	_marks.custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 5000, 8000))
	add_child(_marks)


func _process(dt: float) -> void:
	if game == null: return
	_marks.visible = game.settings.of("trail") and game.page == "" and not game.player.scoped and not game.player.gone
	if not _marks.visible: return
	_clock -= dt
	if _clock > 0.0: return
	_clock = 0.2
	_lay()


## Where the mission goes, for the arrows and the small map: guide.gd's target. Of one
## among doubles it is the middle of them all, and `wide` how far they stand from it.
static func target(of: Node3D) -> Dictionary:
	var to: Dictionary = of.guide.target()
	var same := ActCard.alike(of)
	if to.is_empty() or same.is_empty() or to.at.distance_to(same[0].global_position) > 1.5: return to
	to.at = same.reduce(func(sum: Vector3, g: Node3D) -> Vector3: return sum + g.global_position, Vector3.ZERO) / same.size()
	to.wide = same.reduce(func(most: float, g: Node3D) -> float: return maxf(most, g.global_position.distance_to(to.at)), 0.0) + 1.5
	return to


## The way there. It was found to the one who counts, up to a second ago: among
## doubles what lies within their ring is left out. Whoever stands in it needs none.
static func way_to(of: Node3D, to: Dictionary) -> PackedVector3Array:
	var way: PackedVector3Array = of.guide.route
	if not to.has("wide"): return way
	var out := PackedVector3Array()
	if of.player.global_position.distance_to(to.at) <= to.wide: return out
	for p in way:
		if p.distance_to(to.at) <= to.wide: break
		out.append(p)
	if not out.is_empty(): out.append(to.at)
	return out


func _lay() -> void:
	var way := way_to(game, target(game))
	var n := 0
	if way.size() > 1 and game.guide.metres > 5.0:
		var me: Vector3 = game.player.global_position
		# From where he has got to along it, not from where it was asked for.
		var gone := 0.0
		var nearest := INF
		var so_far := 0.0
		for i in range(1, way.size()):
			var on := Geometry3D.get_closest_point_to_segment(me, way[i - 1], way[i])
			if on.distance_to(me) < nearest:
				nearest = on.distance_to(me)
				gone = so_far + way[i - 1].distance_to(on)
			so_far += way[i - 1].distance_to(way[i])
			if so_far > TO * 2.0: break
		var next := ceilf((gone + FROM) / STEP) * STEP
		so_far = 0.0
		for i in range(1, way.size()):
			var long := way[i - 1].distance_to(way[i])
			while next <= so_far + long and next < gone + TO and n < _marks.multimesh.instance_count:
				var at := way[i - 1].lerp(way[i], (next - so_far) / maxf(long, 0.001))
				var hit: Dictionary = game.ray(at + Vector3(0, 1.2, 0), at - Vector3(0, 1.6, 0), 1)
				var up := Vector3.UP
				if hit:
					at = hit.position
					up = hit.normal
				var ahead := (way[i] - way[i - 1]).slide(up)
				if ahead.length() > 0.01:
					_marks.multimesh.set_instance_transform(n, Transform3D(Basis.looking_at(ahead.normalized(), up).scaled(Vector3.ONE * 1.35), at + up * 0.05))
					_marks.multimesh.set_instance_custom_data(n, Color(next, clampf(1.0 - (next - gone) / TO, 0.0, 1.0), 0, 0))
					n += 1
				next += STEP
			so_far += long
			if next >= gone + TO: break
	_marks.multimesh.visible_instance_count = n
