extends "res://ui/ink.gd"
## Who somebody is, the first time he is seen: a small card with his name, his
## age and what he does, under his face or beside his chest. It follows him, and
## goes after three seconds. Once for each person in a playthrough
## (state.introduced); whoever is not in game/story/cards.json gets none.
##
## In a watched scene it comes with the first picture he can be known in. A shot
## can say when instead, `intro`: {tag: second}; then that whole scene goes by
## what its shots say. In the open game it comes with the first talk.
const LONG := 2.7
const IN := .38
const OUT := .45
## The people of the opening. Whoever has a save from before the cards knows them.
const FIRST := ["Eli Tang", "Danny Owens", "Vega", "Pike", "Captain Dolan", "Tian Lan", "Old Tian", "Auntie Zhou"]
## Names that somebody else has a card under.
const ALSO := {"Tang": "Eli Tang", "Bao": "Guard Bao"}
## Half the height of a head, in metres.
const HEAD := .145
## A face smaller than this share of the picture is nobody yet.
const NEAR := .085

var cards: Dictionary
## The one that is on the screen: {name, line, person, tag, age}.
var now := {}
## Where it stands, and on which side of him.
var spot := Rect2()
var _side := -1
var _shot := -1
var _scene := ""
## Whom this scene could still introduce: tag -> name.
var _open := {}
var _told := false
var _wait := 0.0
var _eye := Vector3.INF
var _ahead := Vector3.BACK
var _talk: Node3D


func _ready() -> void:
	cards = preload("res://game/story.gd").read("cards")
	set_process(false)
	# After the camera and the people have moved, or it is a picture behind them.
	process_priority = 300


func pt(size_: float) -> int:
	return maxi(25, super.pt(size_ * 1.12)) if Keys.touch else super.pt(size_)


## The page that is open now. Only a scene and a talk have work for it.
func turn(to: String) -> void:
	var on: bool = to in ["scene", "talk"] and not game.sparring
	if on == is_processing() and to != "talk": return
	if not on and to != "pause": _drop()
	visible = on
	set_process(on)
	if to != "talk": return
	var who: Variant = game.talking.get("who")
	if who == null or not is_instance_valid(who) or who == _talk: return
	_talk = who
	var name_ := called(game.talking.get("name", ""))
	if name_ != "" and who.get("person") != null: _show(name_, who.person, "")


## The name in the book of cards, or nothing for whoever has no card or has had it.
func called(shown: String) -> String:
	# "Luo, the driver" has his under Luo.
	var name_: String = ALSO.get(shown, shown.get_slice(",", 0))
	if not cards.has(name_):
		for other: String in cards: if other.to_lower() == name_.to_lower(): name_ = other
	return "" if not cards.has(name_) or known(name_) else name_


func known(name_: String) -> bool:
	var had: Dictionary = game.state.introduced
	if had.has("before"): _from_before(had)
	return had.has(name_)


## A save from before there were cards: those he has already met need none.
func _from_before(had: Dictionary) -> void:
	had.erase("before")
	var s: RefCounted = game.state
	var met := {}
	for name_: String in FIRST: met[name_] = true
	var told: Array = s.facts.keys() + s.bonds.keys() + s.regards.keys() + s.fates.keys()
	var ids := {}
	for f: String in told: ids[f.get_slice(".", 0)] = true
	for id: String in game.story.talks: if ids.has(id): met[game.story.talks[id].name] = true
	for row: Dictionary in game.story.folk: if ids.has(row.id): met[row.name] = true
	var done: Array = s.missions.get("done", [])
	for scene: Dictionary in game.cinema.book.values():
		if not scene.get("ends", "") in done: continue
		for c: Dictionary in scene.cast.values(): met[game.cinema._name_of(c)] = true
	for name_: String in met:
		name_ = ALSO.get(name_, name_)
		if cards.has(name_): had[name_] = true


