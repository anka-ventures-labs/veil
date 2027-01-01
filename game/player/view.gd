extends Camera3D
## Over the shoulder with the guns away, through the eye with one drawn, and
## through the scope. What moves the gun, and the eye behind it, is rifle.gd's.

const Boom := preload("res://addons/anka_world/camera/boom.gd")
const Jolt := preload("res://addons/anka_world/weapons/jolt.gd")

## In a fight the view stands this far off the line to the other man, radians.
const ASIDE := 0.88

var game: Node3D
## How far the gun points beside where the player looks, radians to the left and up.
var sway := Vector2.ZERO
## What a blast or a blow does to the head.
var body := Jolt.new()
## What the middle of the view rests on (computed lazily once per physics frame).
var _aim_frame := -1
var _aim_cache: Dictionary = {}
var aim: Dictionary:
	get:
		var f := Engine.get_physics_frames()
		if _aim_frame != f and is_inside_tree() and game != null:
			_aim_frame = f
			var from := global_position
			_aim_cache = game.ray(from, from - global_basis.z * 700.0, 1 | 2)
		return _aim_cache
	set(hit):
		_aim_cache = hit
		_aim_frame = Engine.get_physics_frames()
var _boom := Boom.new()
var _time := 0.0
var _probe := PhysicsShapeQueryParameters3D.new()
var _fov := 64.0
var _third := true
var _yaw := 0.0
var _pitch := 0.0
## How far to the side of the player's head the talk is seen from.
var _beside := 0.56
var _near_by := 0.0
## How long an arrow key has been down, to 1.
var _held := 0.0
var _punch := 0.0
var _focus := 0.0
var _warm := 0.0
var _partner := Vector3.ZERO
var _watching: Node3D
var _wide := 0.0
var _peek := 0.0
var _peek_left := 0.0
var _push_in := 0.0
var _beat := 0.0
var _finish := false
var _contact := Vector3.ZERO
var _force := Vector2.ZERO
var _age := 1.0
## Thrown to a side by a hit, x to the right and y back, and dying away.
var _knock := Vector2.ZERO
## How far the camera has gone over to a fight, and seconds since the hand last turned it.
var _fighting := 0.0
var _crowded := 0.0
var _centre := Vector3.ZERO
var _pan := Vector3.ZERO
var _follow_through := Vector3.ZERO
var _market_lens := false
var _fill: OmniLight3D
var _filled := 0.0
var _fill_who: Node3D
var _fill_scan := 0.0
var _fill_scan_at := Vector3.INF
var _last_part := Vector4(-1.0, -1.0, -1.0, -1.0)
var _last_fill_energy := -1.0
var _lights := preload("res://people/v25/light.gd").new()
var _stage := preload("res://people/v25/camera.gd").new()
var _framed: Node3D
var _switch := 0.0
var _left_alone := 9.0
var _side := 0.0
var _from_yaw := 0.0
## How far the camera has gone back for a horse.
var _riding := 0.0


func setup(of: Node3D) -> void:
	game = of
	# The stock is 7 cm from the eye.
	near = 0.02
	far = 6000.0
	var ball := SphereShape3D.new()
	ball.radius = 0.19
	_probe.shape = ball
	_probe.collision_mask = 1
	current = true
	game.player.struck.connect(_struck)


## The follow-through travels in the direction of the actual blow. A hook
## rolls across the picture, a rising knee lifts it. Never turn the controls.
func contact(at: Vector3, impulse: Vector3, force: float, finish := false) -> void:
	_contact = at
	var v := global_basis.inverse() * impulse.normalized()
	_force = Vector2(v.x, v.y)
	_finish = finish
	_beat = 1.0 if finish else lerpf(0.26, 1.0, smoothstep(0.65, 2.05, force))
	_age = 0.0


func showing_finish() -> bool:
	return _finish and _age < 0.75


