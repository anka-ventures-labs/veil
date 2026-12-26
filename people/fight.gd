extends RefCounted
## How somebody fights: motions set by hand, a few poses each, and worked out
## from where the fists and feet are to be. Made once, when people are first
## needed, and laid into the same library as the recorded motions.
##
## Space: metres of the male figure, +Y up, +Z the way he faces, +X his left.
## A pose: hip (metres from standing), turn (hips, radians to the left), lean
## (forward), twist (chest over hips, to the left), L and R (wrists), le and re
## (which way the elbows point), lf and rf (ankles), fist 0 to 1,
## nod (the face down), tilt (to the side), lt and rt (heels up), all radians.

const RATE := 30.0
const STAND := {"hip": Vector3(0, -0.07, 0), "turn": -0.55, "lean": 0.10, "twist": 0.10, "L": Vector3(0.10, 1.40, 0.36), "R": Vector3(-0.12, 1.36, 0.22), "le": Vector3(0.5, -1, -0.1), "re": Vector3(-0.6, -1, -0.2),
	"lf": Vector3(0.13, 0.10, 0.25), "rf": Vector3(-0.19, 0.10, -0.25), "fist": 1.0, "nod": 0.0, "tilt": 0.0, "lt": 0.0, "rt": 0.0}
## The instant of full extension in each authored motion, in clip seconds.
## Wind-up can stretch during a crossing. Recovery plays at its own speed.
const SLIPS := ["slip_left", "slip_right"]
const REACTIONS := ["flinch", "rock", "fold", "lifted", "buckle", "reel_left", "reel_right", "over_hip", "brace"]
const RECEIVES := {"hip_throw": "tipped", "parry": "opened", "catch_knee": "drawn", "wrist_palm": "bound_arm"}
const CONTACT := {
	"clinch": 0.20, "knee": 0.24,
	"tipped": 0.42, "hip_throw": 0.42, "twin": 0.30,
	"turn_left": 0.25, "turn_right": 0.25,
	"catch_knee": 0.23, "drawn": 0.23, "wrist_palm": 0.24, "bound_arm": 0.24, "opened": 0.17,
	"jab": 0.16, "cross": 0.21, "hook": 0.25, "kick": 0.31,
	"palm": 0.28, "elbow": 0.24, "spin": 0.33, "sweep_low": 0.39, "shoulder": 0.25,
	"drive": 0.25, "flying": 0.32, "rising": 0.22, "rib": 0.18, "parry": 0.17, "smash": 0.32,
	"slash": 0.27, "stab": 0.21,
}
## name: [seconds, loops, [time, what differs from STAND] ...]
const MOVES := {
	# Catch the sleeve, take the collar, then draw both hands to the ribs.
	"clinch": [0.50, false, [0.0, {}],
		[0.09, {"hip": Vector3(-0.04, -0.14, 0.07), "turn": -0.42, "twist": 0.08, "L": Vector3(0.18, 1.38, 0.54), "R": Vector3(-0.18, 1.32, 0.26), "lf": Vector3(0.12, 0.15, 0.36), "fist": 0.0}],
		[0.20, {"hip": Vector3(0.02, -0.12, 0.15), "turn": -0.18, "twist": 0.10, "L": Vector3(0.20, 1.28, 0.63), "R": Vector3(-0.12, 1.45, 0.68), "lf": Vector3(0.13, 0.10, 0.46), "lean": 0.15, "fist": 0.85}],
		[0.32, {"hip": Vector3(-0.06, -0.19, -0.05), "turn": -0.58, "twist": -0.30, "L": Vector3(0.12, 1.02, 0.4), "R": Vector3(-0.25, 1.23, 0.42), "lf": Vector3(0.13, 0.10, 0.46), "lean": 0.08}],
		[0.50, {}]],
	# Keep the guide hand high while lifting the rear knee from the floor.
	"knee": [0.59, false, [0.0, {"L": Vector3(0.14, 1.16, 0.45), "R": Vector3(-0.21, 1.24, 0.4)}],
		[0.12, {"hip": Vector3(0.05, -0.14, 0.06), "L": Vector3(0.16, 1.43, 0.56), "R": Vector3(-0.14, 1.42, 0.52), "rf": Vector3(-0.19, 0.18, -0.16), "rt": 0.73}],
		[0.24, {"hip": Vector3(0.06, 0.02, 0.22), "turn": 0.23, "twist": -0.37, "lean": -0.14, "L": Vector3(0.21, 1.36, 0.62), "R": Vector3(-0.16, 1.31, 0.58), "rf": Vector3(-0.04, 0.69, 0.42), "rt": 1.04}],
		[0.33, {"hip": Vector3(0.04, -0.03, 0.19), "turn": 0.29, "twist": -0.21, "rf": Vector3(-0.10, 0.48, 0.34), "rt": 0.87, "L": Vector3(0.22, 1.4, 0.42)}],
		[0.59, {}]],
	# The outside fist travels around with the change of facing. Hands
	# switch, but both turns recover to the same left-foot-forward guard.
	"turn_left": [0.56, false, [0.0, {}],
		[0.08, {"hip": Vector3(-0.08, -0.21, -0.02), "turn": -0.65, "twist": -0.27, "lean": 0.29, "L": Vector3(0.17, 1.36, 0.32), "R": Vector3(-0.39, 1.08, 0.03), "lf": Vector3(0.19, 0.19, 0.27)}],
		[0.16, {"hip": Vector3(-0.06, -0.14, 0.11), "turn": -0.12, "twist": -0.4, "lean": 0.22, "L": Vector3(0.13, 1.44, 0.31), "R": Vector3(-0.49, 1.36, 0.52), "re": Vector3(-1, -0.4, -0.38), "lf": Vector3(0.19, 0.22, 0.42), "rf": Vector3(-0.19, 0.2, -0.38), "rt": 0.71}],
		[0.25, {"hip": Vector3(0.025, -0.10, 0.2), "turn": 0.24, "twist": 0.59, "lean": 0.17, "L": Vector3(0.28, 1.32, 0.19), "R": Vector3(-0.03, 1.47, 0.91), "re": Vector3(-1, -0.18, -0.32), "lf": Vector3(0.2, 0.10, 0.42), "rf": Vector3(-0.15, 0.14, -0.27), "rt": 0.8}],
		[0.32, {"hip": Vector3(0.09, -0.14, 0.17), "turn": 0.48, "twist": 0.62, "lean": 0.24, "R": Vector3(0.31, 1.39, 0.69), "re": Vector3(-1, -0.25, -0.16), "L": Vector3(0.31, 1.26, 0.1), "lf": Vector3(0.2, 0.10, 0.42), "rt": 0.57}],
		[0.56, {}]],
	"turn_right": [0.56, false, [0.0, {}],
		[0.08, {"hip": Vector3(0.075, -0.22, 0.0), "turn": -0.13, "twist": 0.28, "lean": 0.26, "R": Vector3(-0.10, 1.36, 0.27), "L": Vector3(0.38, 1.1, 0.2), "lf": Vector3(0.16, 0.21, 0.23)}],
		[0.16, {"hip": Vector3(0.06, -0.16, 0.12), "turn": -0.37, "twist": 0.21, "lean": 0.22, "R": Vector3(-0.14, 1.45, 0.27), "L": Vector3(0.51, 1.36, 0.55), "le": Vector3(1, -0.32, -0.35), "lf": Vector3(0.16, 0.21, 0.46), "rf": Vector3(-0.18, 0.2, -0.39), "rt": 0.7}],
		[0.25, {"hip": Vector3(-0.035, -0.11, 0.20), "turn": -0.66, "twist": -0.41, "lean": 0.17, "R": Vector3(-0.24, 1.33, 0.2), "L": Vector3(0.035, 1.47, 0.91), "le": Vector3(1, -0.15, -0.3), "lf": Vector3(0.13, 0.1, 0.49), "rf": Vector3(-0.23, 0.13, -0.29), "rt": 0.69}],
		[0.32, {"hip": Vector3(-0.08, -0.15, 0.16), "turn": -0.89, "twist": -0.48, "lean": 0.22, "L": Vector3(-0.29, 1.38, 0.71), "le": Vector3(1, -0.07, -0.24), "R": Vector3(-0.32, 1.32, 0.14), "lf": Vector3(0.13, 0.1, 0.49), "rt": 0.38}],
		[0.56, {}]],
	"fists": [1.6, true, [0.0, {}], [0.8, {"hip": Vector3(0.01, -0.09, 0.01), "L": Vector3(0.10, 1.385, 0.37), "R": Vector3(-0.12, 1.345, 0.23)}], [1.6, {}]],
	# Travel is in the character controller. Feet lift during the crossing and
	# the front heel comes down before the knuckles arrive.
	"drive": [0.55, false, [0.0, {}],
		[0.07, {"hip": Vector3(0, -0.21, -0.06), "lean": 0.35, "turn": -0.83, "R": Vector3(-0.31, 1.18, 0.04)}],
		[0.16, {"hip": Vector3(0, -0.02, 0.07), "lean": 0.35, "L": Vector3(0.14, 1.32, 0.53), "R": Vector3(-0.24, 1.27, 0.11), "lf": Vector3(0.1, 0.34, 0.46), "rf": Vector3(-0.18, 0.23, -0.49), "rt": 1.0}],
		[0.25, {"hip": Vector3(0, -0.14, 0.25), "lean": 0.28, "turn": 0.32, "twist": 0.58, "R": Vector3(0.02, 1.47, 1.04), "re": Vector3(-0.9, -0.2, -0.3), "L": Vector3(0.24, 1.16, 0.25), "lf": Vector3(0.10, 0.1, 0.55), "rf": Vector3(-0.14, 0.23, -0.37), "rt": 0.87}],
		[0.31, {"hip": Vector3(0, -0.18, 0.25), "lean": 0.33, "turn": 0.39, "twist": 0.54, "R": Vector3(0.08, 1.44, 0.99), "L": Vector3(0.29, 1.10, 0.22), "lf": Vector3(0.10, 0.1, 0.55), "rf": Vector3(-0.14, 0.16, -0.27), "rt": 0.55}],
		[0.55, {}]],
	# Skip off the rear foot, tuck the other knee, strike with the left heel.
	"flying": [0.72, false, [0.0, {}],
		[0.09, {"hip": Vector3(0.04, -0.23, -0.05), "lean": 0.48, "twist": 0.42, "lf": Vector3(0.18, 0.25, 0.12), "L": Vector3(0.36, 0.92, 0.16)}],
		[0.21, {"hip": Vector3(-0.06, 0.09, 0.06), "turn": -1.08, "lean": -0.10, "lf": Vector3(0.18, 0.76, 0.37), "rf": Vector3(-0.08, 0.4, -0.42), "L": Vector3(0.20, 1.62, 0.43), "R": Vector3(-0.27, 1.38, -0.24)}],
		[0.32, {"hip": Vector3(-0.03, 0.15, 0.16), "turn": -1.18, "twist": 0.56, "lean": -0.52, "lf": Vector3(0.01, 1.31, 1.14), "rf": Vector3(-0.19, 0.54, -0.26), "L": Vector3(0.22, 1.20, 0.31), "R": Vector3(-0.31, 1.44, -0.38)}],
		[0.39, {"hip": Vector3(-0.04, 0.04, 0.16), "turn": -1.13, "twist": 0.40, "lean": -0.46, "lf": Vector3(0.01, 1.20, 1.10), "rf": Vector3(-0.12, 0.19, -0.04), "L": Vector3(0.20, 1.24, 0.36), "R": Vector3(-0.36, 1.39, -0.36)}],
		[0.52, {"hip": Vector3(-0.06, -0.22, 0.08), "lean": 0.35, "lf": Vector3(0.12, 0.24, 0.34), "rf": Vector3(-0.16, 0.10, -0.1)}],
		[0.72, {}]],
	"rising": [0.52, false, [0.0, {}],
		[0.11, {"hip": Vector3(-0.10, -0.28, 0.07), "turn": -0.78, "twist": -0.21, "lean": 0.36, "R": Vector3(-0.27, 0.86, 0.27), "L": Vector3(0.12, 1.23, 0.35)}],
		[0.22, {"hip": Vector3(0.04, -0.05, 0.19), "turn": 0.36, "twist": 0.52, "lean": 0.15, "R": Vector3(0, 1.51, 0.70), "re": Vector3(-0.16, -1.0, 0.35), "lf": Vector3(0.11, 0.1, 0.39), "rf": Vector3(-0.19, 0.18, -0.15), "rt": 0.69}],
		[0.30, {"hip": Vector3(0.04, -0.01, 0.12), "turn": 0.44, "twist": 0.71, "lean": -0.12, "R": Vector3(0.08, 1.78, 0.48), "re": Vector3(-0.18, -1, 0.42), "rf": Vector3(-0.2, 0.19, -0.15), "rt": 0.72}],
		[0.52, {}]],
	"rib": [0.43, false, [0.0, {}],
		[0.07, {"hip": Vector3(0.12, -0.17, 0.01), "turn": -0.16, "twist": 0.38, "L": Vector3(0.40, 1.10, 0.12)}],
		[0.18, {"hip": Vector3(0.02, -0.22, 0.19), "turn": -0.93, "twist": -0.34, "lean": 0.30, "L": Vector3(-0.02, 1.02, 0.80), "le": Vector3(1, -0.2, 0), "R": Vector3(-0.18, 1.28, 0.35), "lf": Vector3(0.15, 0.10, 0.32)}],
		[0.23, {"hip": Vector3(0, -0.22, 0.17), "lean": 0.28, "turn": -1.0, "twist": -0.38, "L": Vector3(-0.17, 1.08, 0.64), "le": Vector3(1, -0.2, 0)}],
		[0.43, {}]],
	# The lead hand brushes the weapon across, the other fires through.
	"parry": [0.44, false, [0.0, {}],
		[0.06, {"hip": Vector3(0.13, -0.15, 0.02), "turn": -0.9, "lean": 0.26, "L": Vector3(-0.25, 1.46, 0.55), "R": Vector3(-0.17, 1.27, 0.13), "fist": 0.1}],
		[0.17, {"hip": Vector3(0.05, -0.12, 0.19), "turn": 0.26, "twist": 0.65, "lean": 0.22, "R": Vector3(0.01, 1.49, 0.91), "L": Vector3(0.55, 1.24, 0.36), "lf": Vector3(0.15, 0.1, 0.44), "rf": Vector3(-0.11, 0.17, -0.18), "rt": 0.5}],
		[0.23, {"hip": Vector3(0.03, -0.13, 0.19), "turn": 0.3, "twist": 0.58, "lean": 0.20, "R": Vector3(0.12, 1.49, 0.88), "L": Vector3(0.43, 1.12, 0.19), "lf": Vector3(0.15, 0.1, 0.44)}],
		[0.44, {}]],
	"smash": [0.74, false, [0.0, {}],
		[0.16, {"hip": Vector3(-0.12, -0.09, -0.10), "turn": -0.94, "twist": -0.32, "lean": -0.17, "R": Vector3(-0.32, 1.85, -0.23), "re": Vector3(-1, 0.24, -0.06), "L": Vector3(0.11, 1.35, 0.56)}],
		[0.26, {"hip": Vector3(-0.04, -0.07, 0.10), "turn": 0.14, "twist": 0.31, "lean": 0.25, "R": Vector3(-0.25, 1.84, 0.63), "re": Vector3(-1, 0.55, -0.09), "lf": Vector3(0.14, 0.12, 0.40)}],
		[0.32, {"hip": Vector3(0.10, -0.21, 0.24), "turn": 0.34, "twist": 0.62, "lean": 0.42, "R": Vector3(0.02, 1.44, 0.91), "re": Vector3(-1, 0.48, 0), "lf": Vector3(0.14, 0.10, 0.46), "rf": Vector3(-0.18, 0.18, -0.33), "rt": 0.65}],
		[0.43, {"hip": Vector3(0.08, -0.27, 0.22), "turn": 0.58, "twist": 0.76, "lean": 0.65, "R": Vector3(0.28, 0.88, 0.74), "lf": Vector3(0.14, 0.10, 0.46)}],
		[0.74, {}]],
	# Both members of a counter are sampled from the same normalized clock.
	# The left hand guides the weapon arm while the right knee comes through.
	"catch_knee": [0.57, false, [0.0, {}],
		[0.07, {"hip": Vector3(0.04,-0.20,-0.04), "turn": -0.82, "lean": 0.32, "L": Vector3(0.19,1.2,0.65), "R": Vector3(-0.27,1.34,0.46), "fist": 0.15}],
		[0.14, {"hip": Vector3(0.11,-0.15,0.10), "lean": 0.25, "L": Vector3(0.36,1.18,0.46), "R": Vector3(-0.18,1.49,0.66), "rf": Vector3(-0.14,0.28,-0.29), "rt": 1.0, "lf": Vector3(0.19,0.1,0.30), "fist": 0.2}],
		[0.23, {"hip": Vector3(0.086,0.005,0.22), "turn": 0.22, "twist": -0.31, "lean": -0.22, "L": Vector3(0.3,1.06,0.39), "R": Vector3(-0.16,1.32,0.56), "lf": Vector3(0.16,0.14,0.29), "lt": 0.32, "rf": Vector3(0.01,0.69,0.49), "fist": 0.24}],
		[0.29, {"hip": Vector3(0.09,-0.035,0.21), "turn": 0.35, "twist": -0.27, "lean": -0.13, "L": Vector3(0.37,1.0,0.33), "R": Vector3(-0.27,1.18,0.46), "lf": Vector3(0.16,0.10,0.29), "rf": Vector3(-0.03,0.65,0.50)}],
		[0.41, {"hip": Vector3(0.04,-0.16,0.06), "lean": 0.19, "rf": Vector3(-0.17,0.23,0.03)}], [0.57, {}]],
	"drawn": [0.50, false, [0.0, {}],
		[0.10, {"hip": Vector3(-0.02,-0.12,0.03), "turn": 0.08, "lean": 0.26, "R": Vector3(-0.22,1.20,0.53), "L": Vector3(0.09,1.21,0.62)}],
		[0.23, {"hip": Vector3(-0.025,-0.145,0.015), "lean": 0.34, "turn": 0.21, "twist": 0.16, "R": Vector3(-0.30,1.06,0.35), "L": Vector3(0.31,1.19,0.38), "nod": 0.10}],
		[0.50, {}]],
	# Outside the sword arm. Pin the wrist high, dip under it, drive the
	# opposite palm up from the legs and let the shoulder follow through.
	"wrist_palm": [0.59, false, [0.0, {}],
		[0.075, {"hip": Vector3(-0.11,-0.21,-0.03), "turn": -0.82, "lean": 0.34, "twist": -0.20, "L": Vector3(0.21,1.68,0.43), "R": Vector3(-0.24,1.06,0.12), "fist": 0.12}],
		[0.145, {"hip": Vector3(-0.06,-0.25,0.09), "turn": -0.41, "lean": 0.19, "L": Vector3(0.38,1.62,0.51), "R": Vector3(-0.14,1.04,0.28), "lf": Vector3(0.1,0.11,0.42), "fist": 0.15}],
		[0.24, {"hip": Vector3(0.055,-0.065,0.195), "lean": 0.16, "turn": 0.26, "twist": 0.50, "L": Vector3(0.36,1.47,0.46), "R": Vector3(-0.015,1.46,0.81), "re": Vector3(-0.25,-1,0.29), "lf": Vector3(0.11,0.10,0.40), "rf": Vector3(-0.18,0.18,-0.18), "rt": 0.66, "fist": 0.08}],
		[0.32, {"hip": Vector3(0.04,-0.055,0.20), "turn": 0.38, "twist": 0.68, "R": Vector3(0.07,1.76,0.68), "L": Vector3(0.38,1.19,0.28), "lf": Vector3(0.11,0.10,0.40), "rf": Vector3(-0.16,0.18,-0.17), "rt": 0.66, "fist": 0.14}], [0.59, {}]],
	"bound_arm": [0.50, false, [0.0, {}],
		[0.11, {"turn": 0.11, "twist": 0.24, "R": Vector3(-0.27,1.72,0.47), "L": Vector3(0.27,1.25,0.42), "re": Vector3(-1,0.35,0.04)}],
		[0.24, {"hip": Vector3(-0.03,-0.1,0.045), "turn": 0.31, "twist": 0.21, "R": Vector3(-0.36,1.47,0.41), "re": Vector3(-1,0.43,0.2), "L": Vector3(0.34,1.04,0.16), "lean": 0.14}], [0.50, {}]],
	# A weapon is knocked wide first. The face stays still until the reply.
	"opened": [0.46, false, [0.0, {"L": Vector3(0.10, 1.2, 0.57), "R": Vector3(-0.25, 1.17, 0.4)}],
		[0.09, {"twist": -0.48, "lean": 0.02, "L": Vector3(0.50, 1.44, 0.27), "R": Vector3(-0.45, 1.14, 0.04)}],
		[0.25, {"twist": -0.38, "L": Vector3(0.46, 1.29, 0.18), "R": Vector3(-0.41, 1.1, 0.07)}],
		[0.46, {}]],
	"winded": [1.2, true,
		[0.0, {"hip": Vector3(0, -0.2, -0.14), "lean": 0.51, "L": Vector3(0.21, 0.78, 0.41), "R": Vector3(-0.27, 0.64, 0.25), "nod": 0.23}],
		[0.58, {"hip": Vector3(0.05, -0.24, -0.15), "lean": 0.64, "L": Vector3(0.18, 0.65, 0.36), "R": Vector3(-0.21, 0.52, 0.15), "nod": 0.34}],
		[1.2, {"hip": Vector3(0, -0.2, -0.14), "lean": 0.51, "L": Vector3(0.21, 0.78, 0.41), "R": Vector3(-0.27, 0.64, 0.25), "nod": 0.23}]],
	# Light contact is absorbed above the shoulders. A heavy return needs a
	# recovery step, and a low sweep takes away the supporting knee.
	"flinch": [0.30, false, [0.0, {}],
		[0.055, {"hip": Vector3(0,-0.085,-0.025), "lean": -0.04, "nod": -0.16, "tilt": -0.14, "twist": -0.14, "L": Vector3(0.17,1.56,0.21), "R": Vector3(-0.07,1.30,0.32)}],
		[0.15, {"lean": 0.22, "nod": 0.15, "L": Vector3(0.09,1.48,0.29), "R": Vector3(-0.10,1.50,0.19)}], [0.30, {}]],
	"lifted": [0.61, false, [0.0, {}],
		[0.085, {"hip": Vector3(0.03,0.03,-0.06), "lean": -0.42, "turn": -0.16, "nod": -0.42, "L": Vector3(0.39,1.53,0.25), "R": Vector3(-0.44,1.48,0.07), "lf": Vector3(0.12,0.17,0.13), "lt": 0.57, "rf": Vector3(-0.16,0.29,-0.24)}],
		[0.24, {"hip": Vector3(0.0,-0.13,-0.19), "lean": -0.33, "nod": -0.27, "L": Vector3(0.56,1.15,0.0), "R": Vector3(-0.41,1.06,0.17), "rf": Vector3(-0.27,0.1,-0.51)}],
		[0.39, {"hip": Vector3(0.02,-0.29,-0.13), "lean": 0.34, "nod": 0.25, "L": Vector3(0.35,0.89,0.22), "R": Vector3(-0.13,1.09,0.26)}], [0.61, {}]],
	"buckle": [0.73, false, [0.0, {}],
		[0.12, {"hip": Vector3(-0.13,-0.23,-0.06), "turn": 0.08, "lean": 0.12, "lf": Vector3(0.41,0.25,0.38), "L": Vector3(0.44,1.38,0.41), "R": Vector3(-0.44,1.16,0.22), "tilt": -0.24}],
		[0.29, {"hip": Vector3(-0.11,-0.53,-0.12), "turn": 0.26, "lean": 0.67, "nod": 0.16, "L": Vector3(0.37,0.52,0.41), "R": Vector3(-0.27,0.20,0.23), "rf": Vector3(-0.18,0.17,-0.51), "rt": 0.69}],
		[0.50, {"hip": Vector3(0.06,-0.41,-0.15), "lean": 0.74, "L": Vector3(0.24,0.54,0.38), "R": Vector3(-0.29,0.69,0.42), "nod": 0.32}], [0.73, {}]],
	"reel_left": [0.55, false, [0.0, {}],
		[0.095, {"hip": Vector3(0.09,-0.14,-0.03), "turn": 0.28, "twist": 0.86, "lean": 0.02, "tilt": -0.44, "nod": -0.12, "L": Vector3(0.44,1.41,-0.24), "R": Vector3(0.30,1.26,0.29), "rf": Vector3(-0.1,0.19,-0.31)}],
		[0.23, {"hip": Vector3(0.15,-0.25,-0.14), "turn": 0.49, "twist": 0.81, "lean": 0.42, "tilt": -0.27, "L": Vector3(0.42,0.94,-0.44), "R": Vector3(0.47,0.87,0.2), "rf": Vector3(-0.025,0.1,-0.46), "lf": Vector3(0.22,0.14,0.18)}],
		[0.40, {"hip": Vector3(0.07,-0.20,-0.09), "turn": 0.14, "lean": 0.4, "L": Vector3(0.24,0.8,0.12), "R": Vector3(-0.1,1.08,0.47)}], [0.55, {}]],
	"reel_right": [0.56, false, [0.0, {}],
		[0.085, {"hip": Vector3(-0.11,-0.15,0.01), "turn": -0.84, "twist": -0.47, "tilt": 0.42, "nod": 0.14, "L": Vector3(-0.27,1.36,0.4), "R": Vector3(-0.34,1.40,-0.29), "rf": Vector3(-0.31,0.19,-0.28)}],
		[0.23, {"hip": Vector3(-0.19,-0.28,-0.13), "turn": -1.17, "twist": -0.42, "lean": 0.39, "tilt": 0.33, "L": Vector3(-0.56,0.92,0.19), "R": Vector3(-0.37,0.96,-0.55), "rf": Vector3(-0.33,0.10,-0.44), "lf": Vector3(0.07,0.15,0.19)}],
		[0.38, {"hip": Vector3(-0.1,-0.23,-0.10), "lean": 0.44, "nod": 0.32, "L": Vector3(-0.15,1.02,0.46), "R": Vector3(-0.25,0.78,0.04)}], [0.56, {}]],
	# Distinct recoil silhouettes. The impulse over these poses sets the direction.
	"fold": [0.50, false, [0.0, {}],
		[0.11, {"hip": Vector3(0, -0.25, -0.18), "lean": 0.84, "turn": 0.22, "L": Vector3(0.18, 0.83, 0.29), "R": Vector3(-0.19, 0.96, 0.25), "nod": 0.31, "rf": Vector3(-0.17, 0.15, -0.38)}],
		[0.28, {"hip": Vector3(0, -0.26, -0.05), "lean": 0.65, "turn": 0.03, "L": Vector3(0.08, 0.9, 0.28), "R": Vector3(-0.12, 0.83, 0.21), "nod": 0.26}],
		[0.50, {}]],
	"rock": [0.46, false, [0.0, {}],
		[0.11, {"hip": Vector3(-0.08, -0.11, -0.11), "lean": -0.40, "twist": 0.57, "L": Vector3(0.44, 1.53, 0.07), "R": Vector3(-0.42, 1.27, 0.15), "nod": -0.31, "tilt": 0.2, "rf": Vector3(-0.21, 0.20, -0.34)}],
		[0.25, {"hip": Vector3(-0.04, -0.18, -0.20), "lean": -0.18, "twist": 0.34, "L": Vector3(0.45, 1.16, 0.17), "R": Vector3(-0.24, 1.11, 0.21), "nod": -0.15, "rf": Vector3(-0.22, 0.1, -0.49)}],
		[0.46, {}]],
	# What the master teaches: see game/story/moves.json.
	"palm": [0.66, false, [0.0, {}],
		[0.15, {"L": Vector3(0.17, 1.08, 0.02), "R": Vector3(-0.17, 1.08, 0.02), "turn": 0.0, "twist": 0.0, "hip": Vector3(0, -0.16, -0.08), "lean": 0.02, "le": Vector3(0.6, -0.4, -1), "re": Vector3(-0.6, -0.4, -1), "fist": 0.1}],
		[0.27, {"L": Vector3(0.1, 1.36, 0.8), "R": Vector3(-0.1, 1.28, 0.78), "turn": 0.0, "twist": 0.0, "hip": Vector3(0, -0.18, 0.26), "lean": 0.22, "lf": Vector3(0.12, 0.1, 0.46), "rf": Vector3(-0.14, 0.1, -0.34), "fist": 0.0}],
		[0.4, {"L": Vector3(0.1, 1.36, 0.78), "R": Vector3(-0.1, 1.28, 0.76), "turn": 0.0, "twist": 0.0, "hip": Vector3(0, -0.18, 0.24), "lean": 0.22, "lf": Vector3(0.12, 0.1, 0.46), "rf": Vector3(-0.14, 0.1, -0.34), "fist": 0.0}],
		[0.66, {}]],
	"elbow": [0.56, false, [0.0, {}],
		[0.1, {"R": Vector3(-0.3, 1.4, 0.02), "twist": -0.40, "hip": Vector3(0, -0.1, -0.04)}],
		[0.22, {"R": Vector3(0.16, 1.4, 0.26), "L": Vector3(0.2, 1.36, 0.2), "turn": 0.20, "twist": 0.75, "hip": Vector3(0.02, -0.12, 0.24), "lean": 0.16, "re": Vector3(-0.2, 0.15, 1)}],
		[0.32, {"R": Vector3(0.2, 1.38, 0.22), "L": Vector3(0.2, 1.36, 0.2), "turn": 0.25, "twist": 0.80, "hip": Vector3(0.02, -0.12, 0.24), "lean": 0.16, "re": Vector3(-0.1, 0.1, 1)}],
		[0.56, {}]],
	"spin": [0.92, false, [0.0, {}],
		[0.11, {"turn": -1.6, "twist": -0.5, "hip": Vector3(0, -0.14, 0.04), "L": Vector3(0.24, 1.36, 0.2), "R": Vector3(-0.24, 1.34, 0.1)}],
		[0.23, {"turn": -3.4, "twist": -0.4, "hip": Vector3(0, -0.06, 0.1), "rf": Vector3(-0.08, 0.72, 0.30), "lean": 0.05, "L": Vector3(0.26, 1.34, 0.16), "R": Vector3(-0.26, 1.3, 0.06)}],
		[0.33, {"turn": -4.7, "twist": -0.3, "hip": Vector3(0.02, -0.02, 0.12), "rf": Vector3(-0.02, 1.20, 1.02), "lean": -0.30, "L": Vector3(0.3, 1.3, 0.1), "R": Vector3(-0.3, 1.26, -0.04)}],
		[0.47, {"turn": -5.6, "twist": 0.0, "hip": Vector3(0.02, -0.04, 0.1), "rf": Vector3(0.12, 0.86, 0.55), "lean": -0.10}],
		[0.92, {"turn": -6.833}]],
	# Receive the two-handed pull on the thrower's contact clock. Step in,
	# fold over the hip, and release the trailing foot as the weight tips.
	"tipped": [0.66, false, [0.0, {"lean": 0.28, "R": Vector3(-0.18, 1.34, 0.46)}],
		[0.14, {"L": Vector3(0.25, 1.41, 0.48), "R": Vector3(-0.14, 1.30, 0.38), "turn": -0.16, "lean": 0.40, "hip": Vector3(0.02,-0.16,0.08), "rf": Vector3(-0.15,0.19,-0.02)}],
		[0.29, {"L": Vector3(0.31, 1.28, 0.45), "R": Vector3(-0.13, 1.21, 0.42), "turn": 0.26, "lean": 0.65, "nod": 0.25, "hip": Vector3(0.06,-0.13,0.14), "rf": Vector3(-0.12,0.12,0.17), "lt": 0.38}],
		[0.42, {"L": Vector3(0.46, 1.20, 0.52), "R": Vector3(-0.10, 1.08, 0.58), "turn": 0.36, "lean": 1.06, "nod": 0.48, "hip": Vector3(0.10,0.035,0.19), "rf": Vector3(-0.10,0.22,0.06), "lf": Vector3(0.25,0.42,-0.29), "fist": 0.18}],
		[0.66, {}]],
	# The feet leave together, then the low hand and the leading shoe catch
	# the fall. A real collision can cut this recovery short at any point.
	"over_hip": [0.81, false, [0.0, {"lean": 1.0, "nod": 0.5}],
		[0.13, {"hip": Vector3(0.06,0.09,0.08), "lean": 1.22, "turn": 0.68, "twist": -0.39, "nod": 0.49, "tilt": -0.27, "lf": Vector3(0.41,0.83,-0.46), "rf": Vector3(-0.14,0.48,-0.49), "L": Vector3(0.46,1.12,0.68), "R": Vector3(-0.22,0.95,0.59), "fist": 0.0}],
		[0.29, {"hip": Vector3(0.02,-0.32,0.06), "lean": 1.04, "turn": 0.22, "twist": -0.45, "nod": 0.49, "tilt": -0.32, "lf": Vector3(0.32,0.47,-0.38), "rf": Vector3(-0.23,0.11,0.30), "L": Vector3(0.42,0.67,0.52), "R": Vector3(-0.24,0.30,0.57), "fist": 0.0}],
		[0.41, {"hip": Vector3(-0.06,-0.50,0.07), "lean": 0.86, "turn": -0.22, "twist": -0.24, "nod": 0.3, "lf": Vector3(0.16,0.11,-0.42), "rf": Vector3(-0.23,0.10,0.30), "R": Vector3(-0.32,0.16,0.52), "L": Vector3(0.37,0.71,0.26), "fist": 0.0}],
		[0.60, {"lean": 0.52, "hip": Vector3(-0.08,-0.32,-0.04), "R": Vector3(-0.23,0.63,0.34), "L": Vector3(0.22,0.96,0.22)}],
		[0.81, {}]],
	"brace": [0.45, false, [0.0, {}],
		[0.12, {"hip": Vector3(-0.04,-0.13,-0.09), "turn": -0.82, "twist": 0.37, "lean": -0.13, "nod": 0.26, "rf": Vector3(-0.14,0.20,-0.37), "L": Vector3(0.08,1.62,0.29), "R": Vector3(-0.27,1.48,0.22), "fist": 0.42}],
		[0.25, {"hip": Vector3(-0.07,-0.19,-0.12), "lean": 0.15, "nod": 0.18, "rf": Vector3(-0.14,0.10,-0.37), "L": Vector3(0.12,1.49,0.4), "R": Vector3(-0.23,1.41,0.26)}],
		[0.45, {}]],
	# Hold of his collar and sleeve, in close under him, and round and down.
	"hip_throw": [0.86, false, [0.0, {}],
		[0.13, {"L": Vector3(0.16, 1.38, 0.62), "R": Vector3(-0.14, 1.34, 0.64), "turn": -0.2, "hip": Vector3(0, -0.10, 0.12), "lean": 0.16, "lf": Vector3(0.08, 0.1, 0.42), "fist": 0.8}],
		[0.27, {"L": Vector3(0.18, 1.26, 0.42), "R": Vector3(-0.02, 1.40, 0.46), "turn": 1.3, "twist": 0.1, "hip": Vector3(0, -0.30, 0.26), "lean": 0.30, "lf": Vector3(0.18, 0.1, 0.40), "rf": Vector3(-0.16, 0.1, 0.34), "fist": 0.9}],
		[0.42, {"L": Vector3(0.24, 0.72, 0.46), "R": Vector3(0.10, 0.86, 0.60), "turn": 2.5, "twist": 0.35, "hip": Vector3(0, -0.24, 0.12), "lean": 0.78, "lf": Vector3(0.18, 0.1, 0.20), "rf": Vector3(-0.18, 0.1, 0.06), "fist": 0.8}],
		[0.56, {"L": Vector3(0.24, 0.80, 0.40), "R": Vector3(0.04, 0.90, 0.52), "turn": 2.6, "twist": 0.2, "hip": Vector3(0, -0.20, 0.06), "lean": 0.56, "lf": Vector3(0.18, 0.1, 0.18), "rf": Vector3(-0.18, 0.1, 0.0), "fist": 0.4}],
		[0.86, {}]],
	# Two blades: both arms wide, and once round with him between them.
	"twin": [0.94, false, [0.0, {}],
		[0.16, {"L": Vector3(0.10, 1.20, 0.30), "R": Vector3(-0.42, 1.42, 0.10), "turn": 0.5, "twist": -0.5, "hip": Vector3(0, -0.16, 0.0), "lean": 0.10, "fist": 0.95}],
		[0.30, {"L": Vector3(0.60, 1.26, 0.34), "R": Vector3(-0.56, 1.30, 0.36), "turn": -1.3, "twist": 0.0, "hip": Vector3(0, -0.20, 0.12), "lean": 0.16, "le": Vector3(1, -0.4, -0.4), "re": Vector3(-1, -0.4, -0.4), "fist": 0.95}],
		[0.46, {"L": Vector3(0.62, 1.18, 0.26), "R": Vector3(-0.60, 1.20, 0.28), "turn": -3.8, "twist": -0.1, "hip": Vector3(0, -0.22, 0.12), "lean": 0.14, "le": Vector3(1, -0.4, -0.4), "re": Vector3(-1, -0.4, -0.4), "fist": 0.95}],
		[0.62, {"L": Vector3(0.40, 1.12, 0.46), "R": Vector3(-0.38, 1.16, 0.48), "turn": -5.7, "twist": -0.1, "hip": Vector3(0, -0.16, 0.08), "lean": 0.12, "fist": 0.95}],
		[0.94, {"turn": -6.833}]],
	"sweep_low": [0.9, false, [0.0, {}],
		[0.14, {"turn": -0.9, "hip": Vector3(0, -0.46, 0.0), "lean": 0.42, "L": Vector3(0.26, 0.62, 0.26), "R": Vector3(-0.22, 0.92, 0.1)}],
		[0.27, {"turn": -2.6, "hip": Vector3(0, -0.52, 0.02), "lean": 0.46, "L": Vector3(0.18, 0.44, 0.24), "R": Vector3(-0.3, 0.84, 0.0), "rf": Vector3(-0.86, 0.12, 0.16)}],
		[0.38, {"turn": -4.3, "hip": Vector3(0, -0.52, 0.02), "lean": 0.44, "L": Vector3(0.18, 0.44, 0.22), "R": Vector3(-0.3, 0.84, 0.0), "rf": Vector3(0.1, 0.12, 0.92)}],
		[0.54, {"turn": -5.8, "hip": Vector3(0, -0.46, 0.0), "lean": 0.36, "L": Vector3(0.2, 0.62, 0.24), "rf": Vector3(0.62, 0.12, 0.4)}],
		[0.9, {"turn": -6.833}]],
	"shoulder": [0.62, false, [0.0, {}],
		[0.12, {"twist": -0.7, "hip": Vector3(0, -0.18, -0.06), "lean": 0.30, "L": Vector3(0.1, 1.2, 0.24), "R": Vector3(-0.2, 1.08, 0.06)}],
		[0.24, {"turn": -0.9, "twist": -0.5, "hip": Vector3(0, -0.18, 0.3), "lean": 0.40, "lf": Vector3(0.1, 0.1, 0.52), "rf": Vector3(-0.14, 0.1, -0.36), "L": Vector3(0.02, 1.12, 0.34), "R": Vector3(-0.16, 1.1, 0.18)}],
		[0.36, {"turn": -0.9, "twist": -0.5, "hip": Vector3(0, -0.18, 0.28), "lean": 0.38, "lf": Vector3(0.1, 0.1, 0.52), "rf": Vector3(-0.14, 0.1, -0.36), "L": Vector3(0.02, 1.12, 0.34), "R": Vector3(-0.16, 1.1, 0.18)}],
		[0.62, {}]],
	# Standing like a post: the hands sink with the breath out and rise with it in.
	"qi": [1.0, false, [0.0, {"hip": Vector3(0, -0.24, 0), "lean": 0.03, "turn": 0.0, "twist": 0.0, "fist": 0.0, "lf": Vector3(0.27, 0.10, 0.0), "rf": Vector3(-0.27, 0.10, 0.0), "le": Vector3(1, -0.5, -0.1), "re": Vector3(-1, -0.5, -0.1), "L": Vector3(0.13, 1.00, 0.36), "R": Vector3(-0.13, 1.00, 0.36)}], [0.5, {"hip": Vector3(0, -0.2, 0), "lean": 0.03, "turn": 0.0, "twist": 0.0, "fist": 0.0, "lf": Vector3(0.27, 0.10, 0.0), "rf": Vector3(-0.27, 0.10, 0.0), "le": Vector3(1, -0.5, -0.1), "re": Vector3(-1, -0.5, -0.1), "L": Vector3(0.24, 1.18, 0.46), "R": Vector3(-0.24, 1.18, 0.46)}], [1.0, {"hip": Vector3(0, -0.15, 0), "lean": 0.03, "turn": 0.0, "twist": 0.0, "fist": 0.0, "lf": Vector3(0.27, 0.10, 0.0), "rf": Vector3(-0.27, 0.10, 0.0), "le": Vector3(1, -0.5, -0.1), "re": Vector3(-1, -0.5, -0.1), "L": Vector3(0.17, 1.42, 0.42), "R": Vector3(-0.17, 1.42, 0.42)}]],
	# The climbing hook: round and round beside him, and up it goes.
	"whirl": [1.6, false, [0.0, {"turn": -0.35, "twist": 0.0, "lean": 0.05, "fist": 0.9, "L": Vector3(0.14, 1.05, 0.28), "R": Vector3(-0.32, 1.0, 0.12)}],
		[0.11, {"turn": -0.35, "twist": -0.1, "lean": 0.04, "fist": 0.9, "L": Vector3(0.14, 1.08, 0.3), "R": Vector3(-0.36, 1.205, 0.154)}],
		[0.22, {"turn": -0.35, "twist": -0.1, "lean": 0.04, "fist": 0.9, "L": Vector3(0.14, 1.08, 0.3), "R": Vector3(-0.36, 1.274, 0.069)}],
		[0.33, {"turn": -0.35, "twist": -0.1, "lean": 0.04, "fist": 0.9, "L": Vector3(0.14, 1.08, 0.3), "R": Vector3(-0.36, 1.201, 0.052)}],
		[0.44, {"turn": -0.35, "twist": -0.1, "lean": 0.04, "fist": 0.9, "L": Vector3(0.14, 1.08, 0.3), "R": Vector3(-0.36, 1.243, 0.165)}],
		[0.55, {"turn": -0.35, "twist": -0.1, "lean": 0.04, "fist": 0.9, "L": Vector3(0.14, 1.08, 0.3), "R": Vector3(-0.36, 1.389, 0.121)}],
		[0.66, {"turn": -0.35, "twist": -0.1, "lean": 0.04, "fist": 0.9, "L": Vector3(0.14, 1.08, 0.3), "R": Vector3(-0.36, 1.339, 0.013)}],
		[0.77, {"turn": -0.35, "twist": -0.1, "lean": 0.04, "fist": 0.9, "L": Vector3(0.14, 1.08, 0.3), "R": Vector3(-0.36, 1.28, 0.125)}],
		[0.88, {"turn": -0.35, "twist": -0.1, "lean": 0.04, "fist": 0.9, "L": Vector3(0.14, 1.08, 0.3), "R": Vector3(-0.36, 1.451, 0.186)}],
		[0.98, {"turn": -0.35, "twist": -0.45, "lean": -0.1, "fist": 0.9, "L": Vector3(0.1, 1.3, 0.36), "R": Vector3(-0.3, 1.5, -0.22)}],
		[1.12, {"turn": -0.35, "twist": 0.4, "lean": 0.06, "fist": 0.9, "L": Vector3(0.2, 1.15, 0.2), "R": Vector3(-0.1, 1.98, 0.34)}],
		[1.34, {"turn": -0.35, "twist": 0.2, "lean": 0.05, "fist": 0.9, "L": Vector3(0.16, 1.3, 0.3), "R": Vector3(-0.1, 1.66, 0.4)}],
		[1.6, {"turn": -0.35, "twist": 0.0, "lean": 0.05, "fist": 0.9, "L": Vector3(0.14, 1.2, 0.32), "R": Vector3(-0.14, 1.3, 0.34)}]],
	# Low, one foot ahead, ready to go on.
	"crouch": [3.2, true, [0.0, {"hip": Vector3(0, -0.35, -0.04), "lean": 0.62, "turn": -0.12, "twist": 0.10, "nod": -0.26, "fist": 0.35, "L": Vector3(0.17, 0.83, 0.50), "R": Vector3(-0.17, 0.79, 0.42), "le": Vector3(0.8, -1, -0.5), "re": Vector3(-0.8, -1, -0.5), "lf": Vector3(0.13, 0.10, 0.20), "rf": Vector3(-0.13, 0.16, -0.26), "rt": 0.5}], [1.6, {"hip": Vector3(0, -0.355, -0.04), "lean": 0.64, "turn": -0.12, "twist": 0.10, "nod": -0.26, "fist": 0.35, "L": Vector3(0.17, 0.825, 0.50), "R": Vector3(-0.17, 0.785, 0.42), "le": Vector3(0.8, -1, -0.5), "re": Vector3(-0.8, -1, -0.5), "lf": Vector3(0.13, 0.10, 0.20), "rf": Vector3(-0.13, 0.16, -0.26), "rt": 0.5}], [3.2, {"hip": Vector3(0, -0.35, -0.04), "lean": 0.62, "turn": -0.12, "twist": 0.10, "nod": -0.26, "fist": 0.35, "L": Vector3(0.17, 0.83, 0.50), "R": Vector3(-0.17, 0.79, 0.42), "le": Vector3(0.8, -1, -0.5), "re": Vector3(-0.8, -1, -0.5), "lf": Vector3(0.13, 0.10, 0.20), "rf": Vector3(-0.13, 0.16, -0.26), "rt": 0.5}]],
	# Down on one knee by somebody, going through his coat.
	"frisk": [1.6, true, [0.0, {"turn": 0.0, "twist": 0.0, "lean": 0.62, "hip": Vector3(0, -0.5, -0.04), "lf": Vector3(0.13, 0.1, 0.3), "rf": Vector3(-0.13, 0.08, -0.3), "fist": 0.3, "L": Vector3(0.16, 0.42, 0.52), "R": Vector3(-0.1, 0.4, 0.4)}],
		[0.4, {"turn": 0.0, "twist": 0.0, "lean": 0.62, "hip": Vector3(0, -0.5, -0.04), "lf": Vector3(0.13, 0.1, 0.3), "rf": Vector3(-0.13, 0.08, -0.3), "fist": 0.3, "L": Vector3(0.06, 0.36, 0.6), "R": Vector3(-0.2, 0.42, 0.5)}],
		[0.8, {"turn": 0.0, "twist": 0.0, "lean": 0.70, "hip": Vector3(0, -0.5, -0.04), "lf": Vector3(0.13, 0.1, 0.3), "rf": Vector3(-0.13, 0.08, -0.3), "fist": 0.3, "L": Vector3(0.2, 0.34, 0.42), "R": Vector3(-0.04, 0.36, 0.62)}],
		[1.2, {"turn": 0.0, "twist": 0.0, "lean": 0.62, "hip": Vector3(0, -0.5, -0.04), "lf": Vector3(0.13, 0.1, 0.3), "rf": Vector3(-0.13, 0.08, -0.3), "fist": 0.3, "L": Vector3(0.1, 0.44, 0.5), "R": Vector3(-0.16, 0.34, 0.44)}],
		[1.6, {"turn": 0.0, "twist": 0.0, "lean": 0.62, "hip": Vector3(0, -0.5, -0.04), "lf": Vector3(0.13, 0.1, 0.3), "rf": Vector3(-0.13, 0.08, -0.3), "fist": 0.3, "L": Vector3(0.16, 0.42, 0.52), "R": Vector3(-0.1, 0.4, 0.4)}]],
	# A lid up, and both arms in.
	"lid": [1.8, true, [0.0, {"turn": 0.0, "twist": 0.0, "lean": 0.55, "hip": Vector3(0, -0.2, -0.1), "lf": Vector3(0.16, 0.1, 0.08), "rf": Vector3(-0.16, 0.1, -0.08), "fist": 0.3, "L": Vector3(0.28, 0.62, 0.52), "R": Vector3(-0.28, 0.62, 0.52)}],
		[0.35, {"turn": 0.0, "twist": 0.0, "lean": 0.30, "hip": Vector3(0, -0.2, -0.1), "lf": Vector3(0.16, 0.1, 0.08), "rf": Vector3(-0.16, 0.1, -0.08), "fist": 0.3, "L": Vector3(0.28, 1.0, 0.46), "R": Vector3(-0.28, 1.0, 0.46)}],
		[0.7, {"turn": 0.0, "twist": 0.0, "lean": 0.72, "hip": Vector3(0, -0.2, -0.1), "lf": Vector3(0.16, 0.1, 0.08), "rf": Vector3(-0.16, 0.1, -0.08), "fist": 0.3, "L": Vector3(0.12, 0.52, 0.56), "R": Vector3(-0.18, 0.56, 0.5)}],
		[1.25, {"turn": 0.0, "twist": 0.0, "lean": 0.74, "hip": Vector3(0, -0.2, -0.1), "lf": Vector3(0.16, 0.1, 0.08), "rf": Vector3(-0.16, 0.1, -0.08), "fist": 0.3, "L": Vector3(0.2, 0.54, 0.48), "R": Vector3(-0.06, 0.5, 0.58)}],
		[1.8, {"turn": 0.0, "twist": 0.0, "lean": 0.55, "hip": Vector3(0, -0.2, -0.1), "lf": Vector3(0.16, 0.1, 0.08), "rf": Vector3(-0.16, 0.1, -0.08), "fist": 0.3, "L": Vector3(0.28, 0.62, 0.52), "R": Vector3(-0.28, 0.62, 0.52)}]],
	# A bandage round the left arm.
	"bandage": [1.0, true, [0.0, {"turn": 0.0, "twist": 0.0, "lean": 0.12, "hip": Vector3.ZERO, "lf": Vector3(0.11, 0.10, 0.0), "rf": Vector3(-0.11, 0.10, 0.0), "fist": 0.3, "L": Vector3(0.02, 1.16, 0.34), "le": Vector3(1, -0.5, 0.2), "R": Vector3(-0.08, 1.28, 0.36)}],
		[0.25, {"turn": 0.0, "twist": 0.0, "lean": 0.12, "hip": Vector3.ZERO, "lf": Vector3(0.11, 0.10, 0.0), "rf": Vector3(-0.11, 0.10, 0.0), "fist": 0.3, "L": Vector3(0.02, 1.16, 0.34), "le": Vector3(1, -0.5, 0.2), "R": Vector3(0.02, 1.18, 0.46)}],
		[0.5, {"turn": 0.0, "twist": 0.0, "lean": 0.12, "hip": Vector3.ZERO, "lf": Vector3(0.11, 0.10, 0.0), "rf": Vector3(-0.11, 0.10, 0.0), "fist": 0.3, "L": Vector3(0.02, 1.16, 0.34), "le": Vector3(1, -0.5, 0.2), "R": Vector3(0.0, 1.05, 0.36)}],
		[0.75, {"turn": 0.0, "twist": 0.0, "lean": 0.12, "hip": Vector3.ZERO, "lf": Vector3(0.11, 0.10, 0.0), "rf": Vector3(-0.11, 0.10, 0.0), "fist": 0.3, "L": Vector3(0.02, 1.16, 0.34), "le": Vector3(1, -0.5, 0.2), "R": Vector3(-0.1, 1.16, 0.26)}],
		[1.0, {"turn": 0.0, "twist": 0.0, "lean": 0.12, "hip": Vector3.ZERO, "lf": Vector3(0.11, 0.10, 0.0), "rf": Vector3(-0.11, 0.10, 0.0), "fist": 0.3, "L": Vector3(0.02, 1.16, 0.34), "le": Vector3(1, -0.5, 0.2), "R": Vector3(-0.08, 1.28, 0.36)}]],
	# Three blows of a hammer and a breath.
	"hammer": [1.5, true, [0.0, {"turn": 0.0, "twist": 0.0, "lean": 0.22, "hip": Vector3(0, -0.1, 0.0), "lf": Vector3(0.14, 0.1, 0.16), "rf": Vector3(-0.14, 0.1, -0.1), "fist": 0.9, "L": Vector3(0.16, 0.92, 0.46), "R": Vector3(-0.14, 0.98, 0.48)}],
		[0.22, {"turn": 0.0, "twist": -0.25, "lean": 0.02, "hip": Vector3(0, -0.1, 0.0), "lf": Vector3(0.14, 0.1, 0.16), "rf": Vector3(-0.14, 0.1, -0.1), "fist": 0.9, "L": Vector3(0.16, 0.92, 0.46), "R": Vector3(-0.34, 1.62, 0.1)}],
		[0.36, {"turn": 0.0, "twist": 0.0, "lean": 0.30, "hip": Vector3(0, -0.1, 0.0), "lf": Vector3(0.14, 0.1, 0.16), "rf": Vector3(-0.14, 0.1, -0.1), "fist": 0.9, "L": Vector3(0.16, 0.92, 0.46), "R": Vector3(-0.1, 0.95, 0.5)}],
		[0.6, {"turn": 0.0, "twist": -0.25, "lean": 0.02, "hip": Vector3(0, -0.1, 0.0), "lf": Vector3(0.14, 0.1, 0.16), "rf": Vector3(-0.14, 0.1, -0.1), "fist": 0.9, "L": Vector3(0.16, 0.92, 0.46), "R": Vector3(-0.34, 1.62, 0.1)}],
		[0.74, {"turn": 0.0, "twist": 0.0, "lean": 0.30, "hip": Vector3(0, -0.1, 0.0), "lf": Vector3(0.14, 0.1, 0.16), "rf": Vector3(-0.14, 0.1, -0.1), "fist": 0.9, "L": Vector3(0.16, 0.92, 0.46), "R": Vector3(-0.1, 0.95, 0.5)}],
		[0.98, {"turn": 0.0, "twist": -0.25, "lean": 0.02, "hip": Vector3(0, -0.1, 0.0), "lf": Vector3(0.14, 0.1, 0.16), "rf": Vector3(-0.14, 0.1, -0.1), "fist": 0.9, "L": Vector3(0.16, 0.92, 0.46), "R": Vector3(-0.34, 1.62, 0.1)}],
		[1.12, {"turn": 0.0, "twist": 0.0, "lean": 0.30, "hip": Vector3(0, -0.1, 0.0), "lf": Vector3(0.14, 0.1, 0.16), "rf": Vector3(-0.14, 0.1, -0.1), "fist": 0.9, "L": Vector3(0.16, 0.92, 0.46), "R": Vector3(-0.1, 0.95, 0.5)}],
		[1.5, {"turn": 0.0, "twist": 0.0, "lean": 0.22, "hip": Vector3(0, -0.1, 0.0), "lf": Vector3(0.14, 0.1, 0.16), "rf": Vector3(-0.14, 0.1, -0.1), "fist": 0.9, "L": Vector3(0.16, 0.92, 0.46), "R": Vector3(-0.14, 0.98, 0.48)}]],
	# Small work with the fingers, at a lock or a radio.
	"fiddle": [1.2, true, [0.0, {"turn": 0.0, "twist": 0.0, "lean": 0.28, "hip": Vector3(0, -0.28, -0.04), "lf": Vector3(0.13, 0.1, 0.18), "rf": Vector3(-0.13, 0.1, -0.16), "fist": 0.3, "L": Vector3(0.05, 0.98, 0.4), "R": Vector3(-0.05, 0.98, 0.4)}],
		[0.3, {"turn": 0.0, "twist": 0.0, "lean": 0.28, "hip": Vector3(0, -0.28, -0.04), "lf": Vector3(0.13, 0.1, 0.18), "rf": Vector3(-0.13, 0.1, -0.16), "fist": 0.3, "L": Vector3(0.05, 0.98, 0.4), "R": Vector3(-0.03, 1.02, 0.42)}],
		[0.55, {"turn": 0.0, "twist": 0.0, "lean": 0.28, "hip": Vector3(0, -0.28, -0.04), "lf": Vector3(0.13, 0.1, 0.18), "rf": Vector3(-0.13, 0.1, -0.16), "fist": 0.3, "L": Vector3(0.05, 0.98, 0.4), "R": Vector3(-0.08, 0.96, 0.4)}],
		[0.9, {"turn": 0.0, "twist": 0.0, "lean": 0.28, "hip": Vector3(0, -0.28, -0.04), "lf": Vector3(0.13, 0.1, 0.18), "rf": Vector3(-0.13, 0.1, -0.16), "fist": 0.3, "L": Vector3(0.05, 0.98, 0.4), "R": Vector3(-0.04, 1.0, 0.43)}],
		[1.2, {"turn": 0.0, "twist": 0.0, "lean": 0.28, "hip": Vector3(0, -0.28, -0.04), "lf": Vector3(0.13, 0.1, 0.18), "rf": Vector3(-0.13, 0.1, -0.16), "fist": 0.3, "L": Vector3(0.05, 0.98, 0.4), "R": Vector3(-0.05, 0.98, 0.4)}]],
	# Two who hold one another: the arms of the one, and of the other.
	"hold_her": [3.0, true, [0.0, {"hip": Vector3(0, 0, 0.02), "turn": 0.0, "twist": 0.06, "lean": 0.30, "nod": 0.22, "tilt": 0.36, "lf": Vector3(0.11, 0.1, 0.06), "rf": Vector3(-0.11, 0.1, -0.1), "fist": 0.1, "L": Vector3(0.16, 1.12, 0.4), "R": Vector3(-0.15, 1.36, 0.36), "le": Vector3(1, -0.5, 0.1), "re": Vector3(-1, -0.4, 0.1)}],
		[1.5, {"hip": Vector3(0, 0, 0.02), "turn": 0.0, "twist": 0.02, "lean": 0.32, "nod": 0.24, "tilt": 0.40, "lf": Vector3(0.11, 0.1, 0.06), "rf": Vector3(-0.11, 0.1, -0.1), "fist": 0.1, "L": Vector3(0.16, 1.12, 0.4), "R": Vector3(-0.15, 1.36, 0.36), "le": Vector3(1, -0.5, 0.1), "re": Vector3(-1, -0.4, 0.1)}],
		[3.0, {"hip": Vector3(0, 0, 0.02), "turn": 0.0, "twist": 0.06, "lean": 0.30, "nod": 0.22, "tilt": 0.36, "lf": Vector3(0.11, 0.1, 0.06), "rf": Vector3(-0.11, 0.1, -0.1), "fist": 0.1, "L": Vector3(0.16, 1.12, 0.4), "R": Vector3(-0.15, 1.36, 0.36), "le": Vector3(1, -0.5, 0.1), "re": Vector3(-1, -0.4, 0.1)}]],
	"hold_him": [3.0, true, [0.0, {"hip": Vector3(0, 0.05, 0.03), "turn": 0.0, "twist": -0.05, "lean": 0.04, "nod": -0.34, "tilt": 0.36, "lf": Vector3(0.09, 0.15, 0.04), "rf": Vector3(-0.09, 0.15, -0.06), "fist": 0.1, "L": Vector3(0.15, 1.42, 0.36), "R": Vector3(-0.16, 1.4, 0.34), "le": Vector3(1, -0.5, 0.1), "re": Vector3(-1, -0.5, 0.1)}],
		[1.5, {"hip": Vector3(0, 0.05, 0.03), "turn": 0.0, "twist": -0.02, "lean": 0.06, "nod": -0.36, "tilt": 0.40, "lf": Vector3(0.09, 0.15, 0.04), "rf": Vector3(-0.09, 0.15, -0.06), "fist": 0.1, "L": Vector3(0.15, 1.42, 0.36), "R": Vector3(-0.16, 1.4, 0.34), "le": Vector3(1, -0.5, 0.1), "re": Vector3(-1, -0.5, 0.1)}],
		[3.0, {"hip": Vector3(0, 0.05, 0.03), "turn": 0.0, "twist": -0.05, "lean": 0.04, "nod": -0.34, "tilt": 0.36, "lf": Vector3(0.09, 0.15, 0.04), "rf": Vector3(-0.09, 0.15, -0.06), "fist": 0.1, "L": Vector3(0.15, 1.42, 0.36), "R": Vector3(-0.16, 1.4, 0.34), "le": Vector3(1, -0.5, 0.1), "re": Vector3(-1, -0.5, 0.1)}]],
	# A chest in the arms, and two fingers in the mouth.
	"box": [1.0, true, [0.0, {"L": Vector3(0.40, 0.98, 0.42), "R": Vector3(-0.40, 0.98, 0.42), "turn": 0.0, "twist": 0.0, "lean": -0.05, "le": Vector3(1, -0.5, -0.4), "re": Vector3(-1, -0.5, -0.4)}], [1.0, {"L": Vector3(0.40, 0.98, 0.42), "R": Vector3(-0.40, 0.98, 0.42), "turn": 0.0, "twist": 0.0, "lean": -0.05, "le": Vector3(1, -0.5, -0.4), "re": Vector3(-1, -0.5, -0.4)}]],
	"whistle": [1.0, false, [0.0, {"turn": 0.0, "twist": 0.0, "lean": 0.0, "hip": Vector3.ZERO, "lf": Vector3(0.11, 0.10, 0.0), "rf": Vector3(-0.11, 0.10, 0.0), "L": Vector3(0.27, 0.92, 0.08), "R": Vector3(-0.27, 0.92, 0.08), "fist": 0.5}],
		[0.22, {"turn": 0.0, "twist": 0.0, "lean": 0.03, "hip": Vector3.ZERO, "lf": Vector3(0.11, 0.10, 0.0), "rf": Vector3(-0.11, 0.10, 0.0), "L": Vector3(0.27, 0.92, 0.08), "R": Vector3(-0.02, 1.53, 0.17), "fist": 0.6}], [0.75, {"turn": 0.0, "twist": 0.0, "lean": 0.03, "hip": Vector3.ZERO, "lf": Vector3(0.11, 0.10, 0.0), "rf": Vector3(-0.11, 0.10, 0.0), "L": Vector3(0.27, 0.92, 0.08), "R": Vector3(-0.02, 1.53, 0.17), "fist": 0.6}],
		[1.0, {"turn": 0.0, "twist": 0.0, "lean": 0.0, "hip": Vector3.ZERO, "lf": Vector3(0.11, 0.10, 0.0), "rf": Vector3(-0.11, 0.10, 0.0), "L": Vector3(0.27, 0.92, 0.08), "R": Vector3(-0.27, 0.92, 0.08), "fist": 0.5}]],
	"block": [1.2, true, [0.0, {"L": Vector3(0.16, 1.48, 0.31), "R": Vector3(-0.16, 1.43, 0.28), "lean": 0.20, "hip": Vector3(0, -0.12, -0.03)}], [0.6, {"L": Vector3(0.16, 1.46, 0.32), "R": Vector3(-0.16, 1.42, 0.29), "lean": 0.21, "hip": Vector3(0, -0.13, -0.03)}],
		[1.2, {"L": Vector3(0.16, 1.48, 0.31), "R": Vector3(-0.16, 1.43, 0.28), "lean": 0.20, "hip": Vector3(0, -0.12, -0.03)}]],
	"jab": [0.42, false, [0.0, {}],
		[0.045, {"hip": Vector3(-0.035,-0.14,-0.045), "lean": 0.20, "turn": -0.33, "L": Vector3(0.17,1.35,0.26)}],
		[0.108, {"hip": Vector3(0.025,-0.13,0.09), "lean": 0.24, "turn": -0.76, "L": Vector3(0.12,1.44,0.46), "lf": Vector3(0.13,0.12,0.31)}],
		[0.16, {"hip": Vector3(0.06,-0.09,0.15), "lean": 0.20, "turn": -0.87, "twist": -0.18, "L": Vector3(-0.01,1.48,0.85), "le": Vector3(1,-0.42,0), "R": Vector3(-0.14,1.44,0.28), "lf": Vector3(0.13,0.10,0.32), "rf": Vector3(-0.18,0.16,-0.20), "rt": 0.48}],
		[0.215, {"hip": Vector3(0.055,-0.12,0.13), "lean": 0.25, "turn": -0.92, "twist": -0.15, "L": Vector3(-0.06,1.44,0.77), "le": Vector3(1,-0.35,0), "lf": Vector3(0.13,0.10,0.32)}],
		[0.31, {"turn": -0.72, "L": Vector3(0.08,1.39,0.34), "hip": Vector3(0.02,-0.14,0.04)}], [0.42, {}]],
	"cross": [0.52, false, [0.0, {}],
		[0.07, {"hip": Vector3(-0.10,-0.17,-0.09), "turn": -0.91, "twist": -0.23, "R": Vector3(-0.24,1.26,0.03), "L": Vector3(0.18,1.45,0.46)}],
		[0.145, {"hip": Vector3(0.018,-0.15,0.10), "turn": 0.14, "twist": -0.16, "lean": 0.23, "R": Vector3(-0.22,1.38,0.41), "L": Vector3(0.26,1.42,0.3), "rf": Vector3(-0.20,0.16,-0.2), "rt": 0.50}],
		[0.21, {"hip": Vector3(0.085,-0.12,0.185), "turn": 0.29, "twist": 0.61, "lean": 0.24, "R": Vector3(0.005,1.48,0.89), "re": Vector3(-1,-0.4,0), "L": Vector3(0.17,1.39,0.27), "lf": Vector3(0.14,0.1,0.36), "rf": Vector3(-0.19,0.19,-0.17), "rt": 0.78}],
		[0.28, {"hip": Vector3(0.09,-0.16,0.185), "turn": 0.38, "twist": 0.68, "lean": 0.28, "R": Vector3(0.12,1.42,0.80), "re": Vector3(-1,-0.21,0), "L": Vector3(0.24,1.33,0.21), "lf": Vector3(0.14,0.1,0.36), "rf": Vector3(-0.19,0.17,-0.17), "rt": 0.55}],
		[0.40, {"hip": Vector3(0.01,-0.16,0.02), "R": Vector3(-0.13,1.32,0.32), "lean": 0.28}], [0.52, {}]],
	"hook": [0.62, false, [0.0, {}], [0.12, {"L": Vector3(0.44, 1.38, 0.20), "turn": -0.20, "twist": 0.45, "le": Vector3(1, -0.2, -0.4)}], [0.25, {"L": Vector3(0.01, 1.50, 0.72), "turn": -1.05, "twist": -0.45, "hip": Vector3(0, -0.10, 0.10), "le": Vector3(1, 0.15, 0.1)}],
		[0.33, {"L": Vector3(-0.20, 1.46, 0.50), "turn": -1.10, "twist": -0.50, "hip": Vector3(0, -0.10, 0.10), "le": Vector3(1, 0.1, 0.2)}], [0.62, {}]],
	"kick": [0.74, false, [0.0, {}],
		[0.08, {"hip": Vector3(0.01,-0.20,-0.04), "turn": -0.88, "lean": 0.27, "R": Vector3(-0.27,1.19,0.17), "lf": Vector3(0.18,0.14,0.28)}],
		[0.185, {"hip": Vector3(0.15,-0.095,0.11), "rf": Vector3(0.01,0.73,0.26), "lean": 0.07, "turn": -0.4, "L": Vector3(0.29,1.47,0.43), "R": Vector3(-0.31,1.32,0.14)}],
		[0.252, {"hip": Vector3(0.16,-0.05,0.16), "rf": Vector3(-0.025,0.82,0.48), "turn": 0.05, "lean": -0.18, "twist": -0.25, "L": Vector3(0.16,1.43,0.34), "R": Vector3(-0.36,1.01,-0.08)}],
		[0.31, {"hip": Vector3(0.13,-0.04,0.24), "rf": Vector3(-0.01,1.10,1.01), "lean": -0.41, "turn": 0.36, "twist": -0.44, "L": Vector3(0.12,1.47,0.30), "R": Vector3(-0.43,0.98,-0.21)}],
		[0.382, {"hip": Vector3(0.13,-0.05,0.23), "rf": Vector3(0.02,1.12,0.99), "lean": -0.36, "turn": 0.38, "L": Vector3(0.14,1.44,0.30), "R": Vector3(-0.41,0.98,-0.18)}],
		[0.485, {"hip": Vector3(0.12,-0.085,0.13), "rf": Vector3(-0.14,0.58,0.23), "lean": -0.08}],
		[0.60, {"hip": Vector3(0.04,-0.19,0.03), "lean": 0.29, "rf": Vector3(-0.17,0.13,-0.17)}], [0.74, {}]],
	# Spring off the inside foot. The leading shoe opens and plants wide,
	# the trailing knee folds under the ribs ready to drive back in.
	"slip_left": [0.42, false, [0.0, {}],
		[0.07, {"hip": Vector3(0.06,-0.23,-0.04), "lean": 0.36, "turn": -0.39, "tilt": -0.27, "L": Vector3(0.26,1.23,0.4), "R": Vector3(-0.09,1.26,0.32), "lf": Vector3(0.3,0.21,0.19)}],
		[0.17, {"hip": Vector3(0.11,-0.32,0.01), "lean": 0.55, "twist": 0.43, "tilt": -0.34, "L": Vector3(0.41,1.11,0.53), "R": Vector3(0.03,1.16,0.41), "lf": Vector3(0.49,0.16,0.19), "rf": Vector3(-0.41,0.2,-0.24), "rt": 0.68}],
		[0.27, {"hip": Vector3(0.035,-0.22,0.08), "lean": 0.32, "turn": -0.82, "L": Vector3(0.21,1.33,0.54), "R": Vector3(-0.29,1.08,0.09), "lf": Vector3(0.23,0.1,0.27), "rf": Vector3(-0.29,0.24,-0.27), "rt": 0.71}],
		[0.42, {}]],
	"slip_right": [0.42, false, [0.0, {}],
		[0.07, {"hip": Vector3(-0.06,-0.23,-0.05), "lean": 0.32, "turn": -0.58, "tilt": 0.26, "L": Vector3(0.09,1.28,0.42), "R": Vector3(-0.27,1.26,0.22), "rf": Vector3(-0.32,0.21,-0.17)}],
		[0.17, {"hip": Vector3(-0.11,-0.32,0.03), "lean": 0.54, "turn": -0.8, "twist": -0.28, "tilt": 0.35, "L": Vector3(-0.07,1.19,0.49), "R": Vector3(-0.42,1.13,0.32), "rf": Vector3(-0.48,0.16,-0.15), "lf": Vector3(0.4,0.23,0.24), "lt": 0.57}],
		[0.27, {"hip": Vector3(-0.035,-0.21,0.08), "lean": 0.33, "turn": -0.24, "twist": 0.32, "L": Vector3(0.28,1.13,0.17), "R": Vector3(-0.26,1.32,0.42), "rf": Vector3(-0.27,0.1,-0.19), "lf": Vector3(0.19,0.25,0.21), "lt": 0.45}],
		[0.42, {}]],
	"dodge": [0.44, false, [0.0, {}], [0.12, {"hip": Vector3(0, -0.26, -0.08), "lean": 0.42, "L": Vector3(0.12, 1.20, 0.30), "R": Vector3(-0.13, 1.18, 0.24)}], [0.26, {"hip": Vector3(0, -0.22, -0.05), "lean": 0.36, "L": Vector3(0.12, 1.24, 0.32), "R": Vector3(-0.13, 1.20, 0.24)}], [0.44, {}]],
	"slash": [0.56, false, [0.0, {}], [0.14, {"R": Vector3(-0.50, 1.52, 0.16), "twist": -0.50, "re": Vector3(-1, -0.2, -0.5)}], [0.27, {"R": Vector3(0.24, 1.26, 0.66), "turn": 0.05, "twist": 0.55, "hip": Vector3(0, -0.12, 0.12), "lean": 0.20, "re": Vector3(-1, -0.4, 0.2)}],
		[0.36, {"R": Vector3(0.38, 1.10, 0.42), "turn": 0.10, "twist": 0.65, "hip": Vector3(0, -0.12, 0.12), "lean": 0.20, "re": Vector3(-1, -0.4, 0.4)}], [0.56, {}]],
	"stab": [0.50, false, [0.0, {}], [0.10, {"R": Vector3(-0.24, 1.08, -0.02), "twist": -0.30, "re": Vector3(-0.4, -0.4, -1)}], [0.21, {"R": Vector3(0.02, 1.22, 0.84), "turn": 0.10, "twist": 0.55, "hip": Vector3(0.02, -0.13, 0.17), "lean": 0.20, "re": Vector3(-1, -0.6, 0)}],
		[0.29, {"R": Vector3(0.02, 1.22, 0.82), "turn": 0.10, "twist": 0.52, "hip": Vector3(0.02, -0.13, 0.17), "lean": 0.20, "re": Vector3(-1, -0.6, 0)}], [0.50, {}]],
	# From behind, 0.42 m apart, both looking the same way: a hand over the mouth, and the blade across.
	"slit": [1.5, false, [0.0, {}], [0.22, {"L": Vector3(0.04, 1.56, 0.45), "R": Vector3(0.10, 1.44, 0.42), "turn": -0.15, "twist": 0.0, "hip": Vector3(0, -0.04, 0.06), "lean": 0.12, "le": Vector3(1, -0.1, 0), "re": Vector3(-1, -0.3, 0)}],
		[0.50, {"L": Vector3(0.03, 1.53, 0.36), "R": Vector3(0.15, 1.42, 0.40), "turn": -0.10, "hip": Vector3(0, -0.04, 0.04), "lean": 0.02, "le": Vector3(1, -0.1, 0), "re": Vector3(-1, 0.1, 0)}], [0.68, {"L": Vector3(0.03, 1.52, 0.33), "R": Vector3(-0.24, 1.40, 0.33), "turn": -0.10, "twist": -0.25, "hip": Vector3(0, -0.05, 0.02), "lean": 0.0, "le": Vector3(1, -0.1, 0), "re": Vector3(-1, 0.1, -0.3)}],
		[1.05, {"L": Vector3(0.05, 1.32, 0.42), "R": Vector3(-0.18, 1.20, 0.38), "turn": -0.15, "hip": Vector3(0, -0.20, -0.02), "lean": 0.28, "le": Vector3(1, -0.4, 0), "re": Vector3(-1, -0.4, -0.3)}], [1.5, {"L": Vector3(0.10, 0.95, 0.46), "R": Vector3(-0.20, 1.02, 0.30), "hip": Vector3(0, -0.26, -0.02), "lean": 0.42}]],
	# Both hands about the head, and round.
	"snap": [1.0, false, [0.0, {"lf": Vector3(0.13, 0.10, 0.14), "rf": Vector3(-0.13, 0.10, -0.10), "hip": Vector3(0, -0.04, 0.04), "fist": 0.5}], [0.24, {"lf": Vector3(0.13, 0.10, 0.14), "rf": Vector3(-0.13, 0.10, -0.10), "hip": Vector3(0, -0.04, 0.04), "fist": 0.5, "L": Vector3(0.10, 1.54, 0.44), "R": Vector3(-0.13, 1.62, 0.36), "turn": 0.0, "twist": -0.15, "lean": 0.08, "le": Vector3(1, -0.1, 0), "re": Vector3(-1, 0.2, 0)}], [0.46, {"lf": Vector3(0.13, 0.10, 0.14), "rf": Vector3(-0.13, 0.10, -0.10), "hip": Vector3(0, -0.04, 0.04), "fist": 0.5, "L": Vector3(0.11, 1.55, 0.43), "R": Vector3(-0.13, 1.62, 0.36), "turn": 0.0, "twist": -0.25, "lean": 0.08, "le": Vector3(1, -0.1, 0), "re": Vector3(-1, 0.2, 0)}],
		[0.55, {"lf": Vector3(0.13, 0.10, 0.14), "rf": Vector3(-0.13, 0.10, -0.10), "hip": Vector3(0, -0.04, 0.04), "fist": 0.5, "L": Vector3(-0.17, 1.58, 0.36), "R": Vector3(0.12, 1.56, 0.44), "turn": 0.0, "twist": 0.55, "lean": 0.04, "le": Vector3(1, 0.2, 0), "re": Vector3(-1, 0.1, 0)}], [1.0, {"lf": Vector3(0.13, 0.10, 0.14), "rf": Vector3(-0.13, 0.10, -0.10), "hip": Vector3(0, -0.04, 0.04), "fist": 0.5, "L": Vector3(0.14, 1.10, 0.40), "R": Vector3(-0.14, 1.10, 0.38), "turn": 0.0, "twist": 0.0, "lean": 0.10}]],
	"slit_by": [1.5, false, [0.0, {"turn": 0.0, "twist": 0.0, "lean": 0.0, "hip": Vector3.ZERO, "lf": Vector3(0.11, 0.10, 0.03), "rf": Vector3(-0.11, 0.10, -0.03), "L": Vector3(0.27, 0.95, 0.10), "R": Vector3(-0.27, 0.95, 0.10), "fist": 0.4}],
		[0.30, {"turn": 0.0, "twist": 0.0, "lean": -0.16, "hip": Vector3(0, -0.02, -0.05), "lf": Vector3(0.12, 0.10, 0.10), "rf": Vector3(-0.12, 0.10, -0.02), "L": Vector3(0.10, 1.48, 0.17), "R": Vector3(-0.10, 1.46, 0.17), "fist": 0.7}],
		[0.62, {"turn": 0.1, "twist": 0.1, "lean": -0.22, "hip": Vector3(0, -0.05, -0.07), "lf": Vector3(0.13, 0.10, 0.14), "rf": Vector3(-0.12, 0.10, 0.02), "L": Vector3(0.08, 1.46, 0.16), "R": Vector3(-0.08, 1.45, 0.16), "fist": 0.7}],
		[1.05, {"turn": 0.1, "twist": 0.0, "lean": 0.05, "hip": Vector3(0, -0.36, -0.04), "lf": Vector3(0.14, 0.10, 0.16), "rf": Vector3(-0.13, 0.10, 0.06), "L": Vector3(0.12, 1.10, 0.20), "R": Vector3(-0.12, 1.06, 0.20), "fist": 0.3}],
		[1.5, {"turn": 0.1, "twist": 0.0, "lean": 0.25, "hip": Vector3(0, -0.52, 0.0), "lf": Vector3(0.14, 0.10, 0.18), "rf": Vector3(-0.13, 0.10, 0.08), "L": Vector3(0.24, 0.62, 0.22), "R": Vector3(-0.24, 0.60, 0.22), "fist": 0.1}]],
	"eat": [1.6, false, [0.0, {"turn": 0.0, "twist": 0.0, "lean": 0.0, "hip": Vector3.ZERO, "lf": Vector3(0.11, 0.10, 0.0), "rf": Vector3(-0.11, 0.10, 0.0), "L": Vector3(0.27, 0.92, 0.08), "R": Vector3(-0.27, 0.92, 0.08), "fist": 0.6}],
		[0.45, {"turn": 0.0, "twist": 0.0, "lean": 0.03, "hip": Vector3.ZERO, "lf": Vector3(0.11, 0.10, 0.0), "rf": Vector3(-0.11, 0.10, 0.0), "L": Vector3(0.27, 0.92, 0.08), "R": Vector3(-0.07, 1.52, 0.23), "fist": 0.6}],
		[1.15, {"turn": 0.0, "twist": 0.0, "lean": 0.05, "hip": Vector3.ZERO, "lf": Vector3(0.11, 0.10, 0.0), "rf": Vector3(-0.11, 0.10, 0.0), "L": Vector3(0.27, 0.92, 0.08), "R": Vector3(-0.05, 1.55, 0.20), "fist": 0.6}],
		[1.6, {"turn": 0.0, "twist": 0.0, "lean": 0.0, "hip": Vector3.ZERO, "lf": Vector3(0.11, 0.10, 0.0), "rf": Vector3(-0.11, 0.10, 0.0), "L": Vector3(0.27, 0.92, 0.08), "R": Vector3(-0.27, 0.92, 0.08), "fist": 0.6}]],
}


