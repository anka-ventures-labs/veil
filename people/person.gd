extends Node3D
## One person of the city. Feet at the origin, facing -Z.
##
##   const Person := preload("res://people/person.gd")
##   var p := Person.create("guard", 7)
##   p.move(velocity, crouched)      every frame, world space, metres a second
##   p.act("thrust") -> seconds      plays once, then the held pose returns
##   p.pose("talk")                  held until another pose
##   p.look_at_point(point or null)
##   p.fall(push)                    dies away from what hit them
##   p.limp(true)                    hangs loose, for being carried
##   p.detail(0 near, 1, 2 far)
##   p.head() -> Vector3             middle of the head, world space
##   p.seat = Callable               on a horse: gives the pose, see ride.gd
##
## Extras: p.wear("monk") changes clothes, p.hold("spear") puts a prop in the
## hands ("" for none), p.grip("R") is a node that follows a hand.
##
## A person is a skeleton with a few meshes on it, moved by the engine's own
## AnimationPlayer. What this file adds: which motion fits what is asked, feet
## that keep pace with the ground, and heads, eyes and lids that live.

const Stock := preload("res://people/stock.gd")
const BlendBake := preload("res://people/blend_bake.gd")
const PhoneMesh := preload("res://people/phone_mesh.gd")
const Knife := preload("res://people/knife.gd")
const Tumble := preload("res://people/tumble.gd")
const Fight := preload("res://people/fight.gd")
const Footwork := preload("res://people/footwork.gd")
const Mobile := preload("res://game/mobile.gd")
const ROLES := ["player", "soldier", "guard", "guard_captain", "imperial", "palace_master", "monk", "merchant", "trader",
	"servant", "farmer", "townsman", "townswoman", "elder",
	"noble_0", "noble_1", "noble_2", "noble_3", "noble_4", "noble_5",
	"zhou", "tian", "lan", "su", "qing", "vega", "pike", "cao", "mei", "hua", "yun", "fen", "zhen", "roshan", "nara", "ning", "yan", "wen", "feng"]
const POSES := ["winded", "idle", "guard", "talk", "listen", "sit", "kneel", "sweep", "carry_pole", "carry_basket",
	"carry_body", "carried", "aim", "ready", "work", "ladder", "search", "look_around", "frisk", "lid", "bandage", "hammer", "fiddle", "hold_her", "hold_him", "qi"]
## Seconds each one-shot lasts.
const ACTS := {"thrust": 1.1, "shoot": 0.9, "draw": 0.8, "cut": 0.9, "point": 1.6, "shout": 1.6,
	"look_around": 3.0, "grab": 2.2, "grabbed": 2.2, "mantle": 1.3, "door": 1.2, "pickup": 1.4,
	"search": 2.8, "throw": 1.0, "bow": 1.8, "startle": 0.7, "sit_down": 1.5, "stand_up": 1.4, "hit": 0.6,
	"jab": 0.42, "cross": 0.52, "hook": 0.62, "kick": 0.78, "dodge": 0.44, "slash": 0.56, "stab": 0.50, "eat": 1.6, "whistle": 1.0, "whirl": 1.6, "palm": 0.66, "elbow": 0.56, "spin": 0.92, "sweep_low": 0.90, "shoulder": 0.62, "hip_throw": 0.86, "twin": 0.94, "snap": 1.0, "slit": 1.5, "slit_by": 1.5}
## What each thing in the hands does to standing, going and being ready.
const ARMED := {
	"spear": {"idle": "guard", "guard": "guard", "ready": "level", "aim": "level", "gaits": ["walk_guard", "run_spear"]},
	"crossbow": {"guard": "ready", "ready": "ready", "aim": "aim", "idle": "ready", "gaits": ["walk_ready", "run_ready"]},
	"sword": {"ready": "sword", "aim": "sword"},
	"lantern": {"idle": "lantern", "guard": "lantern", "gaits": ["walk_lantern", "run"]},
	"basket": {"idle": "basket", "gaits": ["walk_basket", "run"]},
	"pole": {"idle": "pole", "gaits": ["walk_pole"]},
}
const PLAIN := {"sit": "sit", "kneel": "kneel", "sweep": "sweep", "carry_pole": "pole", "carry_basket": "basket", "carry_body": "haul", "carried": "carried",
	"aim": "aim", "ready": "ready", "work": "work", "ladder": "ladder", "search": "rummage", "look_around": "look_loop", "listen": "listen", "frisk": "frisk", "lid": "lid", "bandage": "bandage", "hammer": "hammer", "fiddle": "fiddle", "hold_her": "hold_her", "hold_him": "hold_him", "qi": "qi"}
const LONG := ["scholar", "official", "emperor", "master", "coat", "censor", "abbess", "monk", "robe_f"]
const _LONG_SET := {"scholar": true, "official": true, "emperor": true, "master": true, "coat": true, "censor": true, "abbess": true, "monk": true, "robe_f": true}
const _STILL_POSES := {"sit": true, "kneel": true, "sweep": true, "work": true, "search": true, "carried": true, "frisk": true, "lid": true, "bandage": true, "hammer": true, "fiddle": true, "hold_her": true, "hold_him": true, "qi": true}
const _SIT_CLIPS := {"sit": true, "kneel": true, "sit_f": true}
const _NO_PROP_CLIPS := {"cut": true, "draw": true, "thrust": true, "shoot": true, "aim": true, "ready": true, "walk_ready": true, "run_ready": true, "level": true}
const _SWORD_CLIPS := {"sword": true, "draw": true, "cut": true, "twin": true, "bound_arm": true, "opened": true}
const _GAITS_CROUCH := ["crouch_walk"]
const _GAITS_HAUL := ["walk_haul"]
const _GAITS_READY := ["walk_ready", "run_ready"]
const _GAITS_FEMALE := ["walk_slow_f", "walk_f", "run_f"]
const _GAITS_ELDER := ["walk_elder", "walk", "run"]
const _GAITS_MALE := ["walk_slow", "walk", "walk_fast", "run", "run_fast"]
## How a thing lies when nobody holds it, in its own frame: along what, what of
## it is up, from where to where it is long, and the two places it touches a
## floor at, each with the height of its middle line there.
const LIES := {
	"spear": [Vector3.UP, Vector3.RIGHT, -1.18, 1.42, -1.1, 0.017, 1.1, 0.017],
	"sword": [Vector3.UP, Vector3.RIGHT, -0.16, 0.775, 0.066, 0.037, 0.775, 0.004],
	"broom": [Vector3.UP, Vector3.BACK, -0.97, 0.72, -0.9, 0.029, 0.7, 0.013],
	"lantern": [Vector3.UP, Vector3.RIGHT, -0.35, 0.92, -0.35, 0.014, 0.6, 0.122],
	"crossbow": [Vector3.BACK, Vector3(-0.326, 0.945, 0.0), -0.3, 0.44, -0.046, 0.095, 0.3, 0.095],
	"rifle": [Vector3.BACK, Vector3.RIGHT, -0.38, 1.1, -0.3, 0.03, 0.9, 0.03],
	"pole": [Vector3.BACK, Vector3.UP, -0.91, 0.91, -0.8, 0.754, 0.8, 0.754],
	"basket": [Vector3.RIGHT, Vector3.UP, -0.18, 0.18, -0.15, 0.44, 0.15, 0.44],
	"fan": [Vector3.UP, Vector3.BACK, 0.0, 0.25, 0.0, 0.006, 0.24, 0.006],
}
const _WHOLE_SKIP_OVER := {"mantle": true, "grab": true, "grabbed": true, "slit": true, "slit_by": true, "snap": true, "sit_down": true, "stand_up": true}
const Joints25 := preload("res://people/v25/joints.gd")
## Frames between two updates by level, and when nobody can see them.
const EVERY := [1, 2, 5]
const UNSEEN := 12
## Metres from the middle of the body within which strands of hair are blended
## (lashes, loose hairs, beards), and beards are strands at all.
const STRANDS := 2.4
const BEARDS := 9.0

static var _sheath_xform: Transform3D = _make_sheath_xform()

static func _make_sheath_xform() -> Transform3D:
	var hilt := Vector3(-0.06, 0.55, 0.83).normalized()
	var edge := Vector3(1, 0, 0).cross(hilt).normalized()
	return Transform3D(Basis(hilt.cross(edge), hilt, edge), Vector3(0.205, 0.10, 0.10))

signal act_done(name: String)

var role := "townsman"
var seed := 0
var outfit := "townsman"
var dead := false
var height := 1.7

var _me: Dictionary
var _look_: Dictionary
var _rig := Node3D.new()
var _bones: Skeleton3D
var _player := AnimationPlayer.new()
## Optional initial LOD level hint for distant spawned NPCs (reset after create()).
static var initial_level := 0
## Adaptive far animation step multiplier set by game/pace.gd on phones (1..3).
static var far_anim_mult := 1
static var _cam_frame: int = -1
static var _cam_ref: Camera3D = null
static var _cam_pos: Vector3 = Vector3.ZERO
static var _cam_fwd: Vector3 = Vector3.FORWARD
static var _cam_right: Vector3 = Vector3.RIGHT
static var _cam_up: Vector3 = Vector3.UP
static var _cam_tan_v: float = 0.7
static var _cam_tan_h: float = 1.2
static var _cam_zoomed: bool = false
static var _cam_turn_id: int = 1
static var _cam_mark_pos: Vector3 = Vector3(1e9, 1e9, 1e9)
static var _cam_mark_fwd: Vector3 = Vector3.FORWARD
## Squared distance beyond which off-screen NPC rigs hide to skip GPU skinning.
static var cull_rig_d2: float = 18225.0
## Whether adaptive phone quality still allows directional shadows on characters.
static var shadows_enabled: bool = true
static var shadow_d2: float = 2025.0
## Adaptive LOD bias for phone gameplay characters (scaled by world.set_adaptive,
## never applied to close-up cutscenes within 1.8 m).
static var phone_lod_bias: float = 1.0
var _strands_mesh: MeshInstance3D = null
var _on_screen := false
var _off_cam_id: int = -1
var _cam_d2 := 0.0
var _near: Array[MeshInstance3D] = []
var _far: MeshInstance3D
var _far_mesh_key := ""
var _level := 0
var _scale := 1.0

var _rng := RandomNumberGenerator.new()
var _held := "idle"
var _share := -1.0
var _raised := ""
var _up_as := "fists"
var _up := 0.0
var _blade: Node3D
var _other: Node3D
## What fell out of the hand, until somebody takes it.
var dropped: Node3D
## His sword is out of the scabbard, and not in his hand either.
var _shed := false
var _tumble: RefCounted
## What a blow does to him on top of whatever he does: how far chest and head are
## bent out of it, as axis times angle, and how fast. They spring back.
var _reel := Vector3.ZERO
var _reel_v := Vector3.ZERO
var _whip := Vector3.ZERO
var _whip_v := Vector3.ZERO
## Planted feet and the wrist held during a paired counter.
var _feet: Footwork
var _grounded := false
var _partner: Node3D
var _grip_at := Vector3.INF
var _clip := ""
var _act := ""
var _act_left := 0.0
# An attack follows the same clock as the motor until extension. A release
# keeps that pose through the current draw, then plays the follow-through.
# Recorded weapon clips have different lengths and points of extension.
const WEAPON_CONTACT := {"thrust": 0.43, "cut": 0.46}
var _from_pose: Array[Quaternion] = []
var _from_hip := Vector3.ZERO
var _blend_elapsed := 0.0
var _blend_span := 0.0
var _in_combat := false
# Sample the outgoing motion only on the player. Express the velocity in
# local space so it stays useful as the entire character changes facing.
const LINKS := ["Pelvis", "Spine", "Spine1", "Spine2", "Neck", "Head",
	"L UpperArm", "R UpperArm", "L Forearm", "R Forearm", "L Thigh", "R Thigh"]
var _prior := {}
var _prior_hip := Vector3.ZERO
var _sample_dt := 0.0
var _spin := {}
var _hip_velocity := Vector3.ZERO
var _leading := 0.0
var _turning := 0.0
var _strike_time := -1.0
var _release := false
var _over := {}
var _velocity := Vector3.ZERO
var _crouched := false
var _turned := 0.0
var _backward := false
var _owed := 0.0
var _count := 0
var _step := 0.0
var _settling := 0.0
## Height, in the world, of the foot of the ladder he is on: then hands and
## feet go by its rungs and not by the clock. INF: no rungs, or none known.
var rung_from := INF
## Metres from one rung to the next.
const RUNG := 0.29

## On horseback: called for every picture, it says where seat, hands and feet
## are. See ride.gd. Without one he stands on his own feet.
var seat := Callable()
# A cinematic pose can provide dialogue and eye performance at render
# rate without changing any combat or locomotion animation.
var perform := Callable()
var _rests := {}

var _look = null
var _gaze := Vector2.ZERO
var _aim_eye := Vector2.ZERO
var _dart := 0.0
var _glance := Vector2.ZERO
var _notice := 0.0
var _blink := 0.0
var _next_blink := 1.0
var _jaw := 0.0
var _time := 0.0

var _prop := ""
var _prop_node: Node3D
var _catch_from := Transform3D.IDENTITY
var _catch_left := .0
const CATCH_TIME := .155