## After dark a street lantern leaves faces black on the side one sees. A soft
## light the strength of a candle at arm's length stands a little beside the
## lens, for the player and whoever he is with; walls and paving take none of it.
func _night_fill(p: Node3D, who: Node3D, dt: float) -> void:
	if DisplayServer.get_name() == "headless": return
	var dark: float = game.world.night if game.world.get("night") != null else 0.0
	if dark <= 0.05 and _filled <= 0.001:
		if _fill and _fill.visible: _fill.hide()
		_fill_who = null
		return
	var on: bool = _third and game.glass_up == 0 and not p.hidden and dark > 0.05
	var want := smoothstep(0.1, 0.7, dark) * (1.0 - smoothstep(0.0, 0.5, _fighting)) if on else 0.0
	_filled = move_toward(_filled, want, dt * 2.0)
	if _filled <= 0.001:
		if _fill and _fill.visible: _fill.hide()
		_fill_who = null
		return
	if not _fill:
		_fill = OmniLight3D.new()
		_fill.light_cull_mask = preload("res://people/v25/light.gd").ACTOR_LAYER
		_fill.light_color = Color("ffd2a6")
		_fill.omni_range = 5.0
		_fill.omni_attenuation = 0.7
		_fill.light_specular = 0.12
		_fill.light_indirect_energy = 0.0
		_fill.light_volumetric_fog_energy = 0.0
		_fill.shadow_enabled = false
		_fill.top_level = true
		add_child(_fill)
	if who == null:
		_fill_scan -= dt
		var p_pos := p.global_position
		if _fill_scan <= 0.0 or p_pos.distance_squared_to(_fill_scan_at) > 0.0625 or (_fill_who != null and not is_instance_valid(_fill_who)):
			_fill_scan = 0.1
			_fill_scan_at = p_pos
			_fill_who = null
			var best_d2 := INF
			for g: Node3D in game.around(p_pos, 3.4):
				if g.get("person") and is_instance_valid(g.person):
					g.person.filmed()
					var d2 := g.global_position.distance_squared_to(p_pos)
					if d2 < best_d2:
						best_d2 = d2
						_fill_who = g
		who = _fill_who
	elif who.get("person") and is_instance_valid(who.person): who.person.filmed()
	p.person.filmed()
	var face: Vector3 = p.eye()
	if who and is_instance_valid(who): face = who.eye() if game.page == "talk" else face.lerp(who.eye(), 0.5)
	var back := global_basis.z * Vector3(1, 0, 1)
	back = back.normalized() if back.length() > 0.05 else Vector3.BACK
	if not _fill.visible: _fill.show()
	_fill.global_position = face + back * 1.55 + back.cross(Vector3.UP) * 0.75 + Vector3.UP * 0.35
	var energy := _filled * (0.54 if game.page == "talk" else 0.42)
	if absf(energy - _last_fill_energy) > 0.0005:
		_last_fill_energy = energy
		_fill.light_energy = energy


## Whatever hangs over the street gives way to the lens, and in a fight to the
## line from it to the player. Through his own eye, a scope or a film nothing does.
func _set_part(next: Vector4) -> void:
	if next.is_equal_approx(_last_part): return
	_last_part = next
	RenderingServer.global_shader_parameter_set("veil_part", next)


func _part_props(p: Node3D) -> void:
	if not _third or game.glass_up != 0:
		_set_part(Vector4.ZERO)
		return
	var how := 1.0 + smoothstep(0.0, 0.6, _fighting)
	var middle: Vector3 = p.person.limb("Pelvis") + Vector3.UP * 0.25
	_set_part(Vector4(middle.x, middle.y, middle.z, how))


func _process(_dt: float) -> void:
	if current: return
	# A film brings its own light and its own lens.
	_set_part(Vector4.ZERO)
	_filled = 0.0
	_fill_who = null
	if _fill and _fill.visible: _fill.hide()


func reset_beat() -> void:
	_lights.disable()
	_stage.reset()
	_watching = null
	_wide = 0.0
	_peek_left = 0.0
	_focus = 0.0
	_push_in = 0.0
	_age = 1.0
	_beat = 0.0
	_finish = false
	_punch = 0.0
	if is_instance_valid(game) and is_instance_valid(game.ui): game.ui.lighting.hide()


