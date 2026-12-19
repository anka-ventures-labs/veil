extends RefCounted
# Batch flat-shaded geometry by material, keeping each district to a few draw calls.
var verts := PackedVector3Array()
var norms := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var origin := Vector3.ZERO
var frame := Basis.IDENTITY

func at(p: Vector3, angle := 0.0):
	origin = p
	frame = Basis(Vector3.UP, angle)

func face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color):
	var k = verts.size()
	var n = (c-a).cross(b-a).normalized()
	for v in [a,b,c,d]:
		verts.append(v)
		norms.append(n)
		colors.append(col)
	indices.append_array(PackedInt32Array([k,k+1,k+2,k,k+2,k+3]))

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color):
	face(origin+frame*a,origin+frame*b,origin+frame*c,origin+frame*d,col)

func box(p: Vector3,s: Vector3,col: Color,rot := Basis.IDENTITY):
	var base = origin+frame*p
	var m = frame*rot
	var x = m.x*s.x*0.5
	var y = m.y*s.y*0.5
	var z = m.z*s.z*0.5
	var a = base-x-y-z
	var b = base+x-y-z
	var c = base+x-y+z
	var d = base-x-y+z
	y *= 2
	face(a,b,b+y,a+y,col)
	face(b,c,c+y,b+y,col)
	face(c,d,d+y,c+y,col)
	face(d,a,a+y,d+y,col)
	face(a+y,b+y,c+y,d+y,col)
	face(d,c,b,a,col)

func beam(a: Vector3,b: Vector3,w: float,col: Color,depth := -1.0):
	if a.is_equal_approx(b): return
	box((a+b)*0.5, Vector3(w,a.distance_to(b),w if depth<0 else depth), col, Basis(Quaternion(Vector3.UP,(b-a).normalized())))

func tube(a: Vector3,b: Vector3,r: float,t: float,col: Color,sides := 8):
	var m = frame*Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	var u = origin+frame*a
	var v = origin+frame*b
	var prev = m.x
	for i in range(1,sides+1):
		var angle = i*TAU/sides
		var dir = m.x*cos(angle)+m.z*sin(angle)
		face(u+prev*r,u+dir*r,v+dir*t,v+prev*t,col)
		if t>0: face(v,v+prev*t,v+dir*t,v,col)
		if r>0: face(u,u+dir*r,u+prev*r,u,col)
		prev = dir

func build(parent: Node3D, unlit := false, label := "Geometry") -> MeshInstance3D:
	if verts.is_empty(): return null
	var node = MeshInstance3D.new()
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=norms
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if unlit:
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.surface_set_material(0,mat)
	node.name = label
	node.mesh = mesh
	parent.add_child(node)
	return node
