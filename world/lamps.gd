extends Node3D
## Many lanterns, few lights. Every lantern is a record; the ones that matter
## to the eye borrow a light from a small pool and give it back unseen.

# Tallow and rapeseed flames burn near 1900 K.
const FLAME := Color(1.0, 0.56, 0.22)
# Sky and sunlit street through window paper.
const WINDOW := Color(1.0, 0.95, 0.86)
const CELL := 12.0
## How bright a lamp is drawn, and how much farther than its `reach` the last
## of its light falls. `reach` alone says where the watch sees somebody by it.
const POWER := 1.8
const SPILL := 1.35
## The render layer of lanterns with a flame inside. A lamp that throws shadows
## passes it over, or the paper round the flame would keep all of the light in.
const SHELL := 1 << 9

var records: Array[Dictionary] = []
## Lights in use, and how many of those throw shadows.
var most := 40
## Optional adaptive cap (<= most) set by pace.gd; -1 uses full `most`.
var cap := -1
var shadowed := 3
var night := 0.0

var _grid := {}
var _pool: Array[OmniLight3D] = []
var _holds: Array[int] = []
var _clock := 0.0
var _time := 0.0
var _deal_eye := Vector3.INF
var _deal_hour := -99.0
var _deal_night := -1.0


## Lanterns this near one another on one string or house front share a light.
const TOGETHER := 4.0


## All of them, once. Neighbours are joined first: a street of lanterns lights
## the same from half as many places, and each light costs a third of a
## millisecond on a laptop.
func hang(lamps: Array) -> void:
	var joined: Array[Dictionary] = []
	var last := {}
	for lamp: Dictionary in lamps:
		var id := [lamp.get("kind", ""), lamp.get("tag", ""), lamp.get("place", ""), lamp.lit]
		var k: int = last.get(id, -1)
		if k >= 0 and lamp.get("kind", "") != "window" and (joined[k].at as Vector3).distance_to(lamp.at) < TOGETHER and joined[k].many < 3:
			var to := joined[k]
			to.at = ((to.at as Vector3) * to.many + lamp.at) / (to.many + 1)
			to.power = float(to.power) + float(lamp.get("power", 1.0))
			to.many += 1
			if to.many == 2: to.reach = float(to.reach) * 1.15
			continue
		var fresh := lamp.duplicate()
		fresh.merge({"power": 1.0, "many": 1})
		last[id] = joined.size()
		joined.append(fresh)
	for lamp in joined: add(lamp)


func add(record: Dictionary) -> void:
	var at: Vector3 = record.at
	var cell := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
	if not _grid.has(cell): _grid[cell] = []
	_grid[cell].append(records.size())
	records.append(record)


## How many lamps burn at this hour, 0 to 1: indoor lamps before sunset,
## street lanterns at dusk. After the third watch half the rooms are dark, and
## one lantern in five has burned down.
func burning(lamp: Dictionary, hour: float) -> float:
	if lamp.get("kind", "") == "window": return 1.0 - smoothstep(0.0, 0.8, night)
	if not lamp.lit: return 0.0
	var late := hour > 23.2 or hour < 5.2
	if late and not lamp.get("tag", "") in ["palace", "wall", "barracks", "yamen"] and hash(lamp.at) % 10 < (5 if lamp.get("kind", "") == "lamps" else 2): return 0.0
	return 1.0


## soft: shadows widen with distance, as a lantern's do, for 3 ms on a laptop.
func reset(count: int, with_shadow: int, soft := false) -> void:
	most = count
	shadowed = with_shadow
	_deal_eye = Vector3.INF
	_deal_hour = -99.0
	_deal_night = -1.0
	for light in _pool: light.queue_free()
	_pool.clear()
	_holds.clear()
	for i in most:
		var light := OmniLight3D.new()
		light.light_color = FLAME
		light.light_energy = 0.0
		light.omni_attenuation = 1.25
		light.light_specular = 0.5
		light.light_size = 0.12 if soft else 0.0
		# GLES only implements the default cube map. Dual paraboloids
		# reject every shadow pass on that renderer.
		if RenderingServer.get_current_rendering_method() != "gl_compatibility":
			light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		light.shadow_enabled = false
		light.shadow_caster_mask &= ~SHELL
		light.shadow_bias = 0.06
		light.visible = false
		add_child(light)
		_pool.append(light)
		_holds.append(-1)