## Called on the physics clock. The camera can travel through a held pose
## without moving the feet or advancing a second strike.
func _beat_tick(p: Node3D, real_dt: float) -> void:
	if game.page != "" or game.wheel_up or p.armed or p.drawn or p.gone or p.doing != "" or game.glass_up > 0:
		reset_beat()
		return
	_age += real_dt
	var f: Node = game.fight
	var target: Node3D = f.cue
	var read: bool = is_instance_valid(target) and game.settings.of("slow")
	if game.bolts.can_slip() and game.settings.of("slow"):
		read=true
		var incoming:Vector3=game.bolts.cue.at-p.chest()
		_partner=p.chest()+incoming.limit_length(2.18)
		_warm=.71
	elif read:
		_partner = target.global_position + Vector3.UP * 1.15
		_warm = 1.0 if target.red else 0.0
	var ending: float = f.finishing_beat() if game.settings.of("slow") else 0.0
	if not read and ending > 0.0:
		_partner = f._whom.person.head() - Vector3.UP * .24
		_warm = .31
	_focus = move_toward(_focus, 1.0 if read else .61 * ending, real_dt * (7.0 if read else 4.8))
	var close := 0.0
	if f.striking() and is_instance_valid(f._whom) and f._whom.global_position.distance_to(p.global_position) < 2.35:
		if f._countering or f._reply or f._finisher: close = 1.0
		elif f._heavy: close = 0.48
		# Hold a little room for both boots at the top of the jump.
		if f._finisher and f.form in f.Book.LEAP: close *= .58
		# The reach of a blade or a shaft is half the picture.
		if f._finisher and f.Book.is_armed(f.form): close *= .15
	# Keep space for the other guard while the player must make a decision.
	if read or not game.settings.of("fight_view"): close = 0.0
	_push_in = lerpf(_push_in, close, 1.0 - exp(-real_dt * (9.5 if close > _push_in else 4.2)))


## Apply a short kick, one smaller reversal, then settle. Both the angle and
## the zoom are measured from the unshaken view on every frame. The lens
## holds a little longer than the turn so a heavy hit has a readable pose.
func _impact_lens() -> float:
	if not game.settings.of("fight_view") or _boom.length <= 2.4: return 0.0
	var room := smoothstep(2.4, 3.1, _boom.length)
	var close := minf(_fov * 0.14, 6.5) * _push_in
	if _beat <= 0.0 or _age >= 0.38: return room * close
	var power := _beat * _beat
	var t := _age / (1.22 if _finish else 1.0)
	var weight := room * (1.0 - 0.66 * maxf(_focus, _wide))
	var kick := smoothstep(0.0, 0.034, t) * (1.0 - smoothstep(0.034, 0.096, t))
	var recoil := smoothstep(0.062, 0.118, t) * (1.0 - smoothstep(0.118, 0.216, t))
	var turn := Vector3(0.037 * _force.y, -0.024 * _force.x, -0.044 * _force.x)
	var strength := _beat * (1.2 if _finish else 1.0)
	if _market_lens:
		# A small return arc follows heavy contacts, easing to a level horizon.
		var settle := smoothstep(.094, .164, t) * (1. - smoothstep(.164, .32, t))
		recoil += .87 * power * settle
		turn.z *= 1.19
	turn *= (kick - 0.24 * recoil) * strength * weight * float(game.settings.of("shake"))
	global_transform.basis = global_basis * Basis.from_euler(turn)
	var zoom := smoothstep(0.0, 0.050, t) * (1.0 - smoothstep(0.060, 0.19 + 0.12 * power, t))
	var degrees := 6.1 if _finish else 4.6 * power
	return minf(0.20 * _fov, room * close + degrees * zoom * weight)


func _light(p: Node3D) -> void:
	var layer: ColorRect = game.ui.lighting
	var lit: bool = game.settings.of("fight_light") and game.settings.of("slow")
	if p.person._flow and DisplayServer.get_name() != "headless":
		var strength := _fighting if game.settings.of("fight_light") and game.glass_up == 0 else .0
		_lights.update(self, p, _centre, strength, _focus if lit else .0)
	var focus := _focus if lit else 0.0
	var hit := _beat * (1.0 - smoothstep(0.018, 0.195, _age)) if lit else 0.0
	# The wave follows the real-time impact clock even during hit stop.
	# Keep a jab clean. Only heavier blows disturb the surrounding picture.
	var phase := minf(1.0, _age / (0.205 if _finish else 0.158))
	var wave := 0.0
	if phase < 1.0 and game.settings.of("shockwave"):
		wave = (1.0 if _finish else 0.82) * smoothstep(0.68, 0.95, _beat) * (1.0 - 0.65 * _focus)
	var size := get_viewport().get_visible_rect().size
	var point := Vector2.ZERO
	if (hit > 0.0 or wave > 0.0) and not is_position_behind(_contact):
		point = unproject_position(_contact) / size
		if not Rect2(Vector2.ZERO, Vector2.ONE).has_point(point): wave = 0.0
	else:
		wave = 0.0
		hit = 0.0
	# The Web depth pass already samples the street. Apply the same impact
	# there, avoiding a second screen copy. Keep the standalone pass when
	# there is no depth card (e.g. independent shockwaves).
	var grading := hit > 0.001 or focus > 0.001 or wave > 0.001
	var combined: bool = OS.has_feature("web") and _lights.screen != null and _lights.screen.visible
	if combined: _lights.lens.set_shader_parameter("grade", grading)
	layer.visible = grading and not combined
	if not grading: return
	var mat: ShaderMaterial = layer.material
	if combined: mat = _lights.lens
	var lead := unproject_position(p.global_position + Vector3.UP * 1.15) / size
	var other := unproject_position(_partner) / size if focus > 0.0 and not is_position_behind(_partner) else lead
	mat.set_shader_parameter("lead", lead)
	mat.set_shader_parameter("opponent", other)
	mat.set_shader_parameter("focus", smoothstep(0.0, 1.0, focus))
	mat.set_shader_parameter("warmth", _warm)
	mat.set_shader_parameter("contact", point)
	mat.set_shader_parameter("shock", Vector2(phase, wave))
	mat.set_shader_parameter("hit", hit)


