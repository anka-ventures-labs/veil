extends "res://tests/game_fight.gd"
## Exercise the real character controller, rig and guard on the physics frame
## on which damage is applied, including when rendering at a lower rate.


func play() -> void:
	await _contacts()
	await _strings()
	await _learned_throw()
	await _counter_forms()
	await _ripostes()
	await _mixed_inputs()
	await _throw_lanes()
	await _scenery()
	await _stage()
	await _guard_button()
	await _impact_picture()
	await _impact_motion()
	await _turnaround()
	await _cancelled()
	await _hand_off()
	await _footwork()
	await _paired()
	await _stagger()
	await _redirect()
	await _switches()
	await _break_turn()
	await _guard_timing()
	await _ranged_switch()
	await _spacing()
	await _crossfire()
	await _pincer()
	await _mixed()
	await _entry()
	await _hit_time()
	await _decisions()
	await _mixed_switch()
	await _market_defence()
	await _practice()
	_camera()


func _contacts() -> void:
	part("Footwork and contact")
	for sample: Array in [[1.5, "jab", false], [2.7, "drive", false], [5.2, "flying", false], [2.3, "drive", true]]:
		var g := await ring(sample[0])
		var p: Node3D = game.player
		var f: Node = game.fight
		g._reload = 30.0
		p.puppet = true
		p.wish = Vector2.UP
		if sample[0] > 4.0: f._scored(3)
		var start: float = g.grit
		f.strike(sample[2])
		p.wish = Vector2.ZERO
		var clip: String = sample[1]
		check(f.approaching(g) and f._blow[0] == clip, "select " + clip, f._blow)
		check(f._heavy == sample[2], "crossing distance preserves light and heavy inputs")
		var early := false
		for frame in 50:
			if not f.striking(): break
			if g.grit != start or g.struck_on != Vector3.INF: early = true
			await physics_frame
		check(not early and g.grit < start, clip + " deals damage only at contact")
		var tip: Vector3 = p.person.limb(f.FEEL[clip][2])
		var off := tip - g.global_position
		var gap := Vector2(off.x, off.z).length()
		check(gap < 0.34 and off.y > 1.0 and off.y < 1.8, clip + " reaches the opponent at shoulder or chest height", off)
		check(g.struck_on.distance_to(tip) < 0.19, "the impact follows the attacking limb")
		var grit: float = g.grit
		await seconds(0.23)
		check(g.grit == grit, "recovery does no further damage")


func _mixed_inputs() -> void:
	part("Arm traps from a moving combination")
	for follow: Array in [["reload", "knee"], ["fire", "elbow"], ["kill", "stab"], ["takedown", "hip_throw"]]:
		var g := await ring(1.45)
		g._reload = 30.0
		g.grit = 1000.0
		var f: Node = game.fight
		for action: String in ["fire", "takedown", follow[0]]:
			key(action)
			key(action, false)
		check(f._blow[0] == "jab" and f._next and f._tail != "" and not game.player.holding, "two changes of input during one punch", follow)
		await until(func() -> bool: return f.clinched(), 1.25)
		check(f.clinched() and f.flow == 2 and g.staggered > 0.0, "a real catch at contact, without a holding state", f.flow)
		await until(func() -> bool: return f.striking() and f._blow[0] != "clinch", 0.6)
		check(f.striking() and f._blow[0] == follow[1] and f.approaching(g), "continue the trap into " + follow[1], f._blow)
		await seconds(0.45)
		check(f.flow >= 3 and not f._next and not f.clinched() and not game.player.holding, "clean release and one continuous combo", f.flow)
	var h := await ring(1.5)
	var fight: Node = game.fight
	h._reload = 30.0
	h.grit = 1000.0
	for action: String in ["kill", "reload", "fire"]:
		key(action)
		key(action, false)
	await seconds(0.4)
	check(fight.striking() and fight._blow[0] == "shoulder" and fight._shown == 0.0, "stow the quick knife and shoulder through", fight._blow)
	await seconds(0.8)
	check(fight.flow >= 3 and not game.player.knife, "knife to heavy to light keeps the string alive", fight.flow)
	fight.strike()
	fight.chain_grab()
	fight.slash()
	fight.broken()
	await seconds(0.8)
	check(not fight._next and fight._tail == "" and not fight.striking() and not fight.clinched(), "a hit clears the entire buffered string")


func _throw_lanes() -> void:
	part("Buffer a throw, keep the wrist and aim the release")
	for axis: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.ZERO]:
		var g := await ring(1.35)
		var p: Node3D = game.player
		var f: Node = game.fight
		p.puppet = true
		g._reload = 30.0
		g.grit = 500.0
		f.lock(true)
		f.strike()
		f.chain_grab()
		p.wish = Vector2(axis.x, axis.z).rotated(p.yaw)
		f.chain_grab()
		p.wish = Vector2.ZERO
		var h := one_guard(g.global_position + axis * 1.93 if axis != Vector3.ZERO else YARD + Vector3(0,0,3), PI)
		h.spot()
		h._reload = 30.0
		h.busy = 3.0
		await until(func() -> bool: return p.person._act == "hip_throw", 1.35)
		check(f.approaching(g) and g.person._act == "tipped" and not f.pivoting(), "the second grab keeps the caught arm", [axis, p.person._act, g.person._act])
		await seconds(0.16)
		check(g.person._strike_time > 0.0 and is_equal_approx(p.person._strike_time, g.person._strike_time), "both bodies load the hip together")
		var hand_gap: float = p.person.limb("L Hand").distance_to(g.person.limb("R Hand"))
		check(hand_gap < 0.26, "the pulling hand meets the trapped wrist", hand_gap)
		var at: Vector3 = g.global_position
		var expected := axis if axis != Vector3.ZERO else Vector3.RIGHT.rotated(Vector3.UP, 0.7)
		h.jump_to(at + expected * 1.93)
		await until(func() -> bool: return g._flight != null, 0.42)
		check(g._flight != null and g._flight.way.dot(expected) > 0.98 and not h.staggered, "release keeps the sampled direction without an early second hit", axis)
		await seconds(0.36)
		check(h.staggered > 0 and (g.global_position - at).dot(expected) > 1.12 and f.flow == 3, "a meeting of bodies staggers the second fighter exactly once", [g.global_position - at, h.staggered, f.flow])
	var first := await ring(1.45)
	first._reload = 30.0
	game.fight.strike()
	game.fight.chain_grab()
	game.fight.chain_grab()
	await until(func() -> bool: return first.person._act == "tipped", 1.3)
	game.fight.broken()
	check(first.person._strike_time < 0 and first._flight == null and not game.fight.clinched(), "interrupting the lift releases the partner before launch")


