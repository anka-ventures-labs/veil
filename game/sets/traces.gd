extends MeshInstance3D
## Stone Ford. One piece of evidence in the world and in the insert shot.
## The meshes have no physics bodies. Taking a clue leaves its approach
## clear for the player, the horses and the route markers.
var game: Node3D
var _exhibit := ""
var _parts := {}

const WEB := "191d20"
const EDGE := "404144"
const IRON := "b4b3ab"
const STITCH := "eb701f"
const RICE := "c8ad50"
const LEAF := "7a8b37"
const CORD := "af864f"
const THREAD := "c22013"
const LIGHT := "fc572a"

func refresh(scene := "") -> void:
	var what := ""
	var ride: Dictionary = game.missions.step_of("first_horse")
	var farm: Dictionary = game.missions.step_of("red_thread")
	if scene == "found_here" or ride.get("id","") == "search": what = "belt"
	if scene == "six_knots" or farm.get("id","") in ["down","knot"]: what = "knots"
	if _exhibit == what: return
	_exhibit = what
	mesh = null
	if what == "": return
	var site: Dictionary = game.world.place("storm_field" if what == "belt" else "farm_well")
	if site.is_empty():
		_exhibit = ""
		return
	var axes := Basis(Vector3.UP,site.yaw)
	var at: Vector3 = site.at
	if what == "belt":
		at -= axes.x * 4.
		var ray:Dictionary = game.ray(at + Vector3.UP * 2.2,at - Vector3.UP * 6.,1)
		if ray: at = ray.position
		_belt()
	else:
		_line()
	global_transform = Transform3D(axes,at)
	var all := ArrayMesh.new()
	for color: String in _parts:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = .37 if color == IRON else .84
		if color == IRON: mat.metallic = .63
		var tool: SurfaceTool = _parts[color]
		tool.set_material(mat)
		tool.commit(all)
	mesh = all
	_parts.clear()


func _append(piece: PrimitiveMesh, at: Vector3, color: String, pose := Basis.IDENTITY) -> void:
	if not _parts.has(color):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parts[color] = st
	_parts[color].append_from(piece,0,Transform3D(pose,at))


func _block(at: Vector3, size: Vector3, color: String, turn := .0) -> void:
	var b := BoxMesh.new()
	b.size = size
	_append(b,at,color,Basis(Vector3.BACK,turn))


func _string(a: Vector3,b: Vector3,radius: float,color: String, taper := 1.) -> void:
	var m := CylinderMesh.new()
	m.radial_segments = 8
	m.rings = 1
	m.bottom_radius = radius
	m.top_radius = radius * taper
	m.height = a.distance_to(b) + .0006
	_append(m,(a+b)*.5,color,Basis(Quaternion(Vector3.UP,(b-a).normalized())))


func _bulb(at: Vector3, radius: float, color: String, scale_y := 1.) -> void:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.
	m.radial_segments = 9
	m.rings = 5
	_append(m,at,color,Basis.from_scale(Vector3(1.,scale_y,1.)))


# A folded ribbon. Use the same path to place the edge binding and
# stitches, so that they never separate when changing the curve.
func _fold(points:Array) -> void:
	for i in points.size()-1:
		var start:Vector3=points[i]
		var end:Vector3=points[i+1]
		var along := (end-start).normalized()
		var width := Vector3(.335,.0,.942).slide(along).normalized().rotated(along,.17*sin(i*.87))
		var up := width.cross(along)
		var web := BoxMesh.new()
		web.size = Vector3(start.distance_to(end)+.004,.007,.063)
		_append(web,(start+end)*.5,WEB,Basis(along,up,width))
		for side:float in [-1.,1.]:
			var hem := width*side
			_string(start+hem*.030,end+hem*.030,.0018,EDGE)
			if start.x < -.115 or end.x > .138: continue
			var stitches := maxi(1,roundi(start.distance_to(end)/.009))
			for j in stitches:
				var x := start.lerp(end,j/float(stitches)) + hem*.018 + up*.004
				_string(x,x+along*.0057,.0014,STITCH)
		for j in 5:
			var row := start.lerp(end,j/5.)+up*.0033
			_string(row-width*.025,row+width*.025,.00063,EDGE)


