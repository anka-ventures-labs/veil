extends RefCounted
## A spar inside the campaign. The player, clock, input, defence windows
## and contact tests stay live. A partner pulls his punches. Walking away,
## reloading or leaving town never adds this actor to the saved population.
const Controls := preload("res://game/controls.gd")

const CLASSES := {
	"open_hand":["Wei",731,["elbow","guard","balance","dodge","throw","break","close"]],
	"turning_gate":["Bo",863,["counter","sweep"]],
	"borrowed_steel":["Corporal Song",823,["palm","catch","point"]],
	"long_step":["Jinbao",852,["flight","finale"]],
	"stage_lessons":["Jinbao",852,["hip","spin","twin"]]
}

var game: Node3D
var _school := ""
var _armed_wait := .0
var _current := {}
var partner: Node3D
var topic := ""
var _first := -10.
var _wait := .0
var _queued_finish := .0
var _exit := .0
var _back := ""
var _anchor := Vector3.ZERO
var _before := 0
var _saved_flow := 0

func _init(owner: Node3D):
	game = owner

func live() -> bool:
	return is_instance_valid(partner) and not partner.is_queued_for_deletion() and partner.up()

# Only allow the specific response being rehearsed, and only against the
# current partner. Leaving early cannot make a temporary move permanent.
func teaching(id: String) -> bool:
	if not live() or _exit > .0: return false
	if id == "flight": return topic in ["flight","finale"]
	if topic == "hip": return id == "throw"
	return topic == id and id in ["palm","sweep","counter","spin","twin"]


func finisher() -> Node3D:
	if _exit>.0 or _wait>.0: return null
	if topic=="close":
		if game.state.know("ford.finish"): return null
	elif topic!="finale" or game.state.know("school.finish"): return null
	var f:Node=game.fight
	if not live() or f.busy() or not f.able() or f.clinched() or game.in_hand()!="": return null
	if not f._reachable(partner) or partner.global_position.distance_to(game.player.global_position)>(1.9 if topic=="close" else 3.15): return null
	return partner


func _leave() -> void:
	if is_instance_valid(partner):
		if _school == "borrowed_steel" and is_instance_valid(partner.person.dropped):
			partner.person.dropped.queue_free()
		if partner in game.brawls.fighters: game.brawls.release(partner)
		if partner in game.crowd.people: game.crowd.dismiss(partner)
	if topic != "":
		var f: Node = game.fight
		if f._whom == partner or f._caught == partner: f._cancel()
		if f.foe == partner: f.lock(false)
		if f.last == partner: f.last = null
		if f.before == partner: f.before = null
		if f.cue == partner: f.cue = null
		if _school=="stage_lessons":
			f._keys = ""
			if game.player.wields=="sword":
				game.player.person.second(false)
				game.player.wields = ""
		f.charge = mini(f.charge, _before)
		f.flow = mini(f.flow, _saved_flow)
		game.brawls._chain_until = -1.
	partner = null
	topic = ""
	_wait = .0
	_queued_finish = .0
	_exit = .0
	if _back != "" and game.in_hand()=="" and game.has_hand(_back) and not game.player.gone and not game.riding.on:
		game.equip(_back)
	_back = ""
	_armed_wait = .0
	_school = ""
	_current.clear()

func _invite(at: Vector3) -> void:
	var p: Node3D = game.player
	var axis := Vector3.RIGHT
	var best := INF
	var site := at
	var gap := 3.72 if _current.get("drill","")=="flight" else 1.54
	for i in [0,1,-1,2,-2,3,-3,4]:
		var way:Vector3 = axis.rotated(Vector3.UP, i * PI * .25)
		var test:Vector3 = game.ways.nearest(p.global_position + way * gap)
		if not game.clear(test + Vector3.UP, p.chest()): continue
		var score := test.distance_to(at) * .18 + absf(test.distance_to(p.global_position)-gap) + absf(i) * .07
		if score < best:
			best=score
			site=test
	if best==INF or site.distance_to(p.global_position)<.78: return
	_before = game.fight.charge
	_saved_flow = game.fight.flow
	_back = game.in_hand()
	if _back != "": game.equip("")
	p.crouch(false)
	partner = game.crowd.add("townsman", site, CLASSES[_school][1])
	partner.title = CLASSES[_school][0]
	partner.home = at
	partner.set_meta("partner", true)
	partner.add_to_group("townsfolk")
	game.brawls._join(partner)
	partner.grit = 1000.
	partner.jump_to(site)
	partner.rotation.y = atan2(site.x-p.global_position.x, site.z-p.global_position.z)
	partner.face(p.global_position)
	p.facing = atan2(p.global_position.x-site.x, p.global_position.z-site.z)
	p.person.rotation.y = p.facing
	game._sort_near()