var _prop_name := ""
var _sheath: MeshInstance3D
var _grips := {}
var _limp := false
var _still := false
var _frozen_parts := {}
var _freeze_queue: Array[MeshInstance3D] = []
var _freeze_posed := false
var _freeze_wait := 0
var _id := {}
var _paused_process := false
var _is_male := true
var _is_old := false
var _wide := 1.0
var _dress_long := false
var _idle_speed := 1.0
var _rig_scale_vec := Vector3.ONE
var _rig_turned := NAN
var _v25_has_sight := false
## The middle of a performer's left eyeball, in the frame of this one's head.
var _eyeball := Vector3.ZERO
var _chosen_held := ""
var _chosen_crouched := false
var _chosen_raised := ""
var _chosen_prop := ""
var _prop_checked_clip := ""
var _hand_xform_l := Transform3D.IDENTITY
var _hand_xform_r := Transform3D.IDENTITY
var _spine2_rest_offset := Vector3.ZERO
var _rest_r_eye := Vector3.ZERO
var _rest_l_eye := Vector3.ZERO
var _off_r_blink_top := Vector3.ZERO
var _off_r_blink_bot := Vector3.ZERO
var _off_l_blink_top := Vector3.ZERO
var _off_l_blink_bot := Vector3.ZERO
var _b_pelvis: int = -1
var _b_spine: int = -1
var _b_spine1: int = -1
var _b_spine2: int = -1
var _b_neck: int = -1
var _b_head: int = -1
var _b_l_upper: int = -1
var _b_l_fore: int = -1
var _b_l_hand: int = -1
var _b_r_hand: int = -1
var _b_l_foot: int = -1
var _b_r_foot: int = -1
var _b_l_calf: int = -1
var _b_r_calf: int = -1
var _b_l_eye: int = -1
var _b_r_eye: int = -1
var _b_mjaw: int = -1
var _b_r_blink_top: int = -1
var _b_r_blink_bot: int = -1
var _b_l_blink_top: int = -1
var _b_l_blink_bot: int = -1
var _b_links: PackedInt32Array = PackedInt32Array()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE:
		if _paused_process and is_inside_tree() and is_visible_in_tree() and (not _still or not _freeze_queue.is_empty() or _act_left > 0.0 or _tumble != null):
			_paused_process = false
			_on_screen = false
			set_process(true)


func _wake() -> void:
	if _paused_process and (not is_inside_tree() or is_visible_in_tree() or not _freeze_queue.is_empty() or _act_left > 0.0 or _tumble != null):
		_paused_process = false
		set_process(true)


static func create(role_: String, seed_: int) -> Node3D:
	Stock.open()
	var p := new()
	p.role = role_ if role_ in ROLES else "townsman"
	p.outfit = p.role
	p.seed = seed_
	p._level = clampi(initial_level, 0, 2) if p.role != "player" else 0
	initial_level = 0
	p._build()
	return p


func move(velocity: Vector3, crouched := false) -> void:
	_velocity = velocity
	_crouched = crouched


## `quick` times as fast as it was recorded.
func act(name_: String, quick := 1.0, travel := 0.0, turn := 0.0) -> float:
	if not _frozen_parts.is_empty() or not _freeze_queue.is_empty(): _thaw_dead()
	_chosen_held = ""
	if _flow and not dead and _flow.owns(name_):
		# V25 owns its pose and clock, including recovery. The old whole-body
		# clip player remains available for ordinary navigation and story use.
		_turning=turn
		_turned=0.
		_leading=0.
		_partner=null
		_from_pose.clear()
		_grounded=false
		_strike_time=-1.
		_release=false
		_over={}
		_act=name_
		_clip=name_
		_act_left=_flow.start(name_,quick,travel,turn)
		_wake()
		return _act_left
	var whole := Fight.CONTACT.has(name_) or WEAPON_CONTACT.has(name_) or name_ == "dodge" or name_ in Fight.SLIPS or name_ in Fight.REACTIONS
	if dead or not (whole or ACTS.has(name_)): return 0.0
	_spin.clear()
	_hip_velocity = Vector3.ZERO
	_leading = 0.0
	_turning = turn if role == "player" and Fight.CONTACT.has(name_) else 0.0
	if role == "player" and (Fight.CONTACT.has(_act) or _act in Fight.SLIPS) and (Fight.CONTACT.has(name_) or name_ in Fight.SLIPS) and _sample_dt > 0.001:
		_hip_velocity = ((_bones.get_bone_pose_position(_b_pelvis) - _prior_hip) / _sample_dt).limit_length(1.8)
		for id: int in _prior:
			var delta: Quaternion = (_bones.get_bone_pose_rotation(id) * (_prior[id] as Quaternion).inverse()).normalized()
			if delta.w < 0.0: delta = -delta
			if delta.w < 0.999999:
				_spin[id] = delta.get_axis() * minf(11.0, delta.get_angle() / _sample_dt)
	_sample_dt = 0.0
	_partner = null
	_grounded = whole and name_ != "dodge" and not seat.is_valid()
	if _grounded:
		if _feet == null: _feet = Footwork.new(_bones)
		_feet.start(_world(), travel, turn)
	var clip := name_
	var length: float = (Fight.MOVES[name_][0] if whole and Fight.MOVES.has(name_) else ACTS[name_]) / quick
	_strike_time = -1.0
	_release = false
	_from_pose.clear()
	_act = name_
	_act_left = length
	_wake()
	if name_ == "grabbed" or name_ == "slit_by": _drop_prop()
	if (seat.is_valid() or _pace() > 0.3 and not whole) and not _WHOLE_SKIP_OVER.has(name_):
		# On the move the legs go on walking and only the body acts.
		_over = {"clip": clip, "time": 0.0, "speed": Stock.motions.get_animation(clip).length / length}
		return length
	_over = {}
	if whole:
		# Start from what was actually drawn, including a half-played recoil
		# or a turn. A cross-fade between two animation clocks loses that pose.
		_blend_elapsed = 0.0
		if name_ in Fight.REACTIONS: _blend_span = 0.05
		elif Fight.RECEIVES.has(name_) or name_ in Fight.RECEIVES.values(): _blend_span = 0.074
		elif not _spin.is_empty(): _blend_span = lerpf(0.104, 0.132, smoothstep(0.45, 2.4, absf(turn)))
		else: _blend_span = 0.086 if whole and name_ != "dodge" else 0.115
		_from_hip = _bones.get_bone_pose_position(_b_pelvis)
		for i in _bones.get_bone_count(): _from_pose.append(_bones.get_bone_pose_rotation(i))
		_from_pose[_b_pelvis] = Quaternion(Vector3.UP, _turned) * _from_pose[_b_pelvis]
		_turned = 0.0
		_up = 0.0
		_owed = 0.0
	_play(clip, 0.0 if whole else 0.14, Stock.motions.get_animation(clip).length / length)
	_player.seek(0.0)
	return length


func _carry_pose(dt: float) -> void:
	if _from_pose.is_empty(): return
	_blend_elapsed += dt
	var weight: float = smoothstep(0.0, _blend_span, _blend_elapsed)
	if _strike_time >= 0.0:
		# A quick reply must still arrive at the exact authored contact pose.
		var limit: float = _blend_span
		if not _spin.is_empty(): limit = float(Fight.CONTACT[_act]) * 0.82
		weight = maxf(weight, smoothstep(0.0, limit, _strike_time))
	if weight >= 1.0 or dead:
		_from_pose.clear()
		return
	var hip: int = _b_pelvis
	# The first frames still retract the outgoing fist. Fade its velocity
	# before the next limb extends, without blending away the contact.
	var carry: float = 0.048 * (1.0 - exp(-_blend_elapsed / 0.048))
	_bones.set_bone_pose_position(hip, (_from_hip + _hip_velocity * carry).lerp(_bones.get_bone_pose_position(hip), weight))
	var has_spin: bool = not _spin.is_empty()
	for i in _from_pose.size():
		var source: Quaternion = _from_pose[i]
		if has_spin and _spin.has(i):
			var speed: Vector3 = _spin[i]
			source = Quaternion(speed.normalized(), speed.length() * carry) * source
		_bones.set_bone_pose_rotation(i, source.slerp(_bones.get_bone_pose_rotation(i), weight))


func lead_turn(angle: float) -> void:
	_leading = angle


func _pivot_pose() -> void:
	if not _grounded or not Fight.CONTACT.has(_act) or _act != _clip: return
	var amount: float = _leading
	if _strike_time >= 0.0:
		var phase: float = _strike_time / float(Fight.CONTACT[_act])
		amount = _turning * smoothstep(0.0, 0.34, phase) * (1.0 - smoothstep(0.34, 0.86, phase))
	if absf(amount) < 0.001: return
	# Spot the next opponent first. The shoulders trail the pivot briefly
	# while the knees compress to drive the change of direction.
	var bias: float = clampf(amount / 2.3, -1.0, 1.0)
	_bones.set_bone_pose_position(_b_pelvis, _bones.get_bone_pose_position(_b_pelvis) + Vector3.DOWN * (0.048 * absf(bias)))
	_bones.set_bone_pose_rotation(_b_spine, Quaternion(Vector3.UP, bias * -0.11) * _bones.get_bone_pose_rotation(_b_spine))
	_bones.set_bone_pose_rotation(_b_spine1, Quaternion(Vector3.UP, bias * -0.09) * _bones.get_bone_pose_rotation(_b_spine1))
	_bones.set_bone_pose_rotation(_b_neck, Quaternion(Vector3.UP, bias * 0.37) * _bones.get_bone_pose_rotation(_b_neck))
	_bones.set_bone_pose_rotation(_b_head, Quaternion(Vector3.UP, bias * 0.33) * _bones.get_bone_pose_rotation(_b_head))


func strike_frame(clip: String, share: float) -> void:
	if dead or _act != clip or _clip != clip: return
	var contact: float = Fight.CONTACT.get(clip, WEAPON_CONTACT.get(clip, 0.0))
	if contact <= 0.0: return
	if _flow:
		_flow.set_phase(self,share)
		_strike_time=share*contact
		_act_left=_flow.remaining()
		if share>=1.:
			_place()
			_from_pose.clear()
			_flow.contact_frame(self)
			_release=true
		return
	_strike_time = share * contact
	_act_left = (_player.current_animation_length - _strike_time) / _player.speed_scale
	if share >= 1.0:
		# Read the striking bone now, even if this physics tick has no render.
		_from_pose.clear()
		_player.seek(_strike_time, true)
		_adjust_contact()
		_place()
		_release = true


func pair_with(other: Node3D) -> void:
	_partner = other
	_grip_at = Vector3.INF


## The hand guides a live wrist. Clamp at the lengths of the two arm
## bones, so the link breaks naturally if either fighter moves away.
func _guide_wrist(target: Vector3, weight: float) -> void:
	var upper: int = _b_l_upper
	var lower: int = _b_l_fore
	var hand: int = _b_l_hand
	var shoulder: Vector3 = _bones.get_bone_global_pose(upper).origin
	var wrist: Vector3 = _bones.get_bone_global_pose(hand).origin
	var goal: Vector3 = _world().affine_inverse() * target
	if goal.distance_squared_to(shoulder) > 0.7744: return # 0.88^2
	var to: Vector3 = wrist.lerp(goal, weight)
	var parent: Basis = _bones.get_bone_global_pose(_bones.get_bone_parent(upper)).basis
	var arm: Array = Fight._limb(shoulder, to, _bones.get_bone_rest(lower).origin, _bones.get_bone_rest(hand).origin, Vector3(0.76, -1, -0.32), Vector3.FORWARD)
	_bones.set_bone_pose_rotation(upper, (parent.inverse() * (arm[0] as Basis)).get_rotation_quaternion())
	_bones.set_bone_pose_rotation(lower, ((arm[0] as Basis).inverse() * (arm[1] as Basis)).get_rotation_quaternion())


func _adjust_contact() -> void:
	if not _grounded or dead or _act == "" or _clip != _act: return
	var contact: float = Fight.CONTACT.get(_clip, WEAPON_CONTACT.get(_clip, 0.0))
	var t := _player.current_animation_position
	_feet.pose(_world(), _clip, t, contact, _player.current_animation_length)
	if _flow or not is_instance_valid(_partner) or contact <= 0.0: return
	if _partner._act == Fight.RECEIVES.get(_clip):
		_grip_at = _partner.limb("R Hand")
	if _grip_at != Vector3.INF and t < contact + 0.085:
		var grip := smoothstep(0.24, 0.69, t / contact)
		_guide_wrist(_grip_at, grip * (1.0 - smoothstep(contact, contact + 0.085, t)))


func interrupt_strike() -> void:
	if _strike_time < 0.0: return
	if _flow:_flow.interrupt()
	_partner = null
	_grounded = false
	_from_pose.clear()
	_release = false
	_strike_time = -1.0
	_act_left = 0.0
	_act = ""


func pose(name_: String) -> void:
	if not name_ in POSES: return
	_held = name_
	if name_ != "carried" and _limp: limp(false)


## A pose that goes by something else than the clock: how far through it he is, 0 to 1.
func at(share: float) -> void:
	_share = share


## Hands up to fight, over whatever the legs do: "", "fists" or "block".
func raise(how: String) -> void:
	_raised = how


## Struck from somewhere, `way` where the blow goes, in the world. A blow to the
## "head" throws the head back and the chest after it, one to the "body" folds
## him over it, one from the "side" turns him. `much`: 1 is a good punch.
func reel(way: Vector3, much: float, where := "head", side := 1.0) -> void:
	if dead or not is_inside_tree(): return
	if not _frozen_parts.is_empty() or not _freeze_queue.is_empty(): _thaw_dead()
	if _flow:
		_flow.recoil(way, much, where != "body", side)
		return
	# Bones look along +Z, people along -Z.
	var b := global_basis.inverse() * way
	b = Vector3(-b.x, 0.0, -b.z).normalized()
	var over := Vector3.UP.cross(b)
	match where:
		"head":
			_whip_v += over * 13.0 * much
			_reel_v += over * 5.0 * much
		"body":
			# Round the fist: the middle goes back, so the head comes forward.
			_reel_v -= over * 9.0 * much
			_whip_v -= over * 4.0 * much
		"side":
			_whip_v += (over * 5.0 + Vector3.UP * (13.0 * side)) * much
			_reel_v += (over * 3.0 + Vector3.UP * (7.0 * side)) * much


func _swayed(dt: float) -> void:
	var sq_sum: float = _reel.length_squared() + _reel_v.length_squared() + _whip.length_squared() + _whip_v.length_squared()
	if sq_sum < 0.000001: return
	if _reel.length() + _reel_v.length() + _whip.length() + _whip_v.length() < 0.004: return
	# Two small steps, or a long frame would throw it off its spring.
	var h: float = minf(dt, 0.05) * 0.5
	for i in 2:
		_reel_v += (-_reel * 150.0 - _reel_v * 15.0) * h
		_reel += _reel_v * h
		_whip_v += (-_whip * 230.0 - _whip_v * 16.0) * h
		_whip += _whip_v * h
	_reel = _reel.limit_length(0.75)
	_whip = _whip.limit_length(0.95)
	var reel_len: float = _reel.length()
	if reel_len > 0.001:
		var bend := Quaternion(_reel / reel_len, reel_len / 3.0)
		_bones.set_bone_pose_rotation(_b_spine, bend * _bones.get_bone_pose_rotation(_b_spine))
		_bones.set_bone_pose_rotation(_b_spine1, bend * _bones.get_bone_pose_rotation(_b_spine1))
		_bones.set_bone_pose_rotation(_b_spine2, bend * _bones.get_bone_pose_rotation(_b_spine2))
	var whip_len: float = _whip.length()
	if whip_len > 0.001:
		var snap := Quaternion(_whip / whip_len, whip_len * 0.5)
		_bones.set_bone_pose_rotation(_b_neck, snap * _bones.get_bone_pose_rotation(_b_neck))
		_bones.set_bone_pose_rotation(_b_head, snap * _bones.get_bone_pose_rotation(_b_head))