func jolt(much: float) -> void:
	body.shake = maxf(body.shake, much)


## A blow that lands draws the picture in for an instant. Squared, so that light
## ones hardly show and heavy ones do.
func punch(much: float) -> void:
	_punch = maxf(_punch, much * much)


## Hit from there: the picture is thrown away from it, so that one feels the side.
func knock(from: Vector3, much: float) -> void:
	var way := (global_basis.inverse() * (global_position - from)) * Vector3(1, 0, 1)
	if way.length() > 0.01: _knock = Vector2(way.x, way.z).normalized() * much


## Something goes off that harms within `reach` metres. Felt when the wave arrives.
func blast(at: Vector3, reach: float) -> void:
	body.blast(global_position.distance_to(at), reach)


func _struck(from: Vector3) -> void:
	if from != Vector3.INF: body.knock(60.0, global_basis.inverse() * (global_position - from).normalized())


## The head as the player points it, before anything shakes it.
func head() -> Transform3D:
	var p: Node3D = game.player
	var at: Vector3 = p.eye()
	if p.speed() > 0.5 and not p.scoped: at.y += sin(_time * 9.0) * 0.008 * p.speed()
	return Transform3D(Basis.from_euler(Vector3(p.pitch, p.yaw, -p.lean * 0.16)), at)


func turn(by: Vector2) -> void:
	var p: Node3D = game.player
	var ease_ := 1.0
	# As fast on the picture whatever the power.
	if game.glass_up > 0: ease_ = tan(deg_to_rad(fov) * 0.5) / tan(deg_to_rad(float(game.settings.of("fov"))) * 0.5)
	elif p.drawn and game.bow.near > 0.0: ease_ = lerpf(1.0, tan(deg_to_rad(fov) * 0.5) / tan(deg_to_rad(float(game.settings.of("fov"))) * 0.5) * 1.4, game.bow.near)
	elif p.scoped: ease_ = float(game.settings.of("scope_sensitivity")) * tan(deg_to_rad(fov) * 0.5) / tan(deg_to_rad(float(game.settings.of("fov"))) * 0.5)
	by *= ease_ * float(game.settings.of("sensitivity"))
	if game.settings.of("invert"): by.y = -by.y
	if by.length() > 0.002: _left_alone = 0.0
	p.yaw = wrapf(p.yaw - by.x, -PI, PI)
	p.pitch = clampf(p.pitch - by.y, -1.4, 1.35)


## The arrow keys look about as the mouse does: a touch for a little, held for
## more. The weapon wheel slows the world, but not the hand.
func _by_keys(dt: float) -> void:
	var way := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	_held = minf(1.0, _held + dt / 0.35) if way.length() > 0.1 else 0.0
	if _held <= 0.0: return
	if game.wheel_up: game.wheel_at = (game.wheel_at + way * 420.0 * dt / maxf(Engine.time_scale, 0.05)).limit_length(120.0)
	else: turn(way * Vector2(2.6, 1.5) * lerpf(0.25, 1.0, _held) * dt)


## The view stands behind him, whatever he has in his hands.
func third() -> bool:
	return _third


func _fits(at: Vector3) -> bool:
	_probe.transform.origin = at
	return get_world_3d().direct_space_state.intersect_shape(_probe, 1).is_empty()


