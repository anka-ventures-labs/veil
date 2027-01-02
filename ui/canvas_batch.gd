extends RefCounted
## Batches untextured 2D shapes (rects, fades, circles, arcs, lines, polygons)
## into one triangle array so Compatibility / WebGL 2 draws them in one call.

var _v := PackedVector2Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()

static var _unit16 := PackedVector2Array()
static var _unit32 := PackedVector2Array()


static func _ensure_units() -> void:
	if not _unit16.is_empty(): return
	_unit16.resize(16)
	for k in 16:
		var a := TAU * float(k) / 16.0
		_unit16[k] = Vector2(cos(a), sin(a))
	_unit32.resize(32)
	for k in 32:
		var a := TAU * float(k) / 32.0
		_unit32[k] = Vector2(cos(a), sin(a))


func clear() -> void:
	_v.clear()
	_c.clear()
	_i.clear()


func empty() -> bool:
	return _i.is_empty()


func flush(ci: RID) -> void:
	if _i.is_empty(): return
	RenderingServer.canvas_item_add_triangle_array(ci, _i, _v, _c)
	_v.clear()
	_c.clear()
	_i.clear()


func rect(r: Rect2, col: Color) -> void:
	if col.a <= 0.001 or r.size.x == 0.0 or r.size.y == 0.0: return
	var base := _v.size()
	var a := r.position
	var b := r.end
	_v.append(a)
	_v.append(Vector2(b.x, a.y))
	_v.append(b)
	_v.append(Vector2(a.x, b.y))
	for _k in 4: _c.append(col)
	_i.append(base); _i.append(base + 1); _i.append(base + 2)
	_i.append(base); _i.append(base + 2); _i.append(base + 3)


func rect_outline(r: Rect2, col: Color, w := 2.0) -> void:
	if col.a <= 0.001 or w <= 0.0: return
	var hw := w * 0.5
	rect(Rect2(r.position.x - hw, r.position.y - hw, r.size.x + w, w), col)
	rect(Rect2(r.position.x - hw, r.end.y - hw, r.size.x + w, w), col)
	rect(Rect2(r.position.x - hw, r.position.y + hw, w, maxf(0.0, r.size.y - w)), col)
	rect(Rect2(r.end.x - hw, r.position.y + hw, w, maxf(0.0, r.size.y - w)), col)


func fade(r: Rect2, from: Color, to: Color, across := true) -> void:
	if r.size.x == 0.0 or r.size.y == 0.0: return
	var base := _v.size()
	var a := r.position
	var b := r.end
	_v.append(a)
	_v.append(Vector2(b.x, a.y))
	_v.append(b)
	_v.append(Vector2(a.x, b.y))
	if across:
		_c.append(from); _c.append(to); _c.append(to); _c.append(from)
	else:
		_c.append(from); _c.append(from); _c.append(to); _c.append(to)
	_i.append(base); _i.append(base + 1); _i.append(base + 2)
	_i.append(base); _i.append(base + 2); _i.append(base + 3)


func tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	if col.a <= 0.001: return
	var base := _v.size()
	_v.append(a); _v.append(b); _v.append(c)
	_c.append(col); _c.append(col); _c.append(col)
	_i.append(base); _i.append(base + 1); _i.append(base + 2)


func poly(pts: PackedVector2Array, col: Color) -> void:
	var n := pts.size()
	if n < 3 or col.a <= 0.001: return
	var base := _v.size()
	for k in n:
		_v.append(pts[k])
		_c.append(col)
	for k in range(1, n - 1):
		_i.append(base)
		_i.append(base + k)
		_i.append(base + k + 1)


