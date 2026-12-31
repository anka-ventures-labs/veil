extends RefCounted
## Lips for whoever speaks in a film. The heads come with a jaw that drops, and
## some with a smile and a pout; none can narrow or widen the mouth, press the
## lips or bring the lower one under the teeth. Those are worked out here from
## the head itself, whichever it is, when a scene begins: from where the lower
## lip parts from the upper one. Nothing is stored and no head has to change.
##
## A face that a player only meets in the street keeps the mesh it has.
const OWN := ["Wide", "Press", "Tuck"]
## Half the width of a mouth: the fitted heads', and that of the others.
const HALF := [.0265, .024]
static var _done := {}


## The part of him that has the mouth.
static func face(p: Node3D) -> MeshInstance3D:
	if p._v25_face: return p._v25_face
	for m: MeshInstance3D in p._near:
		# One that has his lips already is a mesh of its own, without a file.
		if m.has_meta("lips") or m.mesh and m.mesh.resource_path.get_file().begins_with("head_"): return m
	return null


## Gives him lips, once for every head, and says whether he has them.
static func fit(p: Node3D) -> MeshInstance3D:
	var m := face(p)
	if m == null: return null
	if not m.has_meta("lips"):
		if not _done.has(m.mesh): _done[m.mesh] = _made(m.mesh)
		if _done[m.mesh] == null: return null
		m.set_meta("lips", m.mesh)
		m.mesh = _done[m.mesh]
	return m


## His own head again, for the game after the film.
static func undo(p: Node3D) -> void:
	for m: MeshInstance3D in p._near + [p._v25_face]:
		if m == null or not m.has_meta("lips"): continue
		for i in range(m.get_blend_shape_count() - (OWN.size() if m == p._v25_face else 4), m.get_blend_shape_count()): m.set_blend_shape_value(i, 0.)
		m.mesh = m.get_meta("lips")
		m.remove_meta("lips")


static func forget() -> void:
	_done.clear()


## The mouth of one moment. All from 0 to 1; a shout may open it further.
static func shape(p: Node3D, open: float, round_: float, wide: float, press: float, tuck: float, smile: float) -> void:
	var m := fit(p)
	# From an ee to an oo the corners travel, and the rest goes with them.
	var corners := wide * (1. - round_) - 1.35 * round_
	if p._v25_face:
		var gap := .62 * open + .07 * tuck
		p._bones.set_bone_pose_rotation(p._id.MJaw, Quaternion(Vector3.RIGHT, float(m.mesh.get_meta("hinge", .119)) * gap + .003))
		m.set_blend_shape_value(2, gap)
		m.set_blend_shape_value(3, smile * (1. - minf(gap, 1.) * .57) * (1. - .6 * round_))
		m.set_blend_shape_value(4, round_)
	else:
		p._bones.set_bone_pose_rotation(p._id.MJaw, Quaternion(Vector3.RIGHT, .112 * open + .022 * tuck + .003))
		if m == null: return
		m.set_blend_shape_value(m.get_blend_shape_count() - 4, round_)
	var n := m.get_blend_shape_count()
	m.set_blend_shape_value(n - 3, corners)
	m.set_blend_shape_value(n - 2, press)
	m.set_blend_shape_value(n - 1, tuck)


## How far the lips are apart by the shapes that are set, for the tests: the
## jaw and what lifts and lowers the lips, in shares of an ah.
static func gap(p: Node3D) -> float:
	var m := face(p)
	if p._v25_face: return m.get_blend_shape_value(2) / .62
	return (p._bones.get_bone_pose_rotation(p._id.MJaw).get_angle() - .003) / .112


