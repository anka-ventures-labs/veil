extends Node3D
## The country round the town, out to fifteen kilometres.
##   var hills := Hills.build(); add_child(hills); hills.bind(rig)
## It leaves out the country that world/country.gd lays, meets it at its edge,
## and has no collision.

const FOLDER := "res://art/hills/"
const Hills := preload("res://nature/hills.gd")
const Trees := preload("res://nature/trees.gd")
const Materials := preload("res://world/materials.gd")
const COUNTRY := Rect2(-448, -512, 1088, 960)

static var _book: Dictionary
var material: ShaderMaterial
var rig: Node
var _with: Array[ShaderMaterial] = []


static func book() -> Dictionary:
	if _book.is_empty():
		_book = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "hills.json"))
	return _book

## How high the hills stand over the plain, in radians, toward a direction
## on the ground. For the hour at which the town loses the sun.
static func skyline(toward: Vector3) -> float:
	var line: Array = book().skyline
	var bearing := fposmod(rad_to_deg(atan2(toward.x, -toward.z)), 360.0)
	var i := int(bearing)
	return deg_to_rad(lerpf(line[i % 360], line[(i + 1) % 360], bearing - i))

static func build() -> Node3D:
	var made := Hills.new()
	made.name = "hills"
	made._make()
	return made

func _make() -> void:
	material = Materials.dress(preload("res://nature/hills.gdshader"))
	for name: String in ["land", "cover", "dusk_a", "dusk_b"]:
		material.set_shader_parameter(name, load(FOLDER + name + ".webp"))
	material.set_shader_parameter("earth", float(Materials.slice("rammed")))
	for name: String in ["dusk_a", "dusk_b"]:
		Trees.far_out().set_shader_parameter(name, load(FOLDER + name + ".webp"))
	material.set_shader_parameter("rim", Vector2(book().r0, book().r1))
	var whole: Mesh = load(FOLDER + "hills.res")
	# A mesh for each thirty degrees, so that what is behind is not drawn.
	for s in whole.get_surface_count():
		var part := ArrayMesh.new()
		part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, whole.surface_get_arrays(s))
		part.surface_set_material(0, material)
		var node := MeshInstance3D.new()
		node.name = "bearing_%d" % (s * 30)
		node.mesh = part
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(node)
	var records := []
	var kinds: Array = book().get("kinds", [])
	for r: Array in book().get("trees", []):
		if COUNTRY.has_point(Vector2(r[2], r[4])): continue
		records.append({"kind": kinds[int(r[0])], "variant": int(r[1]), "at": Vector3(r[2], r[3], r[4]), "scale": r[5]})
	if not records.is_empty(): Trees.distant(self, records)

## The sky, the air and the sun's colour, from the world's light rig.
func bind(to: Node, with: Array = []) -> void:
	rig = to
	_with.assign([material] + with)
	for each in _with: rig.bind(each)
	rig.bind(Trees.far_out())
	# bind() hands over only what never changes; this sends the rest.
	rig.update_sky()
	_process(0.0)

var _last_density := -1.0

func _process(_delta: float) -> void:
	if rig == null or rig.environment == null: return
	# The town's fog and this haze are one: density over the ground is the
	# same, but outside it thins with height. Rain fills it to the cloud.
	var density: float = rig.environment.fog_density
	if absf(density - _last_density) < 1e-6: return
	_last_density = density
	var air := Vector2(density * 0.28, 70.0 + 500.0 * smoothstep(0.002, 0.005, density))
	for each in _with: each.set_shader_parameter("lying_haze", air)
	Trees.far_out().set_shader_parameter("lying_haze", air)