## Where a hand or a foot is, in the world: "L Hand", "R Foot".
func limb(name_: String) -> Vector3:
	return (_world() * _bones.get_bone_global_pose(_id[name_] as int)).origin


## Between the lips, in the world. Measured on the heads: where the line of the
## mouth lies in the middle of the face, before the bone of the head.
func mouth() -> Vector3:
	return (_world() * _bones.get_bone_global_pose(_b_head)) * (Vector3(0, 0.022, 0.120) if _is_male else Vector3(0, 0.024, 0.1145))


## A knife in the right hand, or none.
func knife(on: bool) -> void:
	if on == (_blade != null): return
	if not on:
		_blade.queue_free()
		_blade = null
		return
	_blade = Knife.make()
	_rig.add_child(_blade)


## A second sword, in the left hand.
func second(on: bool) -> void:
	if on == (_other != null): return
	if not on:
		_other.queue_free()
		_other = null
		return
	_other = _thing("sword")
	_rig.add_child(_other)


func look_at_point(point) -> void:
	_look = point


## Knocked off his feet by something with a force: `push` metres a second, at
## the point `where`, with the speed he had. See tumble.gd.
func tumble(push: Vector3, where: Vector3, speed := Vector3.ZERO) -> void:
	if dead or not is_inside_tree(): return
	_rig.show()
	_thaw_dead()
	interrupt_strike()
	dead = true
	_act = ""
	_over = {}
	_look = null
	_drop_prop()
	knife(false)
	_still = false
	_place()
	if _flow: _lids(.94, .56)
	_tumble = Tumble.new(_bones, _world(), speed, push, where)
	_tumble.fitted = true
	if _flow: _flow.release_fall(self, _tumble, push, where)
	_wake()


func _tumbling(dt: float) -> void:
	if _flow and _flow.follow_throw(self, _tumble, dt): return
	_tumble.tick(dt, get_world_3d().direct_space_state)
	if _tumble.done:
		# He now is where he lies.
		var on: Vector3 = _tumble.at[0]
		var under := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(on + Vector3(0, 0.3, 0), on - Vector3(0, 1.5, 0), 1))
		if get_parent().has_method("laid"): get_parent().laid(under.position if under else on)
		_tumble.pose(_bones, _world())
		_place()
		_tumble = null
		_still = true
		_begin_freeze_dead()
		return
	_tumble.pose(_bones, _world())
	if _flow: _flow.fall_frame(dt, _tumble.time)
	# Scabbard, knife and whatever hangs on a hand go with him all the way down.
	_place()


## `push` points the way the blow goes, world space.
func fall(push: Vector3) -> void:
	if dead: return
	_rig.show()
	_thaw_dead()
	interrupt_strike()
	dead = true
	_act = ""
	_over = {}
	_look = null
	_play(_falls_as(push), 0.10, 1.0)
	_drop_prop()
	_still = false
	_wake()


func _falls_as(push: Vector3) -> String:
	var way := (global_basis.inverse() if is_inside_tree() else Basis.IDENTITY) * push
	var clip := "fall_back" if way.z >= 0.0 else "fall_front"
	if absf(way.x) > absf(way.z) * 1.4: clip = "fall_right" if way.x > 0.0 else "fall_left"
	elif seed % 2 == 1: clip += "_b"
	return clip


## Would he come to lie on steps, over an edge, through a wall or a bench? The
## recorded falls know level ground and nothing else.
func _rough(clip: String) -> bool:
	var way := global_basis.z
	if clip.begins_with("fall_front"): way = -way
	elif clip.begins_with("fall_right"): way = global_basis.x
	elif clip.begins_with("fall_left"): way = -global_basis.x
	return not _lies_level(way)


## The way nearest to `push` in which there is level ground to come to lie on.
func way_down(push: Vector3) -> Vector3:
	var way := (push * Vector3(1, 0, 1)).normalized()
	for turn: float in [0.0, 0.8, -0.8, 1.57, -1.57]:
		if _lies_level(way.rotated(Vector3.UP, turn)): return way.rotated(Vector3.UP, turn)
	return way


func _lies_level(way: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var at := global_position
	for high: float in [0.25, 0.7]:
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * high, at + Vector3.UP * high + way * 1.95, 1)): return false
	var side := way.cross(Vector3.UP) * 0.3
	for off: Vector3 in [Vector3.ZERO, way * 0.45, way * 0.9 + side, way * 0.9 - side, way * 1.35, way * 1.75]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + off + Vector3.UP * 0.6, at + off - Vector3.UP * 0.6, 1))
		if hit.is_empty() or absf(hit.position.y - at.y) > 0.075: return false
	return true


## From the pose he has now, down onto whatever is under him.
func _settle() -> void:
	_place()
	_tumble = Tumble.new(_bones, _world(), Vector3.ZERO, Vector3.ZERO, global_position)
	_tumble.fitted = true
	_tumble.lift(get_world_3d().direct_space_state)


## A recorded fall leaves him a step or two from where he stood. Whoever keeps
## his place is told where the body is, and the body stays there.
func _laid() -> void:
	if not is_inside_tree() or not get_parent().has_method("laid"): return
	var hip := _bones.get_bone_pose_position(_b_pelvis)
	var on := _world() * hip
	var under := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(on + Vector3(0, 0.4, 0), on - Vector3(0, 1.5, 0), 1))
	get_parent().laid(under.position if under else Vector3(on.x, global_position.y, on.z))
	_bones.set_bone_pose_position(_b_pelvis, _world().affine_inverse() * on)


## Head, chest, hips, knees and feet of one who is down, in the world.
func lying() -> PackedVector3Array:
	var out := PackedVector3Array([head(), limb("Spine2"), limb("Pelvis")])
	for part: String in ["Calf", "Foot"]: out.append((limb("L " + part) + limb("R " + part)) * 0.5)
	return out


## On: over the shoulder of whoever stands at the point the game carries them
## from. Off: laid down where the person's origin is.
func limp(on := true) -> void:
	_rig.show()
	_thaw_dead()
	dead = true
	_tumble = null
	_limp = on
	_still = false
	_act = ""
	_drop_prop()
	if on: _play("carried", 0.0, 1.0)
	else:
		_play("fall_back" if seed % 2 == 0 else "fall_front", 0.0, 1.0)
		_player.seek(_player.current_animation_length - 0.02, true)
		if is_inside_tree() and _rough(_clip): _settle()
	_place()
	_wake()


func detail(level: int) -> void:
	if _v25_body: level = 0 # The five principals stay fitted throughout the brawl.
	level = clampi(level, 0, 2)
	# Through a scope the farthest are as large as people across a street.
	if level == 2 and is_inside_tree():
		_refresh_cam(self)
		if _cam_zoomed: level = 1
	if level == _level and (_far != null or level == 0): return
	_level = level
	_show_level()


func head() -> Vector3:
	return _world() * (_bones.get_bone_global_pose(_b_head) * Vector3(0, 0.085, 0.02))


func grip(side: String) -> Node3D:
	if not _grips.has(side):
		var n := Node3D.new()
		_rig.add_child(n)
		_grips[side] = n
		n.transform = _hand(side)
	return _grips[side]


func wear(outfit_: String) -> void:
	outfit = outfit_
	_dress()


## "", spear, crossbow, sword, lantern, basket, pole, broom, fan, rifle
func release_collar() -> void:
	if _act in ["grab", "grabbed"]:
		_act_left = .0
		_act = ""
		_over.clear()


func catch_weapon(from: Transform3D) -> void:
	release_collar()
	pose("ready")
	_catch_from = from
	_catch_left = CATCH_TIME
	_show_prop()
	if _prop_node: _prop_node.global_transform = from
	_wake()


func hold(prop: String) -> void:
	_catch_left = .0
	_prop = prop
	_chosen_held = ""
	_prop_checked_clip = ""
	_shed = false
	if _sheath: _sheath.queue_free(); _sheath = null
	if prop == "sword":
		_sheath = _thing("scabbard")
		var blade := _thing("sword")
		_sheath.add_child(blade)
		blade.transform = Transform3D(Basis(Vector3.BACK, PI), Vector3(0, 0.07, 0))
		_rig.add_child(_sheath)
	_show_prop()


# ---------------------------------------------------------------- putting together

func _build() -> void:
	name = "%s_%d" % [role, seed]
	_rng.seed = hash([role, seed, "life"])
	_me = Stock.body(role, seed)
	height = _me.height
	_is_male = _me.sex == "m"
	_is_old = _me.old
	_wide = _me.wide
	_idle_speed = 0.92 + 0.16 * fposmod(seed * 0.37, 1.0)
	# The recorded bodies stand 1.81 and 1.74 m tall.
	_scale = height / (1.81 if _is_male else 1.74)
	_rig_scale_vec = Vector3(_scale * _wide, _scale, _scale * _wide)
	_rig.rotation.y = PI
	_rig.scale = _rig_scale_vec
	_rig_turned = 0.0
	add_child(_rig)
	_bones = Stock.skeleton(_me.sex)
	_rig.add_child(_bones)
	for b in ["Pelvis", "Spine", "Spine1", "Spine2", "Neck", "Head", "R Forearm", "L Forearm", "L UpperArm", "R UpperArm", "REye", "LEye", "MJaw", "REyeBlinkTop", "LEyeBlinkTop", "REyeBlinkBottom", "LEyeBlinkBottom", "L Hand", "R Hand", "L Foot", "R Foot", "R Calf", "L Calf", "R Thigh", "L Thigh"]:
		_id[b] = _bones.find_bone(b)
	_b_pelvis = _id["Pelvis"]
	_b_spine = _id["Spine"]
	_b_spine1 = _id["Spine1"]
	_b_spine2 = _id["Spine2"]
	_b_neck = _id["Neck"]
	_b_head = _id["Head"]
	_b_l_upper = _id["L UpperArm"]
	_b_l_fore = _id["L Forearm"]
	_b_l_hand = _id["L Hand"]
	_b_r_hand = _id["R Hand"]
	_b_l_foot = _id["L Foot"]
	_b_r_foot = _id["R Foot"]
	_b_l_calf = _id["L Calf"]
	_b_r_calf = _id["R Calf"]
	_b_l_eye = _id["LEye"]
	_b_r_eye = _id["REye"]
	_b_mjaw = _id["MJaw"]
	_b_r_blink_top = _id["REyeBlinkTop"]
	_b_r_blink_bot = _id["REyeBlinkBottom"]
	_b_l_blink_top = _id["LEyeBlinkTop"]
	_b_l_blink_bot = _id["LEyeBlinkBottom"]
	_b_links.resize(LINKS.size())
	for li in LINKS.size(): _b_links[li] = _id[LINKS[li]]
	_rest_r_eye = _bones.get_bone_rest(_b_r_eye).origin
	_rest_l_eye = _bones.get_bone_rest(_b_l_eye).origin
	_off_r_blink_top = _bones.get_bone_rest(_b_r_blink_top).origin - _rest_r_eye
	_off_r_blink_bot = _bones.get_bone_rest(_b_r_blink_bot).origin - _rest_r_eye
	_off_l_blink_top = _bones.get_bone_rest(_b_l_blink_top).origin - _rest_l_eye
	_off_l_blink_bot = _bones.get_bone_rest(_b_l_blink_bot).origin - _rest_l_eye
	var hl: Dictionary = Stock.facts.hands["L"]
	var hr: Dictionary = Stock.facts.hands["R"]
	_hand_xform_l = Transform3D(hl.own, hl.palm)
	_hand_xform_r = Transform3D(hr.own, hr.palm)
	var rest_sum := Vector3.ZERO
	var sb: int = _b_spine2
	while sb >= 0:
		rest_sum += _bones.get_bone_rest(sb).origin
		sb = _bones.get_bone_parent(sb)
	_spine2_rest_offset = Vector3(0.165, 1.47, 0.0) - rest_sum
	_bones.set_bone_pose_scale(_b_head, Vector3.ONE * _me.skull)
	_frame()
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_player.add_animation_library("", Stock.motions)
	_rig.add_child(_player)
	_next_blink = _rng.randf_range(0.3, 4.0)
	_time = _rng.randf() * 50.0
	_count = _rng.randi() % 60
	_dress()
	_choose()
	_player.seek(_rng.randf() * _player.current_animation_length)
	_advance(0.001)


# Fitted bodies keep the garment chains and use the V25 combat driver.
# The fitted face and hands sit on the existing skeleton. Keep the original
# pieces nearby for LOD transitions, preserving garments, props and cutscene IK.
var cast_key := ""
var background_cast := false
var cast_mesh: ArrayMesh
var _cast_parts: Array[MeshInstance3D] = []
var _base_parts: Array[MeshInstance3D] = []
var _base_face: MeshInstance3D
var _crown := {}
var _cast_pair: Array = []
var _cast_skin: Skin
var _run_library := ""

static func _performer_mesh(source: ArrayMesh, face: bool) -> ArrayMesh:
	var work := PhoneMesh.performer(source, face) if Mobile.on() else source
	if RenderingServer.get_current_rendering_method() != "gl_compatibility": return work
	return BlendBake.merge_surfaces(work, face)