func _show(name_: String, person: Node3D, tag: String) -> void:
	var c: Dictionary = cards[name_]
	var line := "  ·  ".join([str(int(c.age)) if c.has("age") else "", str(c.get("role", ""))].filter(func(s: String) -> bool: return s != ""))
	now = {"name": name_, "line": line, "person": person, "tag": tag, "age": 0.0}
	_side = -1
	game.state.introduced[name_] = true


func _drop() -> void:
	if now.is_empty(): return
	now = {}
	queue_redraw()


func _process(dt: float) -> void:
	if game.page == "scene": _watch(dt)
	if now.is_empty(): return
	now.age += dt
	if now.age >= LONG or not is_instance_valid(now.person):
		_drop()
		return
	_follow(dt)
	queue_redraw()


## A scene: is there anybody new in the picture, who can be recognised?
func _watch(dt: float) -> void:
	var film: Node3D = game.cinema
	if film.id != _scene:
		_scene = film.id
		_shot = -1
		_open = {}
		_told = false
		_drop()
		if _scene == "": return
		_told = film.book[_scene].shots.any(func(s: Dictionary) -> bool: return s.has("intro"))
		for tag: String in film._cast:
			var name_ := called(film._cast[tag].name)
			if name_ != "" and not name_ in _open.values(): _open[tag] = name_
	if film._shot != _shot:
		_shot = film._shot
		_side = -1
		_wait = 0.0
	# A cut, to another shot or inside one. He is not in the next picture: it goes
	# with him, and if it was hardly up it may come again.
	var eye := _camera()
	if eye and cut(eye):
		_side = -1
		if not now.is_empty() and not _in(now.person):
			if now.age < 1.1: _back(now.name)
			_drop()
	if eye:
		_eye = eye.global_position
		_ahead = eye.global_basis.z
	if _open.is_empty() or not now.is_empty() or film.black > .15 or film.title: return
	_wait += dt
	var s: Dictionary = film.book[_scene].shots[_shot]
	for tag: String in _open.keys():
		if not film._cast.has(tag): continue
		if _told:
			if film._time < float(s.get("intro", {}).get(tag, INF)): continue
		elif _wait < .25 or film._remaining(s) < 1.7: continue
		var p: Node3D = film._cast[tag].person
		if not _recognised(p): continue
		_side = -1
		_show(_open[tag], p, tag)
		if _place().size == Vector2.ZERO:
			# No room for it in this picture without lying on something.
			_back(_open[tag])
			_drop()
			continue
		_open.erase(tag)
		return


## Another picture than the last: the camera is elsewhere, or has turned at once.
func cut(eye: Camera3D) -> bool:
	return eye.global_position.distance_to(_eye) > .25 or eye.global_basis.z.dot(_ahead) < .985


func _back(name_: String) -> void:
	game.state.introduced.erase(name_)
	if not now.is_empty() and now.tag != "": _open[now.tag] = name_


func _camera() -> Camera3D:
	return get_viewport().get_camera_3d()


## Where the head is in the picture. Empty if it is behind the camera.
func face(p: Node3D) -> Rect2:
	var eye := _camera()
	if eye == null or not is_instance_valid(p) or not p.is_visible_in_tree(): return Rect2()
	var at: Vector3 = p.head()
	var far := -eye.to_local(at).z
	if far < .1: return Rect2()
	var half := HEAD * size.y * .5 / tan(deg_to_rad(eye.fov * .5)) / far
	return Rect2(eye.unproject_position(at) - Vector2(half * .78, half), Vector2(half * 1.56, half * 2.))


func _in(p: Node3D) -> bool:
	var f := face(p)
	return f.size.y >= size.y * NEAR and _room().grow(-4.).has_point(f.get_center())


## Large enough, inside the picture and turned this way: not a back or an ear.
func _recognised(p: Node3D) -> bool:
	if not _in(p): return false
	var ahead: Vector3 = (p._world().basis * p._bones.get_bone_global_pose(p._id.Head).basis).z.normalized()
	return ahead.dot(p.head().direction_to(_camera().global_position)) > .32


