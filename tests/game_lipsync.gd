extends "res://tests/game_lab.gd"
## Every recorded line of the opening and of Act V, against its own sound: are
## the lips shut on m, b and p, is the mouth open on the loudest vowels, do mouth
## and voice begin and end together, is every mouth still in a silence, and are
## they together again after the game has hung for half a second?
##
## Read off the faces as they are posed for the picture, and off the sound of the
## .ogg files, not off the tracks. There are no loudspeakers here, so the test has
## a clock of its own for what would be heard.
##   sh tests/check.sh lipsync              one row for each line
const Lips := preload("res://game/sets/lips.gd")
const SCENES := ["storm", "found", "wake", "last_carrier", "five_seconds", "end_weather_home", "end_weather_stay"]
const LATE := .015
const NEAR := .040
var real := 0.
var began := {}
var c: Node
var worst := {"shut": 0., "on": 0., "off": 0., "drift": 0.}


func play() -> void:
	await fresh()
	c = game.cinema
	print("line            sound        mouth begins / ends   shut (worst)   vowels  after 0.5 s")
	var rows := {}
	for id: String in SCENES:
		await _through(id, rows)
	for id: String in SCENES:
		await _hang(id, rows)
	for key: String in rows: _judge(key, rows[key])
	check(rows.size() == 73, "all the lines are there", rows.size())
	await _unheard()
	_touch()
	print("worst: lips %.0f ms from an m, b or p; begins %.0f ms, ends %.0f ms from the sound; %.0f ms apart after hanging" % [worst.shut * 1000., worst.on * 1000., worst.off * 1000., worst.drift * 1000.])
	await _pause()


## The squad where nobody is recorded: every line has a mouth made from its
## words, it is shut on every m, b and p, and done before the words go.
func _unheard() -> void:
	var tracks: Dictionary = game.story.read("mimed")
	var lines := 0
	var none := []
	for id: String in c.book:
		if c.book[id].has("cast") and c.Mime.fits(c.book[id]):
			for s: Dictionary in c.book[id].shots:
				# What is recorded has its mouth from the recording.
				if s.has("voice") and ResourceLoader.exists("res://game/sets/lines/%s.ogg" % s.voice): continue
				for l: Array in s.get("says", []):
					lines += 1
					if not tracks.has(l[1]) or float(tracks[l[1]][-1].off) > c.reading(l[1]): none.append(l[1])
	check(lines > 30 and none.is_empty(), "every line of the squad without a recording has its mouth, and time for it", none if none else lines)
	for id: String in ["end_legacy_thunder_master_with"]:
		game.court.who("pike").visible = true
		c.play(id)
		game.open("scene")
		var speech: Node = c._mime.speech
		var seen := {}
		var idle := 0.
		var frames := 0
		while c.id == id and frames < 9000:
			await physics_frame
			frames += 1
			if c.id != id or speech.now == null: continue
			for tag: String in c._cast:
				if c._cast[tag].node.global_position.distance_to(c._camera.global_position) > 30.: continue
				var state := _mouth(c._cast[tag].person)
				if speech.now.tag == tag: seen.get_or_add(speech.now, []).append([speech.now.age + speech.AHEAD] + state)
				else: idle = maxf(idle, state[2] - float(speech.gape.get(tag, 0.)))
		var far := 0.
		var count := 0
		for line: RefCounted in seen:
			for a: Array in tracks[line.key][-1].shut:
				count += 1
				var best := 9.
				for f: Array in seen[line]:
					if f[1] < .10 and f[2] > .8: best = minf(best, maxf(0., maxf(float(a[0]) - f[0], f[0] - float(a[1]))))
				far = maxf(far, best)
		check(count > 3 and far <= NEAR, "%s: lips shut on every m, b and p of %d lines" % [id, seen.size()], [count, snappedf(far, .001)])
		check(idle < .03, id + ": and nobody else's mouth moves", snappedf(idle, .001))


