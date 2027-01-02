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
const Stock := preload("res://people/stock.gd")
const Mobile := preload("res://game/mobile.gd")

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
## Set by main.gd when replacing one world with another so shared assets stay warm.
var switching := false
## Keep city collision face copies in RAM (only needed by offline tools/navigate.gd).
var keep_solids := false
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
var _last_fov := -1.0
var _burn := -1.0
var _rock_wet := -1.0
var _plant_eye := Vector3.INF
var _room_eye := Vector3.INF
var _room_inside := 1.0
var _weather_active := true
var _weather_stoves := -1.0
var _weather_eye := Vector3.INF
var _places_cache := {}
var _places_count := -1
var _areas_cache := {}
var _districts: Array = []
var _ray_query := PhysicsRayQueryParameters3D.new()
var _last_field_resolves := -1
var _last_field_sun := -1.0
var _sun_shadow_dist := 85.0
var _moon_shadow_dist := 65.0
var _base_lod_threshold := 10.0
var _cull_night := false


func _ready() -> void:
	if waits: set_process(false)
	else: build()


func build() -> void:
	if plan: return
	for step: Callable in _steps(): step.call()


## The same, a picture between one step and the next, so that whoever waits
## sees something move. `told` hears how far it is, 0 to 1, and how far it
## will be after the step that comes now.
func build_by_steps(told: Callable) -> void:
	var steps := _steps()
	var whole := 0.0
	for weight: float in WEIGHTS: whole += weight
	var done := 0.0
	for i in steps.size():
		var next: float = done + WEIGHTS[i] / whole
		told.call(done, next)
		await get_tree().process_frame
		steps[i].call()
		done = next
	told.call(1.0, 1.0)
	set_process(true)


const PARTS := 5
# How long each of _steps() takes, in tenths of a second of an iPhone 16 Pro.
# The last one is the walkable map, which the server joins up when it first may.
const WEIGHTS: Array[float] = [5, 3.5, 1.3, 0.6, 1, 0.6, 5, 2, 0.4, 0.1, 0.1, 0.2, 0.2, 4, 7, 3, 0.4, 6.4, 17]


func _steps() -> Array[Callable]:
	# What takes long to read comes in parts, for the sake of the pictures between.
	var steps: Array[Callable] = [_open, _land]
	for i in PARTS: steps.append(_read_kit.bind(i))
	steps.append(_buildings)
	for i in PARTS: steps.append(_read_props.bind(i))
	steps.append_array([_things, _growth, _far, _lights, _navigate, show_now.bind(0.0)] as Array[Callable])
	assert(steps.size() == WEIGHTS.size())
	return steps


func _open() -> void:
	if site.is_empty(): site = Places.row(Places.first())
	plan = JSON.parse_string(FileAccess.get_file_as_string(site.plan))
	_areas_cache.clear()
	_districts.clear()
	for d: Dictionary in plan.districts:
		_districts.append([float(d.box[0]), float(d.box[1]), float(d.box[2]), float(d.box[3]), String(d.name)])
	_ray_query.collision_mask = 1
	var used := {}
	for b: Dictionary in plan.buildings: used[b.type] = true
	Kit.keep(used)
	Country.keep(site.land.folder)
	add_child(field)
	var mobile := Mobile.on()
	var field_cfg := {
		"floor": -32.0,
		"sun_step": 0.08 if mobile else 0.025,
		"levels": [
			{"extent": 192.0, "size": 192 if mobile else 384, "snap": 48.0 if mobile else 24.0},
			{"extent": 1024.0, "size": 128 if mobile else 192, "snap": 192.0 if mobile else 96.0},
		],
		"resolve_budget": 12288 if mobile else 65536,
	}
	field.setup(field_cfg)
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


## Every PARTS-th kind of building, so that _buildings finds them all read.
func _read_kit(part: int) -> void:
	var kinds := {}
	for b: Dictionary in plan.buildings: kinds[b.type] = true
	for i in range(part, kinds.size(), PARTS):
		var kind: String = kinds.keys()[i]
		if Kit.has(kind): Kit.piece(kind)


func _read_props(part: int) -> void:
	var names := _prop_names(_prop_list()).keys()
	for i in range(part, names.size(), PARTS):
		if Props.available(names[i]): Props.mesh(names[i])


