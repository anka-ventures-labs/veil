extends RefCounted
## Eyes and ears as numbers, with nothing remembered.

const RANGE := 52.0
const NARROW := 0.82 # cosine of 35 degrees, where one looks straight at things
const WIDE := 0.12 # and of 83, the corner of the eye


## How well someone at `eye` looking along `forward` makes out a figure at
## `target`: 0 not at all, 1 plainly. Walls are asked about elsewhere, since a
## ray costs more than all of this.
static func sight(eye: Vector3, forward: Vector3, target: Vector3, light: float, crouched: bool, speed: float, alert: float) -> float:
	var to := target - eye
	var far := to.length()
	# Beside him he cannot miss anyone. Close behind him he can.
	if far < 1.3: return 1.0 if to.dot(forward) > -0.15 * far else 0.0
	var reach := RANGE * lerpf(0.14, 1.0, clampf(light, 0.0, 1.0)) * (0.62 if crouched else 1.0) * (1.0 + 0.25 * alert)
	reach *= 0.8 if speed < 0.3 else (1.25 if speed > 4.0 else 1.0)
	if far >= reach: return 0.0
	var flat := Vector3(to.x, 0, to.z).normalized()
	var straight := flat.dot(Vector3(forward.x, 0, forward.z).normalized())
	if straight < WIDE: return 0.0
	var angle := 1.0 if straight > NARROW else remap(straight, WIDE, NARROW, 0.12, 0.8)
	return pow(1.0 - far / reach, 1.15) * angle


## Whether a noise that carries `loud` metres in the open is heard, 0 to 1.
static func heard(ear: Vector3, at: Vector3, loud: float, walls: bool, rain: float) -> float:
	var reach := loud * (0.55 if walls else 1.0) * (1.0 - 0.4 * rain)
	return clampf(1.0 - ear.distance_to(at) / maxf(reach, 0.01), 0.0, 1.0)


## How far a footstep carries.
static func step(surface: String, speed: float, crouched: bool) -> float:
	var base := 1.6 if crouched else (15.0 if speed > 4.2 else (5.5 if speed > 1.9 else 3.0))
	return base * {"stone": 1.0, "tile": 1.35, "wood": 1.25, "earth": 0.75, "water": 1.5, "straw": 0.6}.get(surface, 1.0)


## Where a listener believes a sound came from: near the truth when close.
static func guess(ear: Vector3, at: Vector3, spread: float, rng: RandomNumberGenerator) -> Vector3:
	var off := ear.distance_to(at) * spread
	return at + Vector3(rng.randf_range(-off, off), 0, rng.randf_range(-off, off))
