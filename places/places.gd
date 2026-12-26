extends RefCounted
## The places there are. Each is a folder with place.json, which says where its
## plan, its ground and its map of ways lie, and what else is true of it alone.
## places.json names them in the order of the story. docs/PLACES.md tells how
## one is made. Nothing in here knows a place by its name.

const FOLDER := "res://places/"
## What a place has that says nothing of it. Boxes are [x0, z0, x1, z1].
const USUAL := {
	"name": "", "words": "", "plan": "", "navigation": [], "outside": "", "story": "",
	# The town's flat ground with its cuts and paving: ground.gd. Without it the land runs through.
	"streets": true,
	# With streets of its own: {reach: [x, z, width, depth], cuts: [x0, z0, x1, z1, run of the bank], cover, span, beyond}. Empty: the first city's.
	"ground": {},
	# Where feet meet stone, and the strips of flat ground past the fine map of ways by which the country's joins it.
	"paved": [[-66, -8, 9999, 8], [-9, -9999, 9, 9999]],
	"joins": [[160, -5, 190, 5], [-5, 180, 5, 210], [183, -210, 190, 210], [-190, -210, -183, 210], [-183, 202, 183, 210], [-183, -210, 183, -202]],
	# What stays shut until a fact of the story holds: [{gate, until, box, ways}]. Without a box only
	# the gate; with `ways` the map of ways has the ground already; `left`: unbarred by night too, once
	# it holds. See game/doors.gd.
	"sealed": [],
	# Metres past which whole blocks are drawn as one plain mesh. 0: never. For large places: world/far.gd.
	"plain_from": 0,
	# Of the land: its files, the rectangle one can walk, the hole the town's own ground fills, its shader.
	"land": {"folder": "res://art/country/", "reach": [-448, -512, 1088, 960], "town": [-190, -210, 380, 420], "shader": "res://world/country.gdshader", "rocks": {}},
	# What stands round it to the horizon: nature/hills.gd, or a folder for world/horizon.gd.
	"far": "",
	# Sun, haze and weather: see daylight.gd.
	"air": {},
	# Within the walls, and where the map of the streets has all there is.
	"inside": [-150, -170, 150, 170],
	# Without streets of its own: as far as the finer map of ways reaches, and the wards trust is counted in.
	"baked": [-160, -180, 160, 180], "wards": [],
	# How high over the streets people walk: the town's map of ways ends there.
	"ways_high": 13.0,
	# Whose ground is what: see zones.gd.
	"zones": {},
	# Tag of a zone, or name of a ward -> conditions: from when on nobody minds him there, in whatever clothes.
	"friends": {},
	# Doors that somebody leaves unbarred: door -> conditions. A fact that holds here -> how
	# much faster the watch then gives up. Kinds of things that float, with a deck to stand on.
	"left_open": {}, "helpers": {}, "afloat": [],
	# Where men come from who are called out, and where weapons are locked up: [tag, name].
	"barracks": [0, 0, 0], "strongrooms": [["barracks", "the barracks"]],
	"posts": {}, "homes": ["residential", "south"], "open_house": [], "martial": false,
	# Where people go who leave a stage, the wards whose drum wakes everybody, and what that is called.
	"exit": "", "strict": [], "whole": "the whole town",
	# What the map of the place shows: middle, zoom, how far it can be drawn about, and names for what can be searched.
	"chart": {"middle": [0, 0], "zoom": 1.0, "reach": [-300, -380, 520, 300], "names": [], "quiet": []},
	"trader": "Trader", "trader_words": "In the market by day.",
	# Getting here and away: see travel.gd.
	"travel": {"at": [0, 0], "open": [], "arrive": {}, "leave": [], "hours": {}, "road": ""},
}

static var _rows := {}
static var _order: Array = []


static func all() -> Array:
	if _order.is_empty(): _order = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "places.json"))
	return _order


## Where every campaign begins, and where a save lies that says nothing of it.
static func first() -> String:
	return all()[0]


static func row(id: String) -> Dictionary:
	if not id in all():
		push_error("No place called " + id)
		id = first()
	if not _rows.has(id):
		var own: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + id + "/place.json"))
		_rows[id] = _filled(own, USUAL)
		_rows[id].id = id
	return _rows[id]


static func _filled(own: Dictionary, usual: Dictionary) -> Dictionary:
	var out := usual.duplicate(true)
	for key: String in own: out[key] = _filled(own[key], usual[key]) if own[key] is Dictionary and usual.get(key) is Dictionary and not usual[key].is_empty() else own[key]
	return out


## Where somebody or something in the story's data is at home. Whatever does
## not say is of the first place.
static func of(row_: Dictionary) -> String:
	return row_.get("land", first())


static func box(b: Array) -> Rect2:
	return Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1])


## What a place brings to a file of the story, or null: people, gossip, talks
## and scenes lie in its own folder in the shape they have in game/story.
static func brings(id: String, file: String) -> Variant:
	var path: String = row(id).story + file + ".json"
	if row(id).story == "" or not FileAccess.file_exists(path): return null
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(got != null, "Cannot read " + path)
	if got is Array: for r: Dictionary in got: r.land = id
	return got