# Chests can be carried about: game/chests.gd stands them where they are.
func _prop_list() -> Array:
	return plan.props + Dressing.furniture(city.marks.filter(func(m: Dictionary) -> bool: return m.kind != "chest"))


func _prop_names(items: Array) -> Dictionary:
	var used := {}
	for p: Dictionary in items:
		var pname: String = Dressing.ALSO.get(p.name, p.name)
		if pname == "lantern_string":
			used["lantern_medium"] = true
			used["lantern_small"] = true
		else: used[pname] = true
	return used


func _buildings() -> void:
	add_child(city)
	city.keep_solids = keep_solids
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
	var items := _prop_list()
	Props.keep(_prop_names(items))
	dressing.build(items)
	Props.bind(field.bind)
	Stock.bind(field.bind)


func _growth() -> void:
	add_child(planting)
	planting.build(plan, field, country)
	add_child(rocks)
	var stones_list: Array = plan.get("stones", [])
	if stones_list.is_empty(): Rocks.clear_cache()
	rocks.build(stones_list, country, field, site.land.rocks)
	if OS.has_feature("web"): city.prepare_web(dressing, country, planting, rocks)


func _far() -> void:
	hills = Hills.build() if site.far == "" else Horizon.make(site.far)
	add_child(hills)
	hills.bind(daylight.rig, [country.material])


func _lights() -> void:
	add_child(lanterns)
	lanterns.hang(city.lamps + dressing.lamps)
	lamps = lanterns.records
	lanterns.reset(40, 3, false)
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
	if delta == 0.0 or _room_eye == Vector3.INF or eye.distance_squared_to(_room_eye) > 0.0025:
		_room_eye = eye
		_room_inside = 0.3 if city.room_at(eye) else 1.0
	var inside := _room_inside
	_indoors = lerpf(_indoors, inside, 1.0 - exp(-delta * 1.6)) if delta > 0.0 else inside
	daylight.show_time(day + hour / 24.0, _seconds, delta, _indoors)
	night = daylight.night
	var is_night := night > 0.99
	if is_night != _cull_night:
		_cull_night = is_night
		var sd := _moon_shadow_dist if is_night else _sun_shadow_dist
		var person_cls := preload("res://people/person.gd")
		var rig_d := maxf(14.0, sd + (4.0 if Mobile.on() else 12.0))
		person_cls.cull_rig_d2 = rig_d * rig_d
		person_cls.shadow_d2 = (sd + 6.0) * (sd + 6.0)
	rain = daylight.rain
	lanterns.night = daylight.lamplight
	lanterns.update(eye, ahead, hour, delta)
	var burn := smoothstep(0.02, 0.3, lanterns.night)
	if delta == 0.0 or absf(burn - _burn) > 0.0005 or (burn == 0.0 and _burn != 0.0) or (burn == 1.0 and _burn != 1.0):
		_burn = burn
		Props.burn(burn)
	dressing.update(eye, _seconds, delta)
	if delta == 0.0 or _plant_eye == Vector3.INF or eye.distance_squared_to(_plant_eye) > 0.04:
		_plant_eye = eye
		planting.update(eye)
	country.update(eye)
	var wet: float = daylight.wet
	if delta == 0.0 or absf(wet - _rock_wet) > 0.0005 or (wet == 0.0 and _rock_wet != 0.0) or (wet == 1.0 and _rock_wet != 1.0):
		_rock_wet = wet
		rocks.weather(wet)
	var stoves: float = daylight.stoves
	var blowing: float = daylight.blowing
	var weather_on := rain > 0.02 or blowing > 0.04
	var smoke_moved := stoves > 0.05 and (_weather_eye == Vector3.INF or eye.distance_squared_to(_weather_eye) > 36.0)
	if delta == 0.0 or weather_on or _weather_active or smoke_moved or absf(stoves - _weather_stoves) > 0.002:
		weather.update(eye, rain, stoves, blowing)
		_weather_active = weather_on
		_weather_stoves = stoves
		_weather_eye = eye
	field.update(eye, daylight.rig.sun_direction, daylight.rig.sun_access * (1.0 - daylight.cover))
	if field.resolves != _last_field_resolves or field._sun_weight != _last_field_sun:
		_last_field_resolves = field.resolves
		_last_field_sun = field._sun_weight
		Stock.sync_web_copies()