static var palms := {}


## Adds every move to the library, on this skeleton.
static func teach(to: AnimationLibrary, bones: Skeleton3D, hands: Dictionary) -> void:
	for s: String in ["L", "R"]: palms[s] = hands[s].palm
	# These two took the place of recorded ones that did not fit together.
	for name_: String in ["crouch", "crouch_walk"]:
		if to.has_animation(name_): to.remove_animation(name_)
	to.add_animation("crouch_walk", _make(_low_walk(), bones))
	for name_: String in MOVES:
		if to.has_animation(name_):
			if not CONTACT.has(name_) and name_ not in REACTIONS and name_ not in ["fists", "block", "dodge", "winded"]: continue
			to.remove_animation(name_)
		to.add_animation(name_, _make(MOVES[name_], bones, 60.0 if CONTACT.has(name_) or name_ in REACTIONS else RATE))


## Low and quiet: the hips stay at one height, the feet are set down flat under
## him and the chest hardly moves. It is as low as he stands when he waits, so
## that he does not rise when he goes. The other motions of `teach` are MOVES.
const STEP := 0.62
const LOW_ROUND := 0.76
const LOW := {"hip": Vector3(0, -0.30, -0.04), "lean": 0.64, "turn": 0.0, "twist": 0.0, "nod": -0.26, "fist": 0.35,
	"L": Vector3(0.17, 0.86, 0.50), "R": Vector3(-0.17, 0.82, 0.42), "le": Vector3(0.8, -1, -0.5), "re": Vector3(-0.8, -1, -0.5)}