func _class() -> String:
	for id:String in CLASSES:
		if game.missions.doing(id) and game.missions.here(id) and game.missions.step_of(id).has("drill"):
			return id
	return ""


func tick(dt: float) -> void:
	if game.sparring: return
	var lesson := _class()
	if lesson == "" and topic == "": return
	var step:Dictionary = game.missions.step_of(lesson) if lesson!="" else {}
	var next:String = step.get("drill","")
	var p:Node3D = game.player
	if next != "":
		_anchor = game.spot(step.mark.place,step.mark.get("off",[0,0,0]))
	var far:float = _anchor.distance_to(p.global_position)
	if p.gone or p.hidden or p.carrying or p.holding or game.riding.on or game.watch.hunted() or far>8.5:
		if topic != "" or is_instance_valid(partner): _leave()
		return
	if not live() or partner not in game.brawls.fighters or lesson!="" and lesson!=_school:
		_leave()
		if not game.tales.is_empty() or not game.endings.is_empty(): return
		if next=="" or not game.brawls.fighters.is_empty() or far>5.75 or p.doing!="" or not game.fight.able() or not game.fight.drill.is_empty(): return
		_school = lesson
		_current = step.duplicate()
		_invite(_anchor)
		if not live(): return
	if next == "":
		_exit += dt
		if _exit>=1.42 and not game.fight.busy(): _leave()
		return
	if topic != next:
		topic = next
		_queued_finish = .0
		_current = step.duplicate()
		_first = -10.
		_wait = .92
		partner.striking = -1.
		partner._reload = .9
		if lesson=="stage_lessons": game.fight._keys = ""
		if topic == "guard": game.fight.strain = .0
		if topic in ["counter","dodge"] and game.fight.locked: game.fight.lock(false)
		if topic == "catch": _armed_wait = .45
		if topic == "finale": game.fight.charge = game.fight.FULL
		if topic == "balance": game.fight.strain = maxf(.34,game.fight.strain)
		if topic == "break":
			partner.sway=0.
			partner.staggered=0.
			partner.person.raise("block")
		if topic == "close":
			partner.person.raise("fists")
			partner.staggered=1.25
	_wait = maxf(.0,_wait-dt)
	var f:Node = game.fight
	if _queued_finish > .0:
		_queued_finish = maxf(.0, _queued_finish - dt)
		if finisher() != null:
			_queued_finish = .0
			f.end_it()
	if topic=="balance" and not f.blocking() and f.strain <= .02 and _wait <= 0.:
		game.state.facts["ford.balance"]=true
	if topic=="close" and not f.busy() and partner.global_position.distance_to(p.global_position)<1.8:
		partner.staggered=maxf(partner.staggered,.3)
	if topic == "catch":
		if game.state.know("school.caught"): return
		if partner._bare and not f.clinched() and not f.busy() and not f.snatch.ready(f):
			_armed_wait = maxf(.0,_armed_wait-dt)
			if _armed_wait <= 0.:
				if is_instance_valid(partner.person.dropped):
					partner.person.dropped.queue_free()
					partner.person.dropped = null
				partner._bare = false
				partner.person.hold("spear")
				partner.person.raise("ready")
				_armed_wait = .76
	if topic == "point":
		if game.in_hand()!="spear" and not f.busy() and not f.snatch.recovering():
			if game.state.has("spear"): game.equip("spear")
			else:
				# Don't mint a new spear if it was sold while away.
				game.state.facts.erase("school.caught")
				game.missions.go(_school,"catch")
	elif topic == "twin":
		if game.in_hand()!="sword" and not f.busy():
			# Props belong to the company. Neither one enters the inventory.
			f._keys = ""
			p.wields = "sword"
			game.cues.play("sword_draw",p.eye(),9.)
	elif game.in_hand() != "": game.equip("")