static func _made(from: ArrayMesh) -> ArrayMesh:
	var fitted := from.get_blend_shape_count() == 5
	var arr := from.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var low := PackedByteArray()
	low.resize(v.size())
	var skin := PackedByteArray()
	skin.resize(v.size())
	skin.fill(1)
	var relative := from.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
	if fitted:
		# The lower lip is what goes down when he opens his mouth.
		var down: PackedVector3Array = from.surface_get_blend_shape_arrays(0)[2][Mesh.ARRAY_VERTEX]
		for i in v.size():
			if (down[i].y if relative else down[i].y - v[i].y) < -.003: low[i] = 1
	else:
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var each := bones.size() / v.size()
		for i in v.size():
			# Teeth and tongue have a corner of the picture to themselves.
			if uv[i].y > .86: skin[i] = 0
			else:
				for k in each: if bones[i * each + k] == 9 and weights[i * each + k] > .98: low[i] = 1
	# Where the lips meet, in the middle: the top of the lower one.
	var meet := Vector2(-INF, 0.)
	var foremost := -INF
	for i in v.size(): if low[i] and skin[i]: foremost = maxf(foremost, v[i].z)
	for i in v.size():
		if low[i] and skin[i] and absf(v[i].x) < .0016 and v[i].z > foremost - .045 and v[i].y > meet.x: meet.x = v[i].y
	if meet.x == -INF: return null
	for i in v.size():
		if low[i] and skin[i] and absf(v[i].x) < .0016 and v[i].y > meet.x - .002: meet.y = maxf(meet.y, v[i].z)
	# No cheek throws a shadow into these mouths, and a low sun lights the last
	# teeth like lamps. What lies deeper than the front ones is turned away from it.
	var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	if not fitted:
		for i in v.size():
			if skin[i] or absf(v[i].y - meet.x) > .022: continue
			var deep := smoothstep(.012, .024, meet.y - v[i].z + .35 * absf(v[i].x))
			normals[i] = normals[i].lerp(Vector3(0., -.35, -.94), deep).normalized()
	var made := _shapes(v, low, skin, meet, HALF[0 if fitted else 1], not fitted)
	var out := ArrayMesh.new()
	out.blend_shape_mode = from.blend_shape_mode
	for i in from.get_blend_shape_count(): out.add_blend_shape(from.get_blend_shape_name(i))
	for name_: String in (OWN if fitted else ["Pout"] + OWN): out.add_blend_shape(name_)
	for s in from.get_surface_count():
		var base := from.surface_get_arrays(s)
		if s == 0: base[Mesh.ARRAY_NORMAL] = normals
		var shapes := from.surface_get_blend_shape_arrays(s)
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
		out.add_surface_from_arrays(from.surface_get_primitive_type(s), base, shapes)
		out.surface_set_material(s, from.surface_get_material(s))
		out.surface_set_name(s, from.surface_get_name(s))
	for key: String in from.get_meta_list(): out.set_meta(key, from.get_meta(key))
	return out


## Where every point goes: with the mouth pushed forward (only for a head that
## has no such shape), drawn wide, pressed, and with the lower lip at the teeth.
static func _shapes(v: PackedVector3Array, low: PackedByteArray, skin: PackedByteArray, meet: Vector2, half: float, pout: bool) -> Array[PackedVector3Array]:
	var ahead := v.duplicate()
	var wide := v.duplicate()
	var press := v.duplicate()
	var tuck := v.duplicate()
	for i in v.size():
		var at := v[i]
		var u := at.y - meet.x
		if not skin[i] or absf(u) > .05 or absf(at.x) > .062 or at.z < meet.y - .049: continue
		var x := at.x / half
		var a := absf(x)
		var beyond := maxf(a - 1., 0.)
		var mid := clampf(1. - x * x, 0., 1.)
		var under := low[i] == 1 or u < -.0012
		if pout: ahead[i].z += .0062 * exp(-pow(a / .95, 2.)) * _near(u, .014)
		wide[i] += Vector3((x if a < 1. else signf(x) * exp(-pow(beyond / .5, 2.))) * half * .17 * _near(u, .019),
			-.12 * u * _near(u, .009) * exp(-pow(maxf(a - .8, 0.) / .4, 2.)) + (0. if under else .0009 * _near(u, .007) * mid),
			-.0026 * pow(minf(a, 1.), 2.) * exp(-pow(beyond / .6, 2.)) * _near(u, .015))
		var lips := sqrt(mid)
		press[i] += Vector3(0., -.32 * u * _near(u, .0065), .0008 * _near(u + .013, .006) - .0019 * _near(u, .0055)) * lips
		tuck[i] += (Vector3(0., .0030 * _near(u, .009), -.0052 * _near(u, .0065)) if under else Vector3(0., .0019 * _near(u, .008), .0006 * _near(u, .006))) * mid
	var out: Array[PackedVector3Array] = [wide, press, tuck]
	if pout: out.push_front(ahead)
	return out


static func _near(u: float, within: float) -> float:
	return exp(-pow(u / within, 2.))
