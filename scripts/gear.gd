extends RefCounted
## Colours for the sculpted weapons, shields and hats (tools/blender/make_gear.py).
## Slots: 0 wood, 1 dark wood, 2 glow, 3 cloth, 4 cloth 2, 5 glass, 7 leather,
## 8 brass, 9 accent, 10 dark, 11 steel, 15 white. Alpha above 1 makes a slot glow.

const Toon = preload("res://scripts/toon.gd")

const BASE := {
	0: Color(0.52, 0.29, 0.15), 1: Color(0.32, 0.18, 0.11), 2: Color(0.45, 0.90, 1.0, 1.9), 3: Color(0.10, 0.36, 0.43),
	4: Color(0.93, 0.88, 0.76), 5: Color(0.62, 0.90, 0.95), 6: Color(0.3, 0.18, 0.12), 7: Color(0.36, 0.21, 0.13),
	8: Color(0.95, 0.73, 0.33), 9: Color(0.80, 0.19, 0.16), 10: Color(0.12, 0.10, 0.12), 11: Color(0.74, 0.77, 0.82),
	12: Color(0.5, 0.5, 0.5), 13: Color(0.5, 0.5, 0.5), 14: Color(0.5, 0.5, 0.5), 15: Color(0.95, 0.95, 0.93),
}
const LOOKS := {
	"hat_straw": {3: Color(0.93, 0.77, 0.42)},
	"hat_sailor": {3: Color(0.12, 0.27, 0.52), 15: Color(0.97, 0.96, 0.93)},
	"hat_tricorn": {3: Color(0.17, 0.15, 0.20), 9: Color(0.72, 0.18, 0.17)},
	"hat_ember": {2: Color(1.0, 0.52, 0.14, 2.0), 9: Color(1.0, 0.36, 0.12, 1.5)},
	"hat_gale": {8: Color(1.0, 0.80, 0.34)},
	"hat_bicorne": {3: Color(0.13, 0.12, 0.17), 8: Color(0.95, 0.76, 0.36), 9: Color(0.70, 0.12, 0.14), 15: Color(0.97, 0.96, 0.93)},
	"hat_party": {0: Color(0.86, 0.26, 0.36), 4: Color(0.98, 0.84, 0.36)},
	"hat_woolly": {0: Color(0.30, 0.50, 0.62), 1: Color(0.96, 0.92, 0.82), 4: Color(0.90, 0.46, 0.26)},
	"hat_flyer": {3: Color(0.95, 0.90, 0.78), 5: Color(0.46, 0.80, 0.88), 7: Color(0.40, 0.23, 0.15), 8: Color(0.95, 0.74, 0.34), 10: Color(0.20, 0.13, 0.11)},
	"hat_diver": {5: Color(0.62, 0.90, 0.95), 8: Color(0.86, 0.54, 0.30), 11: Color(0.30, 0.32, 0.36)},
	"hat_bowler": {3: Color(0.22, 0.19, 0.26), 9: Color(0.80, 0.24, 0.20)},
	"hat_horned": {8: Color(0.92, 0.70, 0.32), 11: Color(0.46, 0.50, 0.57), 15: Color(0.93, 0.89, 0.78)},
	"hat_wolf": {3: Color(0.70, 0.75, 0.82), 4: Color(0.52, 0.58, 0.68), 15: Color(0.95, 0.94, 0.90)},
	"musket": {0: Color(0.40, 0.25, 0.16), 3: Color(0.62, 0.52, 0.36), 8: Color(0.70, 0.56, 0.30)},
	"jarl_axe": {0: Color(0.28, 0.22, 0.22), 2: Color(0.45, 0.92, 1.0, 2.0), 5: Color(0.60, 0.88, 1.0, 1.25), 8: Color(0.78, 0.60, 0.30), 11: Color(0.50, 0.57, 0.66), 15: Color(0.86, 0.93, 0.98)},
	"ram_prow": {0: Color(0.40, 0.25, 0.15), 2: Color(0.45, 0.92, 1.0, 1.7), 8: Color(0.86, 0.60, 0.28), 11: Color(0.40, 0.42, 0.48)},
	"rimelock": {2: Color(0.50, 0.92, 1.0, 2.1), 4: Color(0.90, 0.87, 0.78), 5: Color(0.66, 0.90, 1.0, 1.3), 8: Color(0.80, 0.62, 0.32), 11: Color(0.42, 0.50, 0.62)},
	"starburst": {2: Color(1.0, 0.62, 0.22, 2.2), 3: Color(0.80, 0.20, 0.24), 4: Color(1.0, 0.86, 0.42), 9: Color(0.20, 0.56, 0.60)},
	"burning_glass": {0: Color(0.42, 0.20, 0.15), 2: Color(1.0, 0.84, 0.46, 1.9), 5: Color(0.70, 0.90, 1.0), 8: Color(0.92, 0.68, 0.32), 11: Color(0.44, 0.30, 0.24)},
	"pane": {2: Color(1.0, 0.88, 0.52, 2.0), 5: Color(0.68, 0.90, 0.98, 1.12), 8: Color(0.92, 0.70, 0.32), 11: Color(0.44, 0.47, 0.54)},
	"bow_harpoon": {4: Color(0.82, 0.70, 0.48)},
	"fig_narwhal": {3: Color(0.26, 0.46, 0.58), 8: Color(0.97, 0.80, 0.42)},
	"fig_dragon": {2: Color(1.0, 0.66, 0.20, 2.0), 9: Color(0.68, 0.17, 0.16)},
	"fig_turtle": {3: Color(0.22, 0.46, 0.30), 8: Color(0.84, 0.72, 0.42)},
	"fig_gull": {0: Color(0.40, 0.26, 0.16), 8: Color(0.95, 0.68, 0.20), 9: Color(0.78, 0.24, 0.16), 10: Color(0.15, 0.16, 0.20), 11: Color(0.56, 0.61, 0.68), 15: Color(0.92, 0.90, 0.85)},
	"fig_stag": {0: Color(0.55, 0.34, 0.20), 2: Color(0.62, 0.95, 0.72, 2.0)},
	"crossbow": {3: Color(0.86, 0.76, 0.54)},
}


static func make(parent: Node3D, item: String, over := {}) -> MeshInstance3D:
	return Toon.sculpt(parent, item, colors(item, over))


static func colors(item: String, over := {}) -> Array:
	var cols: Array = []
	for i in 16:
		cols.append(over.get(i, LOOKS.get(item, {}).get(i, BASE[i])))
	return cols