## The share of a round that a foot is on the ground.
const DOWN := 0.62


static func _low_walk() -> Array:
	var move: Array = [LOW_ROUND, true]
	var frames := roundi(LOW_ROUND * RATE)
	for f in frames + 1:
		var at := f / float(frames)
		var p := LOW.duplicate()
		p.hip += Vector3(0.022 * sin(at * TAU + 0.6), 0.010 * cos(at * TAU * 2.0), 0.0)
		p.turn = 0.10 * cos(at * TAU + PI)
		p.twist = -p.turn * 1.5
		p.L += Vector3(0, 0, -0.05 * cos(at * TAU))
		p.R += Vector3(0, 0, 0.05 * cos(at * TAU))
		for s: String in ["l", "r"]:
			# The left foot is farthest forward when the round begins.
			var t := fposmod(at + (0.0 if s == "l" else 0.5), 1.0)
			var ankle := Vector3(0.10 if s == "l" else -0.10, 0.10, 0.0)
			var heel := 0.0
			var far := STEP * DOWN
			if t < DOWN:
				ankle.z = far * (1.0 - 2.0 * t / DOWN)
				heel = 0.55 * smoothstep(0.62, 1.0, t / DOWN)
			else:
				var u := (t - DOWN) / (1.0 - DOWN)
				ankle.z = far * lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, u))
				ankle.y += 0.13 * sin(PI * u)
				heel = 0.55 * (1.0 - smoothstep(0.0, 0.7, u))
			# On his toes the ankle rises, and the ball of the foot stays.
			ankle.y += 0.13 * sin(heel)
			p[s + "f"] = ankle - Vector3(0, 0, 0.02)
			p[s + "t"] = heel
		move.append([at * LOW_ROUND, p])
	return move


