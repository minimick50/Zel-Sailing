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
	"dolphin": {0: Color(0.36, 0.50, 0.65), 1: Color(0.90, 0.93, 0.95), 2: Color(0.29, 0.42, 0.57)},
	"dummy": {0: Color(0.30, 0.42, 0.52), 1: Color(0.84, 0.70, 0.40), 3: Color(0.86, 0.76, 0.56), 4: Color(0.74, 0.22, 0.18), 7: Color(0.46, 0.30, 0.18), 9: Color(0.20, 0.17, 0.22)},
	"sporeling": {2: Color(0.80, 0.30, 0.22), 3: Color(0.97, 0.92, 0.82), 4: Color(0.98, 0.80, 0.42, 1.4), 5: Color(0.92, 0.84, 0.72), 10: Color(0.12, 0.08, 0.10)},
	"jelly": {5: Color(0.95, 0.80, 1.0, 1.7), 9: Color(0.62, 0.42, 0.86), 14: Color(0.92, 0.62, 0.86), 15: Color(0.92, 0.86, 1.0)},
	"moray": {5: Color(1.0, 0.86, 0.34, 1.6), 9: Color(0.30, 0.46, 0.30), 10: Color(0.06, 0.05, 0.07), 13: Color(0.80, 0.72, 0.42), 14: Color(0.70, 0.36, 0.24), 15: Color(0.96, 0.94, 0.86)},
	"sexton": {5: Color(1.0, 0.86, 0.42, 1.5), 7: Color(0.70, 0.27, 0.20), 10: Color(0.06, 0.05, 0.07), 13: Color(0.86, 0.68, 0.46), 14: Color(0.94, 0.62, 0.56), 15: Color(0.96, 0.92, 0.82)},
	"gulper": {0: Color(0.21, 0.30, 0.31), 1: Color(0.68, 0.66, 0.52), 2: Color(0.15, 0.21, 0.24), 3: Color(0.80, 0.77, 0.66), 4: Color(0.55, 0.20, 0.34), 5: Color(0.45, 1.0, 0.85, 2.3), 9: Color(0.80, 0.36, 0.44)},
	"otter": {0: Color(0.44, 0.29, 0.20), 1: Color(0.88, 0.78, 0.63), 2: Color(0.30, 0.19, 0.14), 4: Color(0.17, 0.40, 0.36), 9: Color(0.84, 0.24, 0.20), 10: Color(0.12, 0.10, 0.13)},
	"gildfin": {0: Color(0.13, 0.30, 0.48), 1: Color(0.92, 0.90, 0.84), 4: Color(0.98, 0.70, 0.18), 5: Color(0.97, 0.93, 0.80), 8: Color(1.0, 0.80, 0.30)},
	"marlin": {0: Color(0.12, 0.24, 0.52), 1: Color(0.86, 0.90, 0.93), 2: Color(0.10, 0.17, 0.36), 4: Color(0.30, 0.42, 0.86), 5: Color(0.97, 0.93, 0.80), 8: Color(0.52, 0.80, 0.95)},
	"moonfish": {0: Color(0.52, 0.42, 0.66), 1: Color(0.93, 0.84, 0.88), 2: Color(0.88, 0.40, 0.42), 5: Color(0.99, 0.95, 0.84), 8: Color(0.92, 0.88, 0.98)},
	"hermit": {0: Color(0.80, 0.34, 0.22), 1: Color(0.94, 0.78, 0.58), 2: Color(0.44, 0.19, 0.18), 3: Color(0.80, 0.76, 0.66), 4: Color(0.24, 0.44, 0.30), 5: Color(1.0, 0.86, 0.36, 1.6), 7: Color(0.44, 0.33, 0.26), 8: Color(1.0, 0.76, 0.34, 1.35), 9: Color(0.20, 0.42, 0.46), 15: Color(0.84, 0.80, 0.70)},
	"fallen_star": {9: Color(1.0, 0.76, 0.26, 1.25), 10: Color(0.35, 0.22, 0.12)},
	"foreman": {0: Color(0.42, 0.44, 0.48), 1: Color(0.74, 0.40, 0.25), 2: Color(0.19, 0.19, 0.23), 5: Color(1.0, 0.46, 0.12, 2.6), 7: Color(0.80, 0.24, 0.16), 8: Color(0.90, 0.66, 0.30), 9: Color(1.0, 0.86, 0.46, 2.0), 10: Color(0.14, 0.11, 0.11), 11: Color(0.62, 0.66, 0.72), 15: Color(0.94, 0.92, 0.84)},
	"adjudicator": {0: Color(0.66, 0.65, 0.63), 1: Color(0.42, 0.42, 0.47), 2: Color(0.40, 0.54, 0.30), 3: Color(0.52, 0.36, 0.23), 4: Color(0.36, 0.24, 0.17), 5: Color(0.45, 0.95, 1.0, 2.0), 8: Color(0.96, 0.75, 0.32), 10: Color(0.16, 0.18, 0.21), 15: Color(0.86, 0.85, 0.80)},
	"kr_arm": {0: Color(0.46, 0.16, 0.24), 1: Color(0.88, 0.62, 0.54), 2: Color(0.28, 0.09, 0.18), 4: Color(0.97, 0.82, 0.70), 10: Color(0.34, 0.12, 0.18)},
	"kr_head": {0: Color(0.46, 0.16, 0.24), 1: Color(0.88, 0.62, 0.54), 2: Color(0.28, 0.09, 0.18), 3: Color(0.80, 0.70, 0.52), 5: Color(1.0, 0.80, 0.22, 1.9), 6: Color(0.05, 0.03, 0.06), 10: Color(0.14, 0.03, 0.07)},
	"spinejack": {0: Color(0.40, 0.24, 0.42), 1: Color(0.86, 0.66, 0.62), 2: Color(0.34, 0.16, 0.36), 3: Color(0.98, 0.86, 0.72), 4: Color(0.96, 0.60, 0.24), 6: Color(0.08, 0.05, 0.10), 10: Color(0.22, 0.08, 0.16)},
	"burrowmaw": {0: Color(0.78, 0.58, 0.36), 1: Color(0.95, 0.84, 0.64), 2: Color(0.50, 0.34, 0.24), 3: Color(0.98, 0.94, 0.82), 4: Color(0.80, 0.26, 0.30), 5: Color(1.0, 0.86, 0.30, 1.5), 10: Color(0.20, 0.06, 0.10)},
	"burrow_mound": {0: Color(0.84, 0.72, 0.48), 2: Color(0.66, 0.54, 0.36), 3: Color(0.50, 0.34, 0.24)},
	"hushlight": {0: Color(0.27, 0.23, 0.42), 5: Color(0.62, 1.0, 0.86, 2.5), 8: Color(0.90, 0.72, 0.36), 9: Color(0.62, 0.52, 0.78), 10: Color(0.10, 0.08, 0.15)},
	"turtle": {0: Color(0.42, 0.58, 0.40), 1: Color(0.92, 0.86, 0.64), 2: Color(0.62, 0.46, 0.26), 3: Color(0.46, 0.34, 0.20), 4: Color(0.9, 0.7, 0.3), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.08, 0.08, 0.10)},
	"ray": {0: Color(0.20, 0.28, 0.44), 1: Color(0.93, 0.94, 0.95), 2: Color(0.80, 0.88, 0.96), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.06, 0.07, 0.12)},
	"octopus": {0: Color(0.86, 0.38, 0.26), 1: Color(0.98, 0.84, 0.68), 2: Color(0.66, 0.24, 0.20), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.10, 0.06, 0.10)},
	"seahorse": {0: Color(0.96, 0.66, 0.24), 1: Color(1.0, 0.88, 0.62), 3: Color(0.98, 0.84, 0.50), 4: Color(0.88, 0.40, 0.22), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.10, 0.07, 0.10)},
	"puffer": {0: Color(0.90, 0.74, 0.30), 1: Color(0.98, 0.96, 0.90), 3: Color(0.96, 0.62, 0.26), 4: Color(0.98, 0.93, 0.78), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.08, 0.08, 0.10)},
	"sheep": {0: Color(0.95, 0.92, 0.84), 1: Color(0.80, 0.70, 0.60), 2: Color(0.20, 0.17, 0.18), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.07, 0.06, 0.07)},
	"cow": {0: Color(0.72, 0.38, 0.17), 1: Color(0.90, 0.70, 0.58), 2: Color(0.5, 0.3, 0.2), 3: Color(0.88, 0.82, 0.68), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.16, 0.10, 0.09)},
	"pig": {0: Color(0.96, 0.66, 0.62), 1: Color(0.98, 0.78, 0.72), 2: Color(0.36, 0.26, 0.28), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.22, 0.12, 0.13)},
	"deer": {0: Color(0.70, 0.45, 0.26), 1: Color(0.96, 0.90, 0.78), 2: Color(0.4, 0.26, 0.18), 3: Color(0.62, 0.50, 0.38), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.10, 0.07, 0.07)},
	"fox": {0: Color(0.90, 0.42, 0.14), 1: Color(0.98, 0.94, 0.86), 2: Color(0.5, 0.2, 0.1), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.14, 0.09, 0.09)},
	"cat": {0: Color(0.88, 0.56, 0.26), 1: Color(0.98, 0.93, 0.84), 2: Color(0.60, 0.84, 0.44), 4: Color(0.94, 0.56, 0.54), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.08, 0.06, 0.07)},
	"rabbit": {0: Color(0.62, 0.48, 0.36), 1: Color(0.96, 0.92, 0.86), 4: Color(0.92, 0.62, 0.58), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.08, 0.06, 0.07)},
	"frog": {0: Color(0.38, 0.66, 0.26), 1: Color(0.92, 0.92, 0.66), 4: Color(0.96, 0.74, 0.24), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.07, 0.07, 0.05)},
	"seal": {0: Color(0.46, 0.50, 0.56), 1: Color(0.84, 0.84, 0.82), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.07, 0.07, 0.09)},
	"hen": {0: Color(0.80, 0.44, 0.22), 1: Color(0.98, 0.92, 0.80), 2: Color(0.34, 0.20, 0.18), 3: Color(0.97, 0.72, 0.26), 4: Color(0.88, 0.16, 0.14), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.07, 0.06, 0.07)},
	"duck": {0: Color(0.62, 0.60, 0.58), 1: Color(0.92, 0.91, 0.88), 2: Color(0.10, 0.44, 0.32), 3: Color(0.97, 0.70, 0.20), 4: Color(0.46, 0.27, 0.20), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.07, 0.06, 0.07)},
	"penguin": {0: Color(0.13, 0.16, 0.24), 1: Color(0.97, 0.97, 0.95), 3: Color(0.96, 0.60, 0.22), 4: Color(0.98, 0.76, 0.28), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.05, 0.05, 0.07)},
	"puffin": {0: Color(0.12, 0.13, 0.17), 1: Color(0.97, 0.96, 0.93), 2: Color(0.94, 0.34, 0.16), 3: Color(0.98, 0.62, 0.20), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.05, 0.05, 0.07)},
	"heron": {0: Color(0.54, 0.62, 0.72), 1: Color(0.95, 0.95, 0.94), 2: Color(0.15, 0.17, 0.24), 3: Color(0.94, 0.70, 0.26), 4: Color(0.98, 0.82, 0.26), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.05, 0.05, 0.07)},
	"newt": {0: Color(0.17, 0.13, 0.16), 1: Color(0.86, 0.34, 0.14), 4: Color(1.0, 0.56, 0.12, 0.9), 7: Color(1, 1, 0.96, 1.4), 10: Color(0.05, 0.04, 0.05)},
	"wasp": {0: Color(0.98, 0.74, 0.16), 1: Color(0.92, 0.96, 1.0), 4: Color(0.70, 0.12, 0.10), 10: Color(0.12, 0.08, 0.07)},
	"wasp_nest": {0: Color(0.80, 0.72, 0.58), 3: Color(0.40, 0.29, 0.20), 10: Color(0.10, 0.07, 0.06)},
	"snowman": {0: Color(0.95, 0.97, 1.0), 2: Color(0.34, 0.24, 0.17), 3: Color(0.98, 0.52, 0.16), 4: Color(0.80, 0.18, 0.20), 7: Color(1.0, 0.45, 0.30, 0.9), 10: Color(0.09, 0.09, 0.11)},
	"drum": {0: Color(0.72, 0.14, 0.13), 1: Color(0.95, 0.90, 0.78), 8: Color(0.92, 0.70, 0.30)},
	"bench": {3: Color(0.62, 0.44, 0.28), 8: Color(0.92, 0.72, 0.34), 10: Color(0.19, 0.18, 0.21)},
	"mothilda": {0: Color(0.62, 0.54, 0.50), 1: Color(0.97, 0.93, 0.86), 2: Color(0.76, 0.63, 0.53), 3: Color(0.45, 0.31, 0.33), 4: Color(0.96, 0.80, 0.48), 5: Color(0.26, 0.55, 0.62), 6: Color(0.36, 0.26, 0.26), 7: Color(1.0, 1.0, 0.96, 1.4), 8: Color(0.90, 0.72, 0.42), 9: Color(0.86, 0.56, 0.47), 10: Color(0.13, 0.09, 0.13), 11: Color(0.80, 0.26, 0.24)},
	"undermanager": {0: Color(0.32, 0.28, 0.33), 1: Color(0.92, 0.62, 0.62), 2: Color(0.62, 0.58, 0.60), 3: Color(0.93, 0.88, 0.76), 4: Color(1.0, 0.42, 0.56, 1.5), 5: Color(1.0, 0.92, 0.62, 2.6), 6: Color(0.95, 0.72, 0.20), 7: Color(0.52, 0.22, 0.26), 8: Color(0.93, 0.72, 0.32), 9: Color(0.20, 0.42, 0.44), 10: Color(0.09, 0.07, 0.10), 11: Color(0.93, 0.91, 0.84)},
	"goat": {0: Color(0.80, 0.76, 0.68), 1: Color(0.92, 0.86, 0.78), 2: Color(0.66, 0.60, 0.52), 3: Color(0.44, 0.38, 0.32), 5: Color(0.98, 0.80, 0.34), 10: Color(0.13, 0.10, 0.10)},
	"laird": {0: Color(0.45, 0.42, 0.42), 1: Color(0.80, 0.74, 0.66), 2: Color(0.88, 0.83, 0.72), 3: Color(0.62, 0.52, 0.38), 4: Color(0.36, 0.52, 0.26), 5: Color(1.0, 0.78, 0.28, 1.4), 7: Color(0.66, 0.18, 0.20), 8: Color(0.95, 0.74, 0.34), 10: Color(0.13, 0.10, 0.10)},
	"rimewolf": {0: Color(0.72, 0.78, 0.85), 1: Color(0.93, 0.95, 0.96), 2: Color(0.50, 0.57, 0.68), 4: Color(0.55, 0.85, 1.0, 1.25), 5: Color(0.40, 0.92, 1.0, 2.0)},
}
# What each slot of them is covered in: 5 metal, 8 warts, 9 fur, 11 feathers, 12 shell, 13 scales, 14 wet and smooth (toon_core).
const HIDES := {
	"toad": {0: 8, 1: 14, 2: 8}, "frog": {0: 8, 1: 14, 2: 8}, "newt": {0: 8, 1: 14, 4: 14}, "gulper": {0: 8, 1: 14, 2: 8, 4: 14}, "burrowmaw": {0: 8, 1: 14, 2: 8},
	"spinejack": {0: 8, 1: 14, 2: 8}, "moray": {9: 14, 13: 14, 14: 14}, "puffer": {0: 8, 1: 14, 3: 14},
	"cat": {0: 9, 1: 9}, "cow": {0: 9, 1: 14, 2: 9}, "deer": {0: 9, 1: 9, 2: 9}, "fox": {0: 9, 1: 9, 2: 9}, "goat": {0: 9, 1: 9, 2: 9}, "rabbit": {0: 9, 1: 9}, "otter": {0: 9, 1: 9, 2: 9},
	"laird": {0: 9, 1: 9, 2: 9}, "rimewolf": {0: 9, 1: 9, 2: 9}, "undermanager": {0: 9, 1: 14, 2: 14}, "mothilda": {0: 9, 1: 9, 2: 9}, "sheep": {1: 9, 2: 9},
	"hen": {0: 11, 1: 11, 2: 11}, "duck": {0: 11, 1: 11, 2: 11, 4: 11}, "heron": {0: 11, 1: 11, 2: 11}, "penguin": {0: 11, 1: 11}, "puffin": {0: 11, 1: 11},
	"divebird": {0: 11, 1: 11, 2: 11}, "thunderhawk": {0: 11, 1: 11, 2: 11},
	"crab": {0: 12, 1: 12, 2: 12}, "crab_king": {0: 12, 1: 12, 2: 12}, "hermit": {0: 12, 1: 12, 2: 12}, "shellback": {0: 12, 1: 12, 2: 12, 3: 12}, "sexton": {7: 12, 13: 12, 14: 12},
	"seahorse": {0: 12, 1: 12}, "turtle": {0: 13, 1: 14, 2: 12, 3: 12},
	"snapfin": {0: 13, 1: 13, 2: 13}, "gildfin": {0: 13, 1: 13}, "marlin": {0: 13, 1: 13, 2: 13}, "moonfish": {0: 13, 1: 13},
	"tidecoil_head": {0: 13, 1: 14}, "tidecoil_neck": {0: 13, 1: 14}, "tidecoil_hump": {0: 13, 1: 14},
	"whale": {0: 14, 1: 14}, "dolphin": {0: 14, 1: 14, 2: 14}, "seal": {0: 14, 1: 14}, "ray": {0: 14, 1: 14, 2: 14}, "octopus": {0: 14, 1: 14, 2: 14}, "kr_arm": {0: 14, 1: 14, 2: 14},
	"kr_head": {0: 14, 1: 14, 2: 14}, "pig": {0: 14, 1: 14}, "foreman": {0: 5, 1: 5, 2: 5, 8: 5, 11: 5},
}
# Trees, and which of their colours is the wood of them.
const BARKED := {"tr_oak": 4, "tr_cypress": 4, "wind_pine": 4, "char_tree": 4, "pl_fallentree": 4, "mangrove": 0, "tr_slim": 15}
const UPRIGHT := ["hen", "duck", "heron", "penguin", "puffin", "seahorse"]
# Rimehold's scenery (tools/blender/make_frost.py): 0 ice, 1 deep ice, 2 snow,
# 3 wood, 4 dark wood, 5 glow, 6 needles, 7 shingle, 8 gold, 9 paint, 10 dark, 11 iron, 12 stone.
const FROST := {
	0: Color(0.48, 0.74, 0.88), 1: Color(0.34, 0.60, 0.80), 2: Color(0.84, 0.89, 0.96), 3: Color(0.50, 0.35, 0.23),
	4: Color(0.34, 0.23, 0.16), 5: Color(0.45, 0.92, 1.0, 1.9), 6: Color(0.17, 0.34, 0.31), 7: Color(0.36, 0.30, 0.27),
	8: Color(0.96, 0.75, 0.34), 9: Color(0.66, 0.20, 0.17), 10: Color(0.07, 0.07, 0.10), 11: Color(0.32, 0.34, 0.39),
	12: Color(0.50, 0.53, 0.58), 13: Color(1, 1, 1), 14: Color(1, 1, 1), 15: Color(0.95, 0.95, 0.93),
}
# Lanternmire's scenery (tools/blender/make_mire.py): 0 bark, 1 moss, 2 cap,
# 3 spots, 4 gills, 5 stalk, 6 leaf, 7 petal, 8 brass, 9 flame, 10 ink, 11 iron, 12 stone.
const MIRE := {
	0: Color(0.33, 0.27, 0.28), 1: Color(0.40, 0.50, 0.27), 2: Color(0.62, 0.22, 0.42), 3: Color(0.96, 0.86, 0.80),
	4: Color(0.24, 0.80, 0.66, 1.40), 5: Color(0.84, 0.77, 0.72), 6: Color(0.18, 0.40, 0.34), 7: Color(0.93, 0.55, 0.74),
	8: Color(0.95, 0.74, 0.34), 9: Color(1.0, 0.80, 0.38, 2.4), 10: Color(0.10, 0.08, 0.12), 11: Color(0.24, 0.24, 0.29),
	12: Color(0.43, 0.44, 0.48), 13: Color(1, 1, 1), 14: Color(1, 1, 1), 15: Color(0.95, 0.94, 0.90),
}
const MIRE_MODELS := ["shroom_tall", "shroom_wide", "shroom_cluster", "mangrove", "great_lantern", "wisp_flame", "lily"]
# Driftmarket's scenery (tools/blender/make_drift.py): 0 wood, 1 dark wood, 2 canvas,
# 3 stripe, 4 rope, 5 lamplight, 6 silver, 7 red, 8 brass, 9 paint, 10 ink, 11 iron,
# 12 pale wood, 13 fruit, 14 weed.
const DRIFT := {
	0: Color(0.58, 0.41, 0.27), 1: Color(0.33, 0.22, 0.16), 2: Color(0.88, 0.32, 0.24), 3: Color(0.95, 0.90, 0.78),
	4: Color(0.76, 0.62, 0.42), 5: Color(1.0, 0.80, 0.42, 1.7), 6: Color(0.62, 0.74, 0.82), 7: Color(0.86, 0.34, 0.26),
	8: Color(0.95, 0.74, 0.34), 9: Color(0.16, 0.44, 0.48), 10: Color(0.10, 0.08, 0.11), 11: Color(0.28, 0.28, 0.33),
	12: Color(0.74, 0.58, 0.40), 13: Color(0.98, 0.64, 0.18), 14: Color(0.42, 0.62, 0.28), 15: Color(0.95, 0.94, 0.90),
}
const DRIFT_MODELS := ["hull_house", "stall_fish", "stall_goods", "scale_crane", "tavern_sign"]
const STILL := ["burrow_mound", "fallen_star", "dummy", "toad_crown", "storm_crown", "barnacle_plate", "moss_shield", "tidecoil_neck", "tidecoil_hump", "wasp", "wasp_nest", "drum", "bench"]


