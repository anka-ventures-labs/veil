extends "res://game/sets/stage.gd"
## The end of Nine Letters, in whichever of its four ways. A table in the sand before
## the army: nine letters nobody sent, and the soldiers' silver beside them. The army
## has its spears up when it begins. When it ends they stand there alone, a wood of
## them, and the men are walking home between them.
## Metres of the camp: the table is at z = -6, the army from z = -3 on; the sun is
## low at [.79, -.62], behind whoever speaks at the table and in the faces of the men.
const Ranks := preload("res://game/sets/staged/act3_ranks.gd")
const TABLE := Vector3(0, 0, -6.0)
const TOP := .87
const CHEST := Vector3(-.72, TOP + .012, -5.98)
## When the chest is opened: the beat, and the word.
const LID := {"persuaded": ["silver", "open"], "beaten": ["home", "draw"], "arrested": ["chest", "chest"]}
## When the young one lets go of his spear.
const PLANT := {"persuaded": ["sons", "home"], "beaten": ["wake", "brother"], "arrested": ["home", "spears"], "dead": ["walk", "me"]}
var _how := ""
var _army: Node3D
var _home: Node3D
var _lid: Node3D
var _silver: MeshInstance3D
var _spear: MeshInstance3D
var _lead := "wu"
var _open := 0.0
var _opened := false


func _init() -> void:
	room = "Field"
	bed = "desert"
	bed_db = -27.0


func begin() -> void:
	_how = String(cinema.id).get_slice("_", 3)
	_lead = "wu" if _cast.has("wu") else "m"
	_furnish()
	_army = Ranks.new()
	add_child(_army)
	var f := Transform3D(global_basis, at(0, 0, -1.1))
	var thin := _how == "dead"
	var men: Array = Ranks.rows(f, 20 if not thin else 16, 9 if not thin else 7, 1.3, 1.55, _ground, .10 if not thin else .34)
	# A lane down the middle, for whoever has come through it.
	var mine := men.filter(func(t_: Transform3D) -> bool: return absf((global_transform.affine_inverse() * t_.origin).x) > 1.15)
	_army.muster(game, [["guard", 421, "spear", "guard"], ["guard", 422, "spear", "guard"], ["guard", 427, "spear", "guard"]], mine, 1)
	_home = Ranks.new()
	add_child(_home)
	var chance := RandomNumberGenerator.new()
	chance.seed = 9
	var going := []
	for i in (96 if not thin else 9):
		var q := at(chance.randf_range(-13, 34), 0, -.32 + 1.55 * (i % 8))
		q.y = _ground(q)
		going.append(Transform3D(global_basis * Basis(Vector3.UP, PI * .5 + chance.randf_range(-.06, .06)), q))
	_home.muster(game, [["guard", 424, "", "idle"], ["guard", 425, "", "idle"]], going, 1, true)
	_home.hide()
	_spear = person("s2")._thing("spear")
	add_child(_spear)
	_spear.hide()


func _ground(p: Vector3) -> float:
	var hit: Dictionary = game.ray(p + Vector3.UP * 2.0, p - Vector3.UP * 4.0, 1)
	return hit.position.y if hit else global_position.y