func caught(who:Node3D,weapon:String) -> void:
	if topic=="catch" and who==partner and weapon=="spear":
		game.state.facts["school.caught"]=true


func coach() -> Array:
	var lessons:Array = CLASSES[_school][2]
	var i:int=lessons.find(topic)
	if _exit>.0: return ["LESSON COMPLETE", "Give your partner a moment.", lessons.size(), lessons.size()]
	var who:String=CLASSES[_school][0]
	return ["%s    /    %d OF %d" % [who.to_upper(),i+1,lessons.size()], game.missions.said(_current.help), i, lessons.size()]


func cue() -> Array:
	var f:Node=game.fight
	var recent:bool = f._since<=f.STRING
	match topic:
		"elbow":
			if game.state.elapsed-_first<=f.STRING: return ["reload","Elbow"]
			return ["fire","Punch"]
		"throw","catch":
			if not f.busy() and (topic!="catch" or not partner._bare): return ["takedown","Grab"]
		"hip","spin","twin":
			if topic=="twin" and game.in_hand()!="sword": return []
			if not f.busy() and partner.global_position.distance_to(game.player.global_position)>2.35:
				return []
			var tail:String=f._keys if recent else ""
			if topic=="hip":
				if tail.ends_with("H"): return ["fire","Hip throw"]
				return ["reload","Kick"]
			if topic=="spin" and tail.ends_with("LLL"): return ["reload","Dragon’s Tail"]
			if tail.ends_with("LL"):
				return ["reload","Two Swords"] if topic=="twin" else ["fire","Hook"]
			if tail.ends_with("L"): return ["fire","Second cut" if topic=="twin" else "Cross"]
			return ["fire","First cut" if topic=="twin" else "Punch"]
		"sweep": return ["reload","Sweep" if recent and f._keys.ends_with("H") else "Kick"]
		"palm": return ["reload","Palm"] if recent and f._keys.ends_with("LL") else ["fire","Cross" if recent and f._keys.ends_with("L") else "Punch"]
		"point": return ["fire","Strike with the spear"]
		"flight":
			if partner.global_position.distance_to(game.player.global_position)>3.15: return ["fire","Flying kick"]
		"break": return ["reload","Break guard"]
		"close":
			if finisher(): return ["use","Spinning elbow"]
			if not f.busy() and partner.global_position.distance_to(game.player.global_position)>1.9: return ["forward","Close the gap"]
		"finale":
			if finisher():return ["use","Tornado kick"]
	return []


func refuses(e: InputEvent) -> bool:
	if not live(): return false
	if e.is_action_pressed("use"):
		if game.fight.snatch.recovering(): return true
		if topic=="catch" and game.fight.snatch.ready(game.fight): return false
		if topic in ["close","finale"]:
			if finisher(): return false
			if _wait <= .28 and partner.global_position.distance_to(game.player.global_position)<=(1.9 if topic=="close" else 3.15):
				_queued_finish = .29
			else: game.ui.hud.tell("Step closer and wait for the cue.", false)
			return true
	for id in ["kill","draw","wheel","throw","swap","use","zoom_in","zoom_out","slot1","slot2","slot3","slot4","slot5","slot6","slot7","slot8"]:
		if e.is_action_pressed(id):
			game.ui.hud.tell("Walk away to pause this lesson.",false)
			return true
	return false