func _belt() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 621
	var top := Vector3(0,.533,0)
	_string(Vector3.DOWN*.011,top,.006,RICE,.55)
	# A bent fan of leaves, and grain hanging under its own weight.
	for i in 8:
		var which := Vector3.RIGHT.rotated(Vector3.UP,float(i)*2.4)
		var start := Vector3.UP * (.024+.046*i)
		var high := rng.randf_range(.071,.178)
		var far := rng.randf_range(.103,.248)
		if i in [1,2,4]: which.z=-absf(which.z)
		for j in 7:
			var t := (j+1)/7.
			var tip := which * (far*t*t) + Vector3.UP * (.024+.046*i+high*sin(t*2.38))
			_string(start,tip,.002 + sin(t*2.82)*.003,LEAF,.24 if j==6 else 1.)
			start = tip
	var mid := top
	for i in 9:
		var tip := mid + Vector3(.018,.014-.0044*i,-.004)
		_string(mid,tip,.0026,RICE,.83)
		for side:float in [-1.,1.]:
			var seed_at := tip + Vector3(-.003,-rng.randf_range(.013,.036),side*.013)
			_string(tip,seed_at,.0016,RICE)
			_bulb(seed_at,.0049,RICE,1.91)
		mid=tip
	for i in 56:
		var base := Vector3(rng.randf_range(-.81,.81),-.025,rng.randf_range(-.62,.33))
		if base.z>.0 and absf(base.x)<.45:continue
		var high := rng.randf_range(.057,.134)
		var angle := rng.randf_range(-1.,1.)
		for j in 3:
			var off:=Vector3(.012*j,.0,.008*j)
			_string(base+off,base+off+Vector3(.057*angle,high*rng.randf_range(.7,1.24),-.01),.004,LEAF if j==1 else RICE,.68)
		if i%2==0:
			var start :=base+Vector3.UP*.031
			_string(start,start+Vector3(.097*angle,.001,.072),.004,RICE,.33)
	var strip := [
		Vector3(-.471,.009,.194),Vector3(-.391,.016,.168),Vector3(-.337,.033,.136),
		Vector3(-.281,.061,.112),Vector3(-.227,.105,.087),Vector3(-.178,.163,.064),
		Vector3(-.118,.225,.043),Vector3(-.071,.259,.025),Vector3(-.032,.277,.012),
		Vector3(.0,.281,.0),Vector3(.044,.273,-.018),Vector3(.086,.249,-.032),Vector3(.132,.216,-.048)]
	_fold(strip)
	var tongue: Vector3 = strip[-1]
	_block(tongue+Vector3(.024,-.022,0),Vector3(.09,.016,.067),IRON,-.65)
	_block(tongue+Vector3(.061,-.05,0),Vector3(.082,.031,.079),WEB,-.69)
	_block(tongue+Vector3(.069,-.037,0),Vector3(.053,.008,.065),EDGE,-.69)
	_block(tongue+Vector3(.066,-.031,0),Vector3(.037,.007,.053),STITCH,-.69)
	_block(tongue+Vector3(.08,-.049,0),Vector3(.004,.01,.049),WEB,-.69)
	_fold([tongue+Vector3(.087,-.075,.0),Vector3(.242,.102,-.046),Vector3(.267,.051,-.07),Vector3(.31,.024,-.095),Vector3(.432,.009,-.137)])
	for i in 12:
		var t := Vector3(.002*(i-6),0.,(i-6)*.005)
		_string(strip[0]+t,strip[0]+t*1.17+Vector3(rng.randf_range(-.04,-.014),.004*sin(i),.021),.002,WEB)


func _line() -> void:
	# The rope runs from the drum to the moulded lip, then onto the
	# raised stone apron. The free end of the tally is waxed flat.
	var start := Vector3(.13,1.235,.031)
	var lip := Vector3(.138,.643,.571)
	var end := Vector3(.148,.58,.646)
	var foot := Vector3(.157,.154,.681)
	var strand := [start,lip,Vector3(.143,.622,.618),end,foot,Vector3(.203,.11,.71),Vector3(.31,.104,.783)]
	for i in strand.size()-1:
		var a:Vector3=strand[i]
		var b:Vector3=strand[i+1]
		_string(a,b,.016,CORD)
		var along := (b-a).normalized()
		var passes := maxi(2,roundi(a.distance_to(b)*120.))
		var edge := along.cross(Vector3.RIGHT).normalized()*.015
		var prev := a + edge
		for j in range(1,passes+1):
			var p := a.lerp(b,j/float(passes)) + edge.rotated(along,TAU*j/6.)
			_string(prev,p,.0028,"956e46")
			prev = p
	for i in 3:
		var loop := TorusMesh.new()
		loop.inner_radius = .012
		loop.outer_radius = .024
		loop.rings = 16
		loop.ring_segments = 7
		_append(loop,end-Vector3(0,.009*(i+1),0),THREAD)
	var last := end+Vector3(.013,-.018,.012)
	for i in 6:
		var knot := Vector3(.188+.017*sin(i*.87),.518-.05*i,.678+.006*cos(i*1.72)+.006*i)
		_string(last,knot,.005,THREAD)
		_bulb(knot,.013,THREAD,.93)
		_string(knot+Vector3(-.009,-.005,.009),knot+Vector3(.009,.005,.009),.004,LIGHT)
		last=knot
	_string(last,last+Vector3(.012,-.046,.009),.005,THREAD)
	_block(last+Vector3(.014,-.052,.009),Vector3(.017,.026,.006),LIGHT,.18)