func diamond(at: Vector2, r: float, col: Color, fill := true, w := 1.6) -> void:
	if col.a <= 0.001 or r <= 0.0: return
	var p0 := Vector2(at.x, at.y - r)
	var p1 := Vector2(at.x + r, at.y)
	var p2 := Vector2(at.x, at.y + r)
	var p3 := Vector2(at.x - r, at.y)
	if fill:
		var base := _v.size()
		_v.append(p0); _v.append(p1); _v.append(p2); _v.append(p3)
		for _k in 4: _c.append(col)
		_i.append(base); _i.append(base + 1); _i.append(base + 2)
		_i.append(base); _i.append(base + 2); _i.append(base + 3)
	else:
		line(p0, p1, col, w)
		line(p1, p2, col, w)
		line(p2, p3, col, w)
		line(p3, p0, col, w)


func circle(at: Vector2, r: float, col: Color, segs := 16) -> void:
	if col.a <= 0.001 or r <= 0.0: return
	_ensure_units()
	var unit: PackedVector2Array = _unit32 if segs > 16 else _unit16
	var n := unit.size()
	var base := _v.size()
	_v.append(at)
	_c.append(col)
	for k in n:
		_v.append(at + unit[k] * r)
		_c.append(col)
	for k in n:
		_i.append(base)
		_i.append(base + 1 + k)
		_i.append(base + 1 + ((k + 1) % n))


func arc(at: Vector2, r: float, a0: float, a1: float, segs: int, col: Color, w := 2.0) -> void:
	if col.a <= 0.001 or segs < 2 or absf(a1 - a0) < 0.0001: return
	var r0 := maxf(0.0, r - w * 0.5)
	var r1 := r + w * 0.5
	var base := _v.size()
	for k in segs + 1:
		var ang := a0 + (a1 - a0) * float(k) / float(segs)
		var d := Vector2(cos(ang), sin(ang))
		_v.append(at + d * r0)
		_v.append(at + d * r1)
		_c.append(col)
		_c.append(col)
	for k in segs:
		var p := base + k * 2
		_i.append(p); _i.append(p + 1); _i.append(p + 3)
		_i.append(p); _i.append(p + 3); _i.append(p + 2)


func line(a: Vector2, b: Vector2, col: Color, w := 2.0) -> void:
	if col.a <= 0.001 or w <= 0.0: return
	var d := b - a
	var len_sq := d.length_squared()
	if len_sq < 0.0001: return
	var n := Vector2(-d.y, d.x) * (w * 0.5 / sqrt(len_sq))
	var base := _v.size()
	_v.append(a - n); _v.append(a + n); _v.append(b + n); _v.append(b - n)
	for _k in 4: _c.append(col)
	_i.append(base); _i.append(base + 1); _i.append(base + 2)
	_i.append(base); _i.append(base + 2); _i.append(base + 3)


func polyline(pts: PackedVector2Array, col: Color, w := 2.0) -> void:
	var n := pts.size()
	if n < 2 or col.a <= 0.001 or w <= 0.0: return
	for k in n - 1:
		line(pts[k], pts[k + 1], col, w)


func house(at: Vector2, r: float, ink: Color, jade: Color) -> void:
	var r135 := r * 1.35
	var r12 := r * 1.2
	# Roof triangle + body rect for ink backdrop
	tri(Vector2(at.x - r135, at.y), Vector2(at.x, at.y - r135), Vector2(at.x + r135, at.y), ink)
	rect(Rect2(at.x - r, at.y, r * 2.0, r12), ink)
	r *= 0.72
	r135 = r * 1.35
	tri(Vector2(at.x - r135, at.y), Vector2(at.x, at.y - r135), Vector2(at.x + r135, at.y), jade)
	rect(Rect2(at.x - r, at.y, r * 2.0, r * 1.2), jade)


func horseshoe(at: Vector2, r: float, c: Color, ink: Color) -> void:
	circle(at, r + 4.0, Color(ink, 0.9), 16)
	arc(at, r * 0.78, PI * 0.5 + 0.62, PI * 2.5 - 0.62, 18, c, maxf(2.2, r * 0.42))
	var lw := maxf(2.0, r * 0.40)
	line(at + Vector2(-r * 0.46, r * 0.62), at + Vector2(-r * 0.40, r * 0.98), c, lw)
	line(at + Vector2(r * 0.46, r * 0.62), at + Vector2(r * 0.40, r * 0.98), c, lw)