func box(who: Node3D, dt: float) -> void:
	who.advance_blow(dt)
	who.staggered=maxf(.0,who.staggered-dt)
	who._reload=maxf(.0,who._reload-dt)
	if who.striking>=.0 or who.busy>.0 or who.staggered>.0 or who._miss_left>.0 or _exit>.0: return
	var p: Node3D = game.player
	who.face(p.global_position)
	if game.fight.approaching(who) or game.fight.clinched():
		who.plant()
		return
	var gap: float = who.global_position.distance_to(p.global_position)
	if topic=="flight":
		# The actor backs out of punching range instead of orbiting the player.
		if gap>3.43 and gap<3.99:
			who.plant()
			return
		var away:Vector3=(who.global_position-p.global_position)*Vector3(1,0,1)
		var dest:Vector3=game.ways.nearest(p.global_position+away.normalized()*3.73)
		if not who.walking() or who.bound_for().distance_to(dest)>.35: who.go(dest,3.75,true)
		return
	if gap>1.45:
		if not who.walking() or who.bound_for().distance_to(p.global_position)>.75:
			who.go(p.global_position,2.55,true)
		return
	who.plant()
	if _wait>.0 or who._reload>.0 or topic not in ["guard","dodge","counter"]: return
	if not game.fight.able() or game.fight.busy(): return
	who.red=topic=="dodge"
	who._begin_blow(gap)

func received(who: Node3D) -> void:
	if not live() or who!=partner: return
	var f: Node = game.fight
	f.takes(who.global_position,who.red)
	if topic=="counter":
		game.ui.hud.tell("Release %s. Tap again when the key appears." % Controls.hint("counter"),false)
		_wait = 1.2
		return
	if topic=="guard" and f.absorbed:
		game.state.facts["ford.cover"]=true
		game.cues.grip(game.player.chest())
		game.hit_pulse(.73)
		game.view.jolt(.06)
		game.ui.hud.tell("Guard held",false)
	else:
		game.cues.play("cloth",game.player.chest())
		game.ui.hud.tell("Press %s on red" % Controls.hint("jump") if who.red else "Hold %s through the punch" % Controls.hint("counter"),false)
	_wait = 1.3

func dodge(who: Node3D) -> void:
	if who==partner and topic=="dodge": game.state.facts["ford.dodge"]=true

func hit(f: Node, clip: String) -> void:
	if not live() or f._whom!=partner: return
	var now: float = game.state.elapsed
	if topic=="elbow":
		if clip=="elbow" and now-_first<=f.STRING+.23 and f._does.get("close_elbow", false):
			game.state.facts["ford.combo"]=true
			game.ui.hud.tell("Punch into elbow",false)
		elif clip in ["jab","cross","hook","rib","turn_left","turn_right","drive"]:
			_first=now
		else: _first=-10.
	elif topic=="throw" and clip=="hip_throw" and f._does.has("aim"):
		game.state.facts["ford.throw"]=true
	elif topic=="break" and clip in ["kick","smash","rising","sweep_low"]:
		partner.unbalance(.3)
		if partner.staggered>.0 or partner.sway >= .82:
			partner.unbalance(1.)
			game.state.facts["ford.break"]=true
	elif topic=="close" and f.form=="turning_elbow":
		game.state.facts["ford.finish"]=true
	elif topic=="counter" and f._countering:
		game.state.facts["school.counter"]=true
		game.state.facts["move.counter"]=true
	elif topic=="sweep" and clip=="sweep_low":
		game.state.facts["school.sweep"]=true
		game.state.facts["move.sweep"]=true
	elif topic=="palm" and clip=="palm":
		game.state.facts["school.palm"]=true
		game.state.facts["move.palm"]=true
	elif topic=="point" and game.in_hand()=="spear" and clip in ["thrust","cut"]:
		game.state.facts["school.point"]=true
	elif topic=="flight" and clip=="flying" and f.form=="flying":
		game.state.facts["school.flight"]=true
		game.state.facts["move.flight"]=true
	elif topic=="hip" and clip=="hip_throw" and not f._does.has("aim"):
		game.state.facts["school.hip"]=true
		game.state.facts["move.throw"]=true
	elif topic=="spin" and clip=="spin":
		game.state.facts["school.spin"]=true
		game.state.facts["move.spin"]=true
	elif topic=="twin" and clip=="twin" and game.in_hand()=="sword":
		game.state.facts["school.twin"]=true
		game.state.facts["move.twin"]=true
	elif topic=="finale" and f.form=="tornado":
		game.state.facts["school.finish"]=true
