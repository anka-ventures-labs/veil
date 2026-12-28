extends RefCounted
## A small prop is one mesh, including its fasteners, seams and edge wear.
## All dimensions are in metres. Kept local to the scene that needs it.
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colours := PackedColorArray()
var _indices := PackedInt32Array()

func _append(mesh:Mesh, at:Vector3, tint:String, axes:=Basis.IDENTITY) -> void:
	var a:=mesh.surface_get_arrays(0)
	var start:=_points.size()
	var pts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var colour:=Color(tint).srgb_to_linear()
	var normal:=axes.inverse().transposed()
	for i in pts.size():
		_points.append(axes*pts[i]+at)
		_normals.append((normal*normals[i]).normalized())
		_colours.append(colour)
	for i:int in a[Mesh.ARRAY_INDEX]: _indices.append(start+i)


func box(size:Vector3,at:Vector3,tint:String,angles:=Vector3.ZERO) -> void:
	var shape:=BoxMesh.new()
	shape.size=size
	_append(shape,at,tint,Basis.from_euler(angles))


func bar(start:Vector3,end:Vector3,width:float,depth:float,tint:String,outward:=Vector3.BACK) -> void:
	var m:=BoxMesh.new()
	var axis:=(end-start).normalized()
	var side:=axis.cross(outward).normalized()
	if side.length_squared()<.01: side=axis.cross(Vector3.UP).normalized()
	m.size=Vector3(width,start.distance_to(end)+.0006,depth)
	_append(m,(start+end)*.5,tint,Basis(side,axis,side.cross(axis)))


func cone(a:Vector3,b:Vector3,r:float,tint:String,taper:=1.,sides:=10) -> void:
	var p:=CylinderMesh.new()
	p.radial_segments=sides
	p.rings=1
	p.bottom_radius=r
	p.top_radius=r*taper
	p.height=a.distance_to(b)+.0005
	_append(p,(a+b)*.5,tint,Basis(Quaternion(Vector3.UP,(b-a).normalized())))


func oval(at:Vector3,r:Vector3,tint:String,rot:=Vector3.ZERO,n:=12) -> void:
	var shape:=SphereMesh.new()
	shape.radius=1.
	shape.height=2.
	shape.radial_segments=n
	shape.rings=maxi(4,n/2)
	_append(shape,at,tint,Basis.from_euler(rot)*Basis.from_scale(r))


func disc(at:Vector3,r:float,width:float,tint:String,rot:=Vector3.ZERO) -> void:
	var ring:=TorusMesh.new()
	ring.inner_radius=r-width
	ring.outer_radius=r+width
	ring.rings=28
	ring.ring_segments=7
	_append(ring,at,tint,Basis.from_euler(rot))


func mesh() -> ArrayMesh:
	var out:=ArrayMesh.new()
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=_points
	a[Mesh.ARRAY_NORMAL]=_normals
	a[Mesh.ARRAY_COLOR]=_colours
	a[Mesh.ARRAY_INDEX]=_indices
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.roughness=.78
	m.metallic_specular=.29
	out.surface_set_material(0,m)
	return out


func build(parent:Node3D,at:=Vector3.ZERO,rot:=Vector3.ZERO) -> MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.mesh=mesh()
	piece.position=at
	piece.rotation=rot
	parent.add_child(piece)
	return piece


static func lamp(parent:Node3D,at:Vector3,color:String,reach:float,power:float) -> OmniLight3D:
	var l:=OmniLight3D.new()
	l.omni_range=reach
	l.omni_attenuation=1.23
	l.light_color=Color(color)
	l.light_energy=power
	l.light_specular=.41
	parent.add_child(l)
	l.position=at
	return l


static func ink(on:Node3D,txt:String,at:Vector3,col:String,pixels:float,rotation:=Vector3.ZERO) -> Label3D:
	var mark:=Label3D.new()
	mark.text=txt
	mark.font_size=42
	mark.pixel_size=pixels/42.
	mark.modulate=Color(col)
	mark.outline_size=0
	mark.shaded=true
	mark.double_sided=false
	mark.position=at
	mark.rotation=rotation
	on.add_child(mark)
	return mark

