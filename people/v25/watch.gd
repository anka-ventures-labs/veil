extends RefCounted
## Movement while reading the other fighter. Small beats all retract or
## stay within the guard. Only an actual attack gets a loaded silhouette.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK

static func beat(t:float,begin:float,apex:float,end:float) -> float:
	return smoothstep(begin,apex,t)*(1.-smoothstep(apex,end,t))

static func live(p, m, armed: bool) -> void:
	var style: int = m.style
	var lead: bool = m.holder.role == "player"
	var steps = m.reach.gait
	var local: Vector3 = m.holder._world().basis.orthonormalized().transposed() * (steps.speed as Vector3)
	var local_len: float = local.length()
	var move: float = smoothstep(.213, 2.32, local_len)
	var side: float = clampf(local.x * .415, -1., 1.)
	var enter: float = clampf(local.z * .472, -1., 1.)
	var ready: float = m.attention
	var alarm: float = smoothstep(.031, .531, m.cover)
	var work: float = 1. - .83 * alarm
	# The shoulder opposite the advancing foot carries the turn.
	var stride: float = .0
	if steps.swing >= 0:
		stride = sin(PI * minf(1., steps.elapsed / steps.period)) * (1. if steps.swing == 1 else -1.)
	var roll: float = clampf(steps.twist * .061, -.4, .4)
	var drive: float = clampf(local_len * .264, .0, .99)
	var turn: float = .111 * stride * drive + .188 * side - .249 * roll
	p.hip += Vector3(.046 * side, -.052 * drive, .049 * enter)
	p.chest = Basis(Y, turn) * Basis(Z, -.087 * side) * p.chest * Basis(X, .185 * enter)
	p.look *= Basis(Z, -.056 * side) * Basis(X, .084 * enter)
	if armed: return
	var abs_side: float = absf(side)
	var hx_base: float = .063 * side + .081 * turn
	var hy_base: float = -.061 * move
	var hz_base: float = -.055 * abs_side
	p.hand[0] = (p.hand[0] as Vector3) + Vector3(hx_base, hy_base - .018 * stride, .079 * enter * stride + hz_base)
	p.hand[1] = (p.hand[1] as Vector3) + Vector3(hx_base, hy_base + .018 * stride, -.079 * enter * stride + hz_base)
	p.elbow[0].x -= .116 * drive
	p.elbow[1].x += .116 * drive
	# Layer slower shifts over the foot contacts, independent of the
	# other actors. A fighter high in his guard looks past his knuckles.
	var t: float = fposmod(m.time * (.957 + float(m.holder.seed % 9) * .027), 2.881)
	var set: float = beat(t, .076, .367, .943) * work
	var fold: float = beat(t, .745, .921, 1.249) * work
	var reach: float = beat(t, 1.176, 1.779, 2.321) * work
	var drift: float = beat(t, 1.916, 2.118, 2.752) * work
	var load: float = (set - .643 * reach) * (.924 - .355 * move)
	var eyes: float = .167 * load - .136 * drift
	# Pull the weight away from a nearby impact before looking back
	# in. Close a fist beside the temple instead of flailing at the cue.
	p.hip += Vector3(.053 * load, -.039 * set, -.092 * alarm)
	p.chest *= Basis(Y, eyes) * (Basis(X, -.057 * alarm) if alarm > .001 else Basis.IDENTITY)
	p.pelvis *= Basis(Y, -.124 * load)
	p.look *= Basis(Y, -eyes * .5) * Basis(X, .074 * set)
	if alarm > .001:
		var hand: int = int(m.duck_side < .0)
		var x: float = 1. if hand else -1.
		p.hand[hand] = (p.hand[hand] as Vector3).lerp(Vector3(x * .159, 1.463, .16), alarm * .69)
		p.hand[1 - hand].z -= alarm * .072
		p.palm[hand] = Z * alarm
	if lead:
		# One hand measures distance, the other stays just off the jaw.
		p.hand[1] = (p.hand[1] as Vector3) + Vector3(.084 * reach - .056 * set, .057 * reach - .114 * drift, -.082 * set - .056 * drift)
		p.hand[0] = (p.hand[0] as Vector3) + Vector3(.039 * load, -.057 * set + .026 * reach, -.045 * reach)
		p.palm[1] = Vector3(-.854, .096 * set, .4 + .431 * reach) * work
		p.glove[1] = -.116 + .285 * reach
		p.chest *= Basis(Y, -.107 * drift)
		return
	match style:
		0:
			# Close boxer. Bend under one shoulder, roll to the other
			# and reset behind the rear fist.
			var weave: float = .149 * set - .196 * fold - .095 * reach + .094 * drift
			p.hip += Vector3(.474 * weave, -.069 * fold - .046 * set, .048 * set)
			p.chest *= Basis(Z, -1.41 * weave) * Basis(X, .156 * fold + .049 * set)
			p.look *= Basis(Z, -.76 * weave)
			p.hand[0] = (p.hand[0] as Vector3) + Vector3(weave, -.086 * fold + .063 * drift, -.096 * fold)
			p.hand[1] = (p.hand[1] as Vector3) + Vector3(.68 * weave, .094 * reach - .115 * set, -.039 * set + .077 * drift)
			p.elbow[0].x -= .419 * fold
			p.glove[0] = .421 * reach
		1:
			# Side-on measuring guard. Roll an open palm across the
			# centre line as the low hand comes in to frame the ribs.
			var curve: float = beat(t, .71, 1.372, 2.049) * work
			p.chest *= Basis(Y, -.204 * reach + .156 * set)
			p.pelvis *= Basis(Y, -.197 * work)
			p.hand[1] = (p.hand[1] as Vector3) + Vector3(.064 * reach - .092 * curve, .093 * curve - .088 * drift, -.119 * set - .054 * curve)
			p.hand[0] = (p.hand[0] as Vector3) + Vector3(-.054 * set, .093 * reach - .064 * curve, -.134 * drift + .056 * reach)
			p.fist[1] = lerpf(float(p.fist[1]), .061, work)
			p.palm[1] = Vector3(-.706, .137 + .38 * set, .637) * work
			p.glove[1] = -.452 * reach + .251 * drift
			p.elbow[1].x += .644 * curve
		2:
			# Close the shell over the brow, then drop one elbow to
			# protect the body as the hips move off the line.
			p.hip.z -= .051 * drift
			p.chest *= Basis(X, .17 * fold + .093 * reach) * Basis(Z, .233 * drift)
			p.hand[0] = (p.hand[0] as Vector3) + Vector3(.057 * set - .077 * reach, .048 * set - .181 * reach, -.079 * work)
			p.hand[1] = (p.hand[1] as Vector3) + Vector3(-.058 * set - .117 * drift, .067 * set - .078 * fold, .044 * reach - .084 * drift)
			p.elbow[0].x -= .419 * reach
			p.elbow[1].x -= .237 * set
			p.glove[1] = .58 * reach
		3:
			# Long bridge. Chamber the rear hand at the sash and
			# turn both palms over, with the lead elbow still bent.
			var deep: float = work * (.823 - .511 * ready)
			p.hip.y -= .082 * deep
			p.chest *= Basis(Y, -.337 * deep + .265 * set) * Basis(X, .112 * set)
			p.hand[0] = (p.hand[0] as Vector3) + Vector3(-.083 * set - .092 * deep, -.328 * deep + .089 * reach, -.187 * deep)
			p.hand[1] = (p.hand[1] as Vector3) + Vector3(.173 * set - .108 * reach, -.187 * set + .054 * reach, -.101 * reach)
			p.elbow[1].x += .326 * set
			p.palm[1] = Vector3(-.21, .38 * set, .919) * work
			p.palm[0] = Vector3(.183, .775, .32) * work
			p.fist[1] = lerpf(float(p.fist[1]), .092, work)
			p.glove[0] = -.475 * set