static func _make(move: Array, bones: Skeleton3D, rate := RATE) -> Animation:
	var a := Animation.new()
	a.length = move[0]
	a.loop_mode = Animation.LOOP_LINEAR if move[1] else Animation.LOOP_NONE
	var hips := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(hips, "Skeleton3D:Pelvis")
	var turns := {}
	for i in bones.get_bone_count():
		var n := bones.get_bone_name(i)
		if n == "Bip01" or "Eye" in n or n == "MJaw": continue
		turns[n] = a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(turns[n], "Skeleton3D:" + n)
	var rest := {}
	for i in bones.get_bone_count(): rest[bones.get_bone_name(i)] = bones.get_bone_rest(i).origin
	var frames := ceili(float(move[0]) * rate)
	for f in frames + 1:
		var t := minf(f / rate, move[0])
		var p := _between(move, t)
		var out := _solve(p, rest)
		a.position_track_insert_key(hips, t, rest.Pelvis + p.hip)
		for n: String in turns: a.rotation_track_insert_key(turns[n], t, out.get(n, Quaternion.IDENTITY))
	return a


## Shape-preserving tangents keep the limb moving through intermediate
## keys, but settle to zero at a reversal (for example a fully extended fist).
static func _slope(a: float, b: float) -> float:
	return 2.0 * a * b / (a + b) if a * b > 0.0 else 0.0


