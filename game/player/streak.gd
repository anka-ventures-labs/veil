extends MeshInstance3D
## The smear that a fist, a foot or a blade draws through the air, for as long as
## the eye would keep it.

const KEEP := 0.13

var _edge: Array = []
var _paint := StandardMaterial3D.new()
var _drawn := ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	mesh = _drawn
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.vertex_color_use_as_albedo = true
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paint.disable_fog = true
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 5000, 8000))


## One more place of the thing, from its root to its tip.
func add(root: Vector3, tip: Vector3) -> void:
	_edge.append([root, tip, KEEP])


func tick(dt: float, hue: Color) -> void:
	for e: Array in _edge.duplicate():
		e[2] -= dt
		if e[2] <= 0.0: _edge.erase(e)
	_drawn.clear_surfaces()
	if _edge.size() < 2: return
	_drawn.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _edge.size():
		# Thin and faint where it began, broad where it is now.
		var k: float = float(i) / (_edge.size() - 1)
		var a: float = k * k * float(_edge[i][2]) / KEEP
		var mid: Vector3 = (_edge[i][0] + _edge[i][1]) * 0.5
		for n: int in [0, 1]:
			_drawn.surface_set_color(Color(hue, hue.a * a))
			_drawn.surface_add_vertex(mid.lerp(_edge[i][n], 0.35 + 0.65 * k))
	_drawn.surface_end()
