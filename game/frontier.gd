extends RefCounted
## Qing's practice bolts use Bow's real launch, drop and collision.
## A tied cloth tip is only issued on the firing line. It cannot be
## sold, recovered, or carried off to fight with.

const SHRINE := "roadside_shrine"
const LINE := [5,0,5.5]
const FACE := 1.62
const TARGET := "reed_targets"
var game: Node3D
var _bundle: Node3D
const STABLE := [42.25,0,51.1]
const COAT := {
	"label":"Undo Nara’s red cords", "place":"", "off":STABLE,
	"reach":2.25, "seconds":1.2, "pose":"kneel",
	"do":["clothes watchman", "note Nara left a guard’s coat. Get out of sight before changing."]
}

func _init(g: Node3D) -> void:
	game=g

func step(key: String) -> String:
	return game.missions.step_of(key).get("id","")

func range_on() -> bool:
	return game.state.place=="lingzhou" and step("butts") in ["stand","shoot"]

func at_line() -> bool:
	if not range_on() or game.riding.mounted(): return false
	var p: Vector3=game.player.global_position
	var base: Vector3=game.spot(SHRINE, LINE, false)
	return Vector2(p.x-base.x,p.z-base.z).length()<=2.35 and absf(game.over(p))<1.6

func targets() -> Dictionary:
	return game.scenes.stages.get(TARGET,{}).get("things",{})

## After an arrest the weapons are in evidence but the guard's coat
## was confiscated for good. Nara can replace it without a second fight.
## This is a lead only. The tent and cell still work in plain clothes.
func missing_coat() -> bool:
	if game.state.place != "border" or game.state.missions.get("original_frontier",false): return false
	if "watchman" in game.state.clothes or game.state.worn == "watchman": return false
	return step("held_letters") == "letters" or step("the_cells") == "cell"


func _laundry() -> void:
	if DisplayServer.get_name() == "headless": return
	var need := missing_coat()
	if need and not _bundle:
		_bundle = preload("res://game/sets/field_bundle.gd").new()
		game.stage.add_child(_bundle)
		_bundle.lay(game.task_position(COAT), true)
	if _bundle: _bundle.visible = need