func _furnish() -> void:
	var b := Props.new()
	b.dusty = .5
	b.of = "wood"
	for i in 4: b.box(Vector3(2.35, .045, .17), Vector3(0, TOP - .022, (i - 1.5) * .175), ["5f4832", "6a5139", "564029"][i % 3])
	for x: float in [-.95, .95]:
		for z: float in [-.24, .24]: b.cone(Vector3(x * 1.06, 0, z * 1.25), Vector3(x, TOP - .04, z), .032, "4d3a27")
		b.cone(Vector3(x * 1.03, .28, -.28), Vector3(x * 1.03, .28, .28), .02, "4d3a27")
	b.cone(Vector3(-.98, .28, 0), Vector3(.98, .28, 0), .02, "4d3a27")
	# A cloth of the army's red, over the half of it where the letters lie.
	b.of = "cloth"
	b.box(Vector3(1.32, .006, .73), Vector3(.47, TOP + .003, 0), "70271f")
	b.box(Vector3(1.32, .30, .006), Vector3(.47, TOP - .147, .366), "70271f")
	b.build(self, TABLE)
	var l := Props.new()
	for i in 9:
		var at_ := Vector3(1.03 - i * .128, TOP + .010, -.10 + .03 * sin(i * 2.3))
		var turn := .10 * sin(i * 3.7)
		var ax := Basis(Vector3.UP, turn)
		l.of = "paper"
		l.box(Vector3(.096, .005, .245), at_, ["d8c9a4", "cfbd94", "dccfae"][i % 3], Vector3(0, turn, 0))
		l.box(Vector3(.090, .0015, .06), at_ + ax * Vector3(0, .0032, -.085), "c6b389", Vector3(0, turn, 0))
		l.box(Vector3(.030, .0012, .118), at_ + ax * Vector3(0, .0032, .018), "a5392a", Vector3(0, turn, 0))
		l.of = ""
		for k in 4:
			# Written with a brush: three strokes a word, seen from a pace away.
			var c_ := at_ + ax * Vector3(.001, .0040, -.024 + k * .026)
			l.box(Vector3(.014, .0006, .0024), c_ + ax * Vector3(0, 0, -.004), "1d1815", Vector3(0, turn + .12, 0))
			l.box(Vector3(.0026, .0006, .015), c_ + ax * Vector3(.001 * (k % 3 - 1), 0, .001), "1d1815", Vector3(0, turn - .05, 0))
			l.box(Vector3(.010, .0006, .0022), c_ + ax * Vector3(0, 0, .005), "1d1815", Vector3(0, turn + .5 * (k % 2) - .2, 0))
		l.oval(at_ + ax * Vector3(0, .004, -.083), Vector3(.016, .004, .016), "96231b", Vector3.ZERO, 14)
	l.build(self, TABLE)
	if _how == "dead": return
	var c := Props.new()
	c.dusty = .45
	c.of = "wood"
	c.box(Vector3(.66, .03, .38), Vector3(0, .015, 0), "4a2c1d")
	for z: float in [-.18, .18]: c.box(Vector3(.66, .24, .024), Vector3(0, .13, z), "5b3522")
	for x: float in [-.32, .32]: c.box(Vector3(.024, .24, .36), Vector3(x, .13, 0), "5b3522")
	c.of = "steel"
	for x: float in [-.24, .24]: c.box(Vector3(.035, .245, .004), Vector3(x, .13, .194), "3b352e")
	for x: float in [-.332, .332]:
		for z: float in [-.185, .185]: c.box(Vector3(.05, .25, .05) * Vector3(.2, 1, .8), Vector3(x, .13, z), "3b352e")
	c.build(self, CHEST)
	_lid = Node3D.new()
	add_child(_lid)
	_lid.position = CHEST + Vector3(0, .252, -.19)
	var t_ := Props.new()
	t_.of = "wood"
	t_.box(Vector3(.68, .03, .40), Vector3(0, .015, .195), "613925")
	t_.box(Vector3(.60, .012, .32), Vector3(0, -.004, .195), "3f2518")
	t_.of = "steel"
	for x: float in [-.24, .24]: t_.box(Vector3(.035, .004, .405), Vector3(x, .032, .195), "3b352e")
	t_.box(Vector3(.07, .08, .006), Vector3(0, -.01, .398), "3b352e")
	t_.build(_lid)
	# Bars of silver, packed for the road in two layers; some of the upper ones are already gone.
	var s := Props.new()
	s.dusty = .05
	var chance := RandomNumberGenerator.new()
	chance.seed = 4
	for layer in 2:
		for i in 5:
			for k in 7:
				if layer == 1 and (i + k * 3) % 11 in [0, 6]: continue
				var a := Vector3((i - 2) * .119, .158 + .033 * layer, (k - 3) * .047)
				a += Vector3(chance.randf_range(-.004, .004), 0, chance.randf_range(-.002, .002))
				_bar(s, a, Basis(Vector3.UP, chance.randf_range(-.07, .07)), layer == 1 and (i * 2 + k) % 5 == 0)
	_silver = s.build(self, CHEST)


