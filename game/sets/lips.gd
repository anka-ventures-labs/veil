extends RefCounted
## Lips for whoever speaks in a film. The heads come with a jaw that drops, and
## some with a smile and a pout; none can narrow or widen the mouth, press the
## lips or bring the lower one under the teeth. Those are worked out here from
## the head itself, whichever it is, when a scene begins: from where the lower
## lip parts from the upper one. Nothing is stored and no head has to change.
##
## A face that a player only meets in the street keeps the mesh it has.
const OWN := ["Wide", "Press", "Tuck"]
## The fitted heads frown, but cannot lift their brows. This comes before the
## others, so that whoever counts from the end finds the lips where they were.
const BROW := 5
## Half the width of a mouth: the fitted heads', and that of the others.
const HALF := [.0265, .024]
## What a point of a head belongs to.
enum Part { SKIN, EYE, LINING, UPPER, LOWER, TONGUE, BACK }
const FRONT := Vector3(0., -.15, .989)
## The lining, seen from both sides. A plain material would turn it to face the
## lamp at the back again wherever its other side is seen.
const WET := "shader_type spatial;
render_mode cull_disabled;
varying vec3 ahead;
void vertex() { ahead = mat3(MODELVIEW_MATRIX) * NORMAL; }
void fragment() {
	ALBEDO = COLOR.rgb;
	NORMAL = normalize(ahead);
	ROUGHNESS = .55;
	SPECULAR = .2;
}"
static var _done := {}
static var _wet: ShaderMaterial


## The part of him that has the mouth.
static func face(p: Node3D) -> MeshInstance3D:
	if p._v25_face: return p._v25_face
	for m: MeshInstance3D in p._near:
		# One that has his lips or baked face shape already is a mesh of its own, without a file.
		if m.has_meta("lips") or m.has_meta("head") or (m.mesh and m.mesh.resource_path.get_file().begins_with("head_")): return m
	return null


## Gives him lips, once for every head, and says whether he has them.
static func fit(p: Node3D) -> MeshInstance3D:
	var m := face(p)
	if m == null: return null
	if not m.has_meta("lips"):
		know(m.mesh, p._bones.get_bone_global_rest(p._id.Head).origin + p._eyeball if p._v25_face else Vector3.ZERO)
		if _done[m.mesh] == null: return null
		m.set_meta("lips", m.mesh)
		m.mesh = _done[m.mesh]
	return m


## Works out the lips of a head before it is worn.
static func know(head: ArrayMesh, eye := Vector3.ZERO) -> void:
	if not _done.has(head): _done[head] = _made(head, eye)


## His own head again, for the game after the film.
static func undo(p: Node3D) -> void:
	for m: MeshInstance3D in p._near + [p._v25_face]:
		if m == null or not m.has_meta("lips"): continue
		for i in range(maxi(0, m.get_blend_shape_count() - 4), m.get_blend_shape_count()): m.set_blend_shape_value(i, 0.)
		# A smile and the o are shapes of his own face, which nothing in the game takes back.
		if m == p._v25_face: for i in [3, 4]: if i < m.get_blend_shape_count(): m.set_blend_shape_value(i, 0.)
		m.mesh = m.get_meta("lips")
		m.remove_meta("lips")


static func forget() -> void:
	_done.clear()


## The mouth of one moment. All from 0 to 1; a shout may open it further.
static func shape(p: Node3D, open: float, round_: float, wide: float, press: float, tuck: float, smile: float) -> void:
	var m := fit(p)
	# From an ee to an oo the corners travel, and the rest goes with them.
	var corners := wide * (1. - round_) - 1.35 * round_
	# For an f the jaw gives a little, but not before the lips are done with the m in front of it.
	var give := tuck * (1. - clampf(press, 0., 1.))
	if p._v25_face:
		var gap := .62 * open + .07 * give
		p._bones.set_bone_pose_rotation(p._id.MJaw, Quaternion(Vector3.RIGHT, float(m.mesh.get_meta("hinge", .119)) * gap))
		m.set_blend_shape_value(2, gap)
		m.set_blend_shape_value(3, smile * (1. - minf(gap, 1.) * .57) * (1. - .6 * round_))
		m.set_blend_shape_value(4, round_)
	else:
		p._bones.set_bone_pose_rotation(p._id.MJaw, Quaternion(Vector3.RIGHT, .112 * open + .022 * give))
		if m == null: return
		m.set_blend_shape_value(m.get_blend_shape_count() - 4, round_)
	var n := m.get_blend_shape_count()
	m.set_blend_shape_value(n - 3, corners)
	# The other way round it parts them in the middle: that makes the o.
	var o := (.6 if p._v25_face else 1.9) * round_ * minf(open * 5., 1.)
	m.set_blend_shape_value(n - 2, press - o * (1. - press))
	m.set_blend_shape_value(n - 1, tuck)


