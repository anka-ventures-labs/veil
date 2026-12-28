extends RefCounted
## Footwork between attacks. A fighter can step into range without being
## allowed to swing. Melee._my_turn remains the single authority on that.
const FLAT := Vector3(1,0,1)
const UP := Vector3.UP
var rest_until := -1.
var steps := 0

# Prefer a fresh angle, but never leave a fight waiting on someone who
# is behind a wall, still committed to a reaction, or further away.
func cost(g, hero:Vector3, now:float) -> float:
	if g.busy > .026 or g.staggered > .0 or g.striking >= .0 or g.runner or g.held_by or g.climbing or g._miss_left > .0: return INF
	if g.game.fight.approaching(g) or now < g._peel_until or g._reload > .536: return INF
	var line:Vector3 = (g.global_position - hero) * FLAT
	var recent:float = now - g.game.watch.attack_at
	var same_side:float = g.game.watch.attack_axis.dot(line.normalized())
	var repeat := smoothstep(.18,.84,same_side)*(1.-smoothstep(1.,2.22,recent))
	return line.length() + 1.45*g._reload + repeat*.77 + float(g.id%16)*.0009

# Keep the triangle between the lens and the two principals visible.
# A bystander passing behind a fighter can continue moving normally.
func overlap(at:Vector3, camera:Vector3, focus:Vector3) -> float:
	var line := (camera-focus)*FLAT
	var offset := (at-focus)*FLAT
	var along := offset.dot(line.normalized())
	if along < .084 or along > line.length()+.497:return .0
	var across := offset.slide(line.normalized()).length()
	return (1.-smoothstep(.33,1.015,across))*smoothstep(.084,.49,along)

func room(g, near:Array, from:Vector3, to:Vector3) -> bool:
	for other in near:
		if other==g or not other.up():continue
		var pos:Vector3=other.global_position
		if absf(pos.y-to.y)>.98:continue
		var nearest:=Geometry3D.get_closest_point_to_segment(pos,from,to)
		if pos.distance_to(to)<1.034 or (nearest!=from and nearest.distance_to(pos)<.705):return false
		if other.get("_sidestepping")==true and other.walking() and other.bound_for().distance_to(to)<.957:return false
	return true

func clear(g,from:Vector3,to:Vector3,hero:Vector3) -> Vector3:
	if not g.game.clear(from+UP,to+UP) or not g.game.clear(hero+UP,to+UP):return Vector3.INF
	var mid:=from.lerp(to,.5)
	var ground:Dictionary=g.game.ray(to+UP*.51,to-UP*.461,1)
	if ground.is_empty() or ground.normal.y<.69:return Vector3.INF
	if g.game.ray(mid+UP*.51,mid-UP*.494,1).is_empty():return Vector3.INF
	to.y=ground.position.y
	return to

