extends Node3D
## The crossbowman commits to a line at release. Cue only a shot whose
## remaining path actually meets Tang before cover, a horse or the ground.
const SPEED := 52.0
const WINDOW := .274
const FLAT := Vector3(1,0,1)
const RangeLesson := preload("res://game/watch/bolt_trial.gd")

static var _bolt_mesh: BoxMesh = null

var game: Node3D
var _air: Array[Dictionary] = []
var lesson: RefCounted
var cue := {}
var eta := 0.
var slips := 0
var _sides: Array[Vector3] = []
var _shot_clock := -10.


func _ready() -> void:
	lesson=RangeLesson.new(game)


func loose(by: Node3D, from: Vector3, at: Vector3, moving: Vector3, padded:=false) -> void:
	var time := from.distance_to(at) / SPEED
	var aim := at + moving * time * 0.55 + Vector3(0, 4.9 * time * time, 0)
	if not padded:
		aim += Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * from.distance_to(at) * 0.008 / game.level().sight
	var node := MeshInstance3D.new()
	if _bolt_mesh == null:
		_bolt_mesh = BoxMesh.new()
		_bolt_mesh.size = Vector3(0.018, 0.018, 0.42)
	node.mesh = _bolt_mesh
	add_child(node)
	node.global_position = from
	var v:Vector3=(aim-from).normalized()*SPEED
	_air.append({"node":node, "at":from, "v":v, "left":2.2, "by":by, "reed":padded})
	if v.cross(Vector3.UP).length_squared()>.01: node.look_at(from+v)
	game.cues.play("twang",from)


## Reserve just the arrival of a shot. A distant bow can be drawn while
## another fighter moves, but a normal fight never asks for two answers
## on the same beat. Call this only when the archer is ready to loose.
func opening(distance:float) -> bool:
	var now:float=game.state.elapsed
	if now < _shot_clock or now < game.watch.melee_until: return false
	if game.fight.snatch.ready(game.fight) or game.fight._finisher: return false
	_shot_clock=now+distance/SPEED+.32
	game.watch.melee_until=_shot_clock
	return true


func tick(dt: float) -> void:
	if _air.is_empty():
		if not cue.is_empty():
			cue = {}
			eta = 0.0
			_sides.clear()
		return
	for i in range(_air.size() - 1, -1, -1):
		var b: Dictionary = _air[i]
		b.left -= dt
		b.v.y -= 9.8 * dt
		var next: Vector3 = b.at + b.v * dt
		# An intentional slip clears only its own shaft. The same bolt
		# can still hit a backstop on the other side of the player.
		var mask := 1 | 16 if b.has("evade") else 1 | 4 | 16
		var hit: Dictionary = game.ray(b.at, next, mask)
		if hit:
			var shield: Node3D = game.player.holding
			if b.reed:
				game.cues.play("cloth",hit.position)
				lesson.missed()
			elif hit.collider == game.player and shield and (b.at - game.player.global_position).normalized().dot(game.player.forward()) > 0.2:
				game.cues.play("impact_body", hit.position)
				game.reach.grab.lost()
				game.killed(shield, b.v.normalized(), "bolt")
			elif hit.collider == game.player: _at_player(b.at)
			elif hit.collider.has_meta("horse"): game.riding.shot(hit.collider.get_meta("horse"), 30.0, b.at, hit.position)
			else: game.cues.play("bolt_hit", hit.position)
		if hit or b.left <= 0.0:
			_remove(b)
			continue
		if b.has("evade") and not b.get("passed",false):
			var line:Vector3=b.evade
			if (next-line).dot(b.v)>=0.:
				b.passed=true
				_passed(b)
		if b.reed and (b.passed if b.has("passed") else b.left<1.44):
			if not b.has("passed"): lesson.missed()
			_remove(b)
			continue
		b.at = next
		b.node.global_position = next
		if absf(b.v.x)+absf(b.v.z)>.001: b.node.look_at(next + b.v)
	_scan()


func _remove(b: Dictionary) -> void:
	_air.erase(b)
	b.node.queue_free()


func clear(practice_only:=false) -> void:
	for b in _air.duplicate():
		if not practice_only or b.reed: _remove(b)
	if not practice_only or cue.get("reed",false):
		cue={}
		eta=0.
	if not practice_only: _shot_clock=-10.


func _at_player(from: Vector3) -> void:
	# Ordinary movement can still get clear. Melee dodge frames alone
	# never cancel a second projectile or earn the learned response.
	var f:Node=game.fight
	if f.safe() and (f._finisher or f._countering): game.cues.play("swing", from)
	else: game.player.hurt(30.0, from)


func learned() -> bool:
	return game.sparring or game.missions.act()==0 or game.state.know("move.reed")


