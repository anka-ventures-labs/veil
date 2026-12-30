extends RefCounted
## Public move IDs belong to the combat controller (training, save data,
## input buffering and scoring). Forms describe what the two bodies do.
## Each row gives seconds to contact, recovery until the next input, and
## horizontal distance between the two roots at contact, in metres.
const FINISHES := ["flying_side","tornado","turning_elbow","whirlwind_slash","crescent_cut","swallow_cut","vault_spear","dragon_spin","crescent_drop"]
# What E does with a long weapon in the hand, in the order they rotate.
const ARMED := {
	"sword":["whirlwind_slash","crescent_cut","swallow_cut"],
	"spear":["vault_spear","dragon_spin","crescent_drop"],
}
# Air above the ground each needs, open ground all round, and the stretch
# behind the other man that a pass-through runs out into. In metres.
const ROOM := {
	"whirlwind_slash":[3.3,1.15,.0], "crescent_cut":[2.35,1.15,.0], "swallow_cut":[2.1,.62,1.3],
	"vault_spear":[3.4,1.15,.0], "dragon_spin":[2.95,.78,.0], "crescent_drop":[3.4,1.3,.0],
}
# The share of the way in at which the weapon knocks the guard aside, and
# how the other man takes that.
const OPENS := {"crescent_cut":[.6,"reel_left"], "dragon_spin":[.52,"rock"], "crescent_drop":[.34,"buckle"]}
const BEATS := {
	"flying_side":[.412,.319,1.342], "tornado":[.461,.329,1.259],
	"turning_elbow":[.349,.242,.816],
	"whirlwind_slash":[.80,.46,1.38], "crescent_cut":[.68,.44,1.24], "swallow_cut":[.58,.50,1.40],
	"vault_spear":[.94,.50,1.36], "dragon_spin":[.92,.44,2.16], "crescent_drop":[.96,.50,2.02],
	"jab": [.149,.144,1.129], "cross": [.187,.165,1.13],
	"hook":[.227,.190,.875], "rib":[.173,.154,1.037],
	"rising":[.242,.212,.86], "drive":[.236,.183,1.197],
	"smash":[.315,.238,.985], "palm":[.265,.235,.976],
	"elbow":[.209,.192,.799], "shoulder":[.254,.220,.771],
	"turn_left":[.246,.184,.971], "turn_right":[.246,.184,.971],
	"kick":[.296,.244,1.276], "flying":[.331,.249,1.218],
	"spin":[.435,.278,1.258], "sweep_low":[.394,.274,1.119],
	"clinch":[.191,.167,.765], "knee":[.243,.213,.834],
	"hip_throw":[.417,.366,.726], "catch_knee":[.221,.216,.838],
	"parry":[.213,.169,1.099], "wrist_palm":[.233,.199,.969],
	"cut":[.355,.243,1.516], "thrust":[.361,.217,1.692],
	"slash":[.227,.165,1.012], "stab":[.223,.157,1.109],
	"twin":[.378,.287,1.521],
	"short_elbow":[.219,.198,.834],
	"off_cut":[.233,.183,1.056], "off_stab":[.197,.165,1.112],
	# Different commitments, contact limbs and exits with the same controls.
	"backfist":[.189,.157,1.022], "folding_arm":[.184,.167,.874],
	"reverse_elbow":[.218,.19,.811], "chase":[.256,.205,1.137],
	"double_palm":[.322,.278,.97], "overhand":[.319,.259,.975],
	"sickle":[.329,.247,1.279], "side_kick":[.312,.209,1.362],
	"short_hook":[.21,.17,.824], "return_cut":[.195,.155,1.073],
	"long_palm":[.235,.199,1.026], "reap":[.346,.315,.739],
	"hammer":[.343,.262,.982], "axe_kick":[.399,.272,1.091],
	"catch_elbow":[.255,.21,.81], "low_cross":[.221,.197,1.048],
	"shovel":[.236,.218,.936], "high_guard":[.252,.202,.965],
	"shaft":[.245,.201,.969], "high_lance":[.383,.247,2.044],
	"guard_palm":[.206,.191,.941], "cleave":[.401,.293,1.475],
	"pole_check":[.232,.21,.986], "pole_elbow":[.267,.213,.838],
	"sword_bind":[.231,.205,.966], "hilt_turn":[.264,.219,.821],
	"centre_left":[.139,.127,.994], "centre_right":[.157,.135,1.012],
	"switch_knee":[.412,.258,.875], "stamp":[.263,.186,1.168],
	"leg_turn":[.386,.337,.878], "lift_palm":[.309,.247,.985],
	"thread_palm":[.213,.177,.951], "scoop":[.252,.191,.928],
}
# Reuse saved/training IDs for moves with new staging or follow-through.
const BASE := {
	"flying_side":"flying", "tornado":"flying", "turning_elbow":"elbow",
	"whirlwind_slash":"cut", "crescent_cut":"cut", "swallow_cut":"cut",
	"vault_spear":"thrust", "dragon_spin":"thrust", "crescent_drop":"thrust",
	"backfist":"jab", "folding_arm":"cross", "reverse_elbow":"elbow", "chase":"drive",
	"double_palm":"palm", "overhand":"smash", "sickle":"kick", "side_kick":"kick",
	"short_hook":"hook", "return_cut":"slash", "long_palm":"drive", "reap":"hip_throw",
	"hammer":"smash", "axe_kick":"kick", "catch_elbow":"wrist_palm", "low_cross":"cross",
	"shovel":"rising", "high_guard":"parry",
	"shaft":"thrust", "high_lance":"thrust", "guard_palm":"cut", "cleave":"cut",
	"pole_check":"parry", "pole_elbow":"wrist_palm",
	"sword_bind":"parry", "hilt_turn":"wrist_palm",
	"centre_left":"jab","centre_right":"cross",
	"switch_knee":"flying", "stamp":"kick",
	"leg_turn":"hip_throw", "lift_palm":"wrist_palm",
	"thread_palm":"wrist_palm", "scoop":"parry",
	"short_elbow":"elbow", "off_cut":"slash","off_stab":"stab",
}
const RECEIVED := {"opened":.47,"bound_arm":.52,"drawn":.50,"tipped":.61}
const REACTION := {
	"flinch":.328, "rock":.484, "reel_left":.592, "reel_right":.592,
	"lifted":.642, "fold":.554, "buckle":.748, "brace":.44,
	"over_hip":.89, "hit":.48, "slip_left":.445, "slip_right":.445, "dodge":.432,
}
const LEAP := ["flying","switch_knee","flying_side","tornado","whirlwind_slash","vault_spear","crescent_drop"]
const LEG := ["flying_side","tornado","kick","stamp","switch_knee","flying","spin","sweep_low","knee","catch_knee","sickle","side_kick","axe_kick"]
const STEEL := ["slash","stab","cut","thrust","twin","return_cut","shaft","high_lance","guard_palm","cleave","off_cut","off_stab","whirlwind_slash","crescent_cut","swallow_cut","vault_spear","dragon_spin","crescent_drop"]
const TRAPS := ["clinch","hip_throw","catch_knee","knee","wrist_palm","parry"]
const EFFECT := { # override the anatomical point, weight, striking joint and trail
	"flying_side":["body",2.42,"R Foot",.128],
	"tornado":["side",2.31,"L Foot",.134],
	"turning_elbow":["side",2.17,"R Forearm",.098],
	"whirlwind_slash":["side",2.34,"R Hand",.24],
	"crescent_cut":["side",2.16,"R Hand",.22],
	"swallow_cut":["side",2.12,"R Hand",.24],
	"vault_spear":["body",2.4,"R Hand",.12],
	"dragon_spin":["body",2.36,"R Hand",.14],
	"crescent_drop":["head",2.42,"R Hand",.22],
	"folding_arm":["side",1.28,"R Hand",.061],
	"backfist":["side",1.30,"L Hand",.075],
	"reverse_elbow":["side",1.71,"R Forearm",.084],
	"chase":["head",1.52,"R Hand",.069],
	"double_palm":["body",2.24,"R Hand",.113],
	"overhand":["side",1.82,"R Hand",.09],
	"sickle":["side",1.67,"R Foot",.116],
	"side_kick":["body",1.62,"R Foot",.103],
	"short_hook":["side",1.56,"L Hand",.085],
	"long_palm":["body",1.46,"R Hand",.099],
	"reap":["body",1.71,"R Foot",.089],
	"hammer":["side",1.95,"R Hand",.089],
	"axe_kick":["head",2.05,"R Foot",.11],
	"catch_elbow":["side",1.64,"R Forearm",.085],
	"low_cross":["body",1.22,"R Hand",.076],
	"shovel":["head",1.64,"R Hand",.077],
	"high_guard":["head",1.52,"L Hand",.08],
	"shaft":["body",1.59,"R Hand",.064],
	"high_lance":["body",1.84,"R Hand",.091],
	"guard_palm":["head",1.42,"L Hand",.064],
	"cleave":["side",1.87,"R Hand",.105],
	"pole_check":["head",1.46,"L Hand",.074],
	"pole_elbow":["side",1.805,"L Forearm",.086],
	"sword_bind":["head",1.515,"R Hand",.068],
	"hilt_turn":["side",1.76,"R Forearm",.093],
	"centre_left":["head",1.04,"L Hand",.059],
	"centre_right":["body",1.19,"R Hand",.069],
	"switch_knee":["body",1.996,"R Calf",.107],
	"stamp":["body",1.485,"R Foot",.096],
	"leg_turn":["body",1.825,"L Hand",.104],
	"lift_palm":["body",1.68,"R Hand",.084],
	"thread_palm":["head",1.51,"L Hand",.073],
	"scoop":["head",1.47,"R Hand",.069],
	"short_elbow":["side",1.723,"L Forearm",.094],
	"off_cut":["side",1.18,"L Hand",.094],
	"off_stab":["body",1.31,"L Hand",.083],
}
const TITLES := {
	"flying_side":"Flying side kick", "tornado":"Tornado kick", "turning_elbow":"Spinning elbow",
	"whirlwind_slash":"Whirlwind slash", "crescent_cut":"Crescent cut", "swallow_cut":"Swallow cut",
	"vault_spear":"Vaulting thrust", "dragon_spin":"Whirling thrust", "crescent_drop":"Sweep and drop",
	"jab":"Lead straight", "cross":"Cross", "hook":"Round fist", "rib":"Short rib punch",
	"rising":"Rising fist", "drive":"Stepping cross", "smash":"Hammer fist", "palm":"Tiger’s palm",
	"elbow":"Mantis elbow", "shoulder":"Iron shoulder", "turn_left":"Turning fist", "turn_right":"Turning fist",
	"kick":"Front kick", "spin":"Dragon’s tail", "sweep_low":"Low sweep", "flying":"Flying kick",
	"clinch":"Sleeve catch", "hip_throw":"Hip throw", "knee":"Pulling knee", "catch_knee":"Knee counter",
	"parry":"Deflect and strike", "wrist_palm":"Wrist trap", "slash":"Knife cut", "stab":"Knife thrust",
	"cut":"Sword cut", "thrust":"Thrust", "twin":"Twin swords", "backfist":"Backfist", "folding_arm":"Inside strike",
	"chase":"Chasing fist", "reverse_elbow":"Trapped elbow", "double_palm":"Double palm",
	"short_hook":"Short hook", "return_cut":"Return cut", "sickle":"Roundhouse", "side_kick":"Side kick",
	"overhand":"Overhand", "long_palm":"Driving palm", "reap":"Outside reap", "hammer":"Downward fist",
	"axe_kick":"Dropping heel", "catch_elbow":"Elbow counter", "low_cross":"Body cross",
	"shovel":"Rising counter", "high_guard":"High parry",
	"shaft":"Crossbar", "high_lance":"Falling point",
	"guard_palm":"Open guard", "cleave":"Descending cut",
	"pole_check":"Spear deflection", "pole_elbow":"Elbow over the shaft",
	"sword_bind":"Sword-arm catch", "hilt_turn":"Hilt turn",
	"centre_left":"Straight to the chin", "centre_right":"Straight to the ribs",
	"switch_knee":"Flying knee", "stamp":"Thigh kick",
	"leg_turn":"Single-leg throw", "lift_palm":"Catch and shove",
	"thread_palm":"Threading palm", "scoop":"Scoop and rise",
	"short_elbow":"Inside elbow", "off_cut":"Off-hand cut", "off_stab":"Off-hand thrust",
}

