extends RefCounted
## Nara's reed range uses the guard's moving bolt and the same dodge.
## The volunteer and the padded shots never enter the saved population.
const Controls := preload("res://game/controls.gd")
const RANGE := "reed_step"
var game:Node3D
var archer:Node3D
var _station:=Vector3.ZERO
var _back:=""
var _phase:=""
var _time:=.0
var _tries:=0
var _words:=""
var _says:=.0
var _topic:=""


func _init(owner:Node3D) -> void:
	game=owner


func live() -> bool:
	return is_instance_valid(archer) and not archer.is_queued_for_deletion()


func _leave() -> void:
	if live():archer.queue_free()
	archer=null
	game.bolts.clear(true)
	_phase=""
	_topic=""
	_tries=0
	_says=.0
	if _back!="" and not game.player.gone and game.has_hand(_back) and game.in_hand()=="" and not game.riding.on:
		game.equip(_back)
	_back=""


func _start(step:Dictionary) -> void:
	_back=game.in_hand()
	if _back!="":game.equip("")
	var p:Node3D=game.player
	p.crouch(false)
	var at:Vector3=game.spot(step.mark.place,step.range_end)
	var floor_hit:Dictionary=game.ray(at+Vector3.UP,at-Vector3.UP*1.22,1)
	if not floor_hit.is_empty(): at=floor_hit.position
	archer=game.make_person("townsman",812)
	game.bolts.add_child(archer)
	archer.global_position=at
	archer.hold("crossbow")
	archer.pose("ready")
	archer.detail(0)
	var toward:Vector3=p.global_position-at
	p.yaw=atan2(toward.x,toward.z)
	p.pitch=-.04
	p.facing=p.yaw
	_reset(.94)


func _reset(delay:float) -> void:
	_phase="wind"
	_time=delay
	if live():archer.pose("ready")


func tick(dt:float) -> void:
	if game.sparring:return
	var step:Dictionary=game.missions.step_of(RANGE) if game.missions.doing(RANGE) and game.missions.here(RANGE) else {}
	var next:String=step.get("bolt","")
	if not live() and next=="":return
	var p:Node3D=game.player
	if next!="":_station=game.spot(step.mark.place,step.mark.off)
	var far:=p.global_position.distance_to(_station)
	if p.gone or p.hidden or p.carrying or p.holding or game.riding.on or game.watch.hunted() or far>6.8 or not game.brawls.fighters.is_empty():
		if live():_leave()
		return
	if not live():
		if far>4.1 or not game.tales.is_empty() or not game.endings.is_empty() or not game.fight.able() or game.fight.busy():return
		_start(step)
	_topic=next
	_says=maxf(.0,_says-dt)
	if next=="" or _phase=="passed":
		_time-=dt
		if _time<=.0:
			if next=="":_leave()
			else:_reset(.79)
		return
	var axis:Vector3=(p.global_position-archer.global_position)*Vector3(1,0,1)
	archer.rotation.y=atan2(-axis.x,-axis.z)
	if not game.fight.busy():p.facing=atan2(axis.x,axis.z)
	if _phase=="air":return
	_time-=dt
	if _time>.0:return
	var from:Vector3=archer.global_position+Vector3.UP*1.43+axis.normalized()*.65
	if not game.fight.able() or game.fight.busy() or p.stamina<game.fight.WIND or not game.ray(from,p.chest(),1|16).is_empty():
		_words="Return to the open ground and catch your breath."
		_says=1.2
		_reset(.58)
		return
	if _phase=="wind":
		archer.pose("aim")
		_phase="aim"
		game.cues.play("bow_draw",archer.global_position)
		_time=1.16 if next=="first" else [1.93,.96,1.46][_tries%3]
		return
	archer.act("shoot")
	archer.pose("ready")
	_phase="air"
	_tries+=1
	game.bolts.loose(archer,from,p.chest(),Vector3.ZERO,true)


func missed() -> void:
	if not live(): return
	_words="Wait for the key, then tap once. Try again."
	_says=1.72
	_reset(1.81)


func passed() -> void:
	if not live():return
	if _topic=="first":
		game.state.facts["range.first"]=true
		_words="Good. This time he’ll change the rhythm."
	else:
		game.state.facts["move.reed"]=true
		_words="You learned the Reed Step."
	_phase="passed"
	_says=1.36
	_time=1.34


func hint() -> Array:
	var count:=2 if game.state.know("move.reed") else (1 if game.state.know("range.first") else 0)
	var advice:="Let him aim. Wait for the bolt to leave the bow." if count==0 else "Watch the bolt. He can hold the string as long as he likes."
	if _says>.0:advice=_words
	return ["NARA    /    %d OF 2" % mini(count+1,2),advice,count,2]


func input(e:InputEvent) -> bool:
	if not live():return false
	if e.is_action_pressed("jump") and not game.bolts.can_slip():
		if _phase in ["aim","wind"]:
			_words="Too soon. Wait for the bolt to leave the bow."
			_says=.68
		return true
	for key in ["fire","reload","counter","takedown","kill","draw","wheel","throw","swap","use","crouch","zoom_in","zoom_out","slot1","slot2","slot3","slot4","slot5","slot6","slot7","slot8"]:
		if e.is_action_pressed(key):
			_words="Walk away to pause. Watch for %s." % Controls.hint("jump")
			_says=1.4
			return true
	return false