func guide(id: String, s: Dictionary) -> Dictionary:
	if (id=="held_letters" and s.id=="letters") or (id=="the_cells" and s.id=="cell"):
		if missing_coat():
			var alternate := "Or sneak into the officers’ tent after dark." if s.id=="letters" else "Or climb the prison wall at night."
			return s.merged({"text":"Find Nara’s spare uniform at the stables.", "help":"Check the red cords by the hay cart. Press {use} to untie them. " + alternate, "mark":{"spot":STABLE}, "use":[COAT]}, true)
		if game.state.worn != "watchman":
			return s.merged({"help":"To pass as a guard, get out of sight. Press {dress} and choose Guard’s uniform. Put your weapons away with {slot1}."}, true)
		if id=="held_letters":
			return s.merged({"help":"Walk past the sentries without getting too close. Turn into the big tent from the south. Press {use} at the letters."}, true)
	if id=="sand_school" and s.id=="row":
		if not game.riding.mounted():
			return s.merged({"mark":{"horse":true},"text":"Get back in the saddle.","help":"Stand beside Sand and press {use}. Press {horse} to call your horse."},true)
		var left:=posts().size()
		var hint:="Leave through the east gate. The row is on the right, just beyond the toll."
		if post_near(34.):
			hint="Pass close to the post. Look across and tap {fire} as your knee comes level."
			if game.player.wields=="sword":hint="Ride within a sword’s length and tap {fire} to cut the straw. Stay at a walk."
			elif game.player.wields!="" or game.player.armed:hint="Put your weapon away with {slot1} to use a boot. A sword works too."
		return s.merged({"text":"Hit three straw posts from the saddle.   %d / 3" % clampi(3-left,0,3),"help":hint},true)
	if not game.riding.mounted():
		if id=="sand_school" and s.id=="return":
			return s.merged({"help":"Find Old Gan in the stable yard between 06:00 and 19:00. Ask him about the grey mare."},true)
		if id=="wolf_well" and s.id=="back":
			return s.merged({"help":"Find Gan in the stable yard between 06:00 and 19:00. Show him the mark under the saddle."},true)
		if id=="the_cells" and s.id=="told":
			return s.merged({"help":"Let Meng catch up. Speak to him beside the old wall."},true)
	if id=="pay_caravan":
		if s.id=="roshan" and not game.riding.mounted():
			return s.merged({"help":"Look for Roshan between the carts. Approach her on foot and press {use}."},true)
		if s.id=="raid" and not game.riding.mounted():
			return s.merged({"help":"Use {fire} to strike. Face a second attacker to change targets. Watch the cue for {counter} or {jump}."},true)
	if id=="wolf_well" and s.id in ["mount","ride"] and (not game.riding.mounted() or game.riding.on.title!="Thistle"):
		var h:Node3D=game.riding.by_name("Thistle")
		var hint:="Ride to Wolf Well. Look for a chestnut with four white socks."
		if game.riding.mounted():hint="Stop and dismount with {use} first. Gan needs his own mare back."
		elif is_instance_valid(h) and h.away<13.:hint="Stand by Thistle and press {use} when her name appears."
		return s.merged({"mark":{"horse":true},"text":"Bring Thistle back to Gan.","help":hint},true)
	if not game.riding.mounted() and ((id == "held_letters" and s.id == "chase" and not game.player.scoped) or (id == "the_cells" and s.id == "ride")):
		# A horse stranded in view should never pop out from under a rider.
		var mount: Node3D = game.riding.by_name("Sand")
		if mount and mount.global_position.distance_to(game.spot(s.horse.at,s.horse.off)) > 17.:
			return s.merged({"mark":{"horse":true},"text":"Call Sand with {horse}.","help":"Stand clear and whistle. Press {use} beside Sand when she reaches you."},true)
	if id=="held_letters" and s.id=="chase" and not game.riding.mounted() and not game.player.scoped:
		return s.merged({"mark":{"horse":true},"text":"Mount Sand at the camp entrance.","help":"Press {use} at her shoulder. Pei has the inspector’s orders. You can stop him on foot too."},true)
	if id=="the_cells" and s.id=="ride" and not game.riding.mounted():
		return s.merged({"mark":{"horse":true},"text":"Get on Sand at the west gate.","help":"Stand by Sand and press {use}. Meng will mount the other horse."},true)
	if id=="hu_lessons" and game.fight.drill.get("id","")=="shoulder":
		return s.merged({"text":"Iron Shoulder   %d / 3"%(3-game.fight.drill.left),"help":"Start with empty hands. Hold {run} as you move, then tap {reload} at speed. Turn and repeat."},true)
	return s

func posts()->Dictionary:
	return game.scenes.stages.get("drill_posts",{}).get("things",{})

func post_near(radius:float)->Node3D:
	var best:Node3D
	for post:Node3D in posts().values():
		if not is_instance_valid(post):continue
		var dist:float=post.global_position.distance_to(game.player.global_position)
		if dist<radius:
			best=post
			radius=dist
	return best

func tick() -> void:
	if game.state.place == "border": _laundry()
	if not range_on(): return
	if at_line():
		game.state.facts["qing.line"]=true
		if not game.state.has("crossbow"):
			game.state.give("crossbow",1)
			game.note("Qing hands you the practice crossbow.")
	# A felt bolt only exists on the line. Outside it the player
	# must own ammunition to shoot.
	if not game.state.has("bolt") and not at_line() and game.state.wound:
		game.state.wound=false