# E picks once, before the approach. Landing (not pressing) changes
# the next choice. Don't make a runner stop short to throw an elbow.
static func finish_move(distance: float, previous: String) -> String:
	if distance < .965:
		return "turning_elbow" if previous != "turning_elbow" else "tornado"
	if distance < 1.724:
		if previous != "tornado": return "tornado"
		return "turning_elbow" if distance < 1.181 else "flying_side"
	return "flying_side" if previous != "flying_side" else "tornado"

static func is_armed(form: String) -> bool:
	return ROOM.has(form)

# Each of the three in turn. Fresh out of the scabbard the distance picks,
# and a turn that suits neither the distance nor the room is passed over.
static func armed_finish(weapon: String, distance: float, previous: String, fits: Callable) -> String:
	var row: Array=ARMED[weapon]
	var from:=row.find(previous)+1
	if from==0:
		if weapon=="sword":from=1 if distance<1.3 else (0 if distance<2.35 else 2)
		else:from=1 if distance<1.75 else (2 if distance<2.35 else 0)
	var spare:=""
	for i in 3:
		var id: String=row[(from+i)%3]
		if not fits.call(id):continue
		# The low turn is a poor way to cross a street and a long
		# running cut has no room to start chest to chest.
		if id=="crescent_cut" and distance>2.9 or id=="swallow_cut" and distance<1.05:
			if spare=="":spare=id
			continue
		return id
	return spare if spare!="" else "thrust"

