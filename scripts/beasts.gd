extends RefCounted
## Colours for the sculpted creatures (tools/blender/make_beasts.py).
## Slots: 0 hide, 1 belly, 2 darker hide, 3 crust or bone, 4 accent, 5 eye,
## 6 pupil, 7 wood, 8 gold, 9 second accent, 10 dark, 15 white.

const Toon = preload("res://scripts/toon.gd")
const Rig = preload("res://scripts/rig.gd")

const BASE := {
	0: Color(0.5, 0.5, 0.5), 1: Color(0.85, 0.80, 0.66), 2: Color(0.35, 0.35, 0.35), 3: Color(0.86, 0.82, 0.72),
	4: Color(0.92, 0.48, 0.36), 5: Color(0.98, 0.76, 0.20, 1.35), 6: Color(0.07, 0.05, 0.08), 7: Color(0.46, 0.30, 0.18),
	8: Color(0.97, 0.75, 0.32), 9: Color(0.40, 0.85, 0.95), 10: Color(0.13, 0.11, 0.14), 11: Color(0.7, 0.72, 0.76),
	12: Color(0.5, 0.5, 0.5), 13: Color(0.5, 0.5, 0.5), 14: Color(0.5, 0.5, 0.5), 15: Color(0.96, 0.95, 0.91),
}
const LOOKS := {
	"toad": {0: Color(0.50, 0.32, 0.68), 1: Color(0.84, 0.74, 0.80), 2: Color(0.36, 0.22, 0.50)},
	"toad_crown": {9: Color(0.40, 0.85, 0.95, 1.5)},
	"storm_crown": {9: Color(0.55, 1.0, 0.95, 2.2)},
	"crab": {0: Color(0.88, 0.32, 0.20), 1: Color(0.96, 0.82, 0.62), 2: Color(0.58, 0.17, 0.14), 5: Color(0.97, 0.96, 0.92)},
	"crab_king": {0: Color(0.70, 0.25, 0.17), 1: Color(0.90, 0.72, 0.52), 2: Color(0.44, 0.14, 0.13), 4: Color(0.24, 0.42, 0.24)},
	"shellback": {0: Color(0.13, 0.40, 0.36), 1: Color(0.40, 0.34, 0.26), 2: Color(0.16, 0.24, 0.27), 3: Color(0.62, 0.54, 0.42)},
	"mossguard": {0: Color(0.55, 0.56, 0.53), 1: Color(0.36, 0.55, 0.24), 2: Color(0.40, 0.40, 0.40), 4: Color(0.85, 0.30, 0.22), 5: Color(1.0, 0.80, 0.30, 2.4), 9: Color(0.45, 0.95, 0.75, 1.8)},
	"moss_shield": {1: Color(0.36, 0.55, 0.24), 7: Color(0.54, 0.35, 0.20)},
	"snapfin": {0: Color(0.24, 0.35, 0.50), 1: Color(0.86, 0.86, 0.82), 2: Color(0.19, 0.27, 0.42), 4: Color(0.62, 0.20, 0.24), 9: Color(0.93, 0.55, 0.22)},
	"divebird": {0: Color(0.40, 0.36, 0.55), 1: Color(0.90, 0.86, 0.80), 2: Color(0.28, 0.26, 0.42), 8: Color(0.98, 0.62, 0.18), 5: Color(0.98, 0.80, 0.25)},
	"thunderhawk": {0: Color(0.24, 0.27, 0.52), 1: Color(0.80, 0.82, 0.92), 2: Color(0.16, 0.19, 0.40), 4: Color(1.0, 0.82, 0.25, 1.5), 8: Color(0.98, 0.72, 0.22), 5: Color(1.0, 0.86, 0.25, 1.7)},
	"tidecoil_head": {0: Color(0.11, 0.44, 0.47), 1: Color(0.86, 0.80, 0.54), 4: Color(0.93, 0.46, 0.18), 5: Color(1.0, 0.82, 0.20, 1.8), 9: Color(0.70, 0.30, 0.28)},
	"tidecoil_neck": {0: Color(0.11, 0.44, 0.47), 1: Color(0.86, 0.80, 0.54), 4: Color(0.93, 0.46, 0.18)},
	"tidecoil_hump": {0: Color(0.11, 0.44, 0.47), 1: Color(0.86, 0.80, 0.54), 4: Color(0.93, 0.46, 0.18)},
	"whale": {0: Color(0.23, 0.33, 0.45), 1: Color(0.84, 0.87, 0.88)},
}
const STILL := ["toad_crown", "storm_crown", "barnacle_plate", "moss_shield", "tidecoil_neck", "tidecoil_hump"]


static func colors(beast: String, over := {}) -> Array:
	var cols: Array = []
	for i in 16:
		cols.append(over.get(i, LOOKS.get(beast, {}).get(i, BASE[i])))
	return cols


static func make(parent: Node3D, beast: String, over := {}) -> Node3D:
	## A jointed creature; the owner poses its joints and calls pose().
	var r := Rig.make(parent, beast, colors(beast, over))
	r.set_process(false)
	return r


static func piece(parent: Node3D, beast: String, over := {}, pos := Vector3.ZERO) -> MeshInstance3D:
	return Toon.sculpt(parent, beast, colors(beast, over), pos)


static func show(parent: Node3D, beast: String) -> Node3D:
	return piece(parent, beast) if beast in STILL else make(parent, beast)