func apply_cast(pair: Array) -> void:
	if pair.is_empty() or pair[0].get_meta("actor") != cast_key or pair[0].get_meta("sex") != _me.sex: return
	_thaw_dead()
	if cast_mesh: remove_cast()
	if _near.is_empty(): _build_near()
	for style: String in _look_.gear:
		if not style.begins_with("gear_f_") or style in ["gear_f_scarf", "gear_f_cap", "gear_f_winged"]: continue
		for m in _near:
			var orig: Mesh = m.get_meta("base_mesh", m.mesh)
			if orig == Stock.mesh(style) or orig == Stock.strands(_look_.head, _look_.gear):
				_crown[m] = m.mesh
				m.mesh = preload("res://people/v25/headwear.gd").crown(m.mesh, style, cast_key == Cast32.SQUAD.vega)
	_cast_pair = pair
	cast_mesh = pair[0]
	# Keep the eye colour per actor, share the same compiled iris program.
	for i in cast_mesh.get_surface_count():
		var mat := cast_mesh.surface_get_material(i) as ShaderMaterial
		if mat and mat.shader.is_built_in():
			var iris := preload("res://people/v32/iris.gdshader")
			if mat.shader.code == iris.code: mat.shader = iris
	_base_face = _v25_face
	if not _cast_skin:
		_cast_skin = _flow.body.skin if _flow else preload("res://people/v25/anatomy.gd").new(self).skin
	var coat := _near[0]
	var body := _put(_performer_mesh(cast_mesh, false), null)
	_v25_face = _put(_performer_mesh(pair[1], true), null)
	_cast_parts.assign([body, _v25_face])
	for part in _cast_parts:
		part.skin = _cast_skin
		part.layers = coat.layers
		part.cast_shadow = coat.cast_shadow
		_near.append(part)
	if not _v25_body: _shape(coat)
	var face := _face_material(pair[1].surface_get_material(0), true)
	_v25_face.set_surface_override_material(0, face)
	if _flow: _flow.body.mat = face
	_v25_has_sight = true
	_find_eyes()
	# Veil's combs were cut for a narrower head: her own hair fills in above the ears.
	if cast_key == Cast32.SQUAD.vega: _show_nape()
	# Keep only the small run clips on the actor when its face leaves the
	# camera. AnimationPlayer can still be blending from a previous clip.
	# Removing a library during play invalidates playback before gait seek.
	_run_library = "fit_" + cast_key
	if not _player.has_animation_library(_run_library):
		_player.add_animation_library(_run_library, pair[2])
	_show_level()


func remove_cast() -> void:
	if not cast_mesh: return
	_thaw_dead()
	for part in _cast_parts:
		_near.erase(part)
		part.hide()
		part.queue_free()
	for m: MeshInstance3D in _crown: m.mesh = _crown[m]
	_crown.clear()
	_cast_parts.clear()
	_cast_pair = []
	if _nape and not _v25_body: _nape.hide()
	cast_mesh = null
	if not _v25_body and not _near.is_empty(): _shape(_near[0])
	_v25_face = _base_face
	_v25_has_sight = _v25_body != null and _v25_body.has_meta("sight")
	if _flow: _flow.body.mat = _base_face.get_surface_override_material(0) if _base_face else null
	_run_library = ""
	_show_level()


var _flow
var _v25_body: ArrayMesh
var _v25_head: ArrayMesh
var _v25_face: MeshInstance3D
var _v25_effort := 0.0
var _v25_hat := ""
var _v25_grips := []
var _groom: MeshInstance3D
var _nape: MeshInstance3D
var _filmed := false
const Cast32 := preload("res://people/v32/cast.gd")
const Grip25 := preload("res://people/v25/grip.gd")
const Carry25 := preload("res://people/v25/carry.gd")
var _carry: RefCounted = null

# Preserve individual faces and disguises on the rest of the cast. They
# receive the combat driver when they actually participate in melee.
## Whoever is close enough to be read by the face takes the soft light that
## goes with the camera after dark (game/player/view.gd), and nothing else does.
func filmed() -> void:
	if _filmed: return
	_filmed = true
	for part in _near + ([_far] if _far else []): part.layers |= preload("res://people/v25/light.gd").ACTOR_LAYER


func prepare_combat() -> void:
	if _flow or dead or seat.is_valid(): return
	if _near.is_empty(): _build_near()
	_v25_grips = Grip25.build(_bones)
	_flow = preload("res://people/v25/motion.gd").new(self)
	if cast_mesh: _flow.body.mat = _v25_face.get_surface_override_material(0)
	for part in _near: part.layers |= preload("res://people/v25/light.gd").ACTOR_LAYER


func fit_market_actor(id: String, hat: String) -> void:
	assert(_me.sex == "m")
	_thaw_dead()
	if cast_mesh: remove_cast()
	if _carry == null: _carry = Carry25.new()
	_level = 0
	# One of the squad is himself wherever he turns up, whichever face is asked for.
	if Cast32.SQUAD.has(role): id = Cast32.SQUAD[role]
	var own: Array = Cast32.own(id) if id != "lead" else []
	if own.is_empty():
		if id != "lead":
			Cast32.assign(self, id)
			background_cast = false
		id = Cast32.STAND_INS.get(id, id)
		_v25_body = load("res://people/v25/" + id + "_body.res")
		Cast32._clear_mouth(_v25_body)
		_v25_head = load("res://people/v25/" + id + "_face.res")
	else:
		Cast32.release(self)
		_v25_body = own[0]
		_v25_head = own[1]
	_v25_has_sight = _v25_body.has_meta("sight")
	_find_eyes()
	_v25_hat = hat
	_v25_grips = Grip25.build(_bones)
	height = _v25_body.get_meta("height")
	_me.wide = _v25_body.get_meta("girth")
	_wide = _me.wide
	_flow = preload("res://people/v25/motion.gd").new(self)
	_scale = height / 1.81
	_rig_scale_vec = Vector3(_scale * _wide, _scale, _scale * _wide)
	_rig.scale = _rig_scale_vec
	_rig_turned = NAN
	_bones.set_bone_pose_scale(_b_head, Vector3.ONE / sqrt(_wide))
	_dress()


## Vega in the truck: the new face at once, over the frame and clothes she has.
func wear_own(key: String) -> void:
	var own: Array = Cast32.own(key)
	if own.is_empty(): return
	Cast32.release(self)
	cast_key = key
	apply_cast(own)


func _dress() -> void:
	_chosen_held = ""
	_prop_checked_clip = ""
	_look_ = Stock.look(outfit, seed, _me)
	_dress_long = _LONG_SET.has(_look_.dress)
	# The camera spends the game behind this robe: a mid indigo shows its folds.
	if role == "player" and outfit == "townsman": _look_.main = Color("6d8796")
	if _v25_body:
		_look_.gear = [] if _v25_hat.is_empty() else [_v25_hat]
		preload("res://people/v25/tailor.gd").dress(self, _look_)
		var actor: String = _v25_body.get_meta("actor")
		_me.hair = Color("241c18")
		_me.grey = .42 if actor == "p024" else .025
		if Cast32.HAIR.has(actor):
			_me.hair = Color(Cast32.HAIR[actor][0]).lerp(Color(Cast32.HAIR[actor][1]), .5)
			_me.grey = Cast32.HAIR[actor][2]
		_dress_long = _LONG_SET.has(_look_.dress)
	elif role == "vega" and Cast32.ready(Cast32.SQUAD.vega):
		# With the new face goes its braid, in its own colour.
		_me.hair = Color(Cast32.HAIR.lucia[0]).lerp(Color(Cast32.HAIR.lucia[1]), .5)
		if outfit == "vega": _look_.gear = ["gear_f_plait"]
	_put_on()


# The V25 faces embed separate copies of the same shader. On Web each
# resource links a fresh family of programs when its fighter first appears.
# Keep only matching code shared. The texture bindings and impact parameters
# belong to each face, and Eli's separate V32 skin is never substituted.
static var _face_programs: Dictionary[String, Shader] = {}


static func _face_material(source: ShaderMaterial, share: bool) -> ShaderMaterial:
	var face := source.duplicate() as ShaderMaterial
	if share and face.shader.is_built_in():
		var code := face.shader.code
		if not _face_programs.has(code): _face_programs[code] = face.shader
		elif _face_programs[code] != face.shader: face.shader = _face_programs[code]
	return face


func _clear_near() -> void:
	if _near.is_empty(): return
	_thaw_dead()
	_base_parts.clear()
	_strands_mesh = null
	for m in _near: m.queue_free()
	_near.clear()


func _build_near() -> void:
	if not _near.is_empty(): return
	var cloth: Mesh = Stock.mesh("dress_" + _look_.dress)
	if _v25_body and outfit=="townsman":
		cloth = preload("res://people/v25/tailor.gd").cloth(_look_.dress,cloth,Stock.mesh("dress_labour"))
	_near.append(_put(cloth,Stock.cloth))
	if _v25_body and _look_.dress in LONG:
		_near.append(_put(preload("res://people/v25/tailor.gd").under_robe(Stock.mesh("dress_labour")), Stock.cloth))
	for g: String in _look_.gear:
		if _v25_body:
			_near.append(_put(preload("res://people/v25/headwear.gd").mesh_for(g, Stock.mesh(g)), Stock.cloth))
		else:
			_near.append(_part(g, Stock.cloth))
		if Stock.is_beard(g):
			_near[-1].visibility_range_begin = BEARDS
			_near.append(_put(Stock.mesh(Stock.beard(g, _look_.head)), Stock.hair_far))
			_near[-1].visibility_range_begin = STRANDS
			_near[-1].visibility_range_end = BEARDS
	if _v25_body:
		_near.append(_put(_performer_mesh(_v25_body, false), null))
		_near[-1].skin = _flow.body.skin
		_v25_face = _put(_performer_mesh(_v25_head, true), null)
		_v25_face.skin = _flow.body.skin
		_flow.body.mat = _face_material(_v25_head.surface_get_material(0), OS.has_feature("web"))
		_v25_face.set_surface_override_material(0, _flow.body.mat)
		_near.append(_v25_face)
		_base_parts.assign([_near[-2], _v25_face])
		if _v25_body.get_meta("actor") == "lead" and _v25_head.get_meta("cast_version", 0) == 32 and _v25_hat.is_empty() and outfit != "monk":
			# A single rigid frame follows every driver, including falls and seats.
			if not _groom:
				var socket := BoneAttachment3D.new()
				_bones.add_child(socket)
				socket.bone_name = "Head"
				_groom = MeshInstance3D.new()
				var raw_groom: ArrayMesh = load("res://people/v32/lead_groom.res")
				_groom.mesh = PhoneMesh.thin_groom(raw_groom) if Mobile.on() else raw_groom
				var fibres := ShaderMaterial.new()
				fibres.shader = preload("res://people/v32/groom.gdshader")
				_groom.material_override = fibres
				_groom.layers = _v25_face.layers
				if Mobile.on(): _groom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				socket.add_child(_groom)
				_groom.add_child(_scalp())
			_groom.material_override.set_shader_parameter("wrapped", false)
			_groom.show()
		elif not _v25_hat.is_empty() and outfit != "monk": _show_nape()
	else:
		_strands_mesh = _put(Stock.strands(_look_.head, _look_.gear), Stock.hair)
		_near.append(_strands_mesh)
		_near[-1].visibility_range_end = STRANDS
		_near.append(_part("head_" + _look_.head, Stock.skin(_look_.head)))
		_near[-1].set_meta("head", true)
		_base_parts.append(_near[-1])
		if _look_.hands:
			_near.append(_part("hands_" + _me.sex, Stock.skin("hands_" + _me.sex)))
			_base_parts.append(_near[-1])
	for m in _near: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _put_on() -> void:
	_thaw_dead()
	var restore := _cast_pair
	if cast_mesh: remove_cast()
	_clear_near()
	if _groom: _groom.hide()
	if _nape: _nape.hide()
	if _far: _far.queue_free(); _far = null
	_far_mesh_key = ""
	if _level == 0 or _v25_body != null or not restore.is_empty():
		_build_near()
	_show_level()
	if not restore.is_empty(): apply_cast(restore)


## Under a headcloth his hair still shows at the temples and the nape.
func _show_nape() -> void:
	if not _nape:
		var skin: Skin = _v25_face.skin
		var local := Transform3D()
		for i in skin.get_bind_count():
			if skin.get_bind_bone(i) == _id.Head: local = skin.get_bind_pose(i); break
		var socket := BoneAttachment3D.new()
		_bones.add_child(socket)
		socket.bone_name = "Head"
		_nape = MeshInstance3D.new()
		var actor: String = (cast_mesh if cast_mesh else _v25_body).get_meta("actor")
		var source: ArrayMesh = _cast_pair[1] if cast_mesh else _v25_head
		_nape.mesh = preload("res://people/v25/headwear.gd").nape(source, local, Cast32.HAIR.get(actor, []), _me.sex == "m", actor == Cast32.SQUAD.vega)
		_nape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		socket.add_child(_nape)
	_nape.layers = _v25_face.layers
	_nape.show()


static var _scalp_meshes := {}
static var _scalp_mat: ShaderMaterial


## The strands alone leave bare skin at the crown. Lay a dark copy of
## the scalp just over his own, in the frame of the Head bone.
func _scalp() -> MeshInstance3D:
	var mesh: ArrayMesh = _scalp_meshes.get(_v25_head)
	if mesh == null:
		var skin: Skin = _flow.body.skin
		var local := Transform3D()
		for i in skin.get_bind_count():
			if skin.get_bind_bone(i) == _id.Head: local = skin.get_bind_pose(i); break
		var a := _v25_head.surface_get_arrays(0)
		var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var mobile := Mobile.on()
		for i in points.size():
			normals[i] = (local.basis * normals[i]).normalized()
			var p := local * points[i]
			var push := .0012
			if mobile:
				# Keep simplified phone scalp well above Head0 LOD 0/1 chords inside the hair
				# volume (smoothly tapering near the hairline) so skin never pokes through.
				var line := .054 + .062 * clampf((p.z + .041) / .056, 0.0, 1.0) + .054 * clampf((p.z - .04) / .039, 0.0, 1.0)
				var depth := clampf((p.y - line) / .028, 0.0, 1.0)
				push = lerpf(.0016, .0055, depth)
			points[i] = p + normals[i] * push
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		var index := PackedInt32Array()
		var tris: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in range(0, tris.size(), 3):
			if maxf(points[tris[i]].y, maxf(points[tris[i + 1]].y, points[tris[i + 2]].y)) < .03: continue
			for k in 3: index.append(tris[i + k])
		arrays[Mesh.ARRAY_INDEX] = index
		mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		if mobile: mesh = PhoneMesh.simplify_static(mesh, 3500)
		_scalp_meshes[_v25_head] = mesh
	if _scalp_mat == null:
		_scalp_mat = ShaderMaterial.new()
		_scalp_mat.shader = preload("res://people/v32/scalp.gdshader")
	var cap := MeshInstance3D.new()
	cap.mesh = mesh
	cap.material_override = _scalp_mat
	cap.layers = _v25_face.layers
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cap