static func _tangent(a: Variant, b: Variant) -> Variant:
	if a is Vector3:
		return Vector3(_slope(a.x, b.x), _slope(a.y, b.y), _slope(a.z, b.z))
	return _slope(a, b)


static func _between(move: Array, t: float) -> Dictionary:
	var i := 2
	while i < move.size() - 2 and t > move[i + 1][0]: i += 1
	var a: Array = move[i]
	var b: Array = move[i + 1]
	var prev: Array = move[maxi(2, i - 1)]
	var next: Array = move[mini(move.size() - 1, i + 2)]
	var span: float = b[0] - a[0]
	var u := clampf((t - a[0]) / span, 0.0, 1.0)
	var out := {}
	for key: String in STAND:
		var x: Variant = a[1].get(key, STAND[key])
		var y: Variant = b[1].get(key, STAND[key])
		if x == y:
			out[key] = x
			continue
		var slope: Variant = (y - x) / span
		var left: Variant = (x - prev[1].get(key, STAND[key])) / maxf(0.001, a[0] - prev[0])
		var right: Variant = (next[1].get(key, STAND[key]) - y) / maxf(0.001, next[0] - b[0])
		var carry: Variant = _tangent(left, slope) * (1.0 - u) - _tangent(slope, right) * u
		out[key] = lerp(x, y, smoothstep(0.0, 1.0, u)) + carry * (span * u * (1.0 - u))
	return out