## The numbers above say what a face was told. This is what it does: millimetres
## between the lips, by the points of the head itself, before they are drawn.
func _touch() -> void:
	var done := {}
	for one: Array in [["storm", ["me", "owens", "dolan", "pike", "vega"]], ["wake", ["lan", "tian", "zhou"]]]:
		_start(one[0])
		for tag: String in one[1]:
			var p: Node3D = c._cast[tag].person
			var seen := []
			# m at rest, between two oo, between two ee; then the sounds that open.
			for s: Array in [[0., 0., 0., 1., 0.], [0., 1., 0., 1., 0.], [0., 0., 1., 1., 0.], [.2, 0., .1, 0., 1.], [.3, 1., 0., 0., 0.], [.3, 0., 1., 0., 0.], [1., 0., 0., 0., 0.]]:
				Lips.shape(p, s[0], s[1], s[2], s[3], s[4], 0.)
				seen.append(snappedf(Lips.apart(p), .1))
			var teeth: String = "own face" if p._v25_body and p._v25_body.get_meta("actor", "") in p.Cast32.SQUAD.values() or p.cast_mesh else "as shipped"
			print("%-6s %-11s mm between the lips: m %.1f  m in oo %.1f  m in ee %.1f   f %.1f  oo %.1f  ee %.1f  ah %.1f" % ([tag, teeth] + seen))
			check(maxf(seen[0], maxf(seen[1], seen[2])) < 0., tag + ": the lips touch in every m, b and p")
			check(seen[4] > 1.5 and seen[5] > 1.5 and seen[6] > 6., tag + ": and part for the vowels")
			done[tag] = true
	check(done.size() == 8, "all eight mouths are measured")
	c.abort()


func _ear(line: RefCounted) -> float:
	if not began.has(line): began[line] = real
	return real - began[line] - LATE


func _start(id: String) -> Node:
	if c.id != "": c.abort()
	game.open("scene")
	c.play(id)
	var speech: Node = (c._stage if c._stage else c._prologue if c._prologue else c._call).speech
	speech.ear = _ear
	return speech


func _frame() -> void:
	real += 1. / 60.
	await physics_frame


func _shows(tag: String) -> bool:
	return c._cast.has(tag) and not (c._call and (tag != "me" or c._set))


## How a mouth stands: [how far open, how shut, how much it does at all].
func _mouth(p: Node3D) -> Array:
	var m := Lips.face(p)
	var n := m.get_blend_shape_count()
	var open := Lips.gap(p)
	# Who never speaks has no lips of his own: those are the jaw and the nose he was born with.
	if not p._v25_face and not m.has_meta("lips"): return [open, 0., open]
	var press := Lips.shut(p)
	# With a fitted head the brows stand between the o and the lips.
	return [open, press, maxf(maxf(open, m.get_blend_shape_value(4 if p._v25_face else n - 4)), maxf(maxf(m.get_blend_shape_value(n - 3), press), m.get_blend_shape_value(n - 1)))]


func _through(id: String, rows: Dictionary) -> void:
	var speech := _start(id)
	var frames := 0
	var idle := 0.
	while c.id == id and frames < 9000:
		await _frame()
		frames += 1
		if c.id != id: break
		var s: Dictionary = c.book[id].shots[c._shot]
		if s.has("voice") and not rows.has(s.voice): rows[s.voice] = {"tag": s.says[0][0], "seen": [], "words": [], "face": _shows(s.says[0][0]), "marks": speech.book[s.voice][-1]}
		var line: RefCounted = speech.now
		for tag: String in c._cast:
			if not _shows(tag): continue
			var state := _mouth(c._cast[tag].person)
			# The last word may hang over the cut.
			var his: RefCounted = line if line and line.tag == tag else speech.before
			if his and his.tag == tag: rows[his.key].seen.append([_ear(his) + speech.AHEAD] + state)
			elif tag != speech._next or speech._wait > .5:
				var moved: float = state[2] - float(speech.gape.get(tag, 0.))
				if moved > .03 and idle <= .03: print("  %s moves %.2f in shot %d at %.2f while %s" % [tag, moved, c._shot, c._time, line.key if line else "nobody speaks"])
				idle = maxf(idle, moved)
		if line and c.words != "": rows[line.key].words.append(_ear(line))
	check(idle < .03, "%s: nobody's mouth moves while another speaks" % id, snappedf(idle, .001))