## Shoulders and neck of this one person. The motions only turn these bones, so
## moving where they hang needs no motions of its own.
func _frame() -> void:
	var broad: float = Stock.FIGURES[_me.figure].get("shoulder", 1.0)
	for b: int in [_id["L UpperArm"], _id["R UpperArm"]]:
		var rest := _bones.get_bone_rest(b)
		rest.origin.x *= 1.0 + (broad - 1.0) * 1.8
		_bones.set_bone_rest(b, rest)
		_bones.set_bone_pose_position(b, rest.origin)
	var neck := _bones.get_bone_rest(_b_head)
	neck.origin.y += float(_me.neck)
	_bones.set_bone_rest(_b_head, neck)
	_bones.set_bone_pose_position(_b_head, neck.origin)


## Bakes the constant figure or face shape weights once into a shared 0-blend-shape
## mesh so neither WebGL 2 nor Forward+ re-blends static shapes every frame.
func _shape(m: MeshInstance3D) -> void:
	var base: ArrayMesh = m.get_meta("base_mesh", m.mesh) as ArrayMesh
	if base == null or base.get_blend_shape_count() == 0: return
	var bake := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	if bake and not m.has_meta("base_mesh"): m.set_meta("base_mesh", base)
	var figure: Dictionary = Stock.FIGURES[_me.figure]
	var weights := {}
	for i in base.get_blend_shape_count():
		var part := String(base.get_blend_shape_name(i))
		var share: float = _me.face.get(part, 0.0) if part in ["jaw", "long", "nose", "lips"] else figure.get(part, 0.0)
		if cast_mesh and part in figure: share = maxf(share, 0.0) if part != "waist" else minf(share, 0.0)
		if not bake: m.set_blend_shape_value(i, share)
		elif absf(share) >= 0.0001: weights[part] = share
	if bake: m.mesh = BlendBake.bake(base, weights)


func _part(item: String, material: Material) -> MeshInstance3D:
	return _put(Stock.mesh(item), material)


func _put(mesh: Mesh, material: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	if _flow or _filmed: m.layers |= preload("res://people/v25/light.gd").ACTOR_LAYER
	m.mesh = mesh
	m.material_override = material
	m.custom_aabb = AABB(Vector3(-1.3, -0.4, -1.3), Vector3(2.6, 2.7, 2.6))
	_bones.add_child(m)
	m.skeleton = NodePath("..")
	m.skin = Stock.skin_res(_me.sex)
	if not material: return m
	if _v25_body:
		if RenderingServer.get_current_rendering_method() == "gl_compatibility" and mesh is ArrayMesh and (mesh as ArrayMesh).get_blend_shape_count() > 0:
			m.set_meta("base_mesh", mesh)
			m.mesh = BlendBake.bake(mesh as ArrayMesh, {})
	else:
		_shape(m)
	if material in [Stock.hair, Stock.hair_far]: Stock.tint(m, "dye_hair", Stock.linear(_me.hair, _me.grey))
	else: _colour(m, material != Stock.cloth)
	if Mobile.on():
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _colour(m: MeshInstance3D, bare: bool) -> void:
	var tone := Color(_tone())
	# As four numbers: the engine takes a Color for sRGB and would make it linear
	# a second time, which left hands and every far face dark and red.
	var skin := Stock.linear(tone)
	Stock.tint(m, "dye_skin", Vector4(skin.r, skin.g, skin.b, 1.0))
	Stock.tint(m, "dye_hair", Stock.linear(_me.hair, _me.grey))
	if bare:
		Stock.tint(m, "looks", Vector4(_me.red, _me.stubble, _look_.dirt * 0.6, seed % 97))
		Stock.tint(m, "paint", _me.paint)
		return
	for k in ["main", "under", "trim", "sash", "legs", "shoe", "metal", "extra", "hat", "band"]:
		Stock.tint(m, "dye_" + k, Stock.linear(_look_[k]))
	Stock.tint(m, "worn", Vector4(_look_.worn, _look_.dirt, _look_.badge, seed % 97 / 9.7))


func _tone() -> Color:
	if _v25_body: return _v25_body.get_meta("tone")
	var t: Array = Stock.facts["head_" + _look_.head].tone
	return Color(t[0], t[1], t[2])


func _show_level() -> void:
	var refreeze := dead and _still and not _limp and (not _frozen_parts.is_empty() or not _freeze_queue.is_empty())
	if refreeze: _thaw_dead()
	if _level == 0:
		if _near.is_empty(): _build_near()
		for m in _near: m.visible = not cast_mesh or not _base_parts.has(m)
	elif _v25_body == null and cast_mesh == null:
		_clear_near()
	else:
		for m in _near: m.visible = false
	var far_lvl: int = maxi(_level, 1)
	# At LOD 2 (>70 m) or shadow-only (_level == 0), canonicalize the low-poly head
	# silhouette by sex/shaved so Stock._joined shares far meshes across all NPCs.
	var head_id: String = _look_.head
	if _level != 1:
		head_id = "f1" if not _is_male else ("s1" if head_id.begins_with("s") else "m1")
	var items: Array = ["dress_" + _look_.dress]
	for g: String in _look_.gear:
		if _level == 2 and g == "gear_moustache": continue
		items.append(g)
	items.append("head_" + head_id)
	if _look_.hands: items.append("hands_" + _me.sex)
	if _far == null: _far = _put(null, Stock.cloth)
	# Near by, the joined mesh throws the shadow: one draw instead of six in
	# every cascade.
	var key := "%d %s %s" % [far_lvl, " ".join(items), _me.figure if far_lvl == 1 and not _v25_body else ""]
	if key != _far_mesh_key:
		_far_mesh_key = key
		_far.mesh = Stock.joined(items, far_lvl, _me.figure if not _v25_body else "")
	_far.visible = true
	_far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if _level == 0 else (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (not Mobile.on() or shadows_enabled) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	if Mobile.on():
		var show_prop := _level < 2 or _prop.begins_with("lantern")
		if _prop_node != null and is_instance_valid(_prop_node):
			_prop_node.visible = show_prop
		if _sheath != null and is_instance_valid(_sheath):
			_sheath.visible = _level < 2
	if refreeze: _begin_freeze_dead()


# ------------------------------------------------------------------------- props

func _thing(prop: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Stock.mesh("prop_" + prop)
	m.material_override = Stock.cloth
	var wood := {"spear": "5a2a1c", "crossbow": "4a2f1e", "sword": "3a2418", "scabbard": "2a1a14", "broom": "8a7350", "basket": "a08a58", "pole": "8f7a50", "fan": "d8ccb0", "rifle": "4b4a40", "lantern": "5a4028", "lantern_hand": "5a4028"}
	for k in ["main", "extra"]: Stock.tint(m, "dye_" + k, Stock.linear(Color(wood.get(prop, "6b5139"))))
	if prop in ["broom"]: Stock.tint(m, "dye_extra", Stock.linear(Color("8a7040")))
	if prop in ["basket"]: Stock.tint(m, "dye_extra", Stock.linear(Color("5a6a38")))
	if prop in ["fan"]: Stock.tint(m, "dye_under", Stock.linear(Color("d8ccb0")))
	Stock.tint(m, "dye_trim", Stock.linear(Color("4a3a28")))
	Stock.tint(m, "dye_sash", Stock.linear(Color("8a1f18")))
	Stock.tint(m, "dye_metal", Stock.linear(Color(Stock.IRON if not prop in ["scabbard"] else Stock.BRASS)))
	Stock.tint(m, "dye_shoe", Stock.linear(Color("242321")))
	Stock.tint(m, "worn", Vector4(0.4, 0.1, 0, seed % 97 / 9.7))
	if role == "palace_master" and prop in ["sword", "scabbard"]:
		# Polished steel, gilt mounts, crimson grip and tassel, a lacquered scabbard.
		Stock.tint(m, "dye_metal", Stock.linear(Color("e2dccb" if prop == "sword" else "d0a552")))
		Stock.tint(m, "dye_sash", Stock.linear(Color("b3221f")))
		Stock.tint(m, "dye_shoe", Stock.linear(Color("6a1519")))
		Stock.tint(m, "worn", Vector4(0.0, 0.0, 0, seed % 97 / 9.7))
	if prop.begins_with("lantern"):
		Stock.tint(m, "dye_under", Stock.linear(Color("c9a870")))
		Stock.tint(m, "lit_paper", 3.0)
		var lamp := OmniLight3D.new()
		var at: Array = Stock.facts["prop_" + prop].light
		lamp.position = Vector3(at[0], at[1], at[2])
		lamp.light_color = Color(1.0, 0.62, 0.30)
		lamp.light_energy = 1.2
		lamp.omni_range = 6.0
		lamp.omni_attenuation = 1.4
		lamp.light_size = 0.09
		m.add_child(lamp)
	if Mobile.on():
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


# Eli keeps a drawn sword or a spear in hand while he goes about in peace.
# The watch has its swords in the scabbard then.
func _carries() -> bool:
	return _v25_body != null and (_prop == "sword" or _prop == "spear") and _held == "idle" and _act == "" and not dead and not seat.is_valid()


# The thing that belongs in the hands now: what is held, or what a pose needs.
func _wanted() -> String:
	if dead or _act == "grabbed" or _act == "slit_by": return ""
	if _prop == "":
		if _NO_PROP_CLIPS.has(_clip): return ""
		var note: Dictionary = Stock.facts.motion.get(_clip, {})
		return note.get("prop", "")
	if (_prop == "sword" or _prop == "spear") and (_catch_left > .0 or (_flow != null and _flow.active(self))): return _prop
	if _prop == "sword":
		if _carries(): return "sword"
		if _SWORD_CLIPS.has(_clip) or _clip in Fight.REACTIONS: return "sword"
		if not _over.is_empty():
			var oc: String = _over.get("clip", "")
			if oc == "draw" or oc == "cut" or oc == "twin": return "sword"
		return ""
	if _clip == "sweep": return "broom"
	return _prop


func _show_prop() -> void:
	if _prop == "" and _prop_name == "" and not dead and _clip == _prop_checked_clip and _over.is_empty():
		return
	_prop_checked_clip = _clip
	var want := _wanted()
	if want == _prop_name: return
	if _prop_node: _prop_node.queue_free(); _prop_node = null
	_prop_name = want
	if want == "": return
	if want == _prop:
		# What he let go of a moment ago he has picked up again.
		_shed = false
		if is_instance_valid(dropped) and dropped is MeshInstance3D: dropped.queue_free()
		dropped = null
	_prop_node = _thing(want)
	if Mobile.on() and _level >= 2 and not want.begins_with("lantern"):
		_prop_node.visible = false
	_rig.add_child(_prop_node)


# Falls from the hand and lies on the ground there, out of the person's reach.
func yield_weapon(out: Vector3, sound: Callable) -> void:
	# A winded captain has lowered his sword into the scabbard. Pull
	# that blade free, preserving its world pose rather than spawning two.
	if _prop_node == null and _prop == "sword" and _sheath and _sheath.get_child_count():
		_prop_node = _sheath.get_child(0)
		_prop_node.reparent(_rig)
		_prop_node.show()
	_drop_prop(out, sound)
	hold("")


## Somebody has taken his weapon off him, from the ground or out of the scabbard.
func bereft() -> void:
	# Search removes a separate prop. The resting pose and skin stay intact.
	if is_instance_valid(dropped): dropped.queue_free()
	dropped = null
	_shed = true
	if _sheath: _sheath.get_child(0).hide()


func _drop_prop(out := Vector3.ZERO, sound := Callable()) -> void:
	if _prop_node == null: return
	var drop := _prop_node
	var kind := _prop_name
	_prop_node = null
	_prop_name = ""
	if kind == "sword":
		_shed = true
		if _sheath: _sheath.get_child(0).hide()
	if not is_inside_tree() or _limp: drop.queue_free(); return
	dropped = drop
	var from := drop.global_transform
	_rig.remove_child(drop)
	var home := get_tree().current_scene if get_tree().current_scene else get_tree().root as Node
	if out.length_squared()>.01:
		dropped = preload("res://people/v25/drop.gd").cast(home, drop, from, out.normalized(), global_position.y, sound)
		tree_exiting.connect(dropped.queue_free)
		return
	home.add_child(drop)
	drop.global_transform = from
	tree_exiting.connect(drop.queue_free)
	var to := _comes_to_lie(kind, from)
	var t := drop.create_tween()
	t.tween_property(drop, "global_transform", to, clampf(sqrt(2.0 * maxf(0.0, from.origin.y - to.origin.y) / 9.8), 0.2, 1.4)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


## Where a thing let go of at `from` comes to rest: flat along the way it was
## held, over the two highest places under it on either side of its middle. That
## is a floor, a slope or the edges of steps. If a wall is in the way, or it
## would stand over an edge, it lies another way round.
func _comes_to_lie(kind: String, from: Transform3D) -> Transform3D:
	var row: Array = LIES.get(kind, LIES.sword)
	var size := from.basis.get_scale()
	var long: Vector3 = row[0]
	var over: Vector3 = row[1]
	var space := get_world_3d().direct_space_state
	var at := from.origin
	var chest := limb("Spine2")
	var between := space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, at, 1))
	if between: at = between.position + (chest - at).normalized() * 0.08
	var held := (from.basis * long) * Vector3(1, 0, 1)
	if held.length() < 0.05: held = global_basis.x
	var back: float = row[2] * size.y
	var front: float = row[3] * size.y
	var best := []
	for turn: float in [0.0, 0.45, -0.45, 0.9, -0.9, PI * 0.5]:
		var way := held.normalized().rotated(Vector3.UP, turn)
		var line := _rests_on(space, at, way, back, front)
		var a := at + way * back
		var b := at + way * front
		a.y = line.x + line.y * back + 0.12
		b.y = line.x + line.y * front + 0.12
		var free := space.intersect_ray(PhysicsRayQueryParameters3D.create(a.lerp(b, 0.5), a, 1)).is_empty() and space.intersect_ray(PhysicsRayQueryParameters3D.create(a.lerp(b, 0.5), b, 1)).is_empty()
		var cost := absf(line.y) + (0.0 if free else 10.0)
		if best.is_empty() or cost < best[0]: best = [cost, way, line]
		if cost < 0.7: break
	var lean: float = (row[7] - row[5]) / (row[6] - row[4])
	var line: Vector2 = best[2]
	var along: Vector3 = ((best[1] as Vector3) + Vector3.UP * (line.y + lean)).normalized()
	var up := Vector3.UP.slide(along).normalized()
	var flat := Basis(along, up, along.cross(up)) * Basis(long, over.normalized(), long.cross(over.normalized())).transposed()
	return Transform3D(flat * Basis.from_scale(size), Vector3(at.x, line.x + (row[5] - lean * row[4]) * size.y, at.z))


# The line a stick lies on over uneven ground: height at `at`, and its slope.
func _rests_on(space: PhysicsDirectSpaceState3D, at: Vector3, way: Vector3, back: float, front: float) -> Vector2:
	const MANY := 12
	var high := PackedVector2Array()
	for i in MANY + 1:
		var s := lerpf(back, front, i / float(MANY))
		var q := at + way * s
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.35, q - Vector3.UP * 14.0, 1))
		high.append(Vector2(s, hit.position.y if hit else global_position.y))
	var middle := (back + front) * 0.5
	var out := Vector2(-INF, 0.0)
	for a in high:
		if a.x > middle: continue
		for b in high:
			if b.x < middle or b.x - a.x < 0.001: continue
			var slope := (b.y - a.y) / (b.x - a.x)
			var there := a.y + slope * (middle - a.x)
			if there > out.x: out = Vector2(there, slope)
	return Vector2(out.x - out.y * middle, out.y)