func tick(dt: float) -> void:
	_time += dt
	if game.page == "title":
		_overlook()
		return
	var p: Node3D = game.player
	if game.page == "talk" and game.talking.get("who") and is_instance_valid(game.talking.who):
		_converse(p, game.talking.who, dt)
		return
	if p.puppet == false:
		var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
		if stick.length() > 0.14: turn(stick * stick.length() * 3.0 * dt)
		_by_keys(dt)
	body.strength = game.settings.of("shake")
	body.tick(dt)
	_beat_tick(p, 1.0 / Engine.physics_ticks_per_second if dt > 0.0 else 0.0)
	var base: float = game.settings.of("fov")
	if p.armed and not (p.doing == "ride" and not p.scoped):
		if _third:
			_yaw = p.yaw
			_pitch = p.pitch
		_third = false
		if dt > 0.0:
			game.rifle.hold(dt, Vector2(-wrapf(p.yaw - _yaw, -PI, PI), p.pitch - _pitch))
			_yaw = p.yaw
			_pitch = p.pitch
		game.rifle.look(self, head(), dt)
		var bore: Vector3 = -game.rifle.aim.gun().basis.z
		sway = Vector2(atan2(-bore.x, -bore.z), asin(bore.y))
		_fov = fov
	else:
		if not _third: _boom.reset()
		_third = true
		sway = Vector2.ZERO
		game.rifle.ease_off(dt)
		_brawl(p, dt)
		var w_ := smoothstep(0.0, 1.0, _fighting)
		# Lower the camera on a committed exchange. Let the existing boom
		# collision checks place the lens rather than clipping through a wall.
		var low := minf(0.135, maxf(0.0, -p.pitch - 0.16)) * _push_in * (1.0 - _wide)
		var look := Basis.from_euler(Vector3(p.pitch + low, p.yaw, 0))
		_market_lens = p.person._flow != null and game.settings.of("fight_view")
		if _market_lens:
			# Hold the focal length through a flurry. Use the boom to
			# make room for a landing or an attacker coming in from behind.
			base -= minf(12.5, maxf(0., base - 47.5)) * w_
		else:
			base -= minf(7.5, maxf(0.0, base - 50.0)) * w_ * (1.0 - _wide)
			base += 3.5 * _wide
		var focus: Vector3 = p.global_position + Vector3(0, 1.08 if p.low() else lerpf(1.52, 1.08 + 0.08 * _crowded, w_), 0)
		focus += (_centre - p.global_position).limit_length(1.05) * w_
		if _focus > 0.0:
			var line := _partner - (p.global_position + Vector3.UP * 1.15)
			focus += line.limit_length(2.6) * (0.145 * _focus * w_)
		var most := 2.6 if p.low() else lerpf(3.1, 3.72 + 1.52 * _crowded, w_)
		if _market_lens:
			# Carry the direction of travel across a target switch without
			# changing the aiming axis, player input, or threat selection.
			var commit := w_ * (1.0 - .71 * _wide) * (1.0 - .55 * _focus)
			var travel := (_pan * Vector3(1,0,1) * .072).limit_length(.315)
			_follow_through = _follow_through.lerp(travel, 1.0 - exp(-11.0 * dt))
			focus += _follow_through * commit
			# Keep the floor, both faces and the breakfall inside the frame.
			focus.y -= (.286 + .117 * _stage.floor_time - .118 * _stage.air - (.11 + .66 * _stage.air) * _stage.wide) * w_
			var distance := 3.58 + .117 * _stage.air + .196 * _crowded + .637 * _stage.clear - .528 * _stage.focus
			distance += (1.02 + .34 * _stage.air + .528 * _stage.focus) * _stage.wide
			most = lerpf(most, distance, w_)
			base -= minf(3.61, maxf(.0, base - 42.)) * _stage.focus * w_
			var drop := minf(.072, maxf(.0, -p.pitch - .107)) * _push_in * (1. - maxf(_stage.horizon,_stage.screen))
			look = Basis.from_euler(Vector3(p.pitch + drop, p.yaw, 0.))
		var shoulder := _clear_shoulder(p, focus, look, lerpf(0.68, 0.38 - 0.32 * _crowded, w_), dt)
		var eye: Vector3 = _boom.place(_fits, focus, look.z, most + 0.46 * _wide, look.x, shoulder, dt)
		global_transform = Transform3D(look, eye + Vector3(0, 0.12, 0))
		if p.doing == "ride":
			# Farther back and higher, the more the faster it goes.
			var fast := clampf(p.speed() / 13.0, 0.0, 1.0)
			_riding = move_toward(_riding, 1.0, dt * 1.4)
			focus = p.global_position + Vector3(0, 1.62 + 0.25 * fast, 0)
			eye = _boom.place(_fits, focus, look.z, lerpf(3.4, lerpf(4.7, 6.6, fast), smoothstep(0.0, 1.0, _riding)), look.x, 0.42 if p.armed or p.drawn else 0.0, 0.0)
			global_position = eye + Vector3(0, 0.25 + 0.2 * fast, 0)
			base += 9.0 * fast
		else: _riding = 0.0
		_fov = lerpf(_fov, base + (5.0 if p.running else 0.0), 1.0 - exp(-7.0 * dt))
		if p.drawn:
			# Close over the shoulder, to see along the bolt.
			var w: float = game.bow.up
			global_position = global_position.lerp(_boom_near(p, look), smoothstep(0.0, 1.0, w))
			_fov = lerpf(lerpf(base, 38.0, smoothstep(0.0, 1.0, w)), 14.0, smoothstep(0.0, 1.0, game.bow.near) * w)
		_closeup(p, dt)
		_punch *= exp(-9.0 * dt)
		# Offset the lens once. Feeding the kick into next frame's base zoom
		# compounds it on fast displays and during the final slow-motion hit.
		var kick := minf(_fov * 0.10, 5.5) * _punch + _impact_lens()
		if game.glass_up > 0:
			# From the eye itself, with the shake of two hands in it.
			_fov = game.GLASS[game.glass_up - 1]
			var shake := Vector3(sin(_time * 1.1) + sin(_time * 2.7 + 1.0) * 0.5, sin(_time * 0.8 + 2.0) + sin(_time * 3.1) * 0.4, 0) * 0.0011
			global_transform = Transform3D(Basis.from_euler(Vector3(p.pitch, p.yaw, 0) + shake), p.eye())
		var lens := _fov - (kick if game.glass_up == 0 else .0)
		if _market_lens and game.glass_up == 0 and not p.drawn and p.doing == "":
			var partner: Node3D = game.fight._whom if game.fight.striking() or game.fight._swung < .164 else null
			lens = _stage.space(self, p, partner, _watching, lens, 1./Engine.physics_ticks_per_second if dt>0. else .0)
		fov = clampf(lens, 1.0, 110.0)
	_knock *= exp(-7.0 * dt)
	if _knock.length() > 0.01:
		var strong: float = game.settings.of("shake")
		global_transform = global_transform * Transform3D(Basis.from_euler(Vector3(0.035 * _knock.y, 0, -0.06 * _knock.x) * strong), Vector3(0.05 * _knock.x, 0, 0) * strong)
	if body.busy(): global_transform = global_transform * body.view()
	_light(p)
	game.rifle.held.follow(dt, head())
	if game.world.has_method("part_trunks"): game.world.part_trunks(1.1 if _third else 0.0)
	_part_props(p)
	_night_fill(p, null, dt)
	p.person.visible = _third and _boom.length > 0.7 and not p.hidden and game.glass_up == 0
	_aim_frame = -1


