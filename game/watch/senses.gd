extends RefCounted
## Eyes and ears as numbers, with nothing remembered.

const RANGE := 52.0
const NARROW := 0.82 # cosine of 35 degrees, where one looks straight at things
const WIDE := 0.12 # and of 83, the corner of the eye
const SURFACE_LOUD := {"stone": 1.0, "tile": 1.35, "wood": 1.25, "earth": 0.75, "water": 1.5, "straw": 0.6}


## How well someone at `eye` looking along `forward` makes out a figure at
## `target`: 0 not at all, 1 plainly. Walls are asked about elsewhere, since a
## ray costs more than all of this.
static func sight(eye: Vector3, forward: Vector3, target: Vector3, light: float, crouched: bool, speed: float, alert: float) -> float:
	var dx: float = target.x - eye.x
	var dy: float = target.y - eye.y
	var dz: float = target.z - eye.z
	var far2: float = dx * dx + dy * dy + dz * dz
	# Beside him he cannot miss anyone. Close behind him he can.
	if far2 < 1.69:
		var far_close: float = sqrt(far2)
		return 1.0 if (dx * forward.x + dy * forward.y + dz * forward.z) > -0.15 * far_close else 0.0
	var reach: float = RANGE * lerpf(0.14, 1.0, clampf(light, 0.0, 1.0)) * (0.62 if crouched else 1.0) * (1.0 + 0.25 * alert)
	reach *= 0.8 if speed < 0.3 else (1.25 if speed > 4.0 else 1.0)
	if far2 >= reach * reach: return 0.0
	var flat_len2: float = dx * dx + dz * dz
	var fwd_len2: float = forward.x * forward.x + forward.z * forward.z
	if flat_len2 <= 1e-12 or fwd_len2 <= 1e-12: return 0.0
	var straight: float = (dx * forward.x + dz * forward.z) / sqrt(flat_len2 * fwd_len2)
	if straight < WIDE: return 0.0
	var angle: float = 1.0 if straight > NARROW else remap(straight, WIDE, NARROW, 0.12, 0.8)
	return pow(1.0 - sqrt(far2) / reach, 1.15) * angle


## Whether a noise that carries `loud` metres in the open is heard, 0 to 1.
static func heard(ear: Vector3, at: Vector3, loud: float, walls: bool, rain: float) -> float:
	var reach: float = maxf(loud * (0.55 if walls else 1.0) * (1.0 - 0.4 * rain), 0.01)
	var d2: float = ear.distance_squared_to(at)
	if d2 >= reach * reach: return 0.0
	return clampf(1.0 - sqrt(d2) / reach, 0.0, 1.0)


## How far a footstep carries.
static func step(surface: String, speed: float, crouched: bool) -> float:
	var base: float = 1.6 if crouched else (15.0 if speed > 4.2 else (5.5 if speed > 1.9 else 3.0))
	return base * float(SURFACE_LOUD.get(surface, 1.0))


## Where a listener believes a sound came from: near the truth when close.
static func guess(ear: Vector3, at: Vector3, spread: float, rng: RandomNumberGenerator) -> Vector3:
	var off: float = ear.distance_to(at) * spread
	return at + Vector3(rng.randf_range(-off, off), 0, rng.randf_range(-off, off))