## Ranges and levels of detail follow a scope, in whole doublings.
func _look_through(fov: float) -> void:
	if fov == _last_fov: return
	_last_fov = fov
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
		_ray_query.from = p
		_ray_query.to = p + Vector3.UP * 14.0
		var up := space.intersect_ray(_ray_query)
		if up: sky *= 0.4
		var toward: Vector3 = daylight.rig.sun_direction if daylight.rig.sun_energy > 0.01 else (Daylight.AIR.moon_direction as Vector3).normalized()
		_ray_query.to = p + toward * 60.0
		if not space.intersect_ray(_ray_query):
			direct = 0.4 * (1.0 - night) if daylight.rig.sun_energy > 0.01 else 0.13 * (1.0 - daylight.cover)
	return clampf(sky + direct + lanterns.at_point(p, hour, space) * 0.9, 0.0, 1.0)


func marks(kind: String) -> Array:
	return _marks.get(kind, [])


func place(id: String) -> Dictionary:
	return city.places.get(id, {})


func places(tag: String) -> Array:
	var n := city.places.size()
	if n != _places_count:
		_places_cache.clear()
		_places_count = n
	if _places_cache.has(tag): return _places_cache[tag]
	var out: Array = []
	for p: Dictionary in city.places.values():
		if p.tag == tag or p.kind == tag: out.append(p)
	_places_cache[tag] = out
	return out


func areas(kind: String) -> Array:
	if _areas_cache.has(kind): return _areas_cache[kind]
	var out: Array = []
	for a: Dictionary in plan.areas:
		if a.kind == kind: out.append(a)
	_areas_cache[kind] = out
	return out


func district(p: Vector3) -> String:
	var x := p.x
	var z := p.z
	for d: Array in _districts:
		if x >= d[0] and z >= d[1] and x <= d[2] and z <= d[3]: return d[4]
	return "Outside the walls"


func indoors(p: Vector3) -> bool:
	return city.room_at(p) != ""


func surface_at(p: Vector3) -> String:
	if site.streets and p.y < -0.6 and ground.over_water(p): return "water"
	if city.room_at(p): return "wood"
	if country.has(p): return country.surface(p)
	if p.y > 9.5: return "stone"
	if p.y > 2.4: return "tile"
	var x := p.x
	var z := p.z
	for b: Array in site.paved:
		if x > b[0] and z > b[1] and x < b[2] and z < b[3]: return "stone"
	return "earth"