# Leave enough room for a full length blade. Inside the point
# the shaft or the free palm arrives first, never a backwards thrust.
static func armed(clip: String, weapon: String, distance: float, power: bool) -> String:
	if weapon=="spear" and clip=="thrust":
		if distance>0. and distance<1.47:return "shaft"
		if power:return "high_lance"
	if weapon=="sword" and clip in ["cut","thrust"]:
		if distance>0. and distance<1.211:return "guard_palm"
		if power and clip=="cut":return "cleave"
	return clip

static func known(id: String) -> bool:
	return BEATS.has(id) or RECEIVED.has(id) or REACTION.has(id)

static func spacing(form: String, a, b) -> float:
	var reach: float=BEATS[form][2]
	if b!=null:
		reach*=clampf(.76*a._scale*a._me.wide+.24*b._scale*b._me.wide,.918,1.065)
		if form in ["spin","sickle","axe_kick","tornado"]:
			reach-=clampf((b._scale-a._scale)*.77,-.024,.096)
	return reach

static func choose(clip: String, history: String, keys: String, finish: bool, answer: bool, reply: bool, holding: bool, distance: float, across: float, incoming: String) -> String:
	if answer:
		if incoming in ["thrust","shaft"]:return "pole_check" if clip=="parry" else "pole_elbow"
		if incoming=="cut":return "sword_bind" if clip=="parry" else "hilt_turn"
		if incoming=="kick":return "leg_turn" if clip=="hip_throw" else "lift_palm"
		if clip=="catch_knee":return clip
		if clip=="hip_throw":return "reap"
		if incoming in ["jab","guard_palm","backfist"]:return "thread_palm"
		if clip=="parry" and incoming in ["shovel","low_cross"]:return "scoop"
		if clip=="parry" and incoming in ["hook","overhand","short_hook"]:return "high_guard"
		if clip=="wrist_palm" and incoming in ["cross","drive","low_cross"]:return "catch_elbow"
		return clip
	if finish:
		match clip:
			"smash":return "hammer"
			"palm":return "double_palm"
			"rising":return "shovel"
			"hook":return "short_hook"
			"kick":return "axe_kick"
	if holding and clip=="elbow":return "reverse_elbow"
	# Carry an open line out of a clinch or a deflection. A new press
	# takes over as the previous hand is withdrawing. Never grant a
	# second point of damage for the same button or replace a lesson.
	if clip in ["jab","cross","rib"] and keys.ends_with("L") and distance>.0 and distance<1.463 and absf(across)<.98:
		if history in ["reverse_elbow","catch_elbow","parry","scoop","wrist_palm","lift_palm","sword_bind","hilt_turn","backfist","centre_right"]:
			return "centre_left"
		if history in ["high_guard","thread_palm","pole_check","pole_elbow","centre_left"]:
			return "centre_right"
	match clip:
		"flying":
			if keys.ends_with("H") or history=="flying":return "switch_knee"
		"jab":
			if history in ["hook","jab","parry","catch_elbow","turn_left","wrist_palm"]:return "backfist"
		"cross":
			if history in ["jab","backfist"] and distance<1.23:return "folding_arm"
		"drive":
			if reply:return "chase"
			if keys.ends_with("H"):return "long_palm"
		"kick":
			if keys.ends_with("LLL"):return "sickle"
			if distance>0. and distance<1.121 and absf(across)<.88:return "stamp"
			if absf(across)>.88 or history in ["turn_right","turn_left","drive"]:return "side_kick"
		"smash":
			if history=="kick" or history=="cross":return "overhand"
		"slash":
			if history=="stab":return "return_cut"
	return clip