## The same again, but in the middle of every line the picture stands for half a
## second and the sound does not.
func _hang(id: String, rows: Dictionary) -> void:
	var speech := _start(id)
	var hung := {}
	var frames := 0
	while c.id == id and frames < 9000:
		await _frame()
		frames += 1
		if c.id != id: break
		var s: Dictionary = c.book[id].shots[c._shot]
		var line: RefCounted = speech.now
		if not s.has("voice"):
			c._next_shot()
			continue
		if line == null: continue
		if not hung.has(line.key):
			if line.age < line.on + .1: continue
			hung[line.key] = 0
			real += .5
			continue
		hung[line.key] += 1
		# Three pictures to find one another again.
		if hung[line.key] < 3: continue
		var sound := _ear(line)
		if sound < line.off - .03:
			var row: Dictionary = rows[line.key]
			var apart := absf(sound - line.age)
			# The picture is where the voice is, by the clock that cuts and by the lead of the shot.
			row.drift = maxf(row.get("drift", 0.), maxf(apart, absf(c._time - float(s.lead) - sound) - 1. / 30.))
			if row.face:
				var state := _mouth(c._cast[line.tag].person)
				row.stray = maxf(row.get("stray", 0.), absf(state[1] - line.read(3, sound + speech.AHEAD)))
		elif not rows[line.key].has("drift"):
			# One word may be over by then: the picture has to know it.
			rows[line.key].drift = maxf(0., line.off - .03 - line.age)
		if hung[line.key] > 20: c._next_shot()


## Loudness of an .ogg every 5 ms, in dB under its loudest moment.
func _loud(key: String) -> PackedFloat32Array:
	var stream: AudioStream = load("res://game/sets/lines/%s.ogg" % key)
	var from := stream.instantiate_playback()
	from.start()
	var rate := AudioServer.get_mix_rate()
	var step := roundi(rate * .005)
	var out := PackedFloat32Array()
	var top := 0.
	for i in ceili(stream.get_length() / .005):
		var sum := 0.
		var some := from.mix_audio(1., step)
		for j in range(0, some.size(), 3): sum += some[j].x * some[j].x
		out.append(sum / maxf(1., some.size() / 3.))
		top = maxf(top, out[-1])
	for i in out.size(): out[i] = 10. * log(maxf(out[i] / top, 1e-9)) / log(10.)
	return out


## Only what does not hold is worth a line of its own, for so many.
func _must(ok: bool, what: String, seen: Variant = null) -> void:
	if ok: passed += 1
	else: check(false, what, seen)


