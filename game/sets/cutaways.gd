extends RefCounted
## The second pictures of the opening: close views of a thing inside a shot of
## a face. cutscenes.json keeps the words, the time of each shot and its own
## cameras; here is only where else the camera goes meanwhile.
##
##   cam     takes the place of the shot's first camera
##   insert  takes the place of its `insert.cam`, at the second given there
##   cuts    [name, from, till, camera], both as a share (0..1) of the shot,
##           so a shot that gets longer or shorter keeps its pictures in step.
##           Where the shot has `views` {name: [from, till]} in seconds, those count:
##           tools/install_opening_voices.py sets them to the words
##
## `on` in a camera names a thing (first_light.gd, `thing`): from, to, look and
## then are metres from that thing, along the axes of the scene. "@" and a name in
## the place of a point is that thing itself. The figures ask for the name of the
## cut to know what their hands are at (`_cut`).
const VIEWS := {
	"storm": {
		# All of them; then he who drives: the road, the wall, the road, the wall.
		"stare": {"cuts": [["road", .55, 1., {"from": [.22, 1.50, .56], "to": [.25, 1.52, .52], "look": [.63, 1.62, -.03], "fov": 38}]]},
		# Pike shows it: the ring, the collar full of sand, the two keys.
		"thread": {"cam": {"on": "clip", "from": [-.05, .125, .44], "to": [-.035, .085, .35], "look": [.012, -.036, 0], "then": [.008, -.040, 0], "fov": 36}},
	},
	"found": {
		# The whole of her hand on his breath.
		"feel": {"insert": {"from": [-1.02, .80, -.62], "to": [-.98, .78, -.58], "look": [-.36, .36, .10], "fov": 36}},
		# He is down beside the man now, with the cloth between his fingers.
		"boots": {"cam": {"from": [-.10, .80, -1.42], "to": [-.08, .76, -1.30], "look": [-.04, .66, .40], "fov": 38}, "cuts": [
			["cloth", .22, .50, {"on": "cloth", "from": [.20, .46, -.20], "to": [.17, .43, -.18], "look": [-.01, .03, .01], "fov": 32}],
			["clasps", .50, 1., {"on": "clasp", "from": [-.10, .34, -.36], "to": [-.08, .30, -.31], "look": [.02, 0, .01], "fov": 30}]]},
		"wrist": {"cuts": [
			["light", .13, .52, {"on": "watch", "from": [-.40, .34, -.20], "to": [-.35, .30, -.17], "look": [.0, .035, .02], "fov": 32}],
			["shell", .52, .87, {"on": "shell", "from": [.17, .34, -.52], "to": [.14, .30, -.47], "look": [.02, 0, 0], "fov": 34}]]},
		# He lets go of it, gets up, looks for the road; she shuts her hand on the light.
		"omen": {"cam": {"from": [-.58, .66, -.92], "to": [-.66, .82, -.66], "look": "@tian", "fov": 30}, "cuts": [
			["cover", .42, .70, {"on": "watch", "from": [-.40, .36, -.14], "to": [-.36, .33, -.13], "look": [.0, .03, .02], "fov": 32}]]},
		# As it draws back his hat stays in the picture.
		"door": {"cam": {"from": [.319, 1.21, -.989], "look": [.742, 1.5, .754], "fov": 38, "to": [.052, .89, -1.43], "then": [.3, 1.13, .5]}},
	},
	"wake": {
		"clothes": {"cuts": [["shears", .40, .82, {"on": "shears", "from": [.31, .27, .27], "to": [.26, .23, .22], "look": [.02, .02, .0], "fov": 34}],
			["zip", .82, .95, {"on": "zip", "from": [-.10, .17, .13], "to": [-.07, .14, .10], "look": [0, 0, -.02], "fov": 32}]]},
		"watch": {"cuts": [["sleeve", .07, .42, {"on": "watch", "from": [.10, .34, .46], "to": [.08, .30, .40], "look": [0, 0, 0], "fov": 32}]]},
		"breakfast": {"cuts": [["bowl", .30, .70, {"on": "bowl", "from": [-.42, .42, .22], "to": [-.36, .36, .19], "look": [0, .06, 0], "fov": 36}]]},
	},
}


## What the camera shows at `t` seconds of a shot that is `long`: the camera,
## how far along its way it is (0..1), and the name of the cut, if it is one.
static func at(id: String, shot: Dictionary, t: float, long: float) -> Dictionary:
	var own: Dictionary = _own(id, shot)
	for c: Array in own.get("cuts", []):
		var w := _when(shot, c, long)
		if t >= w.x and (t < w.y or w.y >= long - .005):
			return {"cam": c[3], "k": clampf((t - w.x) / (w.y - w.x), 0., 1.), "name": c[0]}
	if shot.has("insert"):
		# A look at what is spoken of can go back to the speaker: `to`.
		var second: float = shot.insert.at
		var back: float = shot.insert.get("to", INF)
		if t >= second and t < back: return {"cam": own.get("insert", shot.insert.cam), "k": clampf((t - second) / maxf(.01, minf(back, long) - second), 0., 1.), "name": ""}
		var k := t / second if t < second else second / back + (1. - second / back) * (t - back) / maxf(.01, long - back)
		return {"cam": own.get("cam", shot.get("cam", {})), "k": clampf(k, 0., 1.), "name": ""}
	return {"cam": own.get("cam", shot.get("cam", {})), "k": clampf(t / maxf(long, .01), 0., 1.), "name": ""}


## From when until when a close view is on the screen, in seconds of the shot.
static func span(id: String, shot: Dictionary, name_: String, long: float) -> Vector2:
	for c: Array in _own(id, shot).get("cuts", []):
		if c[0] == name_: return _when(shot, c, long)
	return Vector2.ZERO


## A scene that has a `stage` keeps its close pictures in the shot itself, as
## `cuts`, and in seconds.
static func _own(id: String, shot: Dictionary) -> Dictionary:
	return shot if shot.has("cuts") else VIEWS.get(id, {}).get(shot.get("beat", ""), {})


static func _when(shot: Dictionary, c: Array, long: float) -> Vector2:
	# One that ends just before the shot does goes on to its end: no glimpse of the first camera.
	if shot.has("cuts"): return Vector2(c[1], c[2] if long - float(c[2]) > .5 else long)
	var set_: Array = shot.get("views", {}).get(c[0], [])
	return Vector2(set_[0], set_[1]) if set_ else Vector2(c[1], c[2]) * long


## Every picture of a shot in turn: [from, till, name] in seconds.
static func parts(id: String, shot: Dictionary, long: float) -> Array:
	var edges := [0., long]
	if shot.has("insert"):
		edges.append(float(shot.insert.at))
		edges.append(minf(shot.insert.get("to", long), long))
	for c: Array in _own(id, shot).get("cuts", []): edges.append_array([_when(shot, c, long).x, _when(shot, c, long).y])
	edges.sort()
	var out := []
	for i in edges.size() - 1:
		if edges[i + 1] - edges[i] > .02: out.append([edges[i], edges[i + 1], at(id, shot, edges[i] + .01, long).name])
	return out