static func colors(beast: String, over := {}) -> Array:
	var cols: Array = []
	for i in 16:
		cols.append(over.get(i, LOOKS.get(beast, {}).get(i, BASE[i])))
	return cols


static func make(parent: Node3D, beast: String, over := {}) -> Node3D:
	## A jointed creature; the owner poses its joints and calls pose().
	var r := Rig.make(parent, beast, colors(beast, over))
	r.set_process(false)
	hide(r.mat, beast)
	return r


static func hide(m: ShaderMaterial, beast: String) -> void:
	## What it's got on: warts, fur, feathers, shell, scales, or just wet.
	if not HIDES.has(beast):
		return
	var what := PackedInt32Array()      # (99 is as it was painted: eyes, beaks, horns)
	for i in 16:
		what.append(HIDES[beast].get(i, 99))
	var all := Toon.model(beast).get_aabb()
	var box := all.size
	m.set_shader_parameter("hide_mid", all.get_center() / maxf(box.x, maxf(box.y, box.z)))
	m.set_shader_parameter("cast", true)
	m.set_shader_parameter("stuff", what)
	m.set_shader_parameter("hide_long", maxf(box.x, maxf(box.y, box.z)))
	m.set_shader_parameter("hide_upright", beast in UPRIGHT)


static func piece(parent: Node3D, beast: String, over := {}, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := Toon.sculpt(parent, beast, colors(beast, over), pos)
	hide(mi.material_override, beast)
	return mi


static func frost(parent: Node3D, model_name: String, pos := Vector3.ZERO, yaw := 0.0, scl := 1.0, over := {}) -> MeshInstance3D:
	return _scenery(parent, "frost", FROST, model_name, pos, yaw, scl, over)


static func mire(parent: Node3D, model_name: String, pos := Vector3.ZERO, yaw := 0.0, scl := 1.0, over := {}) -> MeshInstance3D:
	return _scenery(parent, "mire", MIRE, model_name, pos, yaw, scl, over)


static func hull_roof(parent: Node3D, at: Vector3, yaw: float, s: float) -> void:
	## The roof of a hull_house, to stand on: a boat upside down, so it comes down at the sides and the ends.
	var pts := PackedVector3Array()
	for q in [[0.0, 2.23, 1.58, 1.24], [0.7, 2.18, 1.51, 1.22], [1.05, 2.12, 1.38, 1.18], [1.40, 2.04, 1.47, 0.92], [1.68, 1.94, 1.50, 0.40]]:
		for e in [-1.0, 1.0]:
			pts.append(Vector3(q[0] * e, q[1], 0) * s)
			for z in [-1.0, 1.0]:
				pts.append(Vector3(q[0] * e, lerpf(q[1], q[2], 0.42), q[3] * 0.64 * z) * s)
				pts.append(Vector3(q[0] * e, q[2], q[3] * z) * s)
				pts.append(Vector3(q[0] * e, q[2] - 0.05, q[3] * z) * s)      # no lower than it looks, or you get wedged under it
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = at
	cs.rotation.y = yaw
	parent.add_child(cs)


static func drift(parent: Node3D, model_name: String, pos := Vector3.ZERO, yaw := 0.0, scl := 1.0, over := {}) -> MeshInstance3D:
	return _scenery(parent, "drift", DRIFT, model_name, pos, yaw, scl, over)


static func _scenery(parent: Node3D, place: String, base: Dictionary, model_name: String, pos: Vector3, yaw: float, scl: float, over: Dictionary) -> MeshInstance3D:
	## Pieces painted alike share one material.
	var bark: int = BARKED.get(model_name, -1)
	var key := place + str(over) + ("" if bark < 0 else " bark %d" % bark)
	if not _mats.has(key):
		_mats[key] = Toon.mat_pal(_pal(base, over))
		if place == "frost":
			_mats[key].set_shader_parameter("frosty", 2 if over.has(0) else 1)
		if bark >= 0:
			_mats[key].set_shader_parameter("birch_slot" if model_name == "tr_slim" else "bark_slot", bark)
	var mi := MeshInstance3D.new()
	mi.mesh = Toon.model(model_name)
	mi.material_override = _mats[key]
	mi.position = pos
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * scl
	parent.add_child(mi)
	return mi


static func _pal(base: Dictionary, over := {}) -> Array:
	var cols: Array = []
	for i in 16:
		cols.append(over.get(i, base.get(i, Color(1, 1, 1))))
	return cols


static var _mats := {}


static func show(parent: Node3D, beast: String) -> Node3D:
	if beast in DRIFT_MODELS:
		return drift(parent, beast)
	if not LOOKS.has(beast) and not beast in STILL:
		return mire(parent, beast) if beast in MIRE_MODELS else frost(parent, beast)
	return piece(parent, beast) if beast in STILL else make(parent, beast)