func _obstacle(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.set_meta("stuff", "wood")
	body.add_child(shape)
	game.add_child(body)
	body.global_position = at
	return body


func _stage() -> void:
	part("Hold the angle and make room for the next entry")
	var g := await ring(1.65)
	var p: Node3D = game.player
	var v: Camera3D = game.view
	var f: Node = game.fight
	p.puppet = true
	g._reload = 30.0
	var h := one_guard(YARD + Vector3.BACK * 1.9)
	h._know(p.global_position)
	h.turn_to(h.Mind.HUNT)
	h._reload = 30.0
	game._sort_near()
	f.before = g
	h.striking = 0.76
	game.watch.swinging = true
	f._make_room(g, Vector3.LEFT)
	check(h.striking == 0.76 and h.person._act != "brace", "a threat keeps its attack while a neighbour reels")
	var yaw: float = p.yaw
	for i in 14: v._brawl(p, 1.0 / 60.0)
	check(v._watching == h and v._wide > 0.9 and is_equal_approx(p.yaw, yaw), "the next flank widens the frame before a prompt without turning the controls", v._wide)
	f.cue = g
	check(v._incoming(p) == g, "the button prompt takes priority over an upcoming threat")
	g.striking = 0.35
	v._wide = 0.0
	for i in 14: v._brawl(p, 1.0 / 60.0)
	check(v._watching == g and v._wide > 0.9 and v._incoming(p, g) == h, "two weapons stay framed when the first cue belongs to the locked opponent")
	g.striking = -1.0
	f.cue = null
	h.striking = -1.0
	f._make_room(g, Vector3.LEFT)
	check(h.person._act == "brace" and h.staggered == 0.0 and h.busy > 0, "a waiting fighter guards his face without a free stun")
	var mark: Vector3 = h.global_position
	# Centre a thin post halfway between the camera and the target.
	var focus := mark + Vector3.UP * 1.32
	var post := _obstacle(focus + Vector3.BACK * 1.55, Vector3(0.24, 1.65, 0.26))
	await physics_frame
	v._fighting = 1.0
	v._watching = h
	v._boom.length = 3.1
	var shoulder: float = v._clear_shoulder(p, focus, Basis.IDENTITY, 0.0, 0.016)
	check(absf(shoulder) > 0.50, "the camera chooses a clear shoulder past a post", shoulder)
	game.settings.values.fight_view = false
	v._brawl(p, 0.1)
	check(v._watching == null and v._wide == 0.0 and v._clear_shoulder(p, focus, Basis.IDENTITY, 0.0, 0.016) == 0.0, "manual camera disables both the lead and the peek")
	game.settings.values.fight_view = true
	post.free()


func _scenery() -> void:
	part("Read the lane as the body moves")
	for high: float in [0.58, 2.15]:
		var g := await ring(1.5)
		g._reload = 30.0
		var start := g.global_position
		var h := one_guard(start + Vector3.LEFT * 1.63)
		h.spot()
		h.busy = 2.0
		var prop := _obstacle(start + Vector3(-1.1, high * 0.5, 0), Vector3(0.25, high, 1.2))
		await physics_frame
		var n: int = game.cues.played.get("impact", 0)
		game.fight._drive(g, Vector3.LEFT)
		check(not g.staggered and not h.staggered, "no impact at launch")
		await seconds(0.24)
		check(g.staggered > 0.0 and g.person._act == ("buckle" if high < 1.0 else "rock"), "the knees catch a low prop and the back catches a wall", [high, g.person._act])
		check(game.cues.played.get("impact", 0) == n + 1 and h.staggered == 0.0 and start.x - g.global_position.x < 0.86, "one material sound and no hit through cover")
		prop.free()
	var g := await ring(1.5)
	g._reload = 30.0
	var start := g.global_position
	var riser := _obstacle(start + Vector3.DOWN * 0.04, Vector3(0.92, 0.84, 1.4))
	var step := _obstacle(start + Vector3(-0.75, 0.02, 0), Vector3(0.58, 0.34, 1.4))
	g.jump_to(start + Vector3.UP * 0.38)
	await physics_frame
	game.fight._drive(g, Vector3.LEFT)
	await seconds(0.39)
	check(g._flight == null and g.person._act == "buckle" and g.global_position.x < start.x - 1.0, "losing two steps of height breaks the fall", g.global_position - start)
	riser.free()
	step.free()
	g = await ring(1.5)
	var other := one_guard(g.global_position + Vector3.LEFT * 1.65)
	other.spot()
	other.busy = 2.0
	game._sort_near()
	game.fight._drive(g, Vector3.LEFT)
	await seconds(0.08)
	other.jump_to(other.global_position + Vector3.BACK * 1.4)
	await seconds(0.36)
	check(other.staggered == 0.0, "a guard who stepped out of the lane escapes")
	g = await ring(1.5)
	var bystander := one_guard(g.global_position + Vector3.LEFT * 1.1)
	bystander.mind = bystander.Mind.CALM
	game._sort_near()
	game.fight._drive(g, Vector3.LEFT)
	for i in 10:
		if g._flight: g.stride(0.02)
	check(bystander.staggered == 0.0 and g._flight == null, "a non-participant stops travel without entering the fight")


func _mixed_switch() -> void:
	part("Strike, heavy, knife, trap and switch")
	var g := await ring(1.45)
	g.grit = 1000.0
	g._reload = 30.0
	var h := one_guard(YARD + Vector3(0, 0, -2.2), 0)
	h._reload = 30.0
	h.grit = 1000.0
	var f: Node = game.fight
	for action: String in ["fire", "reload", "kill", "takedown"]:
		key(action)
		key(action, false)
		var points: int = f.flow
		for tick in 48:
			await physics_frame
			if f.flow > points: break
		check(f.flow > points and f.last == g, action + " lands on the same guard", f.flow)
	check(f.clinched() and not game.player.knife, "the cut leads into a trap with empty hands")
	var strip: Array = game.ui.hud._keys_now(game.player)
	check([["R"], "Knee"] in strip and [["F"], "Throw"] in strip and [["Q"], "Cut"] in strip, "the campaign controls show the trap follow-ups")
	var saved: float = g.grit
	var p: Node3D = game.player
	p.puppet = true
	var direction: Vector3 = h.global_position - p.global_position
	p.wish = Vector2(direction.x, direction.z).normalized().rotated(p.yaw)
	f.strike()
	p.wish = Vector2.ZERO
	await seconds(0.68)
	check(f.last == h and h.grit < 1000.0 and g.grit == saved and not f.clinched() and f.flow >= 5, "a steered exit releases the arm and hits the new target", f.flow)


func _guard_button() -> void:
	part("Separate guard, counter and dodge")
	var g := await ring(1.45)
	var f: Node = game.fight
	g._reload = 30.0
	check(Controls.hint("counter") == "C" and not Controls.event("key:67").is_action("crouch"), "C belongs to counter alone")
	key("counter")
	await seconds(0.1)
	check(f.blocking() and not game.player.crouched, "hold C to guard without crouching")
	g.striking = 0.42
	await seconds(0.05)
	check(not f._countering and f.blocking(), "holding guard never auto-counters")
	key("counter", false)
	g.striking = -1.0
	await tap("counter")
	check(not f._countering and not f.locked and game.player.is_on_floor() and game.player.velocity.y <= 0.01, "a missed counter never jumps")
	g.red = true
	g.striking = 0.26
	await tap("counter")
	check(g.striking > 0.0 and not f._countering and not f.reply_to(), "a guard press cannot answer a red attack")
	await tap("jump")
	check(f.reply_to() == g and not f._countering and game.player.velocity.y <= 0.01, "a separate step slips a red strike")
	g = await ring(1.5)
	g._reload = 30.0
	g.striking = 0.35
	g.red = false
	await tap("jump")
	check(not game.fight._countering and game.fight._step_left > 0 and game.player.velocity.y <= 0.01, "a dodge never silently becomes a counter")
	g = await ring(1.4)
	g._reload = 30.0
	g.striking = 0.23
	g.red = false
	await tap("counter")
	check(game.fight._countering and not game.fight.locked and g.striking < 0, "a tap counters and releasing it frees the guard")
	game.knocked(g, Vector3.ZERO)
	await seconds(0.3)
	await tap("jump")
	check(game.player.velocity.y <= 0.01, "no stray jump as a target goes down")
	await seconds(1.2)
	await tap("counter")
	check(not game.player.armed and not game.player.crouched and not game.fight.locked and game.player.velocity.y <= 0.01, "C without a target never draws, crouches or jumps")
	await tap("jump")
	check(game.player.velocity.y > 0.1, "jump returns outside combat", game.player.velocity.y)
	g = await ring(1.5)
	g.striking = 0.37
	g.red = false
	var lt := Controls.event("axis:4+")
	game._play_key(lt)
	check(game.fight._countering and g.striking < 0.0, "LT counters in melee")
	lt.axis_value = 0.0
	game._play_key(lt)
	check(not game.fight.locked, "letting go of LT drops the guard")


func _impact_picture() -> void:
	part("Light, lens and release")
	var g := await ring(1.4)
	g._reload = 30
	g.striking = 0.47
	game.testing = false
	game.settings.values.slow = true
	game.settings.values.fight_light = true
	await seconds(0.13)
	check(game.ui.lighting.visible and game.view._focus > 0.5, "the light rises while the defence is available", game.view._focus)
	game.settings.values.fight_light = false
	await seconds(0.05)
	check(not game.ui.lighting.visible and game.fight.cue == g and Engine.time_scale < 0.9, "independent light switch leaves defence and time intact")
	game.settings.values.fight_light = true
	await tap("counter")
	await until(func() -> bool: return game.view._beat > 0.0, 1.0)
	check(game.view._beat > 0.5 and game.view._contact.is_finite() and game.view._push_in > 0.1, "the returning fist drives the picture at contact", game.view._beat)
	game.open("pause")
	check(not game.ui.lighting.visible and game.view._beat == 0.0 and game.view._push_in == 0.0 and Engine.time_scale == 1.0, "no effects bleed onto pause")
	game.open("")
	game.testing = true


func _impact_motion() -> void:
	part("Contact, recoil and shockwave")
	var g := await ring(1.5)
	g._reload = 30.0
	var v: Camera3D = game.view
	var layer: ColorRect = game.ui.lighting
	var base := v.global_transform
	var aim: Vector2 = Vector2(game.player.pitch, game.player.yaw)
	var at := base.origin - base.basis.z * 3.0
	var settings: Dictionary = game.settings.values
	var saved := settings.duplicate()
	settings.merge({"fight_view": true, "shake": 1.0, "slow": false, "fight_light": false, "shockwave": true}, true)
	v._boom.length = 4.0
	v.reset_beat()
	v.contact(at, base.basis.x, 0.75)
	v._age = 0.05
	var jab: float = v._impact_lens()
	v._light(game.player)
	check(not layer.visible and jab < 0.5, "a jab has a small bump and no ripple", jab)
	v.global_transform = base
	v.contact(at, base.basis.x, 1.32)
	v._age = 0.05
	v._light(game.player)
	check(not layer.visible, "ordinary turns between opponents keep the silhouettes clear")
	v.contact(at, base.basis.x, 1.8)
	v._age = 0.05
	var heavy: float = v._impact_lens()
	var turn := (base.basis.inverse() * v.global_basis).get_euler()
	check(heavy > jab * 3 and turn.z < -0.02 and turn.y < 0.0, "a lateral hit rolls and pans with the swing", turn)
	v.global_transform = base
	v._light(game.player)
	var first: Vector2 = layer.material.get_shader_parameter("shock")
	var centre: Vector2 = layer.material.get_shader_parameter("contact")
	check(layer.visible and first.y > 0.5 and centre.distance_to(Vector2(0.5, 0.5)) < 0.01, "the wave starts on the projected contact with lighting and slow motion off", first)
	v._age = 0.118
	v._impact_lens()
	var back := (base.basis.inverse() * v.global_basis).get_euler()
	check(back.z > 0.0 and back.z < -turn.z * 0.4, "one smaller rebound follows the initial roll", back)
	v._light(game.player)
	var next: Vector2 = layer.material.get_shader_parameter("shock")
	check(next.x > first.x, "the wave travels outwards")
	v.global_transform = base
	v.contact(at, -base.basis.x, 1.8)
	v._age = 0.05
	v._impact_lens()
	check((base.basis.inverse() * v.global_basis).get_euler().z > 0.02, "an opposite swing reverses the roll")
	v.global_transform = base
	v.contact(at, base.basis.y, 1.8, true)
	v._age = 0.06
	check(v.showing_finish(), "the restart prompt waits for the finishing hit")
	var finish: float = v._impact_lens()
	check(finish > heavy and finish <= v._fov * 0.2 and (base.basis.inverse() * v.global_basis).get_euler().x > 0.03, "the final blow lifts the view with a bounded zoom", finish)
	check(Vector2(game.player.pitch, game.player.yaw) == aim, "impacts leave steering unchanged")
	v.global_transform = base
	settings.shake = 0.0
	check(v._impact_lens() > 0 and v.global_transform.is_equal_approx(base), "zero shake removes rotation without losing the zoom")
	settings.shockwave = false
	v._light(game.player)
	check(not layer.visible, "the wave has its own off switch")
	settings.fight_view = false
	check(v._impact_lens() == 0.0, "fight camera off disables the zoom")
	settings.merge(saved, true)
	v._boom.length = 2.0
	check(v._impact_lens() == 0.0 and v.global_transform.is_equal_approx(base), "a wall behind the camera leaves no room to zoom")
	v._boom.length = 4.0
	v._age = 0.39
	v._light(game.player)
	check(v._impact_lens() == 0.0 and not layer.visible, "rotation, zoom and wave settle on the real-time clock")
	v._age = 0.76
	check(not v.showing_finish(), "the prompt returns after the knockout")
	v.contact(base.origin + base.basis.z, base.basis.x, 2.0)
	v._age = 0.05
	v._light(game.player)
	check(not layer.visible, "a hit behind the camera cannot send a wave through the player")


func _strings() -> void:
	part("Unarmed strings without training")
	var g := await ring(1.4)
	var f: Node = game.fight
	g.grit = 1000.0
	g._reload = 30.0
	for clip: String in ["jab", "cross", "kick", "hook", "rib", "rising", "smash", "rising"]:
		f.strike(clip == "smash")
		check(f.striking() and f._blow[0] == clip, "chain into " + clip, f._blow)
		await until(func() -> bool: return not f.busy() and f._wait <= 0.0, 1.0)
	check(f.flow >= 8, "a complete string stays in rhythm", f.flow)


func _learned_throw() -> void:
	part("Hip Throw starts from neutral and stays with the kick")
	for keys: String in ["HL", "LHL", "HHL", "KHL", "LLHL"]:
		var g := await ring(1.45)
		g.grit = 1000.0
		g._reload = 30.0
		game.state.facts["move.throw"] = true
		var f: Node = game.fight
		for i in keys.length() - 1:
			if keys[i] == "K": f.slash()
			else: f.strike(keys[i] == "H")
			await until(func() -> bool: return not f.busy() and f._wait <= 0.0, 1.2)
		check(f.hip_ready() == (keys == "HL"), "throw prompt follows the whole string " + keys)
		f.strike()
		var wanted := "hip_throw" if keys == "HL" else "rising"
		check(f.approaching(g) and f._blow[0] == wanted, keys + " selects " + wanted, f._blow)
	var first := await ring(1.45)
	var other := one_guard(YARD + Vector3.RIGHT * 1.6, PI * 0.5)
	first._reload = 30.0
	other._reload = 30.0
	game.player.puppet = true
	game.state.facts["move.throw"] = true
	game._sort_near()
	game.fight.strike(true)
	game.player.wish = Vector2.RIGHT.rotated(game.player.yaw)
	check(not game.fight.hip_ready(), "redirecting the light drops the throw prompt")
	game.fight.strike()
	game.player.wish = Vector2.ZERO
	await until(func() -> bool: return game.fight.approaching(other), 1.0)
	check(game.fight.approaching(other) and game.fight._blow[0] == "rising", "the redirected strike leaves the first guard behind", game.fight.form)


func _counter_forms() -> void:
	part("Bare-handed counters answer the incoming form")
	var g := await ring(1.45)
	var f: Node = game.fight
	g.person.prepare_combat()
	g.lose_weapon()
	var counters := [
		["low_cross", "catch_knee"], ["shovel", "catch_knee"], ["short_hook", "catch_knee"],
		["folding_arm", "catch_knee"], ["palm", "catch_knee"], ["hook", "catch_knee"],
		["hook", "high_guard"], ["cross", "catch_knee"], ["drive", "catch_elbow"],
		["jab", "catch_knee"], ["jab", "thread_palm"], ["kick", "leg_turn"], ["shovel", "scoop"]]
	for pair: Array in counters:
		g.person._flow.pending_form = pair[0]
		g.act(f.Book.BASE.get(pair[0], pair[0]))
		g.striking = 0.48 if pair[1] == "scoop" else 0.18
		g.red = false
		f._counter([g])
		check(f.form == pair[1] and g.striking < 0.0, "%s answered with %s" % pair, f.form)
		f._cancel()


func _ripostes() -> void:
	part("Only a power return launches the opponent at close range")
	for heavy: bool in [false, true]:
		var g := await ring(1.45)
		var f: Node = game.fight
		g._reload = 30.0
		f._evaded = g
		f._reply_left = f.REPLY
		f.strike(heavy)
		check(f._reply and f.form == ("chase" if heavy else "jab"), "keep the selected pace of the riposte", f.form)
		await until(func() -> bool: return not f.striking(), 0.8)
		check(g.grit < g.full_grit() and (g._flight != null) == heavy and f.flow == 2, "damage and two links, with launch only on power", [g.grit, f.flow, heavy])


func _turnaround() -> void:
	part("Counter out of an attack")
	var g := await ring(1.45)
	var p: Node3D = game.player
	var f: Node = game.fight
	var h := one_guard(YARD + Vector3(1.8, 0, 0), PI * 0.5)
	h.spot()
	g._reload = 30.0
	h._reload = 30.0
	await seconds(0.08)
	var before: float = h.grit
	f.strike()
	f.strike()
	h.striking = 0.18
	h.red = false
	check(f.counter() and h.striking < 0.0 and h.grit == before, "deflect before the returning fist lands")
	check(f.approaching(h) and not f._next, "counter replaces the old attack and queued input")
	# A full reversal takes longer than a return to the front. Assert
	# both sides of the contact frame, regardless of the planted foot.
	check(f._lands > 0.27, "the off-axis counter includes the turn before contact", f._lands)
	var frames := 0
	while f._lands > 0.0 and frames < 26:
		check(h.grit == before and g.grit == g.full_grit(), "no counter damage before contact")
		await physics_frame
		frames += 1
	check(frames > 0 and frames <= 25 and f._lands <= 0.0, "the turning counter lands in time", [frames, f._lands])
	game.reach.look()
	check(game.reach.grip.get("who") == h, "the returning strike opens a grab")
	check(h.grit == before - 26.0 and g.grit == g.full_grit(), "only the attacker takes the counter")
	check((-p.person.global_basis.z).dot((h.global_position - p.global_position).normalized()) > 0.9, "the body turns into the reply")
	await seconds(0.52)
	check(f.flow == 1 and g.grit == g.full_grit(), "no phantom follow-up or extra score")


func _cancelled() -> void:
	part("Commitment")
	var g := await ring(3.6)
	var f: Node = game.fight
	g._reload = 30.0
	f._scored(3)
	f.strike()
	await seconds(0.08)
	g.jump_to(YARD + Vector3(-13, 0, 0))
	var h := one_guard(YARD + Vector3(-1.9, 0, 0), -PI * 0.5)
	await seconds(0.65)
	check(f.flow == 0 and g.grit == g.full_grit() and h.grit == h.full_grit(), "a lost target makes the committed strike miss")


func _practice() -> void:
	part("Market practice")
	game.sparring = true
	game._market_fight()
	await seconds(0.35)
	check(game.page.is_empty() and game.watch.guards.size() == 4 and game.player.is_on_floor(), "four guards in a playable round")
	check(game.player.wields == "" and game.fight.knows(game.fight.moves[0].id), "empty hands and techniques ready")
	var f: Node = game.fight
	check(f.moves.size() == 7 and game.state.has("sword", 2), "the capital techniques and spare sword are available")
	f._keys = "LLH"
	check(f._taught().id == "palm", "empty hands still use the palm")
	game.equip("sword")
	check(f._taught().id == "twin", "the same string with both swords chooses Two Swords")
	f._keys = "LL"
	f._since = 0.0
	f.strike(true)
	check(game.player.person._other != null, "the second sword is drawn")
	f._cancel()
	check(game.player.person._other == null and f._both == 0.0, "interrupting the sweep puts the second sword away")
	var prior: Node = game.fight
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	game._unhandled_input(enter)
	check(game.fight != prior and game.watch.guards.size() == 4 and game.fight.flow == 0, "Enter starts a fresh fight")
	game._surround = true
	game._unhandled_input(enter)
	var group: Array = game.watch.guards
	check(group.size() == 6 and group.filter(func(g: Node3D) -> bool: return g.captain).size() == 2, "six opponents including two captains")
	var left: Vector3 = group[0].global_position - game.player.global_position
	var right: Vector3 = group[1].global_position - game.player.global_position
	check(left.length() < 2.1 and right.length() < 2.1 and left.angle_to(right) > 2.7, "the round opens with a reversal in reach")
	game._surround = false
	game._pressure = true
	game._unhandled_input(enter)
	check(game.watch.guards.size() == 6 and game._pairs_left == 5, "the long round starts with six guards and five pairs in reserve")
	game._relieve_guards()
	check(game.watch.guards.size() == 6, "the reserve waits while six opponents are still standing")
	for pair in 5:
		var i := pair * 2
		for j in 2: game.watch.guards[i + j].go_down(false, Vector3.ZERO)
		game._relieve_guards()
		var a: Vector3 = game.watch.guards[-2].global_position - game.player.global_position
		var b: Vector3 = game.watch.guards[-1].global_position - game.player.global_position
		check(a.x < -8.0 and b.x > 8.0 and game._pairs_left == 4 - pair, "one pair runs in from opposite ends")
	game._relieve_guards()
	check(game.watch.guards.size() == 16 and game._pairs_left == 0, "the last pair completes the roster")
	game._unhandled_input(enter)
	check(game.watch.guards.size() == 6 and game._pairs_left == 5 and game.fight.flow == 0, "Enter restores the first group and reserve")
	game._pressure = false
	game._pairs_left = 0
	game.sparring = false
	await seconds(0.1)


func _camera() -> void:
	part("Impact zoom")
	var view: Camera3D = game.view
	var base: float = game.settings.of("fov")
	view._fov = base
	view.punch(1.0)
	for frame in 25: view.tick(0.001)
	check(view.fov > base - 6.0 and view.fov < base, "slow motion keeps the last hit in frame", view.fov)


func _hand_off() -> void:
	part("Carrying momentum into the next strike")
	var g := await ring(1.45)
	g._reload = 30.0
	var f: Node = game.fight
	var rig: Node3D = game.player.person
	f.strike()
	await seconds(0.19)
	# Start the next move while the first arm is still coming back.
	var wrist: Vector3 = rig.limb("L Hand")
	rig.act("cross")
	rig.strike_frame("cross", 0.0)
	rig._advance(0.001)
	check(wrist.distance_to(rig.limb("L Hand")) < 0.035, "the next move starts from the pose on screen")
	rig.strike_frame("cross", 1.0)
	check(rig._from_pose.is_empty(), "the outgoing pose never softens the new contact")
	var tip: Vector3 = rig.limb("R Hand")
	check(tip.distance_to(g.global_position + Vector3.UP * 1.44) < 0.38, "the cross still reaches the head")


func _redirect() -> void:
	part("Buffered turn during recoil")
	var g := await ring(1.45)
	var h := one_guard(YARD + Vector3(1.45, 0, 0), PI * 0.5)
	g._reload = 30.0
	h._reload = 30.0
	var p: Node3D = game.player
	p.puppet = true
	var f: Node = game.fight
	f.strike()
	await seconds(0.1)
	p.wish = Vector2.RIGHT.rotated(p.yaw)
	f.strike()
	p.wish = Vector2.ZERO
	await seconds(0.08)
	check(g.grit < g.full_grit() and h.grit == h.full_grit(), "an early turn preserves the first contact")
	var from: float = p.person.rotation.y
	await seconds(0.07)
	var turn := absf(angle_difference(from, p.person.rotation.y))
	check(turn > 0.1 and turn < 1.0, "the body leads into the turn during recoil", turn)
	await seconds(0.05)
	check(f.approaching(h), "the queued direction survives releasing the stick")
	await seconds(0.3)
	check(h.grit < h.full_grit() and f.flow >= 2, "a turnaround lands without breaking the chain")


func _switches() -> void:
	part("One turn through two attacks")
	for degrees: int in [180, 120, -165, -90]:
		var g := await ring(1.45)
		var h := one_guard(YARD + Vector3.LEFT.rotated(Vector3.UP, deg_to_rad(degrees)) * 1.85, 0)
		g._reload = 30.0
		h._reload = 30.0
		var p: Node3D = game.player
		var rig: Node3D = p.person
		var f: Node = game.fight
		p.puppet = true
		f.locked = true
		f.foe = g
		await seconds(0.27)
		var yaw: float = rig.rotation.y
		var rate := 0.0
		var peak := 0.0
		var jump := 0.0
		var path := 0.0
		var total := 0.0
		var preview := false
		var carried := false
		var clip := ""
		var view_yaw := INF
		var swivel := 0.0
		f.strike()
		for tick in 45:
			await physics_frame
			if tick == 5:
				var to: Vector3 = h.global_position - p.global_position
				p.wish = Vector2(to.x, to.z).normalized().rotated(p.yaw)
				f.strike()
				p.wish = Vector2.ZERO
			if f.pivoting():
				preview = f.next_foe() == h and f.last == g and g.grit < g.full_grit() and h.grit == h.full_grit()
				if view_yaw == INF: view_yaw = p.yaw
			if f.approaching(h) and clip == "":
				clip = f._blow[0]
				carried = absf(f._entry_rate) > 1.0 and f._entry_velocity.length() > 0.1
			if view_yaw != INF: swivel = maxf(swivel, absf(angle_difference(view_yaw, p.yaw)))
			var angle := rad_to_deg(angle_difference(yaw, rig.rotation.y))
			if f.flow > 0:
				path += absf(angle)
				total += angle
				peak = maxf(peak, absf(angle))
				jump = maxf(jump, absf(rate - angle))
			rate = angle
			yaw = rig.rotation.y
			if f.flow >= 2: break
		check(preview and carried, "the change of opponent preserves angular and forward speed", degrees)
		check(peak < 17.0 and jump < 5.0, "no one-tick turn or stop between clips", [degrees, peak, jump])
		check(path - absf(total) < 1.0 and path > 68.0, "the pivot stays on one arc", [degrees, total, path])
		check(clip == ("turn_left" if total > 0 else "turn_right"), "the outside fist follows the turn", clip)
		check(swivel < 0.12, "the camera holds its axis during the switch", swivel)
		var wrist: Vector3 = rig.limb("R Hand" if total > 0 else "L Hand")
		# A turning guard can have his head 10 cm off the root axis.
		# Measure both the wrist and the delivered knuckle at the actual
		# face, including the offset from the knuckle to the jaw.
		var face: Vector3 = h.person.head() - Vector3.UP * .043
		var miss := wrist.distance_to(face)
		var fist: float = h.struck_on.distance_to(face)
		check(miss < .30 and fist < .20 and fist < miss, "the turning fist meets the moving head", [degrees, miss, fist])
		check(f.last == h and h.grit == h.full_grit() - 32.0, "the second punch lands once with its original damage", h.grit)


func _break_turn() -> void:
	part("A counter interrupts a queued pivot")
	var g := await ring(1.4)
	var h := one_guard(YARD + Vector3.RIGHT * 1.7, PI * 0.5)
	g._reload = 30.0
	h._reload = 30.0
	h.spot()
	var p: Node3D = game.player
	p.puppet = true
	var f: Node = game.fight
	p.wish = Vector2.LEFT.rotated(p.yaw)
	f.strike()
	p.wish = Vector2.RIGHT.rotated(p.yaw)
	f.strike()
	p.wish = Vector2.ZERO
	await until(func() -> bool: return f.pivoting(), 0.45)
	check(f.pivoting() and f.next_foe() == h, "the pivot has started")
	h.striking = 0.22
	h.red = false
	check(f.counter() and f.next_foe() == null and not f._next, "the counter owns the next contact")
	await seconds(0.65)
	check(h.grit == h.full_grit() - 26.0 and f.flow == 2, "no queued strike leaks through the counter", [h.grit, f.flow])


func _guard_timing() -> void:
	part("Enemy commitment")
	for slip in [false, true]:
		var g := await ring(1.65)
		var p: Node3D = game.player
		p.puppet = true
		g._reload = 0.0
		g._nerve = 20.0
		g._strike(1.0 / 60.0)
		var health: float = game.state.health
		check(g.striking == g.WINDUP, "the AI decision does not consume the start of the tell")
		await seconds(0.50)
		check(is_equal_approx(g.striking, g.WINDUP - 0.50), "the warning counts down every physics tick", g.striking)
		await seconds(0.18)
		check(health == game.state.health and not g._committed.is_zero_approx(), "the weapon commits before it can hurt")
		if slip: p.global_position = g.global_position - g._committed * 1.4
		await seconds(0.18)
		check(g.striking < 0.0 and (health == game.state.health) == slip, "a guard cannot pivot the spear through his back" if slip else "a planted spear lands on time")
		check(g.person._strike_time < 0.0, "the weapon is released into recovery")


func _ranged_switch() -> void:
	part("Closing on a crossbowman")
	var g := await ring(1.65)
	g.arm(true, false)
	g._nerve = 20.0
	g._reload = 0.0
	g._shoot(0.65)
	check(g.using_bow() and g.tell_length() == g.DRAW and game.fight._coming().is_empty(), "cannot counter a drawn bolt")
	g._strike(1.0 / 60.0)
	check(not g.using_bow() and g.striking == g.WINDUP, "a point-blank attack has its own full warning")
	await seconds(0.46)
	check(game.fight._coming().has(g), "a melee attack from a crossbowman can be countered")
	g.stun(0.85)
	await seconds(0.12)
	check(g.using_bow() and g.striking < 0.0 and g.person._strike_time < 0.0, "stun cancels both weapon clocks")


func _spacing() -> void:
	part("Room for the next attacker")
	var g := await ring(1.9)
	var h := one_guard(YARD + Vector3(0, 0, -1.8), PI)
	h.spot()
	g._reload = 3.0
	h._reload = 3.0
	game._sort_near()
	var at: Vector3 = g.global_position
	g.face(game.player.global_position)
	check(g._circle(), "a waiting fighter finds a free side")
	await seconds(0.31)
	var to: Vector3 = game.player.global_position - g.global_position
	check(g.global_position.distance_to(at) > 0.12 and g.forward().dot(to.normalized()) > 0.9, "he sidesteps while facing the player")
	g.plant()
	check(not g.walking() and not g._sidestepping, "being targeted cancels the circling step")


func _hit_time() -> void:
	part("Hit pause and release")
	var g := await ring(1.45)
	g._reload = 30.0
	game.testing = false
	game.settings.values.slow = true
	var lengths: Array[int] = []
	for weight: float in [0.75, 1.8, 2.1]:
		game.hit_pulse(weight, weight > 2.0)
		var ticks := 0
		var went_back := false
		var eased := false
		while Engine.time_scale < 1.0 and ticks < 45:
			var prior := Engine.time_scale
			await physics_frame
			ticks += 1
			went_back = went_back or Engine.time_scale < prior
			eased = eased or (Engine.time_scale > 0.25 and Engine.time_scale < 0.99)
		lengths.append(ticks)
		check(not went_back and eased and Engine.time_scale == 1.0, "one smooth release reaches normal speed", ticks)
	check(lengths[0] < lengths[1] and lengths[1] < lengths[2] and lengths[2] < 34, "jab, heavy, and last hit have distinct timing", lengths)
	game.hit_pulse(2.1, true)
	game._wheel(true)
	await seconds(0.55)
	check(is_equal_approx(Engine.time_scale, 0.2), "an old impact cannot override the weapon wheel")
	game._wheel(false)
	game.settings.values.slow = false
	game.hit_pulse(2.1, true)
	check(Engine.time_scale == 1.0, "the slow motion option disables combat pulses")
	game.settings.values.slow = true
	game.testing = true


func _footwork() -> void:
	part("The weight goes through the planted shoe")
	# Keep the short entry, and also start a kick a full step outside
	# its fitted reach. At 1.46 m the heel only needs a 19 cm step.
	for trial: Array in [[false, 1.46], [true, 1.64], [true, 1.46]]:
		var kick: bool = trial[0]
		var g := await ring(trial[1])
		g._reload = 30.0
		var p: Node3D = game.player
		var rig: Node3D = p.person
		var f: Node = game.fight
		f.locked = true
		f.foe = g
		p.puppet = true
		await seconds(0.32)
		var start: Vector3 = p.global_position
		var prev: Vector3 = rig.limb("L Foot")
		var travel := 0.0
		var high := 0.0
		var low: float = rig.limb("Pelvis").y
		f.strike(kick)
		for i in 28:
			if not f.striking(): break
			await physics_frame
			var shoe: Vector3 = rig.limb("L Foot")
			if shoe.y - start.y < 0.13 and prev.y - start.y < 0.13:
				travel += Vector2(shoe.x - prev.x, shoe.z - prev.z).length()
			prev = shoe
			high = maxf(high, shoe.y - start.y)
			low = minf(low, rig.limb("Pelvis").y)
		var planted: Vector3 = rig.limb("L Foot")
		var hip: Vector3 = rig.limb("Pelvis")
		check(high > 0.15 and planted.y - start.y < 0.13, "lead foot lifts and lands before impact", high)
		var forward: float = (hip - p.global_position).dot(-rig.global_basis.z)
		# A held guard starts crouched already. Measure the drive from
		# the lowest point in the step up to the frame of extension.
		check(hip.y - low > 0.034 and forward > 0.08, "drive up from the loaded legs and over the front foot", [hip.y - low, forward])
		var step_length := start.distance_to(p.global_position)
		check(travel < 0.11, "little drift close to the floor", travel)
		if kick and trial[1] < 1.5:
			check(absf(step_length - (trial[1] - f._spacing)) < .024, "short kick stops at fitted reach", step_length)
		else:
			check(step_length > .28, "movement comes from stepping", step_length)
		if kick: check(rig.limb("R Foot").y - start.y > 0.91, "plant correction leaves the striking leg free")
		await seconds(0.075)
		check(rig.limb("L Foot").distance_to(planted) < 0.04, "the support foot holds through recoil")


func _paired() -> void:
	part("One clock for both sides of a counter")
	for pair: Array in [["catch_knee", "drawn", "fold"], ["wrist_palm", "bound_arm", "lifted"], ["parry", "opened", "rock"]]:
		var g := await ring(1.46)
		g.arm(false, pair[0] == "wrist_palm")
		g._reload = 30.0
		var p: Node3D = game.player
		var f: Node = game.fight
		p.puppet = true
		f.locked = true
		f.foe = g
		await seconds(0.32)
		var before: float = g.grit
		g.striking = 0.48 if pair[0] == "parry" else 0.20
		g.red = false
		check(f.counter() and p.person._act == pair[0] and g.person._act == pair[1], "select a matched response for " + pair[0])
		await seconds(0.15)
		check(g.grit == before and g.striking < 0.0, "deflect immediately and delay damage until contact")
		check(is_equal_approx(p.person._strike_time, g.person._strike_time), "the weapon arm follows the return even between AI decisions")
		if pair[0] != "parry":
			var gap: float = p.person.limb("L Hand").distance_to(g.person.limb("R Hand"))
			check(gap < 0.15, "the guiding hand meets the wrist before the hit", gap)
		await seconds(0.11)
		check(g.grit == before - 26.0 and g.person._act == pair[2], "the correct hit reaction follows " + pair[0], g.person._act)
		check(g.person._strike_time < 0.0 and f.flow == 1, "release the guard without a second score")
	var h := await ring(1.5)
	h.striking = 0.21
	h.red = false
	game.fight.counter()
	await seconds(0.18)
	check(game.fight.end_it() and game.fight._next, "buffer a finisher during the return")
	game.fight.broken()
	check(h.person._strike_time < 0.0 and game.player.person._strike_time < 0.0, "interrupting the counter releases both rigs")
	await seconds(0.85)
	check(h.grit == h.full_grit() and not game.fight._next, "interrupting also drops the queued finisher")
	h = await ring(1.5)
	h.striking = 0.21
	h.red = false
	game.fight.counter()
	await seconds(0.18)
	check(game.fight.end_it() and h.grit == h.full_grit(), "an early finisher never advances damage")
	await seconds(0.11)
	check(h.grit == h.full_grit() - 26.0, "the counter still lands first")
	await seconds(0.65)
	check(h.life == h.Life.OUT, "the finisher follows on the same guard")


func _stagger() -> void:
	part("Reaction direction and force")
	var g := await ring(1.46)
	g._reload = 30.0
	var f: Node = game.fight
	var expect := {"jab": "flinch", "cross": "rock", "kick": "fold", "elbow": "reel_left", "hook": "reel_right", "rising": "lifted", "sweep_low": "buckle", "smash": "buckle"}
	for clip: String in expect:
		f._react(g, clip, Vector3.LEFT, f.FEEL[clip][1])
		check(g.person._act == expect[clip], clip + " selects " + expect[clip])
		await seconds(0.1)
		check(g.person.limb("Head").is_finite() and g.person.limb("L Foot").is_finite(), "the blended pose is valid")
	check(f._impulse("rising", Vector3.LEFT, 1.5, false).y > 0.7 and f._impulse("smash", Vector3.LEFT, 1.5, true).y < 0.0, "uppercuts lift and overhands drive down")


func _crossfire() -> void:
	part("Pressure from two sides")
	var lead := await ring(2.06)
	var f: Node = game.fight
	var p: Node3D = game.player
	p.puppet = true
	var across := one_guard(YARD + Vector3(1.65, 0, 0.3), PI * 0.5)
	var spare := one_guard(YARD + Vector3(0, 0, 1.8))
	for g: Node3D in [lead, across, spare]:
		g._know(p.global_position)
		g.turn_to(g.Mind.HUNT)
		g.seen = true
		g._reload = 0.0
		g._nerve = 10.0
	game._sort_near()
	f._scored(4)
	lead._strike(0.1)
	check(lead.striking == lead.WINDUP and not across._my_turn(), "a second guard cannot attack on the same beat")
	game.watch.attack_at -= 0.37
	lead.advance_blow(0.37)
	game.state.difficulty = "traveller"
	check(not across._my_turn(), "Traveller keeps a single live melee attack")
	game.state.difficulty = "marksman"
	check(not across._my_turn(), "Marksman keeps one attacker even during a combo")
	var left: float = lead.striking
	lead.striking = -1.0
	check(not across._my_turn(), "interrupting a blow still leaves time to follow through")
	lead.striking = left
	game.state.difficulty = "ghost"
	spare.jump_to(YARD + Vector3(-1.68, 0, -0.6))
	check(not spare._my_turn(), "a second weapon cannot enter down the same line")
	check(across._my_turn(), "the other flank can wind up while the first is live")
	across._strike(0.1)
	spare.jump_to(YARD + Vector3(0, 0, 1.8))
	game.watch.attack_at -= 0.35
	lead.advance_blow(0.26)
	across.advance_blow(0.26)
	check(not spare._my_turn(), "two live attacks leave no room for a third")
	check(f._coming() == [lead, across], "the first weapon to arrive takes priority over the nearer one")
	check(f.counter() and f.flow == 6 and lead.striking < 0 and across.striking < 0, "one press turns both ordinary weapons")
	spare._reload = 8.0
	await seconds(0.34)
	check(lead.grit == lead.full_grit() - 26.0 and across.grit == across.full_grit(), "one return lands on the earlier attacker")


func _mixed() -> void:
	part("Counter, slip, return on Ghost")
	var lead := await ring(1.48)
	game.state.difficulty = "ghost"
	var p: Node3D = game.player
	var f: Node = game.fight
	p.puppet = true
	var across := one_guard(YARD + Vector3(0.65, 0, -1.83), PI)
	across.turn_to(across.Mind.HUNT)
	for g: Node3D in [lead, across]:
		g._know(p.global_position)
		g._reload = 0.0
		g._nerve = 10.0
		g.seen = true
	game._sort_near()
	f._scored(4)
	f._at = 2
	f._since = 0.2
	lead._strike(0.1)
	game.watch.since_red = 2
	game.watch.attack_at -= 0.32
	lead.advance_blow(0.32)
	check(not across._my_turn(), "no red warning when the two contacts would be too close")
	game.watch.attack_at -= 0.10
	lead.advance_blow(0.10)
	across._strike(0.1)
	check(across.red and across.striking - lead.striking >= 0.60, "a later red attack has a separate response window")
	lead.advance_blow(0.16)
	across.advance_blow(0.16)
	check(f.counter() and f._countering and f.approaching(lead), "the later red does not swallow the first counter")
	await seconds(0.67)
	check(lead.grit == lead.full_grit() - 26 and across.striking > 0.0 and across.striking < f.EVADE_WINDOW, "the return hits before the dodge")
	var at: Vector3 = p.global_position
	var health: float = game.state.health
	var line: Vector3 = (across.global_position - at).normalized()
	check(f.dodge() and f.reply_to() == across and f.flow == 6, "the slip earns one more link")
	check(across.striking < 0.0 and across._miss_left > 0.0 and p.person._act in f.Motion.SLIPS, "the weapon still moves as the player slips sideways")
	var committed: Vector3 = across._committed
	var clock: float = across.person._strike_time
	f.strike()
	await seconds(0.15)
	check(across.person._strike_time > clock and across._committed == committed, "the missed weapon extends on the original line")
	check(absf((p.global_position - at).dot(line.cross(Vector3.UP))) > 0.55, "the player has already cleared the line")
	await seconds(0.19)
	check(f._reply and f.approaching(across) and f._at == 3, "a buffered riposte leaves the slip on the plant and continues the string")
	await seconds(0.38)
	check(across.grit < across.full_grit() and f.flow == 8 and game.state.health == health, "one damaging riposte, no damage from the evaded swing")
	check(not f.reply_to() and across._miss_left == 0.0, "the opening and missed weapon have both expired")


func _entry() -> void:
	part("A closing step from the flank on Ghost")
	var lead := await ring(1.8)
	game.state.difficulty = "ghost"
	var across := one_guard(YARD + Vector3(2.63, 0, 0.0), PI * 0.5)
	across.turn_to(across.Mind.HUNT)
	for g: Node3D in [lead, across]:
		g._know(game.player.global_position)
		g._reload = 0.0
		g._nerve = 10.0
		g.seen = true
	game._sort_near()
	game.fight._scored(4)
	lead._strike(0.1)
	lead.advance_blow(0.46)
	game.watch.attack_at -= 0.46
	var at: Vector3 = across.global_position
	across._strike(0.1)
	check(across.striking == across.WINDUP and across.global_position == at, "the flanker telegraphs from outside standing reach")
	across.advance_blow(0.30)
	check(across.global_position.distance_to(at) < 0.04, "the loaded foot stays planted")
	across.advance_blow(0.35)
	check(across.global_position.distance_to(at) > 0.48 and across.global_position.distance_to(at) <= across.STEP_IN, "the stepping foot closes the gap")
	var block := one_guard(YARD + Vector3(1.85, 0, 0.15))
	game._sort_near()
	var reached: Vector3 = across.global_position
	across.advance_blow(0.05)
	check(across.global_position == reached and block.up(), "a guard entering the lane stops the step")


func _pincer() -> void:
	part("Two guards choosing their own timing")
	var a := await ring(1.8)
	var b := one_guard(YARD + Vector3(1.8, 0, 0), PI * 0.5)
	game.state.difficulty = "ghost"
	game.player.puppet = true
	b.meter = 1.0
	b._know(game.player.global_position)
	b.turn_to(b.Mind.HUNT)
	game._sort_near()
	var soon := false
	var gap := 0.0
	for tick in 120:
		await physics_frame
		if a.striking < 0.0 or b.striking < 0.0: continue
		if not soon: gap = absf(a.striking - b.striking)
		soon = true
		if game.fight._coming().size() == 2: break
	check(soon and gap > 0.28 and gap < 0.60, "opposite flanks give two staggered warnings", gap)
	check(game.fight._coming().size() == 2 and game.fight.counter() and game.fight.flow == 2, "the player can answer both live attacks")
	await seconds(0.45)
	check(game.state.health == game.state.full() and game.fight.flow == 2, "no delayed hit after the double counter")


func _decisions() -> void:
	part("Time to act before contact")
	for red: bool in [false, true]:
		var g := await ring(1.6)
		var f: Node = game.fight
		g._reload = 9.0
		g.striking = g._windup(red)
		g._swing_span = g.striking
		g.red = red
		game.settings.values.slow = true
		game.testing = false
		var window := 0
		var early := false
		var valid := true
		var lowest := 1.0
		var limit: float = f.EVADE_WINDOW if red else g.PARRY
		for i in 160:
			await physics_frame
			if g.striking < 0.0: break
			if g.striking > limit:
				if f.cue or Engine.time_scale < 1.0: early = true
			else:
				window += 1
				lowest = minf(lowest, Engine.time_scale)
				if f.cue != g: valid = false
		check(not early and valid and not f.cue, "prompt and slowdown match the actual defence window")
		check(window >= (45 if red else 56) and window <= (54 if red else 66), "real ticks to dodge" if red else "real ticks to counter", window)
		check(is_equal_approx(lowest, 0.38 if red else 0.58), "the game slows before the blow", lowest)
		await seconds(0.35)
		check(is_equal_approx(Engine.time_scale, 1.0), "a missed opportunity returns to full speed")
		game.testing = true
	var flank := await ring(3.14)
	flank.striking = 0.4
	game.watch.swinging = true
	game.fight.read_attack()
	check(game.fight.cue == flank and game.fight.counter() and flank.striking < 0.0, "a jab on the other side still leaves the flanker in counter range")
	var guard := await ring(1.55)
	guard._reload = 8.0
	guard.striking = 0.31
	guard.red = true
	game.testing = false
	game.settings.values.slow = false
	await physics_frame
	await physics_frame
	check(game.fight.cue == guard and Engine.time_scale == 1.0, "slow motion off keeps the button prompt")
	game.player.stamina = 0.0
	game.fight.read_attack()
	check(not game.fight.cue, "a dodge that costs more stamina than we have is never offered")
	game.player.stamina = 1.0
	game.settings.values.slow = true
	await seconds(0.12)
	check(Engine.time_scale < 0.5, "slow motion can be enabled during a tell")
	game.hit_pulse(1.6)
	await seconds(0.16)
	check(Engine.time_scale < 0.5 and game.fight.cue == guard, "impact release respects a live dodge")
	game._wheel(true)
	await physics_frame
	check(not game.fight.cue and is_equal_approx(Engine.time_scale, 0.2), "the weapon wheel owns time and hides the prompt")
	game._wheel(false)
	await seconds(0.09)
	game.open("pause")
	check(not game.fight.cue and Engine.time_scale == 1.0, "pause clears the prompt and reaction clock")
	game.open("")
	guard.striking = -1.0
	await physics_frame
	check(not game.fight.cue and Engine.time_scale == 1.0, "no slowdown remains when the threat is gone")
	game.testing = true


func _market_defence() -> void:
	part("The sixteen-guard fight at human reaction time")
	Controls.take({"glass": [["key:67"], []], "heal": [["key:4194328"], []]})
	check(Controls.hint("glass") == "C" and Controls.words("heal", 0) == ["key:4194328"], "existing custom keys stay with their owners")
	check(Controls.hint("counter") == "Y" and Controls.hint("crouch") == "U", "older profiles still have distinct keyboard defences")
	Controls.restore()
	var remapped := InputEventKey.new()
	remapped.physical_keycode = KEY_K
	Controls.rebind("jump", remapped)
	Controls.rebind("counter", Controls.event("key:89"))
	Controls.notice(Controls.event("pad:0"))
	var button := Controls.hint("jump")
	var trigger := Controls.hint("counter")
	Controls.notice(remapped)
	check(button == "A" and trigger == "LT" and Controls.hint("jump") == "K" and Controls.hint("counter") == "Y", "defence prompts follow the device and remapped key")
	seed(420)
	game.sparring = true
	game._pressure = true
	game._market_fight()
	game.testing = false
	var arm: float = game.state.armor
	var health: float = game.state.health
	var first := -1
	var most := 0
	var counters := 0
	var dodges := 0
	var good := true
	var seen := {}
	for tick in 720:
		await physics_frame
		var live := 0
		for g: Node3D in game.watch.guards:
			if not g.up() or g.using_bow() or g.striking < 0.0: continue
			live += 1
			seen[g] = true
		most = maxi(most, live)
		var attacker: Node3D = game.fight.cue
		if not attacker:
			first = -1
			continue
		if first < 0: first = tick
		# Allow half a second to read the button, including on a red attack.
		if tick - first < 30: continue
		var red: bool = attacker.red
		key("jump" if red else "counter")
		key("jump" if red else "counter", false)
		if red: dodges += 1
		else: counters += 1
		if attacker.striking >= 0.0 or game.fight.cue or (red and game.fight.reply_to() != attacker): good = false
		first = -1
	check(most == 1 and seen.size() >= 3, "only one attacker winds up, with different guards taking turns", [most, seen.size()])
	check(good and counters >= 3 and dodges >= 1, "the displayed button actually counters and dodges", [counters, dodges])
	check(game.state.armor == arm and game.state.health == health and game.fight.flow >= counters + dodges, "no hidden hit or combo break during the exchange", game.fight.flow)
	game._market_fight()
	check(not game.fight.cue and Engine.time_scale == 1.0, "a new round starts at normal speed")
	Controls.restore()
	game.testing = true
	game.sparring = false
	game._pressure = false
