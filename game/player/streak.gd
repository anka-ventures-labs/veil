extends MeshInstance3D
## What a fist, a foot or a blade draws through the air, for as long as the eye
## would keep it: light off the edge that did it, and air behind. It is added to
## the picture and never laid over it. Clear at the root, brightest just inside
## the tip and gone again at it, and narrower and fainter towards where it began.

const KEEP := 0.13
## Across the ribbon, from root to tip: where, and how much of the light.
const ACROSS := [[0.0, 0.0], [0.42, 0.14], [0.72, 0.46], [0.90, 1.0], [1.0, 0.0]]

var _edge: Array = []
var _paint := StandardMaterial3D.new()
var _drawn := ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	mesh = _drawn
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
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
	_drawn.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, _edge.size()):
		for n in range(1, ACROSS.size()):
			for corner: Array in [[i - 1, n - 1], [i - 1, n], [i, n], [i - 1, n - 1], [i, n], [i, n - 1]]:
				_corner(corner[0], ACROSS[corner[1]], hue)
	_drawn.surface_end()


func _corner(i: int, row: Array, hue: Color) -> void:
	var k := float(i) / (_edge.size() - 1)
	# The newest end is soft too: the steel itself is there.
	var faint := smoothstep(0.0, 1.0, k) * k * clampf(float(_edge[i][2]) / KEEP, 0.0, 1.0) * (1.0 - 0.45 * smoothstep(0.86, 1.0, k))
	# It draws in towards the tip, which is the line the eye follows.
	var root: Vector3 = _edge[i][1].lerp(_edge[i][0], 0.25 + 0.75 * k)
	_drawn.surface_set_color(Color(hue, hue.a * faint * float(row[1])))
	_drawn.surface_add_vertex(root.lerp(_edge[i][1], row[0]))
