extends Node3D
## One place, put together from its folder under places/: the plan of its
## buildings, its land and its map of ways. The rest of the game sees the town
## only through this file; docs/ARCHITECTURE.md lists what it promises.

signal ready_to_walk

const Daylight := preload("res://world/daylight.gd")
const Ground := preload("res://world/ground.gd")
const Country := preload("res://world/country.gd")
const City := preload("res://world/city.gd")
const Lamps := preload("res://world/lamps.gd")
const Dressing := preload("res://world/dressing.gd")
const Props := preload("res://props/props.gd")
const Planting := preload("res://world/planting.gd")
const Trees := preload("res://nature/trees.gd")
const Hills := preload("res://nature/hills.gd")
const Weather := preload("res://world/weather.gd")
const Kit := preload("res://world/kit.gd")
const Materials := preload("res://world/materials.gd")
const Field := preload("res://addons/anka_world/environment/field.gd")
const Rocks := preload("res://world/rocks.gd")
const Horizon := preload("res://world/horizon.gd")
const Places := preload("res://places/places.gd")

## Hours since midnight, and whole days since the story began.
var hour := 16.4
var day := 0
var night := 0.0
var rain := 0.0
var plan: Dictionary
## The place this is, as places/places.gd reads it. Set before build().
var site: Dictionary
## Set where somebody else calls build_by_steps().
var waits := false
## Whose eyes the town is lit and kept for. Without one, the viewport's camera.
var camera: Camera3D
var navigation_map: RID
var doors: Array[Dictionary] = []
var lamps: Array[Dictionary]

var daylight := Daylight.new()
var ground := Ground.new()
## The walkable land round the walls: country.height(x, z).
var country := Country.new()
var city := City.new()
var lanterns := Lamps.new()
var dressing := Dressing.new()
var planting := Planting.new()
var rocks := Rocks.new()
var hills: Node3D
var weather := Weather.new()
var field := Field.new()

var _marks := {}
var _regions: Array[RID] = []
var _rooms_ways: Array[RID] = []
var _seconds := 0.0
var _indoors := 1.0
var _zoom := 1.0


func _ready() -> void:
	if waits: set_process(false)
	else: build()


func build() -> void:
	if plan: return
	for step: Callable in _steps(): step.call()


## The same, a picture between one step and the next, so that whoever waits
## sees something move. `told` hears how far it is, 0 to 1.
func build_by_steps(told: Callable) -> void:
	var steps := _steps()
	for i in steps.size():
		told.call(float(i) / steps.size())
		await get_tree().process_frame
		steps[i].call()
	told.call(1.0)
	set_process(true)


func _steps() -> Array[Callable]:
	return [_open, _land, _buildings, _things, _growth, _far, _lights, _navigate, show_now.bind(0.0)]


func _open() -> void:
	if site.is_empty(): site = Places.row(Places.first())
	plan = JSON.parse_string(FileAccess.get_file_as_string(site.plan))
	var used := {}
	for b: Dictionary in plan.buildings: used[b.type] = true
	Kit.keep(used)
	add_child(field)
	field.setup({"floor": -32.0})
	daylight.latitude = plan.latitude
	daylight.declination = plan.declination
	daylight.climate = site.air
	if site.far != "": daylight.ridge = Horizon.skyline.bind(site.far)
	add_child(daylight)
	daylight.setup()


func _land() -> void:
	add_child(ground)
	if site.streets:
		ground.of(site.ground)
		ground.build(areas("pond").map(func(a: Dictionary) -> Array: return a.box))
		field.add_ground(ground.mesh, Transform3D.IDENTITY)
	add_child(country)
	country.of(site.land)
	country.build()
	field.add_ground(country.coarse, Transform3D.IDENTITY)


func _buildings() -> void:
	add_child(city)
	city.plain_from = site.plain_from
	city.build(plan.buildings, field)
	doors = city.doors
	for s: Dictionary in plan.get("spots", []):
		city.places[s.id] = {"id": s.id, "kind": "spot", "tag": s.tag, "at": _v(s.at), "yaw": s.yaw, "size": _v(s.size)}
	for m: Dictionary in plan.marks:
		var made := m.duplicate()
		made.at = _v(m.at)
		_mark(made)
	for m in city.marks: _mark(m)