## Between the bars of a film, and off the edges.
func _room() -> Rect2:
	var bar: float = size.y * game.cinema.BAR if game.page == "scene" else 0.
	return Rect2(28., bar + 12., size.x - 56., size.y - 2. * bar - 24.)


## What it must not lie on: faces, the words, the box of a talk, the buttons.
func _taken() -> Array[Rect2]:
	var out: Array[Rect2] = game.ui.page.taken()
	if Keys.touch: out.append(Rect2(size.x - 300., 0., 300., 130.))
	var people: Array = [now.person]
	if game.page == "scene":
		for c: Dictionary in game.cinema._cast.values(): if c.person != now.person: people.append(c.person)
	for p: Node3D in people:
		var f := face(p)
		if f.size.y > 24.: out.append(f)
	return out


func _large() -> Vector2:
	return Vector2(maxf(width(now.name, 27, SERIF), width(now.line, 15, BOLD)) + 40., pt(27) * 1.30 + pt(15) * 1.35 + 18.).round()


## A place for it: under the face, else beside the chest, else beside the face.
func _place() -> Rect2:
	var f := face(now.person)
	var full := _large()
	if f.size.y <= 0.: return Rect2()
	var room := _room()
	var taken := _taken()
	var mid := f.get_center()
	var gap := maxf(10., f.size.y * .10)
	var spots := [
		Vector2(mid.x - full.x * .5, f.end.y + gap * 1.4),
		Vector2(f.end.x + gap, mid.y + f.size.y * .30),
		Vector2(f.position.x - gap - full.x, mid.y + f.size.y * .30),
		Vector2(f.end.x + gap, mid.y - full.y * .5),
		Vector2(f.position.x - gap - full.x, mid.y - full.y * .5)]
	var order := range(spots.size())
	# It does not change sides for a breath.
	if _side >= 0:
		order.erase(_side)
		order.push_front(_side)
	for i: int in order:
		var r := Rect2(spots[i], full)
		r.position = r.position.clamp(room.position, room.end - full)
		if taken.any(func(o: Rect2) -> bool: return o.intersects(r)): continue
		if _side != i:
			_side = i
			spot = r
		return r
	return Rect2()


func _follow(dt: float) -> void:
	var was := _side
	var to := _place()
	if to.size == Vector2.ZERO or not Rect2(Vector2.ZERO, size).has_point(face(now.person).get_center()):
		# Nowhere at all: it does not lie on a face to stay.
		if _side >= 0: now.age = maxf(now.age, LONG - OUT)
		return
	var next := Rect2(spot.position.lerp(to.position, 1. - exp(-14. * dt)), to.size)
	# It comes after him softly, but not over a face.
	spot = to if was != _side or face(now.person).intersects(next) else next


func _draw() -> void:
	if now.is_empty() or spot.size == Vector2.ZERO: return
	var t: float = now.age
	var come := 1. - pow(1. - clampf(t / IN, 0., 1.), 3.)
	var a := come * smoothstep(LONG, LONG - OUT, t)
	var at := spot.position + Vector2(-14. * (1. - come), 0.)
	fade(Rect2(at, Vector2(spot.size.x * .55, spot.size.y)), Color(INK, .84 * a), Color(INK, .80 * a))
	fade(Rect2(at + Vector2(spot.size.x * .55, 0.), Vector2(spot.size.x * .45, spot.size.y)), Color(INK, .80 * a), Color(INK, .46 * a))
	var high := (spot.size.y - 16.) * come
	draw_rect(Rect2(at + Vector2(9., 8.), Vector2(2., high)), Color(GOLD, a))
	var line := at.y + 7. + pt(27) * 1.02
	txt(Vector2(at.x + 22., line), now.name, 27, Color(PAPER, a), SERIF, 0, true)
	txt(Vector2(at.x + 22., line + pt(15) * 1.42 + 3.), now.line, 15, Color(GOLD, a * .95), BOLD, 0, true)
