extends RefCounted
## Yunjing changes what a document means. Honour the original date on a
## loaded order, even after the watch has acted and the timer is gone.
var game: Node3D


func _init(of: Node3D) -> void:
	game = of
	if game.state.missions.has("arrest_day"): _stamp()


func _stamp() -> void:
	var paper: Dictionary = game.story.papers.arrest_order
	paper.title = "Wen’s copy of the arrest order"
	paper.about = "Copied arrest warrant from the Secretariat records room. The ink is still wet."
	paper.text = "Target: Lin Yue, Grand Censor.\nCharge: Destroying throne papers without leave.\nOrder: Seize her alone inside the House of Files after nightfall.\n\nDate of execution: Day %d, at 01:00\n\n[In Wen’s hand below the seal: I copied the orders myself. Please let the bearer help you.]" % int(game.state.missions.arrest_day)


func entered(id: String, part: Dictionary) -> void:
	if id=="steward":
		if part.id=="copies" and not game.state.fates.has("cao"):
			_first_light()
		return
	if id != "reader" or part.id != "lin": return
	var state: RefCounted = game.state
	if state.fates.has("lin"):
		game.story.apply(["drop fate lin taken"])
		return
	# Two whole days and then the first watch change at one. The
	# document and the countdown refer to the very same hour.
	for event: Array in state.later:
		if event[1] != "fate lin taken": continue
		if not state.missions.has("arrest_day"):
			state.missions.arrest_day = ceili((float(event[0])-1.)/24.)
		event[0] = int(state.missions.arrest_day)*24.0+1.0
		_stamp()
		break


# Every scribe has to finish ten pages. Allow a minimum of four
# hours and put the first copy out at the following 06:00. Save the
# absolute day separately from the event so the map can say which dawn.
func _first_light() -> void:
	var s:RefCounted=game.state
	if s.missions.has("print_day") or s.know("copies.dry"):return
	var day:int=s.day+(1 if s.hour>=2.0 else 0)
	s.missions.print_day=day
	s.later.append([day*24.+6.,"fact copies.dry"])


func on_deck() -> bool:
	var p: Node3D = game.player
	return p.doing != "ladder" and p.is_on_floor() and p.global_position.y>5.28


func guide(id: String, s: Dictionary) -> Dictionary:
	var p: Node3D = game.player
	if id in ["roof_runner","swallow_race"] and s.id == "deck" and p.doing == "ladder":
		return s.merged({"text":"Finish the climb.","help":"Hold {forward} until both feet are on the drying floor. The run starts there."},true)
	if id=="steward" and s.id=="copies" and game.state.missions.has("print_day"):
		return s.merged({"help":"The first sheets go out on day %d at 06:00. Use {wait} here or spend the night elsewhere. Return to the well in the Reeds." % int(game.state.missions.print_day)},true)
	if id=="reader" and s.id=="lin" and game.state.missions.has("arrest_day"):
		return s.merged({"help":"The watch comes on day %d at 01:00. Lin is in the house of files from 14:00 until 02:00. Take the marked order to her. Use {missions} to consider your options." % int(game.state.missions.arrest_day)},true)
	return s


func performing() -> bool:
	if not game.scenes.stages.has("play") or not game.missions.doing("stage_part") or game.state.know("play.clear"): return false
	return game.player.global_position.distance_to(game.spot("opera_stage",[0,1.2,2]))<15.


func tick() -> void:
	if not performing(): return
	if game.in_hand()!="":
		game.equip("")
		game.throwing.cancel()
		game.ui.hud.tell("On stage, use your hands.",false)


func refuses(e: InputEvent) -> bool:
	if not performing(): return false
	for key: String in ["kill","draw","wheel","throw","swap","zoom_in","zoom_out","slot2","slot3","slot4","slot5","slot6","slot7","slot8"]:
		if e.is_action_pressed(key):
			game.ui.hud.tell("Keep the actors safe. Use your hands.",false)
			return true
	if game.in_hand()!="" and (e.is_action_pressed("fire") or e.is_action_pressed("reload")):
		tick()
		return true
	return false