## Cast in an open mould: narrower at the top, with the office's stamp; some still in their paper band.
func _bar(s: RefCounted, a: Vector3, ax: Basis, band: bool) -> void:
	var e := ax.get_euler()
	s.of = "bare"
	s.box(Vector3(.112, .016, .042), a + Vector3(0, .008, 0), "b4b9bd", e)
	s.box(Vector3(.104, .014, .034), a + Vector3(0, .022, 0), "c2c6c8", e)
	s.box(Vector3(.022, .002, .018), a + ax * Vector3(.026, .0295, 0), "7d8286", e)
	if not band: return
	s.of = "paper"
	s.box(Vector3(.026, .0318, .0436), a + ax * Vector3(-.022, .0152, 0), "a8352a", e)


func thing(name_: String) -> Vector3:
	match name_:
		"letters": return at(TABLE.x + .5, TOP, TABLE.z)
		"last": return at(TABLE.x + 1.03 - 8 * .128, TOP + .01, TABLE.z - .20)
		"chest": return at(CHEST.x, CHEST.y + .2, CHEST.z)
		"army": return at(0, 1.6, 4)
		"home": return at(-30, 1.6, 4)
		"spear": return _spear.global_position
	return global_position


func on_cut() -> void:
	var last := beat == "dismiss"
	_army.visible = true
	_army.only_arms(last)
	_home.visible = last
	if last:
		for tag: String in ["s1", "s4"]:
			if _cast.has(tag): node(tag).visible = false


func tick(dt: float) -> void:
	if beat == "dismiss": _home.march(dt, global_basis * Vector3(-1, 0, 0))
	_plant()
	if _lid == null: return
	var row: Array = LID[_how]
	if beat == row[0]: _open = smoothstep(when(row[1]) - .15, when(row[1]) + .75, t)
	if _open > .99: _opened = true
	if _opened: _open = 1.
	_lid.rotation.x = -1.82 * _open
	_silver.visible = _open > .01


## It stays where his hand leaves it, upright.
func _plant() -> void:
	var p := person("s2")
	var row: Array = PLANT[_how]
	if not p._prop_node or not (beat == row[0] and t > when(row[1]) + .1 or beat == "dismiss"): return
	var was: Transform3D = p._prop_node.global_transform
	p.hold("")
	var up := was.basis.y.normalized()
	_spear.global_transform = Transform3D(Basis(Quaternion(up, up.slerp(Vector3.UP, .7).normalized())) * was.basis, was.origin)
	_spear.show()


func act(tag: String, p: Node3D, _dt: float) -> void:
	var b := p.global_basis.orthonormalized()
	if tag == _lead:
		if _lid and beat == LID[_how][0] and _open > 0.0 and _open < 1.0 or _lid and beat == LID[_how][0] and t < when(LID[_how][1]) and t > when(LID[_how][1]) - 1.1:
			var edge := _lid.global_transform * Vector3(0, .0, .402)
			contact["lid"] = Hands.lay(p, "R", edge + _lid.global_basis.z * .008, _lid.global_basis.z, _lid.global_basis.y * -1. + _lid.global_basis.z * .2, Hands.rod(edge, _lid.global_basis.x, .018), .9, Vector3(-.7, -.5, -.3), memo("lid"), smoothstep(when(LID[_how][1]) - 1.1, when(LID[_how][1]) - .5, t))
		elif beat in ["letters", "word", "pei", "cmd", "hear"]:
			# His hand lies on the last of the nine.
			var on := thing("last") + Vector3.UP * .004
			contact["letter"] = Hands.lay(p, "L", on, Vector3.UP, b * Vector3(.15, 0, -1), Hands.flat(on, Vector3.UP), .42, Vector3(.7, -.5, -.3), memo("letter"))