func update(eye: Vector3, ahead: Vector3, hour: float, delta: float) -> void:
	_time += delta
	_clock -= delta
	if _clock <= 0.0 or delta == 0.0:
		_clock = 0.25
		if delta == 0.0 or night > 0.02 or _deal_night > 0.02 or eye.distance_squared_to(_deal_eye) > 9.0 or absf(hour - _deal_hour) > 0.05:
			_deal_eye = eye
			_deal_hour = hour
			_deal_night = night
			_deal(eye, ahead, hour)
	var flame_on := smoothstep(0.02, 0.3, night)
	var step := delta * 3.0
	for i in _pool.size():
		var light := _pool[i]
		var k := _holds[i]
		if k < 0 and not light.visible: continue
		var want := 0.0
		if k >= 0:
			var lamp := records[k]
			var far := eye.distance_to(lamp.at)
			var window: bool = lamp.get("kind", "") == "window"
			want = burning(lamp, hour) * (1.0 if window else flame_on) * (1.0 - smoothstep(62.0, 78.0, far))
			# A flame in a paper lantern breathes; it does not flicker.
			if not window and want > 0.0: want *= 0.92 + 0.08 * sin(_time * (3.1 + (k % 7) * 0.37) + k)
			want *= (1.5 if window else POWER) * float(lamp.get("power", 1.0)) * (1.3 if lamp.get("kind", "") == "lamps" else 1.0)
		var next_energy := want if delta == 0.0 else move_toward(light.light_energy, want, step)
		if absf(next_energy - light.light_energy) > 0.0005 or (next_energy == 0.0 and light.light_energy != 0.0):
			light.light_energy = next_energy
		var vis := next_energy > 0.004
		if light.visible != vis: light.visible = vis


func _deal(eye: Vector3, ahead: Vector3, hour: float) -> void:
	var near: Array[Vector2] = []
	var cell := Vector2i(floori(eye.x / CELL), floori(eye.z / CELL))
	# By day only the windows of the rooms at hand.
	var span := 6 if night > 0.02 else 2
	for dx in range(-span, span + 1):
		for dz in range(-span, span + 1):
			for k: int in _grid.get(cell + Vector2i(dx, dz), []):
				var lamp := records[k]
				if burning(lamp, hour) <= 0.0 or night <= 0.02 and lamp.get("kind", "") != "window": continue
				var to: Vector3 = lamp.at - eye
				var far := to.length()
				# Behind the eye only what still lights the ground in view.
				if to.dot(ahead) < far * 0.35 - float(lamp.reach): far += 60.0
				near.append(Vector2(far, k))
	near.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var limit := mini(most, cap) if cap >= 0 else most
	near.resize(mini(near.size(), limit))
	var wanted := {}
	for v in near: wanted[int(v.y)] = true
	for i in _holds.size():
		if _holds[i] >= 0 and wanted.has(_holds[i]): wanted.erase(_holds[i])
		else: _holds[i] = -1
	# The nearest newcomers take the lights that throw shadows.
	var free: Array[int] = []
	for i in _holds.size(): if _holds[i] < 0 and _pool[i].light_energy < 0.02: free.append(i)
	for v in near:
		var k := int(v.y)
		if not wanted.has(k) or free.is_empty(): continue
		var i: int = free.pop_front()
		_holds[i] = k
		_pool[i].position = records[k].at
		var kind: String = records[k].get("kind", "")
		var is_window := kind == "window"
		_pool[i].light_color = WINDOW if is_window else FLAME
		# Diffuse daylight through window paper needs no dynamic shadow map;
		# reserve shadowed slots for flame lanterns/lamps.
		_pool[i].shadow_enabled = i < shadowed and not is_window
		# Few lights throw shadows: one in a room that spilled would come through its walls.
		_pool[i].omni_range = float(records[k].reach) * (SPILL if kind == "lanterns" else 1.0)


## Light from lamps at a point, 0 to 1. space: to ask what stands between.
func at_point(p: Vector3, hour: float, space: PhysicsDirectSpaceState3D) -> float:
	if night < 0.02: return 0.0
	var best := 0.0
	var cell := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	for dx in 3:
		for dz in 3:
			for k: int in _grid.get(cell + Vector2i(dx - 1, dz - 1), []):
				var lamp := records[k]
				if lamp.get("kind", "") == "window": continue
				var share := 1.0 - p.distance_to(lamp.at) / float(lamp.reach)
				if share <= best or burning(lamp, hour) <= 0.0: continue
				if space:
					var ray := PhysicsRayQueryParameters3D.create(p, (lamp.at as Vector3).move_toward(p, 0.5), 1)
					if space.intersect_ray(ray): share *= 0.25
				best = maxf(best, share)
	return best * smoothstep(0.02, 0.3, night)
