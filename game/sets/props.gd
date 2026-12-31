extends RefCounted
## A small prop is one mesh, including its fasteners, seams and edge wear.
## All dimensions are in metres. Kept local to the scene that needs it.
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colours := PackedColorArray()
var _indices := PackedInt32Array()
var _uv := PackedVector2Array()
var _half := PackedVector2Array()
## What the next piece is made of, by its number in gear.gdshader. A prop
## that never says so keeps the plain material it always had.
const STUFF := {"moulded":0,"cloth":1,"steel":2,"bare":3,"rubber":4,"wood":5,"web":6,"glaze":7,"straw":8,"paper":9,"camo":10,"paint":11,"screen":12,"soil":13}
var of := "" :
	set(value):
		of = value
		_made_of = value != "" or _made_of
var _made_of := false
var dusty := .35

func _append(mesh:Mesh, at:Vector3, tint:String, axes:=Basis.IDENTITY) -> void:
	var a:=mesh.surface_get_arrays(0)
	var start:=_points.size()
	var pts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var colour:=Color(tint).srgb_to_linear()
	if of != "": colour.a = STUFF[of]/16.
	# Where on its face each corner of a box lies, for the wear of edges.
	var half:Vector3=(mesh as BoxMesh).size*.5 if mesh is BoxMesh else Vector3.ZERO
	var normal:=axes.inverse().transposed()
	for i in pts.size():
		_points.append(axes*pts[i]+at)
		_normals.append((normal*normals[i]).normalized())
		_colours.append(colour)
		if half==Vector3.ZERO:
			_uv.append(Vector2.ZERO)
			_half.append(Vector2.ZERO)
		else:
			var n:=normals[i].abs()
			var p:=pts[i]
			if n.x>.5:
				_uv.append(Vector2(p.z,p.y))
				_half.append(Vector2(half.z,half.y))
			elif n.y>.5:
				_uv.append(Vector2(p.x,p.z))
				_half.append(Vector2(half.x,half.z))
			else:
				_uv.append(Vector2(p.x,p.y))
				_half.append(Vector2(half.x,half.y))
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
	if _made_of:
		# Surfaces laid in point by point carry no place on a face.
		_uv.resize(_points.size())
		_half.resize(_points.size())
		a[Mesh.ARRAY_TEX_UV]=_uv
		a[Mesh.ARRAY_TEX_UV2]=_half
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	if _made_of:
		out.surface_set_material(0,stuff(dusty))
		return out
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.roughness=.78
	m.metallic_specular=.29
	out.surface_set_material(0,m)
	return out


## Turned on a lathe: [radius, height] from one end to the other, about `axes`.y.
func lathe(profile:Array,at:Vector3,tint:String,axes:=Basis.IDENTITY,sides:=32) -> void:
	var start:=_points.size()
	var n:=profile.size()
	for i in sides+1:
		var a:=TAU*i/sides
		var way:=Vector3(cos(a),0,sin(a))
		for j in n:
			var here:=Vector2(profile[j][0],profile[j][1])
			var run:=Vector2(profile[mini(j+1,n-1)][0],profile[mini(j+1,n-1)][1])-Vector2(profile[maxi(j-1,0)][0],profile[maxi(j-1,0)][1])
			var up:=(way*-run.y+Vector3.UP*run.x).normalized()
			point(at+axes*(way*here.x+Vector3.UP*here.y),(axes*up).normalized(),Color(tint))
			if i==sides or j==n-1:continue
			var k:=start+i*n+j
			for t:int in [k,k+1,k+n,k+n,k+1,k+n+1]:_indices.append(t)


## The material of gear.gdshader. With a colour it is for meshes that have none.
static func stuff(dust:=.35,made:="",tint:=Color.TRANSPARENT) -> ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=preload("res://game/sets/gear.gdshader")
	m.set_shader_parameter("surface_albedo",load("res://art/materials/albedo.webp"))
	m.set_shader_parameter("surface_relief",load("res://art/materials/relief.webp"))
	m.set_shader_parameter("surface_stain",load("res://art/materials/cloud.png"))
	m.set_shader_parameter("dusty",dust)
	if made!="":
		m.set_shader_parameter("tint",Color(tint,1.))
		m.set_shader_parameter("stuff",float(STUFF[made]))
	return m


## Points of a surface made by hand go straight in, with their material.
func point(at:Vector3,normal:Vector3,tint:Color) -> void:
	_uv.append(Vector2.ZERO)
	_half.append(Vector2.ZERO)
	_points.append(at)
	_normals.append(normal)
	_colours.append(Color(tint.srgb_to_linear(),STUFF[of]/16. if of!="" else 1.))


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