## Keep the first committed attack in view before the defence prompt
## opens. Once open, use the exact threat chosen by the input resolver.
func _incoming(p: Node3D, skip: Node3D = null) -> Node3D:
	if game.fight._finisher and game.fight.safe(): return null
	if is_instance_valid(game.fight.cue) and game.fight.cue != skip: return game.fight.cue
	if not game.watch.swinging: return null
	var first: Node3D
	for g: Node3D in game.around(p.global_position, 4.5):
		if g == skip or not game.fight.after(g) or g.using_bow() or g.striking < 0.0: continue
		if first and first.striking <= g.striking: continue
		if game.clear(p.chest(), g.eye()): first = g
	return first


## Peek past a post or a stall if the alternate shoulder can see both
## faces. The boom still sweeps the whole path to the requested shoulder.
func _clear_shoulder(p: Node3D, focus: Vector3, look: Basis, wanted: float, dt: float) -> float:
	_peek_left = maxf(0.0, _peek_left - dt)
	if not is_instance_valid(_watching) or _fighting <= 0.1 or not game.settings.of("fight_view"):
		_peek_left = 0.0
		return wanted
	var at: Vector3 = _watching.global_position + Vector3.UP * 1.32
	var eye := focus + look.z * _boom.length + Vector3.UP * 0.12
	if _peek_left > 0.0 and game.clear(eye + look.x * _peek, at): return _peek
	if game.clear(eye + look.x * wanted, at): return wanted
	for side: float in [-0.73, 0.73]:
		var other := eye + look.x * side
		if _fits(other) and game.clear(other, at) and game.clear(other, p.chest()):
			_peek = side
			_peek_left = 0.26
			return side
	return wanted