## A frame with y along the limb and the joint's bend towards `pole`.
static func _frame(along: Vector3, pole: Vector3) -> Basis:
	var y := along.normalized()
	var x := y.cross(pole).normalized()
	return Basis(x, y, x.cross(y))


## Two bones from `from` to `to`, bent towards the pole: the turns of both.
static func _limb(from: Vector3, to: Vector3, one: Vector3, two: Vector3, pole: Vector3, rest_pole: Vector3) -> Array:
	var a := one.length()
	var b := two.length()
	var d := to - from
	var far := clampf(d.length(), absf(a - b) + 0.01, a + b - 0.004)
	var dir := d.normalized()
	var side := (pole - dir * pole.dot(dir)).normalized()
	var along := (a * a - b * b + far * far) / (2.0 * far)
	var knee := from + dir * along + side * sqrt(maxf(a * a - along * along, 0.0))
	var end := from + dir * far
	return [_frame(knee - from, side) * _frame(one, rest_pole).transposed(), _frame(end - knee, side) * _frame(two, rest_pole).transposed()]


static func _solve(p: Dictionary, rest: Dictionary) -> Dictionary:
	var out := {}
	var world := {}
	var pelvis := Basis(Vector3.UP, p.turn) * Basis(Vector3.RIGHT, p.lean * 0.35)
	var hip: Vector3 = rest.Pelvis + p.hip
	out.Pelvis = pelvis.get_rotation_quaternion()
	# The chest turns and bends a third at each joint. The lean is forward whichever way the hips look.
	var ahead := (pelvis.inverse() * Vector3.RIGHT).normalized()
	var bend := Basis(Vector3.UP, p.twist / 3.0) * Basis(ahead, p.lean * 0.65 / 3.0)
	var at := hip
	var b := pelvis
	for n: String in ["Spine", "Spine1", "Spine2"]:
		at += b * (rest[n] as Vector3)
		b = b * bend
		out[n] = bend.get_rotation_quaternion()
	var chest := b
	world.Spine2 = at
	# The face stays on whoever is fought.
	var look := Basis(Vector3.RIGHT, p.lean * 0.25 + p.nod) * Basis(Vector3.BACK, p.tilt)
	var neck := Basis(chest.get_rotation_quaternion().slerp(look.get_rotation_quaternion(), 0.5))
	out.Neck = (chest.inverse() * neck).get_rotation_quaternion()
	out.Head = (neck.inverse() * look).get_rotation_quaternion()
	# How far he stands side on, as a fighter does, and how far he has spun beyond that.
	var aside := clampf(-wrapf(p.turn, -PI, PI) / 0.55, 0.0, 1.0)
	var along_with: float = (p.turn + 0.55) * smoothstep(0.7, 1.3, absf(p.turn + 0.55))
	for s: String in ["L", "R"]:
		var mine := 1.0 if s == "L" else -1.0
		var clav: Vector3 = at + chest * (rest[s + " Clavicle"] as Vector3)
		var shoulder: Vector3 = clav + chest * (rest[s + " UpperArm"] as Vector3)
		var arm := _limb(shoulder, p[s], rest[s + " Forearm"], rest[s + " Hand"], p[s.to_lower() + "e"], Vector3(0, 0, -1))
		out[s + " UpperArm"] = (chest.inverse() * (arm[0] as Basis)).get_rotation_quaternion()
		out[s + " Forearm"] = ((arm[0] as Basis).inverse() * (arm[1] as Basis)).get_rotation_quaternion()
		# A straight wrist behind the knuckles, and sleeves that hang as cloth does.
		out[s + " Hand"] = Quaternion(Vector3.BACK, mine * 0.16 * p.fist) * Quaternion(Vector3.RIGHT, 0.10 * p.fist)
		var hang := Quaternion.IDENTITY.slerp((arm[1] as Basis).get_rotation_quaternion().inverse(), 0.75)
		out["Sleeve " + s] = hang
		out["Cuff " + s] = Quaternion.IDENTITY.slerp(hang, 0.5)
		# Fingers bend towards the palm, wherever this hand has it.
		var along := (rest[s + " Finger2"] as Vector3).normalized()
		var into: Vector3 = palms[s] - along * (palms[s] as Vector3).dot(along)
		var fold := along.cross(into).normalized()
		for f in range(1, 5):
			for j in 3: out["%s Finger%d%s" % [s, f, ["", "1", "2"][j]]] = Quaternion(fold, [1.18, 1.36, 0.73][j] * p.fist)
		out[s + " Finger0"] = Quaternion(fold, 0.35 * p.fist)
		out[s + " Finger01"] = Quaternion(fold, 0.55 * p.fist)
		out[s + " Finger02"] = Quaternion(fold, 0.65 * p.fist)
		var thigh: Vector3 = hip + pelvis * (rest[s + " Thigh"] as Vector3)
		var foot: Vector3 = p[s.to_lower() + "f"]
		# The knee looks where the hips look, and up as the leg comes up: it bends as
		# a knee can, whether he stands, kneels or kicks.
		var knee: Vector3 = Basis(Vector3.UP, along_with) * (Vector3(0.18, 0, 1) if s == "L" else Vector3(lerpf(-0.18, -0.45, aside), 0, 1))
		var down := (foot - thigh).normalized()
		knee = Quaternion(Vector3.DOWN, down) * knee
		# A leg held out level has its knee on top, however he is turned.
		knee = knee.normalized().lerp(Vector3.UP, smoothstep(0.6, 0.9, Vector2(down.x, down.z).length()))
		knee = p.get(s.to_lower() + "k", knee)
		var leg := _limb(thigh, p[s.to_lower() + "f"], rest[s + " Calf"], rest[s + " Foot"], knee, Vector3(0, 0, 1))
		var up := (pelvis.inverse() * (leg[0] as Basis)).get_rotation_quaternion()
		var low := ((leg[0] as Basis).inverse() * (leg[1] as Basis)).get_rotation_quaternion()
		out[s + " Thigh"] = up
		out[s + " Calf"] = low
		var toe := Basis(Vector3.UP, along_with + (0.10 if s == "L" else lerpf(-0.12, -0.75, aside))) * Basis(Vector3.RIGHT, p[s.to_lower() + "t"])
		if p.has("toes"): toe = Basis(Vector3.UP, p.toes * mine + p.turn)
		# In the air the foot goes with the shin, unless something carries it.
		var high := smoothstep(0.14, 0.4, (p[s.to_lower() + "f"] as Vector3).y) if not p.has("toes") else 0.0
		var flat := toe.get_rotation_quaternion().slerp(((leg[1] as Basis) * Basis(Vector3.RIGHT, -0.5)).get_rotation_quaternion(), high)
		out[s + " Foot"] = (leg[1] as Basis).get_rotation_quaternion().inverse() * flat
		# Cloth over the legs goes most of the way with them.
		for row: Array in [["F", 0.92], ["B", 0.45]]:
			out["Skirt " + s + row[0]] = Quaternion.IDENTITY.slerp(up, row[1])
			out["Hem " + s + row[0]] = Quaternion.IDENTITY.slerp(low, float(row[1]) * 0.8)
	return out