static func threat(actor: int, turn: int, danger: bool) -> Array:
	# The silhouettes of unanswerable blows start low, overhead or on one leg.
	var row: Array
	if danger:
		row=[["smash","overhand"],["sweep_low","sweep_low"],["kick","side_kick"],
			["smash","hammer"],["kick","sickle"],["kick","axe_kick"]]
	else:
		row=[["cross","cross"],["hook","hook"],["cross","low_cross"],["jab","jab"],
			["hook","short_hook"],["rising","shovel"],["drive","drive"],["cross","folding_arm"],["kick","kick"],
			["palm","palm"],["jab","backfist"]]
	return row[posmod(actor*(5 if danger else 3)+turn,row.size())]

# Less trained street opponents throw wide and over-commit. Only the
# practice fighters and the watch throw the high, spinning attacks.
static func drunken(style:int, turn:int, danger:bool) -> Array:
	var row:=[[["hook","hook"],["cross","cross"],["cross","low_cross"]],
		[["rising","shovel"],["cross","cross"],["palm","palm"]],
		[["hook","short_hook"],["jab","jab"],["drive","drive"]],
		[["jab","backfist"],["hook","hook"],["cross","folding_arm"]]]
	if danger:
		return ["smash","hammer" if (style+turn)%2 else "overhand"]
	return row[posmod(style,4)][posmod(turn,3)]