func set_quality(tier: String) -> void:
	var level: int = {"Low": 0, "Medium": 1, "High": 2, "Ultra": 3}.get(tier, 2)
	var env := daylight.environment
	var compatibility := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var mobile := Mobile.on()
	env.ssao_enabled = not compatibility and level > 1
	env.ssr_enabled = not compatibility and level > 2
	env.ssr_max_steps = 32
	env.glow_enabled = false if mobile else level > 0
	if env.sky:
		env.sky.radiance_size = (Sky.RADIANCE_SIZE_32 if level < 2 else Sky.RADIANCE_SIZE_64) if mobile else (Sky.RADIANCE_SIZE_64 if level < 2 else Sky.RADIANCE_SIZE_128)
	# Twigs drawn by the sample cost a fifth of a frame on a laptop. From High
	# on, as many samples as settings.gd gives the view.
	# The browser's renderer divides coverage otherwise, and twigs come out white.
	Trees.samples(1 if compatibility else [1, 1, 1, 2][level])
	# Keep the market lit at every tier. On phones, omit 6-face cube-map omni shadows
	# while keeping enough unshadowed lanterns so the overlook and market stay warm.
	if mobile:
		lanterns.reset([12, 16, 20, 24][level], 0, false)
	else:
		lanterns.reset([14, 20, 40, 64][level], [1, 2, 3, 6][level], level > 2)
	var sun_dist: float = ([32.0, 42.0, 60.0, 85.0] if mobile else [55.0, 85.0, 125.0, 180.0])[level]
	var moon_dist: float = ([24.0, 32.0, 45.0, 60.0] if mobile else [45.0, 65.0, 85.0, 110.0])[level]
	_sun_shadow_dist = sun_dist
	_moon_shadow_dist = moon_dist
	if mobile:
		_base_lod_threshold = [5.5, 4.0, 2.5, 1.0][level]
	var active_sd := moon_dist if _cull_night else sun_dist
	var person_cls := preload("res://people/person.gd")
	var rig_d := maxf(14.0, active_sd + (4.0 if mobile else 12.0))
	person_cls.cull_rig_d2 = rig_d * rig_d
	person_cls.shadows_enabled = true
	var p_sd := minf(active_sd + 2.0, 22.0) if mobile else (active_sd + 6.0)
	person_cls.shadow_d2 = p_sd * p_sd
	daylight.rig.sun.directional_shadow_max_distance = sun_dist
	daylight.rig.sun.directional_shadow_mode = (DirectionalLight3D.SHADOW_ORTHOGONAL if level < 3 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS) if mobile else ([DirectionalLight3D.SHADOW_ORTHOGONAL, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][level])
	daylight.rig.sun.directional_shadow_blend_splits = not mobile and level >= 3
	daylight.rig.sun.directional_shadow_split_1 = 0.22 if level < 3 else 0.06
	daylight.moon.directional_shadow_max_distance = moon_dist
	daylight.moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if (mobile or level < 3) else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	daylight.moon.directional_shadow_blend_splits = false
	daylight.moon.shadow_blur = 0.5 if mobile else (1.1 if level < 3 else 1.5)
	RenderingServer.directional_shadow_atlas_set_size(([1024, 1024, 1536, 2048] if mobile else [1024, 2048, 3072, 4096])[level], true)
	city.set_quality(level, sun_dist)
	dressing.set_quality(level)
	planting.set_quality(level, sun_dist)
	country.set_quality(level, sun_dist)
	rocks.set_quality(level)
	weather.set_quality(level)


## Zero-allocation adaptive trim called by game/pace.gd on phones.
## Changes only distances, LOD biases and pool caps: never reallocates FBOs
## or introduces shader variants.
func set_adaptive(shadow_mult: float, lod_mult: float, dist_mult: float, lantern_cap: int) -> void:
	if not Mobile.on(): return
	var shadows_on := shadow_mult > 0.01
	var sd := maxf(14.0, _sun_shadow_dist * shadow_mult) if shadows_on else 0.01
	var md := maxf(12.0, _moon_shadow_dist * shadow_mult) if shadows_on else 0.01
	daylight.rig.sun.directional_shadow_max_distance = sd
	daylight.moon.directional_shadow_max_distance = md
	var active_sd := md if _cull_night else sd
	var person_cls := preload("res://people/person.gd")
	var mobile := Mobile.on()
	var rig_d := maxf(12.0, (active_sd + 4.0) * maxf(0.55, dist_mult)) if mobile else maxf(14.0, active_sd + 4.0)
	person_cls.cull_rig_d2 = rig_d * rig_d
	person_cls.shadows_enabled = shadows_on
	var p_sd := minf(active_sd + 2.0, 22.0 * maxf(0.5, shadow_mult)) if mobile else (active_sd + 6.0)
	person_cls.shadow_d2 = p_sd * p_sd if shadows_on else 0.0
	if mobile:
		# Keep viewport mesh_lod_threshold calibrated for buildings/props (5.5 at Low)
		# so near walls, signs and posts never break apart; scale people/hair LOD bias instead.
		person_cls.phone_lod_bias = clampf(lod_mult, 0.45, 1.0)
		if is_inside_tree() and get_viewport() != null:
			get_viewport().mesh_lod_threshold = _base_lod_threshold
	lanterns.cap = lantern_cap
	city.set_adaptive(shadow_mult, lod_mult, dist_mult)
	dressing.set_adaptive(shadow_mult, lod_mult, dist_mult)
	planting.set_adaptive(shadow_mult, dist_mult)
	country.set_adaptive(dist_mult)
	rocks.set_adaptive(lod_mult, dist_mult)
	if hills != null and hills.has_method("set_adaptive"):
		hills.set_adaptive(lod_mult)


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
	if not switching:
		Kit.clear()
		City.clear_cache()
		Props.clear_cache()
		Country.clear_cache()
		Rocks.clear_cache()
		Horizon.clear_cache()
		Materials.clear_cache()
	if plan: plan.clear()