## In a fight the camera goes back and up a little, and round to the side, so
## that he does not stand before the man he fights. It gives way to the hand.
func _brawl(p: Node3D, dt: float) -> void:
	_left_alone += dt
	var foe: Node3D = game.fight.next_foe()
	if not foe and is_instance_valid(game.fight.before): foe = game.fight.before
	var allowed: bool = game.settings.of("fight_view") and not p.holding and not p.drawn and p.doing == "" and game.page == "" and not p.gone and game.glass_up == 0
	var pending := _incoming(p) if allowed else null
	if pending and (not foe or not foe.up()): foe = pending
	# Landing feedback owns the two-shot for a few frames. Target
	# selection can change instantly without dragging the camera away.
	var tail: bool = allowed and p.person._flow and not pending and not game.fight.pivoting() and not game.fight.striking() and game.fight._swung < .164 and is_instance_valid(game.fight._whom) and game.fight._whom == game.fight.last and _left_alone > .61
	if tail: foe = game.fight._whom
	var on: bool = allowed and foe != null and (tail or foe.up())
	# On Ghost the first weapon may belong to the current opponent.
	# Keep that cue in focus and leave room for the second weapon too.
	var second := pending if pending != foe else (_incoming(p, foe) if pending else null)
	var landing: Vector3 = game.fight.throw_path() if on else Vector3.ZERO
	_watching = pending if pending else (foe if on else null)
	var open := 1.0 if second != null or landing != Vector3.ZERO else 0.0
	_wide = move_toward(_wide, open, dt * (6.5 if open > _wide else 2.35)) if allowed else 0.0
	# Hold the viewing axis through a switch. The previous and next
	# opponents stay on the same sides of the frame while the player turns.
	_switch = maxf(0.0, _switch - dt)
	if on:
		if is_instance_valid(_framed) and foe != _framed and game.fight.flow > 0:
			_switch = 0.44
		_framed = foe
	elif _fighting <= 0.0: _framed = null
	var switching := smoothstep(0.0, 0.28, _switch)
	var room := maxf(float(game.fight.pressure), maxf(_wide, switching * 0.8)) if on else 0.0
	_crowded = lerpf(_crowded, room, 1.0 - exp(-3.0 * dt))
	_fighting = move_toward(_fighting, 1.0 if on else 0.0, dt * (2.2 if on else 1.2))
	# Follow the crossing in world space. A quick change of targets pans
	# toward the new pair without swinging the camera behind the player.
	var to: Vector3 = (foe.global_position - p.global_position) if on else Vector3.ZERO
	to.y = 0.0
	var centre: Vector3 = p.global_position + to.limit_length(3.4) * (.417 if p.person._flow else .32)
	# Lead the throw into open space, then give the next attack priority.
	if second:
		var opposite: Vector3 = second.global_position - p.global_position
		if p.person._flow:
			var middle := (to + opposite) * Vector3(1,0,1)
			centre = p.global_position + middle.limit_length(3.42) * .357
		else: centre += (opposite * Vector3(1, 0, 1)).limit_length(3.0) * .20
	elif landing != Vector3.ZERO:
		centre += landing * 0.27
	if _fighting <= 0.0 or _centre.distance_to(centre) > 6.0:
		_centre = p.global_position
		_pan = Vector3.ZERO
	# Critically damp the focus, including through changes in hit-stop.
	var frequency := lerpf(26.0, 18.0, switching)
	var offset := _centre - centre
	var drift := (_pan + frequency * offset) * dt
	var fade := exp(-frequency * dt)
	_centre = centre + (offset + drift) * fade
	_pan = (_pan - frequency * drift) * fade
	if p.person._flow and allowed:
		_stage.frame(self, p, foe if on else null, pending, landing, dt)
		return
	if not on or _left_alone < 0.6 or to.length() > 4.5 or _wide > 0.1: return
	if p.wish.length() > 0.5 and not game.fight.locked: return
	var line := atan2(-to.x, -to.z)
	var angle := angle_difference(p.yaw, line + ASIDE)
	var crowd := smoothstep(0.0, 0.65, _crowded)
	var speed := lerpf(3.2, 0.45, crowd)
	var limit := lerpf(2.6, 0.38, crowd) * dt * (1.0 - switching)
	p.yaw = wrapf(p.yaw + clampf(angle * (1.0 - exp(-speed * dt)), -limit, limit), -PI, PI)
	p.pitch = lerpf(p.pitch, -0.31 - 0.20 * _crowded, 1.0 - exp(-3.0 * dt))