## Taken by surprise, 0 to 1: the brows go up and the eyes are wide open. Said
## after whatever else the lids do.
static func stare(p: Node3D, much: float) -> void:
	var m: MeshInstance3D = p._v25_face
	if m == null or not m.has_meta("lips"): return
	m.set_blend_shape_value(BROW, much)
	if much > 0.: m.set_blend_shape_value(0, m.get_blend_shape_value(0) - .30 * much * (1. - m.get_blend_shape_value(0)))


## How far the lips are apart by the shapes that are set, for the tests: the
## jaw and what lifts and lowers the lips, in shares of an ah.
static func gap(p: Node3D) -> float:
	var m := face(p)
	if p._v25_face: return m.get_blend_shape_value(2) / .62
	return p._bones.get_bone_pose_rotation(p._id.MJaw).get_angle() / .112


## And how firmly they are pressed: the same again without what the o takes off.
static func shut(p: Node3D) -> float:
	var m := face(p)
	var n := m.get_blend_shape_count()
	var give := m.get_blend_shape_value(n - 1) * (1. - clampf(m.get_blend_shape_value(n - 2), 0., 1.))
	var open := gap(p) - give * (.07 / .62 if p._v25_face else .022 / .112)
	var o := (.6 * m.get_blend_shape_value(4) if p._v25_face else 1.9 * m.get_blend_shape_value(n - 4)) * minf(open * 5., 1.)
	return (m.get_blend_shape_value(n - 2) + o) / (1. + o)


## Millimetres between the lips as they stand, over the middle of the mouth: the
## widest place, and less than nothing where they overlap. Only for the tests:
## it goes through the whole head.
static func apart(p: Node3D) -> float:
	var m := fit(p)
	var arr := m.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var rest := v.duplicate()
	var shapes := m.mesh.surface_get_blend_shape_arrays(0)
	var relative: bool = m.mesh.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
	for k in shapes.size():
		var much := m.get_blend_shape_value(k)
		if much == 0.: continue
		var to: PackedVector3Array = shapes[k][Mesh.ARRAY_VERTEX]
		for i in v.size(): v[i] += much * (to[i] if relative else to[i] - rest[i])
	# Then the jaw.
	var jaw: int = p._id.MJaw
	var bind := m.skin.get_bind_pose(_bind_of(m.skin, p._bones, jaw))
	var head := m.skin.get_bind_pose(_bind_of(m.skin, p._bones, p._id.Head))
	var turn: Transform3D = head.affine_inverse() * p._bones.get_bone_global_pose(p._id.Head).affine_inverse() * p._bones.get_bone_global_pose(jaw) * bind
	var slot := _bind_of(m.skin, p._bones, jaw)
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var each := bones.size() / v.size()
	# The edges: points of one lip that have the other one beside them.
	var facts: Array = m.mesh.get_meta("mouth")
	var was: PackedVector3Array = m.get_meta("lips").surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var sides := [[], []]
	for i in was.size():
		if not facts[1][i] and absf(was[i].y - facts[2].x) < .008 and absf(was[i].x) < .016 and was[i].z > facts[2].y - .020: sides[0 if facts[0][i] else 1].append(i)
	var rims := [[], []]
	for a: int in sides[0]:
		for b: int in sides[1]:
			if was[a].distance_squared_to(was[b]) > .0011 * .0011: continue
			rims[0].append(a)
			rims[1].append(b)
	var out := -INF
	for x in range(-3, 4):
		var ends := [0., 0.]
		for side in 2:
			var near := .004
			for i: int in rims[side]:
				var off := absf(rest[i].x - x * .004)
				if off >= near: continue
				near = off
				var share := 0.
				for k in each: if bones[i * each + k] == slot: share += weights[i * each + k]
				ends[side] = v[i].lerp(turn * v[i], share).y
		out = maxf(out, (ends[1] - ends[0]) * 1000.)
	return out