func instructions(s: Dictionary) -> Dictionary:
	if not range_on(): return s
	if not at_line():
		return s.merged({"text":"Step onto the firing line at the roadside shrine.", "mark":{"place":SHRINE,"off":LINE},"radius":2.25,"help":"Get off the horse with {use} first." if game.riding.mounted() else "Stand on the worn patch to the right of the shrine. The three straw targets are down the slope."},true)
	var hint: String
	var p:Node3D=game.player
	if p.wields!="crossbow": hint="Press {slot6} to take the crossbow. Tang winds it for you."
	elif game.bow.winding >= 0: hint="Wait for the string to click into place."
	elif not game.state.wound: hint="Press {reload} once to wind the crossbow. Stay on the line."
	elif not p.drawn: hint="Face the red circles. Press {scope} once to bring the stock up to your cheek."
	elif game.bow.up<.9: hint="Let the stock settle against your cheek."
	else:hint="Aim at a straw disc. Press {fire} once. Qing is watching where you put each bolt."
	var left:=targets().size()
	return s.merged({"text":"Hit all three straw targets.   %d / 3" % clampi(3-left,0,3), "help":hint,"mark":{"stage":TARGET,"place":SHRINE,"off":LINE}},true)

func padded() -> bool:
	return at_line() and step("butts")=="shoot"

func lands(hit: Dictionary, shot: Dictionary) -> void:
	var body: Node3D=hit.collider
	var point: Vector3=hit.position
	if not is_instance_valid(body) or body.is_queued_for_deletion(): return
	var tag:String=body.get_meta("thing","")
	if not tag.begins_with(TARGET+".") or not targets().has(tag.get_slice(".",1)):
		game.note("The felt tip drops short. Wind the next bolt with {reload}.")
		return
	if not shot.get("sighted",false):
		game.note("Use {scope} first. Qing needs to see you aim.")
		return
	var off:Vector3=body.to_local(point)
	var radius:=Vector2(off.x,off.y-FACE).length()
	var n:=4-targets().size()
	if radius<=.36:game.state.facts["qing.red%d"%n]=true
	var what:="Centre" if radius<=.36 else "Outer ring"
	game.cues.play("bolt_hit",point)
	game.fx.dust(point,Vector3.UP,.62)
	game.note("%s. %d of 3."%[what,n])
	targets().erase(tag.get_slice(".",1))
	game.state.facts[tag+".down"]=true
	body.queue_free()
	if targets().is_empty():
		game.scenes._finish(TARGET,"clear")
		var red:=0
		for i in [1,2,3]:
			if game.state.know("qing.red%d"%i):red+=1
		game.state.facts["qing.precise" if red>=2 else "qing.wide"]=true
		game.equip("")

## Face the firing line. The circular collision volume matches the
## straw mat, with the timber support outside the scoring area.
static func build_target(body: StaticBody3D) -> void:
	body.rotation.y=deg_to_rad(5.)
	var holder:=CollisionShape3D.new()
	var shape:=CylinderShape3D.new()
	shape.radius=1.22
	shape.height=.18
	holder.shape=shape
	holder.rotation.x=PI*.5
	holder.position.y=FACE
	body.add_child(holder)
	if DisplayServer.get_name()=="headless":return
	for x:float in [-.52,.52]:
		var foot:=MeshInstance3D.new()
		var timber:=BoxMesh.new()
		timber.size=Vector3(.12,2.54,.14)
		var bark:=StandardMaterial3D.new()
		bark.albedo_color=Color("754527")
		timber.material=bark
		foot.mesh=timber
		foot.position=Vector3(x,.86,.14)
		foot.rotation.z=x*.25
		body.add_child(foot)
	# Bound straw, lacquer and a small knot of unpainted straw at the centre.
	var radii:=[1.22,1.15,1.06,.89,.82,.67,.58,.36,.09]
	var palette:=["6c4928","c99a51","eed39c","89572f","eac880","694331","f4deac","b42b20","f4c96f"]
	for i in radii.size():
		var disc:=MeshInstance3D.new()
		var mat:=CylinderMesh.new()
		mat.radial_segments=48
		mat.top_radius=radii[i]
		mat.bottom_radius=radii[i]
		mat.height=.18 if i==0 else .011
		var paint:=StandardMaterial3D.new()
		paint.albedo_color=Color(palette[i])
		paint.roughness=1.
		mat.material=paint
		disc.mesh=mat
		disc.rotation.x=PI*.5
		disc.position=Vector3(0,FACE,0 if i==0 else -.09-i*.007)
		body.add_child(disc)