func _boom_near(p: Node3D, look: Basis) -> Vector3:
	var at: Vector3 = p.eye() + look.x * 0.46 + look.z * 1.05 + Vector3(0, 0.08, 0)
	return at if _fits(at) else p.eye() + look.x * 0.2 + look.z * 0.3


## A takedown is watched from the side, as close as there is room for.
func _closeup(p: Node3D, dt: float) -> void:
	var on: bool = p.taking and p.doing == "take" and game.settings.of("closeup")
	_near_by = move_toward(_near_by, 1.0 if on else 0.0, dt * (4.5 if on else 3.0))
	if on and _side == 0.0:
		_side = 1.0
		_from_yaw = p.yaw
		for s: float in [1.0, -1.0]:
			if _fits(_beside_him(p, s)) and game.clear(p.chest(), _beside_him(p, s)):
				_side = s
				break
	if _near_by <= 0.0:
		_side = 0.0
		return
	var to := _beside_him(p, _side)
	if not _fits(to) or not game.clear(p.chest(), to): return
	var w := smoothstep(0.0, 1.0, _near_by)
	var mark: Vector3 = p.global_position + Vector3(0, 1.18, 0) + Basis(Vector3.UP, _from_yaw) * Vector3(0, 0, -0.25)
	var goal := Transform3D(Basis.looking_at(mark - to), to)
	global_transform = global_transform.interpolate_with(goal, w)
	_fov = lerpf(_fov, 46.0, w)


func _beside_him(p: Node3D, side: float) -> Vector3:
	return p.global_position + Basis(Vector3.UP, _from_yaw) * Vector3(1.75 * side, 1.45, -1.05)


## Behind the title: the market from the lookout, breathing a little.
func _overlook() -> void:
	global_position = Vector3(70.5, 9.4, 3.2)
	rotation = Vector3(-0.07 + sin(_time * 0.21) * 0.004, PI * 0.5 + 0.02 + sin(_time * 0.13) * 0.012, 0)
	fov = 46.0
	game.player.person.visible = false


## Past the player's shoulder at who is speaking, face in the upper third,
## clear of the words.
func _converse(p: Node3D, who: Node3D, dt: float) -> void:
	var to: Vector3 = who.eye() - p.eye()
	to.y = 0.0
	var ahead := to.normalized() if to.length() > 0.1 else -global_basis.z
	var side := ahead.cross(Vector3.UP)
	p.yaw = atan2(-ahead.x, -ahead.z)
	if not _clear(p.eye() + side * _beside - ahead * 0.95, who):
		for s: float in [0.56, 0.95, -0.56, -0.95]:
			if _clear(p.eye() + side * s - ahead * 0.95, who): _beside = s; break
	var from: Vector3 = p.eye()
	for back in [0.95, 0.6, 0.2]:
		from = p.eye() + side * _beside - ahead * back
		if _fits(from): break
	var mark: Vector3 = who.eye() - Vector3(0, 0.2, 0)
	var ease_ := 1.0 - exp(-7.0 * dt)
	global_position = global_position.lerp(from, ease_)
	global_basis = global_basis.orthonormalized().slerp(Basis.looking_at(mark - from), ease_)
	_part_props(p)
	_night_fill(p, who, dt)
	_fov = lerpf(_fov, 34.0, ease_)
	fov = _fov
	p.person.visible = true
	_boom.reset()


## Nobody passing by stands between here and the face.
func _clear(from: Vector3, who: Node3D) -> bool:
	var face: Vector3 = who.eye()
	for list: Array in [game.watch.guards, game.crowd.people, game.court.six, game.court.folk]:
		for w in list:
			if not is_instance_valid(w) or w == who or w.global_position.distance_squared_to(face) > 64.0: continue
			var head: Vector3 = w.eye()
			if Geometry3D.get_closest_point_to_segment(head, from, face).distance_to(head) < 0.3: return false
	return true


func who_in_sight() -> Node3D:
	# Physics samples aim before the bullet hits. The target may already
	# have left the tree by the time the scope draws the next frame.
	var body: Variant = aim.get("collider")
	if not is_instance_valid(body) or body.is_queued_for_deletion() or not body.has_meta("who"): return null
	var person: Variant = body.get_meta("who")
	if not is_instance_valid(person) or person.is_queued_for_deletion(): return null
	return person