# On his feet it hangs at the hip and points behind him. As he goes over it
# turns on the belt and comes to lie along the leg, its tip on the floor,
# instead of going into the ground or standing up out of him.
func _lay_sheath() -> void:
	var world := _world()
	var hung := world * _sheath.transform
	var hips := (world.basis * _bones.get_bone_global_pose(_b_pelvis).basis).orthonormalized()
	var space := get_world_3d().direct_space_state
	var below := space.intersect_ray(PhysicsRayQueryParameters3D.create(hung.origin + Vector3.UP * 0.4, hung.origin - Vector3.UP * 0.8, 1))
	# Sunk down on his knees there is no room under the hip for it either.
	var over := maxf(smoothstep(0.85, 0.35, hips.y.y), smoothstep(0.7, 0.35, hung.origin.y - below.position.y) if below else 0.0)
	if over <= 0.0: return
	var long := 0.74 * world.basis.get_scale().y
	var way := (-hips.y * 0.92 + hips.x * 0.22) * Vector3(1, 0, 1)
	if way.length() < 0.1: way = hips.x * Vector3(1, 0, 1)
	way = way.normalized() * long
	var mouth_at := hung.origin
	var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(mouth_at + Vector3.UP * 0.5, mouth_at - Vector3.UP * 1.5, 1))
	if under: mouth_at.y = maxf(mouth_at.y, under.position.y + 0.04)
	var tip := mouth_at + way
	under = space.intersect_ray(PhysicsRayQueryParameters3D.create(tip + Vector3.UP * 0.5, tip - Vector3.UP * 1.5, 1))
	if under: tip.y = clampf(under.position.y + 0.025, mouth_at.y - long * 0.7, mouth_at.y + long * 0.7)
	var hilt := (mouth_at - tip).normalized()
	var flat := Vector3.UP.slide(hilt).normalized()
	if flat.dot(hung.basis.x) < 0.0: flat = -flat
	var laid := Basis(flat, hilt, flat.cross(hilt)).get_rotation_quaternion()
	var turned := Basis(hung.basis.get_rotation_quaternion().slerp(laid, over)) * Basis.from_scale(hung.basis.get_scale())
	_sheath.transform = world.affine_inverse() * Transform3D(turned, hung.origin.lerp(mouth_at, over))


func _hand(side: String) -> Transform3D:
	if side == "R":
		return _bones.get_bone_global_pose(_b_r_hand) * _hand_xform_r
	if side == "L":
		return _bones.get_bone_global_pose(_b_l_hand) * _hand_xform_l
	var h: Dictionary = Stock.facts.hands[side]
	return _bones.get_bone_global_pose(_id[side + " Hand"] as int) * Transform3D(h.own, h.palm)


func _grip(side: String) -> Transform3D:
	var palm: Transform3D = _hand(side)
	if _flow != null and _flow.active(self):
		var axis: Vector3 = _flow.reach.mounts[0 if side == "R" else 1]
		if axis.length_squared() > .01:
			return Joints25.socket(palm, axis)
	elif side == "R" and _carry != null and _carry.axis != Vector3.ZERO: return Joints25.socket(palm, _carry.axis)
	return palm


func _knife_hand() -> String:
	return "L" if _flow != null and (_prop == "sword" or _prop == "spear") else "R"


func _place() -> void:
	if not _limp and _turned == _rig_turned and _blade == null and _other == null and _grips.is_empty() and _sheath == null and _prop_node == null:
		return
	# Whoever carries stands at the origin of the "carried" motion. The game
	# puts the carried one at (0.18, 1.15, 0.12) in the carrier's frame, turned
	# a quarter; undo that here (game/player/player.gd, _haul).
	if _limp:
		var held := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.18, 1.15, 0.12))
		_rig.transform = held.affine_inverse() * Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * _scale), Vector3.ZERO)
		_rig_turned = NAN
	elif _turned != _rig_turned:
		_rig_turned = _turned
		_rig.transform = Transform3D(Basis(Vector3.UP, PI + _turned).scaled(_rig_scale_vec), Vector3.ZERO)
	if _blade: _blade.transform = _grip(_knife_hand()) * Knife.GRIP
	if _other: _other.transform = _grip("L") * Transform3D(Basis(Vector3.FORWARD, PI), Vector3.ZERO)
	if not _grips.is_empty():
		for side: String in _grips: _grips[side].transform = _hand(side)
	if _sheath:
		_sheath.transform = _bones.get_bone_global_pose(_b_pelvis) * _sheath_xform
		if dead and not _limp and is_inside_tree(): _lay_sheath()
		_sheath.get_child(0).visible = _prop_name != "sword" and not _shed
	if _prop_node == null: return
	var flow_active: bool = _flow != null and _flow.active(self)
	var motion_dict: Dictionary = Stock.facts.motion
	var note: Dictionary = motion_dict.get(_clip, {}) if _over.is_empty() else motion_dict.get(_over.get("clip", _clip), {})
	if not note.has("hand") and not _over.is_empty(): note = motion_dict.get(_clip, {})
	var by: String = "R" if (flow_active and (_prop == "sword" or _prop == "spear")) else note.get("hand", "R")
	if by == "shoulder":
		var top: Transform3D = _bones.get_bone_global_pose(_b_spine2)
		_prop_node.transform = Transform3D(Basis.IDENTITY, top * _spine2_rest_offset)
	else:
		var slide: float = (_flow.reach.slide_along if _prop == "spear" else .0) if flow_active else -float(note.get("slide", 0.))
		if _prop == "spear" and _v25_body and not flow_active: slide = _carry.slide
		_prop_node.transform = _grip(by) * Transform3D(Basis.IDENTITY, Vector3(0, slide, 0))
		if _catch_left > .0 and (_prop_name == "sword" or _prop_name == "spear"):
			# Continue the rotating grip from its last world position.
			var w_xform: Transform3D = _world()
			var finish: Transform3D = w_xform * _prop_node.transform
			var u: float = 1.0 - _catch_left / CATCH_TIME
			var hand_t: Transform3D = _catch_from.interpolate_with(finish, smoothstep(.0, 1., u))
			hand_t.origin.y += .073 * sin(PI * u)
			_prop_node.transform = w_xform.affine_inverse() * hand_t
		if _prop_name == "basket":
			# It hangs level from the fist, whatever the wrist does.
			var x: Vector3 = _prop_node.basis.y
			_prop_node.basis = Basis(Vector3.UP, atan2(-x.z, x.x))


# ------------------------------------------------------------------------ motion

func _play(clip: String, blend: float, speed := 1.0) -> void:
	if _player.speed_scale != speed: _player.speed_scale = speed
	if clip == _clip and _player.is_playing(): return
	_clip = clip
	var prefix := ""
	if clip in ["run", "run_fast"]:
		# Eli runs on the whole stock clip. V32's upper body over its legs
		# held the forearms still and set the shoulders 26 degrees off.
		if cast_mesh and cast_key != "lead": prefix = _run_library + "/"
	_player.play(prefix + clip, blend)


func _pace() -> float:
	return sqrt(_velocity.x * _velocity.x + _velocity.z * _velocity.z)


func _hers(clip: String) -> String:
	return clip + "_f" if not _is_male and Stock.facts.motion.has(clip + "_f") else clip


# Which way of going suits this pace: the one that is stretched least.
func _gaits() -> Array:
	if _crouched: return _GAITS_CROUCH
	if _held == "carry_body": return _GAITS_HAUL
	if _held == "carry_pole": return ARMED.pole.gaits
	if _held == "carry_basket": return [_hers("walk_basket")]
	if _prop == "" and (_held == "aim" or _held == "ready"): return _GAITS_READY
	if _prop != "" and ARMED.has(_prop) and ARMED[_prop].has("gaits"): return ARMED[_prop].gaits
	if not _is_male: return _GAITS_FEMALE
	if _is_old: return _GAITS_ELDER
	return _GAITS_MALE


func _stand() -> String:
	if _held == "winded": return "winded"
	if (_raised == "block" or _raised == "fists") and not _crouched and _held == "idle" and _prop == "": return _raised
	if _crouched and (_held == "idle" or _held == "guard" or _held == "ready"): return "crouch"
	if _prop != "" and ARMED.has(_prop):
		var arms: Dictionary = ARMED[_prop]
		if arms.has(_held): return arms[_held]
	if _held == "sword": return "sword"
	if _held == "talk": return "talk_f" if not _is_male else ("talk" if seed % 2 == 0 else "talk_b")
	if PLAIN.has(_held): return _hers(PLAIN[_held])
	if not _is_male: return "idle_sleeves_f" if _dress_long and seed % 2 == 0 else ("idle_f" if seed % 2 == 0 else "idle_f2")
	if _is_old: return "idle_elder"
	if _v25_body == null and _dress_long and not _look_.dress in ["monk", "master"] and seed % 3 != 0: return "idle_sleeves"
	return "idle" if seed % 2 == 0 else "idle_b"


# Picks the motion for this moment and how fast it runs.
func _choose() -> void:
	if dead or (_act_left > 0.0 and _over.is_empty()): return
	if _velocity.x == 0.0 and _velocity.z == 0.0 and _held != "ladder" and _clip != "" and _held == _chosen_held and _crouched == _chosen_crouched and _raised == _chosen_raised and _prop == _chosen_prop and _player.is_playing():
		return
	var motion_dict: Dictionary = Stock.facts.motion
	if _held == "ladder":
		_chosen_held = ""
		var note: Dictionary = motion_dict.ladder
		var rate: float = _velocity.y / (float(note.climb) * _scale)
		_settling = 0.3 if _clip != "ladder" else maxf(0.0, _settling - _step)
		if rung_from != INF and _clip == "ladder" and _settling <= 0.0:
			var length: float = _player.get_animation("ladder").length
			_player.speed_scale = 0.0
			# Two rungs a round. The sole is on one when the motion begins.
			_player.seek(fposmod((global_position.y - rung_from + 0.02) / (2.0 * RUNG), 1.0) * length, true)
			return
		# Hanging still would also hold up the blend from the step before.
		_play("ladder", 0.25, rate if _settling <= 0.0 or absf(rate) > 0.5 else 0.6)
		return
	var pace: float = _pace()
	var clip_speed: float = 0.0
	if motion_dict.has(_clip):
		var cm: Dictionary = motion_dict[_clip]
		if cm.has("speed"): clip_speed = cm.speed
	var going: bool = pace > (0.12 if clip_speed > 0.0 else 0.22)
	if going and pace < 0.5 and _STILL_POSES.has(_held): going = false
	if not going:
		var clip: String = _stand()
		var blend_t: float = 0.12 if (clip == "block" or clip == "fists") else (0.7 if (_SIT_CLIPS.has(_clip) or _SIT_CLIPS.has(clip)) else 0.35)
		_play(clip, blend_t, 1.0 if (clip == "aim" or clip == "level") else _idle_speed)
		_chosen_held = _held
		_chosen_crouched = _crouched
		_chosen_raised = _raised
		_chosen_prop = _prop
		return
	_chosen_held = ""
	var best: String = ""
	var least: float = INF
	var full: float = pace / _scale
	for g: String in _gaits():
		var stretch: float = absf(log(full / float(motion_dict[g].speed)))
		if g == _clip: stretch *= 0.75
		if stretch < least: least = stretch; best = g
	var note: Dictionary = motion_dict[best]
	var rate: float = full / float(note.speed) * (-1.0 if _backward else 1.0)
	if best != _clip:
		var part: float = -1.0
		if motion_dict.has(_clip):
			var was: Dictionary = motion_dict[_clip]
			if was.has("phase"): part = _player.current_animation_position / maxf(_player.current_animation_length, 0.01) - float(was.phase)
		_play(best, 0.25, rate)
		# The same foot stays in front from one gait to the next.
		_player.seek(fposmod((part if part != -1.0 else 0.0) + float(note.phase), 1.0) * float(note.length))
	elif _player.speed_scale != rate: _player.speed_scale = rate