static func _bind_of(skin: Skin, bones: Skeleton3D, bone: int) -> int:
	for i in skin.get_bind_count():
		if skin.get_bind_bone(i) == bone or skin.get_bind_name(i) == bones.get_bone_name(bone): return i
	return -1


static func _made(from: ArrayMesh, eye: Vector3) -> ArrayMesh:
	var fitted := from.get_blend_shape_count() == 5
	var arr := from.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var low := PackedByteArray()
	low.resize(v.size())
	var part := PackedByteArray()
	part.resize(v.size())
	var relative := from.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
	if fitted:
		# The lower lip is what goes down when he opens his mouth.
		var down: PackedVector3Array = from.surface_get_blend_shape_arrays(0)[2][Mesh.ARRAY_VERTEX]
		for i in v.size():
			var by := down[i].y if relative else down[i].y - v[i].y
			if by < -.0002: low[i] = 1 if by > -.003 else 2
			# What has no place in the painted chart.
			if uv[i].x > 1.: part[i] = Part.LINING
	else:
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var each := bones.size() / v.size()
		for i in v.size():
			part[i] = _part_of(uv[i])
			# One wall of the cheek has its place among the skin, and is marked.
			if part[i] == Part.SKIN and arr[Mesh.ARRAY_COLOR][i].a > .5: part[i] = Part.BACK
			for k in each: if bones[i * each + k] == 9 and weights[i * each + k] > .5: low[i] = 2 if weights[i * each + k] > .98 else 1
	# Where the lips meet, in the middle: the top of the lower one.
	var meet := Vector2(-INF, 0.)
	var foremost := -INF
	var middle := PackedVector3Array()
	for i in v.size():
		if low[i] != 2 or part[i]: continue
		foremost = maxf(foremost, v[i].z)
		if absf(v[i].x) < .0016: middle.append(v[i])
	for at in middle: if at.z > foremost - .045: meet.x = maxf(meet.x, at.y)
	if meet.x == -INF: return null
	for at in middle: if at.y > meet.x - .002: meet.y = maxf(meet.y, at.z)
	# The rest is only about what lies round the mouth, a third of a head or less.
	var near := PackedInt32Array()
	for i in v.size():
		var at := v[i]
		if absf(at.x) < .062 and absf(at.y - meet.x) < .05 and at.z > meet.y - .049: near.append(i)
	var line := _line(near, v, low, part, meet, fitted)
	var lifted := {}
	if fitted:
		# Under the upper lip a fold hangs down before the teeth, on some of them
		# so far that it looks like a tooth broken off.
		for i in near:
			if not part[i] or low[i] or absf(v[i].x) > .019 or absf(v[i].y - meet.x) > .01 or v[i].z < meet.y - .03: continue
			var by := _along(line, v[i].x).x + .0004 - v[i].y
			if by > 0.: lifted[i] = Vector3(0., by, 0.)
		for i: int in lifted: v[i] += lifted[i]
		arr[Mesh.ARRAY_VERTEX] = v
	var made := _shapes(arr, near, v, low, part, line, HALF[0 if fitted else 1], not fitted)
	if fitted: made.push_front(_brows(v, part, eye))
	else: _shade(arr, v, part, meet)
	var edge := _edge(near, v, part, line, HALF[0 if fitted else 1], .0045 if fitted else .0065)
	arr[Mesh.ARRAY_NORMAL] = _to_the_front(arr[Mesh.ARRAY_NORMAL], edge)
	var out := ArrayMesh.new()
	out.blend_shape_mode = from.blend_shape_mode
	for i in from.get_blend_shape_count(): out.add_blend_shape(from.get_blend_shape_name(i))
	for name_: String in ([("Brow" if fitted else "Pout")] + OWN): out.add_blend_shape(name_)
	var lining := []
	for s in from.get_surface_count():
		var base := arr if s == 0 else from.surface_get_arrays(s)
		var shapes := from.surface_get_blend_shape_arrays(s)
		if s == 0 and not relative: for row: Array in shapes: _follow(row, lifted, edge)
		for k in made.size():
			var row := []
			row.resize(Mesh.ARRAY_MAX)
			var points: PackedVector3Array = base[Mesh.ARRAY_VERTEX]
			if s == 0:
				points = made[k]
				if relative: for i in points.size(): points[i] -= v[i]
			elif relative: points.fill(Vector3.ZERO)
			row[Mesh.ARRAY_VERTEX] = points
			# Normals are kept as directions, in either mode: these stay as they are.
			row[Mesh.ARRAY_NORMAL] = base[Mesh.ARRAY_NORMAL]
			row[Mesh.ARRAY_TANGENT] = base[Mesh.ARRAY_TANGENT]
			shapes.append(row)
		for row: Array in shapes: row.resize(Mesh.ARRAY_MAX)
		if s == 0 and fitted: lining = _take_lining(base, shapes, part, meet, line, from.surface_get_material(0).get_shader_parameter("tone"))
		var s_lods := {}
		if preload("res://game/mobile.gd").on():
			var raw_lods: Dictionary = preload("res://people/phone_mesh.gd").surface_lods(from, s)
			if s == 0 and fitted and not raw_lods.is_empty():
				for lod_edge: float in raw_lods:
					var li: PackedInt32Array = raw_lods[lod_edge]
					var filt := PackedInt32Array()
					for ti in range(0, li.size(), 3):
						var at := v[li[ti]]
						if part[li[ti]] == Part.LINING and absf(at.y - meet.x) <= .02 and absf(at.x) <= .045 and at.z >= meet.y - .05: continue
						filt.append(li[ti]); filt.append(li[ti + 1]); filt.append(li[ti + 2])
					if not filt.is_empty(): s_lods[lod_edge] = filt
			else:
				s_lods = raw_lods
		out.add_surface_from_arrays(from.surface_get_primitive_type(s), base, shapes, s_lods)
		out.surface_set_material(s, from.surface_get_material(s))
		out.surface_set_name(s, from.surface_get_name(s))
	if lining:
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, lining[0], lining[1])
		if _wet == null:
			_wet = ShaderMaterial.new()
			_wet.shader = Shader.new()
			_wet.shader.code = WET
		out.surface_set_material(out.get_surface_count() - 1, _wet)
		out.surface_set_name(out.get_surface_count() - 1, "Lining")
	for key: String in from.get_meta_list(): out.set_meta(key, from.get_meta(key))
	out.set_meta("mouth", [low, part, meet])
	return out


