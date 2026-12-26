extends RefCounted
## Prices and recipes. The numbers are in game/story/goods.json, with what
## moves them, so that a price is always a consequence of something.

var story: RefCounted
var state: RefCounted
## Is he in his own hideout?
var at_home := Callable()


func _init(of: RefCounted) -> void:
	story = of
	state = of.state


## What the trader asks, or gives, for one lot of an item.
func price(item: String, buying: bool) -> int:
	var row: Dictionary = story.goods.items[item]
	var worth: float = row.worth
	for rule: Dictionary in story.goods.prices:
		if (rule.item == "*" or rule.item == item) and story.holds(rule.when): worth *= rule.times
	return maxi(1, ceili(worth)) if buying else maxi(1, floori(worth * 0.5))


func buy(item: String) -> bool:
	var cost := price(item, true)
	if not state.has("coin", cost): return false
	state.give("coin", -cost)
	state.give(item, int(story.goods.items[item].lot))
	return true


func sell(item: String) -> bool:
	var lot := int(story.goods.items[item].lot)
	if not state.has(item, lot): return false
	state.give(item, -lot)
	state.give("coin", price(item, false))
	if item == "crossbow": state.wound = false
	return true


func recipe_open(r: Dictionary) -> bool:
	return state.tier >= int(r.get("tier", 0)) and story.holds(r.get("when", []))


## What it takes. With a bench of one's own nothing is wasted: half, and at least one.
func cost(r: Dictionary) -> Dictionary:
	var out := {}
	var half: bool = at_home.is_valid() and at_home.call()
	for item: String in r.takes: out[item] = ceili(int(r.takes[item]) * 0.5) if half else int(r.takes[item])
	return out


func can_make(r: Dictionary) -> bool:
	var takes := cost(r)
	for item: String in takes:
		if not state.has(item, takes[item]): return false
	if r.gives.has("armor") and (state.armor >= 100.0 or not state.know("has.vest")): return false
	return recipe_open(r)


func make(r: Dictionary) -> bool:
	if not can_make(r): return false
	var takes := cost(r)
	for item: String in takes: state.give(item, -takes[item])
	for item: String in r.gives:
		if item == "armor": state.armor = minf(100.0, state.armor + float(r.gives[item]))
		elif item == "health": state.health = minf(state.full(), state.health + float(r.gives[item]))
		else: state.give(item, int(r.gives[item]))
	return true