func _things() -> void:
	add_child(dressing)
	# Chests can be carried about: game/chests.gd stands them where they are.
	dressing.build(plan.props + Dressing.furniture(city.marks.filter(func(m: Dictionary) -> bool: return m.kind != "chest")))
	Props.bind(field.bind)
	load("res://people/stock.gd").bind(field.bind)


func _growth() -> void:
	add_child(planting)
	planting.build(plan, field, country)
	add_child(rocks)
	rocks.build(plan.get("stones", []), country, field, site.land.rocks)


func _far() -> void:
	hills = Hills.build() if site.far == "" else Horizon.make(site.far)
	add_child(hills)
	hills.bind(daylight.rig, [country.material])


func _lights() -> void:
	add_child(lanterns)
	lanterns.hang(city.lamps + dressing.lamps)
	lamps = lanterns.records
	lanterns.reset(40, 8)
	for material: ShaderMaterial in [Materials.surface(), Kit.paper() if Kit.has("shop_a") else null, ground.material, ground.water, country.material]:
		if material: field.bind(material)
	add_child(weather)
	weather.setup()
	for b: Dictionary in plan.buildings:
		# Stoves burn in the houses and in every other shop.
		if (b.type as String).begins_with("house_") and not (b.type as String).begins_with("house_gate") and int(b.seed) % 5 < 2:
			weather.add_smoke(_v(b.at) + Basis(Vector3.UP, b.yaw) * Vector3(2.6, 5.2, -1.4), b.seed)
		elif b.type == "farmhouse": weather.add_smoke(_v(b.at) + Basis(Vector3.UP, b.yaw) * Vector3(-2.1, 4.2, -1.9), b.seed)
	# Where splashes at the foot of a wall are measured from: the level ground of a town.
	var level: Rect2 = country.town if site.land.town else Country.TOWN
	for material: ShaderMaterial in [Materials.surface(), Kit.paper(), ground.material, country.material]:
		if material: material.set_shader_parameter("surface_level", Vector4(level.position.x, level.position.y, level.end.x, level.end.y))
	Materials.surface().set_shader_parameter("surface_clay", _v(site.land.get("clay", [1, 1, 1])))
	Materials.surface().set_shader_parameter("wear", site.land.get("wear", 0.6))
	for m: Dictionary in marks("smoke"): weather.add_smoke(m.at, hash(m.at))
	weather.dust(site.air.get("dust", 0.0))


func _process(delta: float) -> void:
	show_now(delta)


## Bring sun, sky, lamps and air to `day` and `hour`.
func show_now(delta: float) -> void:
	_seconds += delta
	var from := camera if camera else (get_viewport().get_camera_3d() if is_inside_tree() else null)
	var eye := from.global_position if from else Vector3(0, 2, 0)
	var ahead := -from.global_basis.z if from else Vector3.FORWARD
	_look_through(from.fov if from else 65.0)
	var inside := 0.3 if city.room_at(eye) else 1.0
	_indoors = lerpf(_indoors, inside, 1.0 - exp(-delta * 1.6)) if delta > 0.0 else inside
	daylight.show_time(day + hour / 24.0, _seconds, delta, _indoors)
	night = daylight.night
	rain = daylight.rain
	lanterns.night = daylight.lamplight
	lanterns.update(eye, ahead, hour, delta)
	Props.burn(smoothstep(0.02, 0.3, lanterns.night))
	dressing.update(eye, _seconds, delta)
	planting.update(eye)
	country.update(eye)
	rocks.weather(daylight.wet)
	weather.update(eye, rain, daylight.stoves, daylight.blowing)
	field.update(eye, daylight.rig.sun_direction, daylight.rig.sun_access * (1.0 - daylight.cover))


## Ranges and levels of detail follow a scope, in whole doublings.
func _look_through(fov: float) -> void:
	var factor := pow(2.0, roundf(log(maxf(1.0, tan(deg_to_rad(32.0)) / tan(deg_to_rad(fov * 0.5)))) / log(2.0)))
	if factor == _zoom: return
	_zoom = factor
	Trees.zoom(factor)
	dressing.zoom(factor)
	country.zoom(factor)
	city.zoom(factor)


# ------------------------------------------------------- what others may ask

## Trunks nearer the eye than this give way to it. 0: they stay solid.
func part_trunks(metres: float) -> void: Trees.part(metres)