func _judge(key: String, row: Dictionary) -> void:
	var loud := _loud(key)
	# A gasp or a cough is no word: nothing of it counts here but that no word is shaped.
	var air: Array = (row.marks as Dictionary).get("air", [])
	for a: Array in air:
		for i in range(int(a[0] / .005), mini(int(a[1] / .005) + 1, loud.size())): loud[i] = -90.
	var breath := func(t: float) -> bool: return air.any(func(a: Array) -> bool: return t > a[0] - .1 and t < a[1] + .32)
	var first := 0
	while loud[first] < -34. or loud[first + 3] < -40.: first += 1
	var last := loud.size() - 1
	while loud[last] < -34. or loud[last - 3] < -40.: last -= 1
	var on := first * .005
	var off := (last + 1) * .005
	var marks: Dictionary = row.marks
	# The last p of "clip" bursts by itself after a gap, and the lips wait for it.
	if marks.shut and marks.shut[-1][1] > off and marks.shut[-1][1] - off < .25: off = maxf(off, float(marks.off))
	_must(row.words.size() > 0 and row.words[0] < on + .06 and row.words[-1] > float(marks.said) - .20, key + ": the words stand below from the first to the last", [row.words[0], row.words[-1]] if row.words else [])
	worst.drift = maxf(worst.drift, row.get("drift", 1.))
	_must(row.get("drift", 1.) < .06, key + ": together again after hanging", snappedf(row.get("drift", 1.), .001))
	if not row.face:
		print("%-14s %.2f - %.2f   on the radio, no mouth                                %3.0f ms" % [key, on, off, row.get("drift", 1.) * 1000.])
		return
	_must(row.get("stray", 0.) < .05, key + ": the mouth is on the sound after hanging", snappedf(row.get("stray", 0.), .001))
	# Shut on every m, b and p: the picture nearest to it in which the lips touch.
	var far := 0.
	for a: Array in marks.shut:
		var best := 9.
		for f: Array in row.seen:
			if f[1] < .10 and f[2] > .8: best = minf(best, maxf(0., maxf(float(a[0]) - f[0], f[0] - float(a[1]))))
		far = maxf(far, best)
	_must(far <= NEAR, key + ": lips shut on every m, b and p", snappedf(far, .001))
	worst.shut = maxf(worst.shut, far)
	# Open on the vowels that are loudest.
	var most := 0.
	for f: Array in row.seen: most = maxf(most, f[1])
	var open := PackedStringArray()
	var wide := true
	for a: Array in marks.wide:
		var here := 0.
		for f: Array in row.seen: if f[0] >= float(a[0]) - .02 and f[0] <= float(a[1]) + .02: here = maxf(here, f[1])
		wide = wide and here > maxf(.24, most * .3)
		open.append("%.2f" % here)
	_must(wide, key + ": open on the loudest vowels", open)
	# Mouth and sound begin and end together. Air is drawn before it, with the lips just apart.
	var moves := []
	var still := 0.
	for f: Array in row.seen:
		if breath.call(f[0]):
			# The p of the next word may come right after it.
			var near: bool = marks.shut.any(func(m: Array) -> bool: return absf(f[0] - m[0]) < .1 or f[0] > m[0] and f[0] < m[1] + .1)
			_must(near or f[2] < .3, key + ": no word on the lips when he gasps or coughs", snappedf(f[2], .01))
			continue
		if f[3] > .13: moves.append(f[0])
		# In a silence of a sixth of a second and more it is at rest, but for getting ready.
		var i := int(f[0] / .005)
		var quiet := true
		for j in range(i - 24, i + 20): quiet = quiet and (j < 0 or j >= loud.size() or loud[j] < -36.)
		# Lips that shut on the last sound before it take a moment to part again, and they meet a moment before the p that ends it.
		if marks.shut.any(func(m: Array) -> bool: return f[0] > m[0] - .08 and f[0] <= m[0] or f[2] >= f[3] - .01 and f[0] > m[0] and f[0] < m[1] + .06): continue
		if quiet and i >= 0: still = maxf(still, f[3])
	var a: float = moves[0] - on
	var b: float = moves[-1] - off
	_must(absf(a) <= NEAR and absf(b) <= NEAR, key + ": mouth and voice begin and end together", [snappedf(a, .001), snappedf(b, .001)])
	_must(still < .13, key + ": still in a silence", snappedf(still, .01))
	worst.on = maxf(worst.on, absf(a))
	worst.off = maxf(worst.off, absf(b))
	print("%-14s %.2f - %.2f   %+4.0f ms / %+4.0f ms        %d (%2.0f ms)      %-18s %3.0f ms" % [key, on, off, a * 1000., b * 1000., marks.shut.size(), far * 1000., " ".join(open), row.get("drift", 1.) * 1000.])


## Behind another page nothing goes on, and one press leaves with voice and all.
func _pause() -> void:
	var speech := _start("storm")
	while speech.now == null: await _frame()
	await seconds(.3)
	var line: RefCounted = speech.now
	var at: float = c._time
	game.open("pause")
	await seconds(.5)
	check(is_equal_approx(c._time, at) and speech._paused, "a pause holds the picture and the voice")
	game.open("scene")
	await seconds(.2)
	check(not speech._paused and speech.now == line, "and both go on")
	c.hurry()
	check(speech.now == null and speech.before == null, "whoever is cut short is silent at once")
	c.finish()