static func _refresh_cam(node: Node3D) -> void:
	var f: int = Engine.get_process_frames()
	if f == _cam_frame and (_cam_ref == null or is_instance_valid(_cam_ref)):
		return
	_cam_frame = f
	var vp: Viewport = node.get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	_cam_ref = cam
	if cam != null:
		var b: Basis = cam.global_basis
		_cam_pos = cam.global_position
		_cam_fwd = -b.z
		_cam_right = b.x
		_cam_up = b.y
		var zoomed: bool = cam.fov < 30.0
		if zoomed != _cam_zoomed or _cam_pos.distance_squared_to(_cam_mark_pos) > 0.16 or _cam_fwd.dot(_cam_mark_fwd) < 0.997:
			_cam_turn_id += 1
			_cam_mark_pos = _cam_pos
			_cam_mark_fwd = _cam_fwd
		_cam_zoomed = zoomed
		var tan_v: float = tan(deg_to_rad(cam.fov * 0.5))
		var aspect: float = 1.78
		if vp != null:
			var sz: Vector2 = vp.get_visible_rect().size
			if sz.y > 0.0: aspect = sz.x / sz.y
		_cam_tan_v = tan_v * 1.15
		_cam_tan_h = tan_v * aspect * 1.15
	else:
		_cam_zoomed = false


func _process(delta: float) -> void:
	_owed += delta
	_count += 1
	if _act_left > 0.0 and _strike_time < 0.0:
		_act_left -= delta
		if _act_left <= 0.0:
			_chosen_held = ""
			var done: String = _act
			_act = ""
			_over = {}
			if done == "sit_down": _held = "sit"
			elif done == "stand_up" and _held == "sit": _held = "idle"
			act_done.emit(done)
	if _tumble:
		_owed = 0.0
		_tumbling(delta)
		return
	if _still or not visible or not is_visible_in_tree():
		if _release: _strike_time = -1.0
		_owed = 0.0
		if _still and dead and not _limp and not _freeze_queue.is_empty() and visible and is_visible_in_tree():
			_step_freeze_dead()
			return
		if _act_left <= 0.0 and not _release:
			_paused_process = true
			set_process(false)
		return
	# Player, active combat, strikes, cutscenes, and riding run at full 60 Hz.
	var hot: bool = role == "player" or _in_combat or (_flow != null and _flow.active(self)) or _strike_time >= 0.0 or not _from_pose.is_empty() or _catch_left > 0.0 or perform.is_valid() or seat.is_valid()
	if hot:
		if not _rig.visible: _rig.visible = true
		if Mobile.on() and _level == 0 and _far != null:
			var want_sh := shadows_enabled
			if _far.visible != want_sh: _far.visible = want_sh
		_off_cam_id = -1
		_cam_d2 = 0.0
		_advance(minf(_owed, 0.5))
		_owed = 0.0
		return
	if is_inside_tree(): _refresh_cam(self)
	if _cam_ref == null:
		if not _rig.visible: _rig.visible = true
		_cam_d2 = 0.0
		var step_no_cam: int = 1 if (_act_left > 0.0 or not _over.is_empty()) else EVERY[_level]
		if _count % step_no_cam != 0: return
		_advance(minf(_owed, 0.5))
		_owed = 0.0
		return
	var idle_now: bool = _velocity.x == 0.0 and _velocity.z == 0.0
	# Fast-path: stationary distant NPCs already known off-screen skip transform & frustum math
	# until the camera moves/rotates or the NPC starts moving.
	# Recheck stationary actors after a teleport, a resize or a change of lens.
	if _off_cam_id == _cam_turn_id and _rig.visible and idle_now and not dead and _count % 12 != 0:
		if _owed > 0.25: _owed = 0.25
		return
	var pos: Vector3 = global_position
	var tx: float = pos.x - _cam_pos.x
	var ty: float = pos.y + 0.9 - _cam_pos.y
	var tz: float = pos.z - _cam_pos.z
	var d2: float = tx * tx + ty * ty + tz * tz
	_cam_d2 = d2
	if dead:
		if not _rig.visible: _rig.visible = true
		var dstep: int = 1 if d2 < 400.0 else 4
		if _count % dstep != 0: return
		_advance(minf(_owed, 0.5))
		_owed = 0.0
		return
	var fwd_d: float = tx * _cam_fwd.x + ty * _cam_fwd.y + tz * _cam_fwd.z
	var shown: bool = false
	if fwd_d >= -1.5 and d2 < 176400.0:
		if d2 <= 25.0:
			shown = true
		else:
			var side_d: float = absf(tx * _cam_right.x + ty * _cam_right.y + tz * _cam_right.z)
			if side_d <= fwd_d * _cam_tan_h + 1.8:
				var up_d: float = absf(tx * _cam_up.x + ty * _cam_up.y + tz * _cam_up.z)
				if up_d <= fwd_d * _cam_tan_v + 2.0:
					shown = true
	if not shown:
		_on_screen = false
		var hide_rig: bool = not _cam_zoomed and d2 > cull_rig_d2
		if _rig.visible == hide_rig: _rig.visible = not hide_rig
		# Freeze distant or hidden off-screen calm/acting NPCs completely; close off-screen runs at 3 Hz.
		if d2 > 400.0 or hide_rig:
			if idle_now: _off_cam_id = _cam_turn_id
			if _owed > 0.25: _owed = 0.25
			return
		_off_cam_id = -1
		if _count % 20 != 0: return
		_advance(minf(_owed, 0.5))
		_owed = 0.0
		return
	if not _rig.visible: _rig.visible = true
	_off_cam_id = -1
	var mobile := Mobile.on()
	if mobile and _far != null:
		var want_sh: bool = shadows_enabled and d2 <= shadow_d2 and not bool(_far.get_meta("no_shadow", false))
		if _level == 0:
			if _far.visible != want_sh: _far.visible = want_sh
			if want_sh and _far.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				_far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		else:
			if not _far.visible: _far.visible = true
			var want_mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if want_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if _far.cast_shadow != want_mode: _far.cast_shadow = want_mode
	if mobile and _level == 0:
		var want_bias := 1.0 if d2 <= 4.0 else phone_lod_bias
		for m: MeshInstance3D in _base_parts:
			if is_instance_valid(m) and m.lod_bias != want_bias: m.lod_bias = want_bias
		if _groom != null and is_instance_valid(_groom):
			var groom_bias := 1.0 if d2 <= 25.0 else phone_lod_bias
			if _groom.lod_bias != groom_bias: _groom.lod_bias = groom_bias
	if mobile and _level == 0 and _strands_mesh != null and is_instance_valid(_strands_mesh):
		var want_st := _cam_zoomed or d2 <= 10.24
		if _strands_mesh.visible != want_st: _strands_mesh.visible = want_st
	var step: int
	if not _on_screen:
		_on_screen = true
		step = 1
	elif _cam_zoomed:
		step = 1 if d2 < 3600.0 else (4 if d2 < 14400.0 else 10)
	elif mobile:
		var mult := maxi(1, far_anim_mult)
		if d2 < 144.0: step = 1
		elif _act_left > 0.0 or not _over.is_empty():
			step = (4 if d2 < 900.0 else (10 if d2 < 2500.0 else 20)) * mult
		elif d2 < 625.0: step = (10 if idle_now else 6) * mult
		elif d2 < 2500.0: step = (24 if idle_now else 14) * mult
		else: step = (48 if idle_now else 30) * mult
	elif d2 < 400.0:
		step = 1
	elif _act_left > 0.0 or not _over.is_empty():
		step = 3 if d2 < 1225.0 else (8 if d2 < 4900.0 else 16)
	else:
		if d2 < 1600.0: step = 8 if idle_now else 5
		elif d2 < 4900.0: step = 18 if idle_now else 10
		elif d2 < 12100.0: step = 30 if idle_now else 15
		else: step = 45 if idle_now else 24
	if _count % step != 0: return
	_advance(minf(_owed, 0.5))
	_owed = 0.0


# AnimationPlayer can crossfade between two clips. A procedural pose
# has no clip to fade from. Sample it as the outgoing pose once at
# each boundary with the ordinary navigation and dialogue animations.
func _change_driver(live: bool) -> void:
	if live == _in_combat: return
	_in_combat = live
	if dead: return
	_flow.reach.resume()
	if live:
		if _v25_body: _carry.hand_over(self)
	else:
		if _v25_body: _carry.slide = _flow.reach.slide_along
		_flow.interrupt()
		_flow.previous_form_time = -10.
	if _act != "": return
	_from_pose.clear()
	_spin.clear()
	_hip_velocity = Vector3.ZERO
	_blend_elapsed = .0
	_blend_span = .137 if live else .241
	_from_hip = _bones.get_bone_pose_position(_b_pelvis)
	for i in _bones.get_bone_count(): _from_pose.append(_bones.get_bone_pose_rotation(i))


func _advance(dt: float) -> void:
	if _catch_left > .0: _catch_left = maxf(.0, _catch_left - dt)
	_time += dt
	_step = dt
	if _flow: _change_driver(not dead and _flow.active(self))
	if _in_combat:
		_turned = 0.
		_place()
		if _act == "":
			_clip = _stand()
		_flow.step_clock(self, dt)
		_flow.perform(self, dt)
		_carry_pose(dt)
		_live(dt)
		_flow.expression(self)
		Grip25.oppose(_bones, _v25_grips)
		_show_prop()
		_place()
		return
	_face_way(dt)
	_choose()
	if role == "player" and not dead and (Fight.CONTACT.has(_act) or _act in Fight.SLIPS):
		_sample_dt = dt
		_prior_hip = _bones.get_bone_pose_position(_b_pelvis)
		for li in _b_links.size():
			var id: int = _b_links[li]
			_prior[id] = _bones.get_bone_pose_rotation(id)
	_player.advance(dt)
	if _strike_time >= 0.0:
		_player.seek(_strike_time, true)
		if _release: _strike_time = -1.0
	_carry_pose(dt)
	if _held == "qi" and _clip == "qi" and _share >= 0.0: _player.seek(_share * _player.current_animation_length, true)
	if seat.is_valid() and not dead: _sits()
	if not _over.is_empty(): _overlay(dt)
	if _raised != "" or _up > 0.0 or (_crouched and _prop == "crossbow"): _hands_up(dt)
	if _v25_body: Grip25.oppose(_bones, _v25_grips)
	var settled_now := false
	if dead:
		if not _limp and not _player.is_playing() or _limp and _time > 1e9:
			_still = true
			if not _limp: _laid()
			settled_now = true
	if _level == 0 or dead or _turned != 0.0 or _notice > 0.0 or _look != null or _v25_face != null: _live(dt)
	if perform.is_valid(): perform.call(dt)
	if not dead and (_reel != Vector3.ZERO or _reel_v != Vector3.ZERO or _whip != Vector3.ZERO or _whip_v != Vector3.ZERO): _swayed(dt)
	if role == "player" and not dead: _pivot_pose()
	if _v25_body: _carry.pose(self, dt)
	if _grounded: _adjust_contact()
	_show_prop()
	_place()
	if settled_now and not _limp:
		_begin_freeze_dead()


# Going sideways or back: the hips turn toward the way, the chest stays.
func _face_way(dt: float) -> void:
	if _velocity.x == 0.0 and _velocity.z == 0.0 and _turned == 0.0 and not _backward:
		return
	var want: float = 0.0
	_backward = false
	if _strike_time >= 0.0 or (_act != "" and (_act == "dodge" or _act in Fight.SLIPS or _act in Fight.REACTIONS or Fight.CONTACT.has(_act))):
		_turned = 0.0
		return
	if seat.is_valid():
		_turned = 0.0
		return
	if not dead and (_velocity.x * _velocity.x + _velocity.z * _velocity.z) > 0.09 and is_inside_tree() and _held != "ladder":
		var way: Vector3 = global_basis.inverse() * _velocity
		var a: float = atan2(-way.x, -way.z)
		if absf(a) > 1.95:
			_backward = true
			a -= signf(a) * PI
		if absf(a) > 0.25: want = clampf(a, -1.35, 1.35)
	if want == 0.0 and absf(_turned) < 0.0001:
		_turned = 0.0
	else:
		_turned = lerpf(_turned, want, 1.0 - exp(-9.0 * dt))


## Lays the bones along the pose that the seat gives, which is in the world.
func _sits() -> void:
	var r: Dictionary = seat.call()
	if r.is_empty(): return
	if _rests.is_empty():
		for i in _bones.get_bone_count():
			var bn: String = _bones.get_bone_name(i)
			_rests[bn] = _bones.get_bone_rest(i).origin
			if not _id.has(bn): _id[bn] = i
	var into: Transform3D = _world().affine_inverse()
	var off: float = wrapf(float(r.ahead) - global_rotation.y, -PI, PI)
	var p := {"hip": into * (r.hip as Vector3) - (_rests.Pelvis as Vector3), "turn": float(r.turn) + off, "lean": r.lean, "twist": r.twist, "nod": r.nod, "tilt": r.get("tilt", 0.0), "fist": r.get("fist", 0.8), "toes": 0.22, "lt": 0.0, "rt": 0.0}
	for limb_: String in ["L", "R", "lf", "rf"]: p[limb_] = into * (r[limb_] as Vector3)
	var turn_b := Basis(Vector3.UP, p.turn)
	for pole: String in ["le", "re", "lk", "rk"]: p[pole] = turn_b * (r[pole] as Vector3)
	var w: float = r.w
	var laid: Dictionary = Fight._solve(p, _rests)
	_bones.set_bone_pose_position(_b_pelvis, _bones.get_bone_pose_position(_b_pelvis).lerp((_rests.Pelvis as Vector3) + (p.hip as Vector3), w))
	for n: String in laid:
		var b: int = _id.get(n, -1)
		if b >= 0: _bones.set_bone_pose_rotation(b, _bones.get_bone_pose_rotation(b).slerp(laid[n], w))
	var upper: String = r.get("upper", "")
	if upper != "":
		var a := Stock.motions.get_animation(upper)
		var ft: float = fposmod(_time, a.length)
		for row: Array in Stock.upper(upper, _bones): _bones.set_bone_pose_rotation(row[0], a.rotation_track_interpolate(row[1], ft))
	var wring: float = r.get("wring", 0.0)
	if absf(wring) > 0.01:
		var third := Quaternion(Vector3.UP, wring / 3.0)
		_bones.set_bone_pose_rotation(_b_spine, third * _bones.get_bone_pose_rotation(_b_spine))
		_bones.set_bone_pose_rotation(_b_spine1, third * _bones.get_bone_pose_rotation(_b_spine1))
		_bones.set_bone_pose_rotation(_b_spine2, third * _bones.get_bone_pose_rotation(_b_spine2))