## The stock heads keep the inside of the mouth in one corner of their picture.
static func _part_of(uv: Vector2) -> Part:
	if uv.y < .86: return Part.SKIN
	if uv.x > .2: return Part.EYE
	if uv.x > .109 and uv.y > .92: return Part.BACK
	if uv.y < .8815 or uv.y > .9525: return Part.LINING
	if uv.x > .0325 and uv.x < .0835 and uv.y > .903 and uv.y < .931: return Part.TONGUE
	return Part.UPPER if uv.x > .058 else Part.LOWER


## Height and depth of the line between the lips, every 4 mm from corner to corner.
static func _line(near: PackedInt32Array, v: PackedVector3Array, low: PackedByteArray, part: PackedByteArray, meet: Vector2, fitted: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(17)
	out.fill(meet)
	if not fitted: return out
	# At rest the two edges of these lips are the same points.
	var edge := {}
	for i in near:
		if low[i] and not part[i] and absf(v[i].y - meet.x) < .008 and v[i].z > meet.y - .03: edge[v[i].snappedf(.00005)] = true
	var many := PackedInt32Array()
	many.resize(17)
	var sum := PackedVector2Array()
	sum.resize(17)
	for i in near:
		if low[i] or part[i] or not edge.has(v[i].snappedf(.00005)): continue
		var k := clampi(roundi(v[i].x / .004) + 8, 0, 16)
		sum[k] += Vector2(v[i].y, v[i].z)
		many[k] += 1
	for side: int in [1, -1]:
		var last := meet
		for j in 9:
			var k: int = 8 + side * j
			if many[k]: last = sum[k] / many[k]
			out[k] = last
	return out


static func _along(line: PackedVector2Array, x: float) -> Vector2:
	var at := clampf(x / .004 + 8., 0., 15.999)
	return line[int(at)].lerp(line[int(at) + 1], fposmod(at, 1.))


## The lamps of a film throw no shadows (people/v25/light.gd): the one behind a
## head shone right through it, on teeth and tongue and the edges of the lips.
## Whatever is in a mouth looks to the front, so that only light from there
## gets at it, and the lips do so in part. The red of a point in the mouth says
## how much of its colour is to be seen (people/skin.gdshader): less farther in.
static func _shade(arr: Array, v: PackedVector3Array, part: PackedByteArray, meet: Vector2) -> void:
	var colour: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		if part[i] in [Part.SKIN, Part.EYE]: continue
		var n := normals[i]
		normals[i] = n.lerp(FRONT, .55 if part[i] in [Part.UPPER, Part.LOWER] else .85).normalized()
		var in_ := smoothstep(.004, .030, meet.y - v[i].z + .30 * absf(v[i].x))
		match part[i]:
			Part.UPPER: colour[i].r = lerpf(.5, .03, in_)
			Part.LOWER: colour[i].r = lerpf(.18, .02, in_)
			Part.TONGUE: colour[i].r = lerpf(1., .22, in_)
			Part.LINING: colour[i].r = lerpf(.7, .10, in_)
			Part.BACK: colour[i].r = .13
	arr[Mesh.ARRAY_COLOR] = colour
	arr[Mesh.ARRAY_NORMAL] = normals


## The points along the edges of the lips, and how near to them each is.
static func _edge(near: PackedInt32Array, v: PackedVector3Array, part: PackedByteArray, line: PackedVector2Array, half: float, within: float) -> Dictionary:
	var out := {}
	for i in near:
		if part[i]: continue
		var u := v[i].y - _along(line, v[i].x).x
		if absf(u) < within * 2.1: out[i] = _near(u, within) * exp(-pow(maxf(absf(v[i].x) / half - .9, 0.) / .3, 2.))
	return out


## The lips themselves, from their edges outward.
static func _to_the_front(normals: PackedVector3Array, edge: Dictionary) -> PackedVector3Array:
	for i: int in edge:
		var n := normals[i]
		normals[i] = n.lerp(Vector3(n.x * .3, n.y * .75, maxf(n.z, 0.) + .4), edge[i]).normalized()
	return normals


## What was changed on the head at rest is changed in the shapes it came with.
static func _follow(row: Array, lifted: Dictionary, edge: Dictionary) -> void:
	row[Mesh.ARRAY_NORMAL] = _to_the_front(row[Mesh.ARRAY_NORMAL], edge)
	var points: PackedVector3Array = row[Mesh.ARRAY_VERTEX]
	for i: int in lifted: points[i] += lifted[i]
	row[Mesh.ARRAY_VERTEX] = points


## Behind the painted lips the fitted heads go on in the plain colour of the
## skin, in folds that showed as pale flaps as soon as a mouth opened. They are
## taken out of the face and become what they are: wet and red, dark farther in.
static func _take_lining(base: Array, shapes: Array, part: PackedByteArray, meet: Vector2, line: PackedVector2Array, tone: Color) -> Array:
	var v: PackedVector3Array = base[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = base[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	var taken := PackedInt32Array()
	var place := {}
	var order := PackedInt32Array()
	for t in range(0, index.size(), 3):
		var at := v[index[t]]
		if part[index[t]] != Part.LINING or absf(at.y - meet.x) > .02 or absf(at.x) > .045 or at.z < meet.y - .05:
			for k in 3: kept.append(index[t + k])
			continue
		for k in 3:
			var i := index[t + k]
			if not place.has(i):
				place[i] = order.size()
				order.append(i)
			taken.append(place[i])
	if order.is_empty(): return []
	base[Mesh.ARRAY_INDEX] = kept
	var inner := []
	inner.resize(Mesh.ARRAY_MAX)
	for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]: inner[kind] = _some(base[kind], order, v.size())
	for i in inner[Mesh.ARRAY_NORMAL].size(): inner[Mesh.ARRAY_NORMAL][i] = inner[Mesh.ARRAY_NORMAL][i].lerp(FRONT, .85).normalized()
	var rim := Color(tone.r * .60, tone.g * .36, tone.b * .36)
	var colours := PackedColorArray()
	for i in order:
		var at := v[i]
		colours.append(rim.srgb_to_linear().lerp(Color("1f0c0b").srgb_to_linear(), smoothstep(.0, .0075, _along(line, at.x).y - at.z)))
	inner[Mesh.ARRAY_COLOR] = colours
	inner[Mesh.ARRAY_INDEX] = taken
	var forms := []
	for row: Array in shapes:
		var form := []
		form.resize(Mesh.ARRAY_MAX)
		form[Mesh.ARRAY_VERTEX] = _some(row[Mesh.ARRAY_VERTEX], order, v.size())
		form[Mesh.ARRAY_NORMAL] = inner[Mesh.ARRAY_NORMAL]
		forms.append(form)
	return [inner, forms]


static func _some(all: Variant, order: PackedInt32Array, count: int) -> Variant:
	var out: Variant = all.slice(0, 0)
	var each: int = all.size() / count
	for i in order: for k in each: out.append(all[i * each + k])
	return out


## Where every point goes: with the mouth pushed forward (only for a head that
## has no such shape), drawn wide, pressed, and with the lower lip at the teeth.
## The lining goes with the lips it hangs on, or it tears off at the corners.
static func _shapes(arr: Array, near: PackedInt32Array, v: PackedVector3Array, low: PackedByteArray, part: PackedByteArray, line: PackedVector2Array, half: float, pout: bool) -> Array[PackedVector3Array]:
	var ahead := v.duplicate()
	var wide := v.duplicate()
	var press := v.duplicate()
	var tuck := v.duplicate()
	# How far either lip goes past where they meet, for an m: at rest these
	# lips are up to a millimetre apart, and an ee lifts the upper one.
	var over := .0011 if pout else .0013
	for i in near:
		var at := v[i]
		var u := at.y - _along(line, at.x).x
		if not part[i] in [Part.SKIN, Part.LINING]: continue
		var x := at.x / half
		var a := absf(x)
		var beyond := maxf(a - 1., 0.)
		var mid := clampf(1. - x * x, 0., 1.)
		var under := low[i] > 0 or u < -.0012
		# How near to the line between the lips: exp(-(u / within)^2), for the
		# many widths it is wanted in. There are thousands of points.
		var far := -u * u
		if pout: ahead[i].z += .0062 * exp(-pow(a / .95, 2.)) * exp(far * 5102.)
		wide[i] += Vector3((x if a < 1. else signf(x) * exp(-4. * beyond * beyond)) * half * .17 * exp(far * 2770.), 0.,
			-.0044 * pow(minf(a, 1.), 2.) * exp(-1.5625 * beyond * beyond) * exp(far * 3460.))
		if absf(u) > .026: continue
		wide[i].y += -.12 * u * exp(far * 12346.) * exp(-pow(maxf(a - .8, 0.) / .4, 2.)) + (0. if under else .0009 * exp(far * 20408.) * mid)
		if mid == 0.: continue
		press[i] += Vector3(0., -.32 * u * exp(far * 23669.) + (over if under else -over) * exp(far * 49383.), .0008 * _near(u + .013, .006) - .0019 * exp(far * 33058.)) * sqrt(mid)
		tuck[i] += (Vector3(0., .0030 * exp(far * 12346.), -.0052 * exp(far * 23669.)) if under else Vector3(0., .0019 * exp(far * 15625.), .0006 * exp(far * 27778.))) * mid
	var out: Array[PackedVector3Array] = [wide, press, tuck]
	if not pout: return out
	# The stock lips stand a hair apart at rest, with the teeth showing between
	# them. They are brought together for good, and an m presses on from there.
	for i in near:
		var by := press[i] - v[i]
		if by == Vector3.ZERO: continue
		press[i] = v[i] + 1.15 * by
		by *= .55
		v[i] += by
		ahead[i] += by
		wide[i] += by
		tuck[i] += by
	out.push_front(ahead)
	arr[Mesh.ARRAY_VERTEX] = v
	return out


## The brows lifted by five millimetres and a half, the outer half a little more,
## and the forehead pushed together above them. The lids stay where they are.
static func _brows(v: PackedVector3Array, part: PackedByteArray, eye: Vector3) -> PackedVector3Array:
	var out := v.duplicate()
	for i in v.size():
		var at := v[i]
		var up := at.y - eye.y
		var a := absf(at.x)
		if part[i] or up < .008 or up > .075 or a > .068 or at.z < eye.z - .055: continue
		var much := smoothstep(.008, .022, up) * (1. if up < .026 else _near(up - .026, .022)) * smoothstep(.068, .046, a) * (.8 + .3 * smoothstep(.012, .04, a))
		out[i].y += .0055 * much
	return out


static func _near(u: float, within: float) -> float:
	return exp(-pow(u / within, 2.))