func _free() -> bool:
	var f:Node=game.fight
	return f.able() and not game.player.armed and not game.riding.on and f._step_left<=0. and not f._finisher and not f._countering and not f.clinched() and game.player.stamina>=f.WIND and game.glass_up==0 and not game.wheel_up and not game.player.hidden and not game.yard.live()


## Predict by short chords, including gravity. Test the actual capsule
## and actual scenery in flight order, never just the shooter's aim.
func _when(b:Dictionary) -> float:
	if b.has("evade") or b.get("reed",false) and not lesson.live(): return INF
	var v:Vector3=b.v
	var to:Vector3=game.player.chest()-b.at
	var near:=to.dot(v)/maxf(.001,v.length_squared())
	if near<-.004 or near>WINDOW+.028: return INF
	if ((v*near-to)*FLAT).length()>.43: return INF
	var dt:=minf(WINDOW,near+.029)
	var prev:Vector3=b.at
	var count:=maxi(1,ceili(dt/.066))
	for i in count:
		var t:=dt*(i+1)/count
		var next:Vector3=b.at+v*t-Vector3.UP*(4.9*t*t)
		var first:Dictionary=game.ray(prev,next,1|4|16)
		if first:
			if first.collider!=game.player: return INF
			return dt*(i+prev.distance_to(first.position)/maxf(.0001,prev.distance_to(next)))/count
		prev=next
	return INF


func _scan() -> void:
	cue={}
	eta=0.
	_sides.clear()
	if _air.is_empty() or not _free() or not (learned() or lesson.live()): return
	var soon:=INF
	var one:Dictionary={}
	for b in _air:
		if not b.reed and not learned():continue
		var t:=_when(b)
		if t<soon:
			one=b
			soon=t
	if one.is_empty(): return
	var f:Node=game.fight
	if is_instance_valid(f.cue) and f.cue.striking>=.0 and f.cue.striking<soon: return
	var across:Vector3=Vector3.UP.cross(one.v*FLAT).normalized()
	if across.length_squared()<.5: return
	var p:Node3D=game.player
	# If Tang is already sprinting clear, don't pull the game into
	# slow motion. Reconsider every tick if he turns or stops.
	var offset:Vector3=p.chest()-one.at+p.velocity*soon
	if absf(offset.dot(across))>.43: return
	for side:Vector3 in [across,-across]:
		var clear:=true
		for d in [.64,1.31,1.78]:
			var at:Vector3=p.global_position+side*d
			if not game.ray(p.chest(),p.chest()+side*(d+.26),1|16).is_empty() or game.ray(at+Vector3.UP*.46,at-Vector3.UP*.64,1).is_empty():
				clear=false
				break
		if clear:_sides.append(side)
	if _sides.is_empty():return
	cue=one
	eta=soon
	if not cue.has("first"):
		cue.first=maxf(.04,soon)
		_feather(cue.node)


func can_slip() -> bool:
	return not cue.is_empty() and _free()


func try_slip(intent:Vector3) -> bool:
	if not can_slip():return false
	# If the horse, gate or player moved during the prompt, the new
	# line wins. Spamming Space can neither bank nor stack a slip.
	if _when(cue)==INF or _sides.is_empty():return false
	var out:Vector3=_sides[0]
	if _sides.size()==2:
		var vote:=intent.dot(out)
		if vote<-.12 or absf(vote)<=.12 and slips%2==1: out=_sides[1]
	var v:Vector3=cue.v
	cue.evade=cue.at+v*eta-Vector3.UP*4.9*eta*eta
	game.fight.slip_bolt(out,v,eta)
	cue={}
	eta=0.
	return true


func _passed(b:Dictionary) -> void:
	if game.player.gone:return
	slips+=1
	game.cues.play("swing",b.evade)
	game.hit_pulse(1.27)
	game.view.jolt(.063)
	if b.reed:
		lesson.passed()
		return
	var f:Node=game.fight
	f._scored(1)
	f.strain=maxf(.0,f.strain-.21)
	game.ui.hud.tell("Slipped the bolt",false)


## A short streak follows the actual projectile only during the read.
## The bright fletching helps it stand out against the ground.
func _feather(node:MeshInstance3D) -> void:
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color("ffde8b")
	node.material_override=mat
	var streak:=MeshInstance3D.new()
	var line:=PrismMesh.new()
	line.size=Vector3(.038,1.95,.032)
	streak.mesh=line
	streak.rotation.x=-PI*.5
	streak.position.z=.88
	var tint:StandardMaterial3D=mat.duplicate()
	tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.albedo_color=Color(.95,.78,.42,.48)
	streak.material_override=tint
	node.add_child(streak)