func _hands_up(dt: float) -> void:
	# Low with a crossbow he holds it before him in both hands, as he does standing.
	var raised: String = _raised if _raised != "" else ("ready" if _crouched and _prop == "crossbow" else "")
	if raised == "" and _up <= 0.0: return
	_up = move_toward(_up, 1.0 if raised != "" and not dead and _act == "" and _held != "ladder" else 0.0, dt * 7.0)
	if _clip == raised and _over.is_empty():
		_up = 0.0
		return
	if raised != "": _up_as = raised
	if _up <= 0.0: return
	var a := Stock.motions.get_animation(_up_as)
	var t: float = fposmod(_time, a.length)
	for row: Array in Stock.upper(_up_as, _bones): _bones.set_bone_pose_rotation(row[0], _bones.get_bone_pose_rotation(row[0]).slerp(a.rotation_track_interpolate(row[1], t), _up))


func _overlay(dt: float) -> void:
	_over.time += dt * _over.speed
	var a := Stock.motions.get_animation(_over.clip)
	var t: float = minf(_over.time, a.length)
	var w: float = smoothstep(0.0, 0.18, t) * smoothstep(0.0, 0.2, a.length - t)
	for row: Array in Stock.upper(_over.clip, _bones):
		_bones.set_bone_pose_rotation(row[0], _bones.get_bone_pose_rotation(row[0]).slerp(a.rotation_track_interpolate(row[1], t), w))


## The performers' eyes are all in one place, but the heads they are put on hang
## a little higher or lower. A few millimetres off, and the iris goes under the
## white as soon as he looks down.
func _find_eyes() -> void:
	_eyeball = (Vector3(.028, 1.6866, .0936) if _me.sex == "m" else Vector3(.028, 1.622, .0294)) - _bones.get_bone_global_rest(_b_head).origin


# Head, eyes, lids and mouth, on top of the recorded motion.
func _turn_eyes(q: Quaternion) -> void:
	_bones.set_bone_pose_rotation(_b_l_eye, q)
	_bones.set_bone_pose_rotation(_b_r_eye, q)
	if not _v25_has_sight: return
	# The iris is a cap over a fixed curved sclera. Rotate about
	# its optical centre instead of the stock rig's eyelid pivot.
	var c_l := _eyeball
	var c_r := c_l * Vector3(-1, 1, 1)
	# A hair's breadth forward, for eyeballs that bulge beside it.
	var proud := Vector3(0, 0, .0003)
	_bones.set_bone_pose_position(_b_l_eye, c_l + q * (_rest_l_eye + proud - c_l))
	_bones.set_bone_pose_position(_b_r_eye, c_r + q * (_rest_r_eye + proud - c_r))


func _live(dt: float) -> void:
	if absf(_turned) > 0.02 and not dead:
		var back := Quaternion(Vector3.UP, -_turned / 3.0)
		_bones.set_bone_pose_rotation(_b_spine, back * _bones.get_bone_pose_rotation(_b_spine))
		_bones.set_bone_pose_rotation(_b_spine1, back * _bones.get_bone_pose_rotation(_b_spine1))
		_bones.set_bone_pose_rotation(_b_spine2, back * _bones.get_bone_pose_rotation(_b_spine2))
	if _v25_face and _v25_face.get_blend_shape_count() > 1:
		var effort: float = .0 if dead else (.72 if _act != "" else .23)
		effort = minf(1., effort + _whip_v.length() * .09)
		_v25_effort = lerpf(_v25_effort, effort, 1. - exp(-16. * dt))
		_v25_face.set_blend_shape_value(1, _v25_effort)
	if dead:
		_lids(0.62 if not _limp else 0.95, 0.0)
		_bones.set_bone_pose_rotation(_b_mjaw, Quaternion(Vector3.RIGHT, 0.10))
		return
	var eye_goal := Vector2.ZERO
	var free: bool = _act == "" or _act == "point" or _act == "shout" or not _over.is_empty()
	var want: float = 1.0 if _look != null and free and is_inside_tree() else 0.0
	_notice = move_toward(_notice, want, dt * 2.6)
	var head_pose := Transform3D.IDENTITY
	var has_head := false
	var world_inv := Transform3D.IDENTITY
	var has_winv := false
	if want > 0.0:
		world_inv = _world().affine_inverse()
		has_winv = true
		head_pose = _bones.get_bone_global_pose(_b_head)
		has_head = true
		var chest: Transform3D = _bones.get_bone_global_pose(_b_spine2)
		var eyes: Vector3 = head_pose * Vector3(0, 0.095, 0.05)
		var to: Vector3 = chest.basis.inverse() * (world_inv * (_look as Vector3) - eyes)
		var goal := Vector2(clampf(atan2(to.x, to.z), -1.25, 1.25), clampf(atan2(to.y, sqrt(to.x * to.x + to.z * to.z)), -0.7, 0.6))
		_gaze = _gaze.lerp(goal, 1.0 - exp(-5.5 * dt))
	if _notice > 0.001:
		var neck: Quaternion = _bones.get_bone_pose_rotation(_b_neck)
		var top: Quaternion = _bones.get_bone_pose_rotation(_b_head)
		var both: Quaternion = neck * top
		var w: float = smoothstep(0.0, 1.0, _notice) * 0.88
		var turn := Quaternion(Vector3.UP, _gaze.x) * Quaternion(Vector3.RIGHT, -_gaze.y)
		var aim: Quaternion = both.slerp(turn, w)
		neck = neck.slerp(turn * top.inverse(), w * 0.42)
		_bones.set_bone_pose_rotation(_b_neck, neck)
		_bones.set_bone_pose_rotation(_b_head, neck.inverse() * aim)
		has_head = false
	else: _gaze = Vector2.ZERO
	if _level > 0: return
	var live_d2 := 64.0 if Mobile.on() else 144.0
	if _cam_d2 > live_d2 and not _cam_zoomed and _v25_face == null and not perform.is_valid(): return
	# Eyes run ahead of the head, and never quite rest.
	_dart -= dt
	if _dart <= 0.0:
		_dart = _rng.randf_range(0.35, 2.4)
		_glance = Vector2(_rng.randfn(0.0, 0.05), _rng.randfn(0.0, 0.03)) if want > 0.0 else Vector2(_rng.randfn(0.0, 0.17), _rng.randfn(-0.05, 0.06))
		if _glance.length_squared() > 0.0484 and _rng.randf() < 0.6: _next_blink = 0.0 # 0.22^2
	if want > 0.0:
		if not has_head:
			head_pose = _bones.get_bone_global_pose(_b_head)
			has_head = true
		var to: Vector3 = head_pose.basis.inverse() * (world_inv * (_look as Vector3) - head_pose * Vector3(0, 0.095, 0.05))
		eye_goal = Vector2(atan2(to.x, to.z), atan2(to.y, sqrt(to.x * to.x + to.z * to.z)))
	if _in_combat and _flow != null and _flow.read_face != Vector3.INF:
		if not has_head: head_pose = _bones.get_bone_global_pose(_b_head)
		if not has_winv: world_inv = _world().affine_inverse()
		var to: Vector3 = head_pose.affine_inverse() * (world_inv * _flow.read_face) - Vector3(.0, .092, .094)
		var eye_line := Vector2(atan2(to.x, to.z), atan2(to.y, sqrt(to.x * to.x + to.z * to.z)))
		eye_goal = eye_goal.lerp(eye_line, smoothstep(.011, .351, to.normalized().z))
		eye_goal += _glance * .094
	else: eye_goal += _glance
	if _v25_face:
		eye_goal = Vector2(clampf(eye_goal.x, -.409, .409), clampf(eye_goal.y, -.206, .137))
	else:
		eye_goal = Vector2(clampf(eye_goal.x, -0.55, 0.55), clampf(eye_goal.y, -0.35, 0.28))
	_aim_eye = _aim_eye.lerp(eye_goal, 1.0 - exp(-32.0 * dt))
	var q := Quaternion(Vector3.UP, _aim_eye.x) * Quaternion(Vector3.RIGHT, -_aim_eye.y)
	_turn_eyes(q)
	_next_blink -= dt
	if _next_blink <= 0.0:
		_blink = 1.0
		_next_blink = _rng.randf_range(1.6, 6.5)
	_blink = maxf(0.0, _blink - dt / 0.19)
	# Lids shut in a third of a blink and open in the rest.
	var shut: float = smoothstep(1.0, 0.68, _blink) * smoothstep(0.0, 0.6, _blink) if _blink > 0.0 else 0.0
	# Nobody looks while he kisses.
	if _held == "hold_her" or _held == "hold_him": shut = 0.95
	_lids(maxf(shut, clampf(-_aim_eye.y * 0.7, -0.15, 0.4) + (0.10 if _is_old else 0.0)), shut)
	var open: float = 0.0
	if _clip == "shout" or (not _over.is_empty() and _over.get("clip", "") == "shout"): open = 0.34 * smoothstep(0.0, 0.2, _act_left) * smoothstep(1.6, 1.3, _act_left)
	elif _held == "talk" and _act == "":
		open = 0.11 * maxf(0.0, sin(_time * 9.1) * sin(_time * 5.3 + 1.0) + 0.25) * smoothstep(-0.25, 0.25, sin(_time * 0.9 + seed))
	elif _clip == "hit" or _clip == "startle" or _clip == "grabbed": open = 0.12
	_jaw = lerpf(_jaw, open, 1.0 - exp(-22.0 * dt))
	_bones.set_bone_pose_rotation(_b_mjaw, Quaternion(Vector3.RIGHT, _jaw))
	if _v25_face and not _in_combat and _v25_face.get_blend_shape_count() > 2:
		_v25_face.set_blend_shape_value(2, minf(_jaw * 3.6, .61))


func _begin_freeze_dead() -> void:
	if not dead or not _still or _limp or _tumble != null: return
	if RenderingServer.get_current_rendering_method() != "gl_compatibility": return
	_freeze_dead_face()
	_freeze_queue.clear()
	_freeze_posed = false
	_freeze_wait = 0
	for m: MeshInstance3D in _near:
		if m != null and is_instance_valid(m) and m.visible and m.mesh is ArrayMesh and m.skin != null and not _frozen_parts.has(m):
			_freeze_queue.append(m)
	if _far != null and is_instance_valid(_far) and _far.visible and _far.mesh is ArrayMesh and _far.skin != null and not _frozen_parts.has(_far):
		_freeze_queue.append(_far)
	if not _freeze_queue.is_empty():
		_wake()


func _step_freeze_dead() -> void:
	if not _freeze_posed:
		_bones.force_update_all_bone_transforms()
		_freeze_posed = true
		# A newly restored SkinReference may have a valid RID but zero
		# uploaded bones until Skeleton3D runs its deferred update.
		return
	while not _freeze_queue.is_empty():
		var m: MeshInstance3D = _freeze_queue[0]
		if m == null or not is_instance_valid(m) or _frozen_parts.has(m) or m.skin == null:
			_freeze_queue.pop_front()
			continue
		var sr := m.get_skin_reference()
		if sr == null or not sr.get_skeleton().is_valid():
			_freeze_wait += 1
			if _freeze_wait >= 4:
				_freeze_queue.clear()
			return
		_freeze_queue.pop_front()
		var rec := BlendBake.freeze_mesh(m)
		if not rec.is_empty():
			_frozen_parts[m] = rec
		return


func _thaw_dead() -> void:
	_freeze_queue.clear()
	_freeze_posed = false
	if not _frozen_parts.is_empty():
		for m in _frozen_parts:
			BlendBake.thaw_mesh(m, _frozen_parts[m])
		_frozen_parts.clear()
	if _v25_face != null and is_instance_valid(_v25_face) and _v25_face.has_meta("live_face"):
		var live: Dictionary = _v25_face.get_meta("live_face")
		var ovr := _v25_face.get_surface_override_material(0)
		_v25_face.mesh = live.mesh
		for i in _v25_face.get_blend_shape_count():
			_v25_face.set_blend_shape_value(i, live.weights.get(String(live.mesh.get_blend_shape_name(i)), 0.0))
		if ovr != null: _v25_face.set_surface_override_material(0, ovr)
		_v25_face.remove_meta("live_face")


func _freeze_dead_face() -> void:
	if _v25_face == null or not dead: return
	var m := _v25_face.mesh as ArrayMesh
	if m == null or m.get_blend_shape_count() == 0: return
	var weights := {}
	for i in m.get_blend_shape_count():
		var w := _v25_face.get_blend_shape_value(i)
		if w != 0.0:
			weights[String(m.get_blend_shape_name(i))] = w
	var ovr := _v25_face.get_surface_override_material(0)
	_v25_face.set_meta("live_face", {"mesh": m, "weights": weights})
	_v25_face.mesh = BlendBake.bake(m, weights)
	if ovr != null: _v25_face.set_surface_override_material(0, ovr)


# 0 open, 1 shut. The lids slide over the ball of the eye.
func _lids(shut: float, squeeze: float) -> void:
	if _v25_face and _v25_face.get_blend_shape_count() > 0: _v25_face.set_blend_shape_value(0, clampf(shut, 0., 1.))
	var q_top := Quaternion(Vector3.RIGHT, 0.66 * shut)
	var q_bot := Quaternion(Vector3.RIGHT, -0.10 * maxf(shut, 0.0) - 0.04 * squeeze)
	_bones.set_bone_pose_rotation(_b_r_blink_top, q_top)
	_bones.set_bone_pose_position(_b_r_blink_top, _rest_r_eye + q_top * _off_r_blink_top)
	_bones.set_bone_pose_rotation(_b_r_blink_bot, q_bot)
	_bones.set_bone_pose_position(_b_r_blink_bot, _rest_r_eye + q_bot * _off_r_blink_bot)
	_bones.set_bone_pose_rotation(_b_l_blink_top, q_top)
	_bones.set_bone_pose_position(_b_l_blink_top, _rest_l_eye + q_top * _off_l_blink_top)
	_bones.set_bone_pose_rotation(_b_l_blink_bot, q_bot)
	_bones.set_bone_pose_position(_b_l_blink_bot, _rest_l_eye + q_bot * _off_l_blink_bot)


func _world() -> Transform3D:
	return (global_transform if is_inside_tree() else transform) * _rig.transform