## 0 dark, 1 plainly lit, at a point a little above the ground.
func light_at(p: Vector3) -> float:
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	var sky := lerpf(0.75, 0.05, night)
	var direct := 0.0
	if space:
		var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.UP * 14.0, 1))
		if up: sky *= 0.4
		var toward: Vector3 = daylight.rig.sun_direction if daylight.rig.sun_energy > 0.01 else (Daylight.AIR.moon_direction as Vector3).normalized()
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + toward * 60.0, 1)):
			direct = 0.4 * (1.0 - night) if daylight.rig.sun_energy > 0.01 else 0.13 * (1.0 - daylight.cover)
	return clampf(sky + direct + lanterns.at_point(p, hour, space) * 0.9, 0.0, 1.0)


func marks(kind: String) -> Array:
	return _marks.get(kind, [])


func place(id: String) -> Dictionary:
	return city.places.get(id, {})


func places(tag: String) -> Array:
	return city.places.values().filter(func(p: Dictionary) -> bool: return p.tag == tag or p.kind == tag)


func areas(kind: String) -> Array:
	return plan.areas.filter(func(a: Dictionary) -> bool: return a.kind == kind)


func district(p: Vector3) -> String:
	for d: Dictionary in plan.districts:
		if p.x >= d.box[0] and p.z >= d.box[1] and p.x <= d.box[2] and p.z <= d.box[3]: return d.name
	return "Outside the walls"


func indoors(p: Vector3) -> bool:
	return city.room_at(p) != ""


func surface_at(p: Vector3) -> String:
	if site.streets and p.y < -0.6 and ground.over_water(p): return "water"
	if city.room_at(p): return "wood"
	if country.has(p): return country.surface(p)
	if p.y > 9.5: return "stone"
	if p.y > 2.4: return "tile"
	if site.paved.any(func(b: Array) -> bool: return p.x > b[0] and p.z > b[1] and p.x < b[2] and p.z < b[3]): return "stone"
	return "earth"


func set_quality(tier: String) -> void:
	var level: int = {"Low": 0, "Medium": 1, "High": 2, "Ultra": 3}.get(tier, 2)
	var env := daylight.environment
	var compatibility := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	env.ssao_enabled = not compatibility and level > 0
	env.ssr_enabled = not compatibility and level > 1
	env.ssr_max_steps = 32 if level < 3 else 64
	# Twigs drawn by the sample cost a fifth of a frame on a laptop. From High
	# on, as many samples as settings.gd gives the view.
	# The browser's renderer divides coverage otherwise, and twigs come out white.
	Trees.samples(1 if compatibility else [1, 1, 2, 4][level])
	lanterns.reset([14, 20, 40, 64][level], [2, 3, 8, 14][level], level > 1)
	daylight.rig.sun.directional_shadow_max_distance = [70.0, 110.0, 160.0, 220.0][level]
	daylight.rig.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level < 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	daylight.rig.sun.directional_shadow_split_1 = 0.2 if level < 2 else 0.06
	RenderingServer.directional_shadow_atlas_set_size([2048, 3072, 4096, 6144][level], true)


# ----------------------------------------------------------------- building

static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _mark(m: Dictionary) -> void:
	if not _marks.has(m.kind): _marks[m.kind] = []
	_marks[m.kind].append(m)


func _navigate() -> void:
	if not site.navigation.all(func(path: String) -> bool: return ResourceLoader.exists(path)): return
	navigation_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(navigation_map, 0.2)
	NavigationServer3D.map_set_cell_height(navigation_map, 0.2)
	# Whole from the first frame, or people start the day with nowhere to walk.
	NavigationServer3D.map_set_use_async_iterations(navigation_map, false)
	NavigationServer3D.map_set_active(navigation_map, true)
	# The town's map and the country's end a stride apart on the causeways.
	NavigationServer3D.map_set_edge_connection_margin(navigation_map, 1.4)
	for path: String in site.navigation + ([site.outside] if site.outside != "" else []):
		if not ResourceLoader.exists(path): continue
		var region := NavigationServer3D.region_create()
		NavigationServer3D.region_set_use_async_iterations(region, false)
		NavigationServer3D.region_set_map(region, navigation_map)
		NavigationServer3D.region_set_navigation_mesh(region, load(path))
		_regions.append(region)
	_rooms_ways = Country.rooms(plan, navigation_map)
	ready_to_walk.emit()


func _exit_tree() -> void:
	if navigation_map.is_valid():
		for rid in _regions + _rooms_ways: NavigationServer3D.free_rid(rid)
		NavigationServer3D.free_rid(navigation_map)
		navigation_map = RID()