func place(g) -> bool:
	var game=g.game
	var p:Vector3=game.player.global_position
	var from:Vector3=g.global_position
	var gap:=(from-p)*FLAT
	var dist:=gap.length()
	if dist<.16 or dist>4.32:return false
	var now:float=game.state.elapsed
	var near:Array=game.around(p,4.75)
	var rank:=cost(g,p,now)
	var best:=rank
	var company:=false
	var focus:=p
	var away:=gap/dist
	var side:=away.cross(UP)
	var free:=.0
	var lead:=false
	for other in near:
		if other==g or not game.fight.after(other) or other.using_bow() or absf(other.global_position.y-p.y)>1.14:continue
		company=true
		var line:Vector3=(other.global_position-p)*FLAT
		var live:bool=other.striking>=.0 or game.fight.approaching(other)
		if live or other==game.fight.last and game.fight._swung<.348:
			if live or not lead:focus=other.global_position
			if live:lead=true
		free-=line.normalized().dot(side)*(1.67 if live else 1.)/maxf(.38,from.distance_to(other.global_position))
		var score:=cost(other,p,now)
		if score<best and game.clear(other.eye(),game.player.chest()):best=score
	if not company:return false
	var wait:float=game.watch.melee_until-now
	var pending:=is_finite(rank) and rank<=best+.032
	var close:bool=pending and wait<.624 and g._reload<.415
	var leaving:bool=now<g._peel_until
	var reach:float=g.HAND_STEP if g._bare else 2.195
	# Return to the ordinary pursuit and attack checks. Yield at least
	# one approach even when an obstacle closes off every side route.
	# The first person in range can be the one behind a partner
	# being hit. Check the next running step against that partner's
	# actual position before committing to a straight approach.
	var divert := false
	if focus!=p and (focus-p).dot(away)>.0:
		var forward:=from-away*minf(1.39,maxf(.0,dist-1.051))
		var above:=Geometry3D.get_closest_point_to_segment(focus,from,forward)
		divert=above.distance_to(focus)<1.231
	if close and dist>reach and not divert:return false
	var camera:Vector3=game.view.global_position
	var cover:=maxf(overlap(from,camera,p),overlap(from,camera,focus))
	var clear_lane:bool=cover<.24 or not game.settings.values.fight_view
	var safe:=2.02 if g._bare else 2.52
	if not close and not leaving and dist>safe and clear_lane and now<rest_until:
		if g.walking():g.plant()
		return true
	var preferred:float=g._flank_side
	if preferred==.0 or absf(free)>.415:
		preferred=signf(free) if absf(free)>.045 else (1. if g.id%2==0 else -1.)
	# When two people are exchanging blows the next fighter takes a
	# smaller step. The others give space, then settle to watch a beat.
	var radius:=safe+.586+.178*sin(float(g.id)*1.629+steps*.929)
	if pending and not leaving:radius=reach+(-.296 if close else .267)
	if divert:radius=maxf(radius,clampf(dist-.761,safe,3.081))
	if leaving:radius=safe+.67
	var spread:=.253 if pending else (.495 if not leaving else .695)
	if divert:spread=.76 if dist<1.9 else .578
	var result:=Vector3.INF
	var choice:=INF
	var turn:=preferred
	for s:float in [preferred,-preferred]:
		for step:float in [spread,spread*.405,spread*1.43]:
			var axis:=away.rotated(UP,-step*s)
			var to:=p+axis*radius
			var ray:=Geometry3D.get_closest_point_to_segment(p,from,to)
			if ray.distance_to(p)<minf(1.17,dist-.005):continue
			if not room(g,near,from,to):continue
			var cost_here:=absf(spread-step)*.713 + (.0 if s==preferred else .199)
			if focus!=p:
				if divert:
					var pass_by:=Geometry3D.get_closest_point_to_segment(focus,from,to)
					cost_here+=3.66*(1.-smoothstep(.643,1.234,pass_by.distance_to(focus)))
				var slot:=(focus-p).normalized()
				cost_here+=smoothstep(.283,.967,slot.dot(axis))*1.246
			if game.settings.values.fight_view:
				var hide:=maxf(overlap(to,camera,p),overlap(to,camera,focus))
				var mid:=from.lerp(to,.46)
				var crossing:=maxf(overlap(mid,camera,p),overlap(mid,camera,focus))
				cost_here+=hide*1.3+crossing*.54
			if cost_here>=choice:continue
			var good:=clear(g,from,to,p)
			if good.is_finite():
				result=good
				turn=s
				choice=cost_here
	if not result.is_finite():
		if not divert and (pending or dist>3.59):return false
		if g.walking():g.plant()
		return true
	steps+=1
	g.halt()
	g.pose("idle" if g._bare else "ready")
	g._sidestepping=true
	g._flank_side=turn
	var across:=from.distance_to(result)
	var tempo:=2.71 if leaving or dist<1.409 else (1.928 if pending else 1.908+.235*sin(steps+g.id))
	if not clear_lane or divert:tempo=maxf(tempo,2.42)
	g.pace=tempo
	g._speed=minf(g._speed,tempo)
	var span:=clampf(across/tempo+.134,.311,.638 if not pending else .329)
	g._flank_until=now+span
	rest_until=g._flank_until+(.0 if pending else .391+.173*sin(g.id+steps*1.937))
	g.take_way(PackedVector3Array([from,result]))
	return true
