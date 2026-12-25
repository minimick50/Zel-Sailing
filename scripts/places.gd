extends Node3D
## What people have built on the isles over the years: cottages, walls, jetties, ruins, and the trees
## that are old enough to have names. PLANS says what's meant to go where; everything then looks for
## the nearest bit of ground to that which is flat, dry, off the path, and not in anybody's way.
## The models are in tools/blender/make_places.py.

const Toon = preload("res://scripts/toon.gd")
const Land = preload("res://scripts/land.gd")
const Join = preload("res://scripts/join.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const FolkScript = preload("res://scripts/folk.gd")

# r: how much room it wants. solid: boxes [size, middle] and posts [radius, height, middle].
# level: how far the ground under it may go up or down; base: and what gets stone put under it to make up the
# difference. span: goes over a path, if there's one near. far: when to stop drawing it.
const PIECES := {
	"pl_flags": {"r": 0.6, "way": true, "level": 0.4, "far": 90.0},
	"pl_colonnade": {"r": 2.9, "base": [5.4, 1.7], "solid": [[0.50, 4.6, Vector3(-1.9, 0, 0)], [0.50, 4.6, Vector3(0, 0, 0)], [0.50, 1.9, Vector3(1.9, 0, 0)], [0.55, 0.6, Vector3(2.3, 0, -1.3)]], "level": 0.5},
	"pl_arch": {"r": 1.9, "way": true, "span": true, "solid": [[0.55, 3.6, Vector3(-1.55, 0, 0)], [0.55, 3.6, Vector3(1.55, 0, 0)]], "level": 1.0},
	"pl_corner": {"r": 2.6, "solid": [[Vector3(3.6, 2.6, 0.5), Vector3(-0.3, 1.3, 0)], [Vector3(0.5, 2.2, 2.3), Vector3(-1.98, 1.1, 1.2)]], "level": 0.5},
	"pl_floor": {"r": 2.6, "way": true, "level": 0.22, "far": 150.0},
	"pl_shrine": {"r": 0.8, "solid": [[0.45, 1.8, Vector3.ZERO]], "level": 0.4, "far": 110.0, "lamp": Vector3(0, 0.95, -0.5)},
	"pl_rocks_a": {"r": 1.9, "solid": [[0.95, 1.9, Vector3.ZERO], [0.70, 1.0, Vector3(1.25, 0, 0.35)], [0.55, 0.8, Vector3(-1.15, 0, -0.45)]], "level": 1.1},
	"pl_rocks_b": {"r": 2.0, "solid": [[Vector3(2.9, 0.95, 1.7), Vector3(0, 0.45, 0)], [0.7, 1.35, Vector3(-0.75, 0, 0.12)]], "level": 1.1},
	"pl_needle": {"r": 1.3, "solid": [[0.95, 3.9, Vector3.ZERO]], "level": 1.6},
	"pl_rowboat": {"r": 1.6, "solid": [[Vector3(1.1, 0.55, 3.2), Vector3(0, 0.28, 0)]], "level": 0.6, "low": 0.62, "beach": true},
	"pl_pots": {"r": 1.1, "solid": [[0.75, 0.9, Vector3.ZERO]], "level": 0.4, "low": 0.62, "far": 90.0},
	"pl_dryrack": {"r": 1.6, "solid": [[Vector3(2.9, 1.7, 0.5), Vector3(0, 0.85, 0)]], "level": 0.4, "far": 110.0},
	"pl_cart": {"r": 1.3, "solid": [[Vector3(1.5, 1.0, 1.7), Vector3(0, 0.5, 0.05)]], "level": 0.3, "far": 100.0},
	"pl_haystack": {"r": 1.4, "solid": [[1.1, 1.8, Vector3.ZERO]], "level": 0.5},
	"pl_washing": {"r": 1.9, "solid": [[0.1, 2.0, Vector3(-2, 0, 0)], [0.1, 2.0, Vector3(2, 0, 0)]], "level": 0.4, "far": 120.0},
	"pl_lamp": {"r": 0.45, "way": true, "off": 0.85, "solid": [[0.12, 2.2, Vector3.ZERO]], "level": 0.5, "far": 110.0, "lamp": Vector3(0.05, 1.95, -0.48)},
	"pl_bunting": {"r": 1.0, "way": true, "solid": [[0.1, 2.6, Vector3(-2.5, 0, 0)], [0.1, 2.6, Vector3(2.5, 0, 0)]], "level": 0.4, "far": 130.0},
	"pl_watchtower": {"r": 2.0, "solid": [[0.22, 4.2, Vector3(-1.2, 0, -1.2)], [0.22, 4.2, Vector3(1.2, 0, -1.2)], [0.22, 4.2, Vector3(-1.2, 0, 1.2)], [0.22, 4.2, Vector3(1.2, 0, 1.2)], [Vector3(2.9, 0.16, 2.9), Vector3(0, 4.28, 0)]], "level": 0.6, "lamp": Vector3(0.9, 5.5, -1.1)},
	"pl_gate": {"r": 1.2, "way": true, "span": true, "solid": [[0.22, 3.4, Vector3(-1.7, 0, 0)], [0.22, 3.4, Vector3(1.7, 0, 0)]], "level": 1.0, "lamp": Vector3(1.12, 2.5, 0)},
	"pl_table": {"r": 1.4, "solid": [[Vector3(1.2, 0.8, 2.0), Vector3(0, 0.4, 0)], [Vector3(2.3, 0.46, 2.0), Vector3(0, 0.23, 0)]], "level": 0.3, "far": 100.0},
	"pl_crane": {"r": 1.4, "solid": [[0.25, 4.0, Vector3.ZERO], [Vector3(2.0, 0.4, 1.2), Vector3(0, 0.2, 0.2)]], "level": 0.4},
	"pl_croft": {"r": 3.3, "panes": [[Vector3(-0.95, 1.25, -2.71), Vector3(0.62, 0.68, 0.02)], [Vector3(-1.91, 1.25, 0.9), Vector3(0.02, 0.68, 0.62)], [Vector3(1.91, 1.25, -0.9), Vector3(0.02, 0.68, 0.62)], [Vector3(1.91, 1.25, 1.1), Vector3(0.02, 0.68, 0.62)]], "door": Vector3(0.55, 0.9, -3.55), "base": [4.4, 6.0], "solid": [[Vector3(4.2, 2.15, 5.8), Vector3(0, 1.075, 0)]], "gable": [2.15, 2.03, 4.00, -2.9, 2.9], "level": 0.95, "smoke": Vector3(0, 5.0, 2.3)},
	"pl_barn": {"r": 3.9, "base": [4.9, 6.6], "solid": [[Vector3(4.7, 2.4, 6.4), Vector3(0, 1.20, 0)]], "gable": [2.52, 2.36, 4.50, -3.2, 3.2], "level": 1.05},
	"pl_shed": {"r": 2.5, "base": [3.7, 4.5], "solid": [[Vector3(3.5, 2.6, 4.3), Vector3(0, 1.3, 0)]], "gable": [1.93, 2.62, 4.25, -2.2, 2.2], "level": 0.95},
	"pl_stilt": {"r": 2.4, "solid": [[Vector3(3.5, 0.12, 3.6), Vector3(0, 1.55, -0.35)], [Vector3(2.7, 2.2, 2.3), Vector3(0, 2.6, 0.12)], [0.16, 1.5, Vector3(-1.25, 0, -1.25)], [0.16, 1.5, Vector3(1.25, 0, -1.25)], [0.16, 1.5, Vector3(-1.25, 0, 1.25)], [0.16, 1.5, Vector3(1.25, 0, 1.25)]], "level": 1.2, "low": 0.2, "lamp": Vector3(-1.05, 2.9, -1.35)},
	"pl_hut": {"r": 2.9, "door": Vector3(0, 0.9, -3.2), "base": [4.2, 5.0], "solid": [[Vector3(4.0, 1.8, 4.8), Vector3(0, 0.9, 0)]], "gable": [2.20, 1.66, 3.74, -2.4, 2.5], "level": 0.95, "smoke": Vector3(0, 3.7, 0.6)},
	"pl_towerstump": {"r": 2.7, "solid": "tower", "level": 0.7},
	"pl_fallentree": {"r": 2.4, "solid": [[Vector3(5.6, 0.75, 0.75), Vector3(0.1, 0.36, 0)], [0.8, 1.4, Vector3(-2.8, 0, 0)]], "level": 0.5},
	"ls_office": {"r": 2.0, "solid": [[Vector3(1.9, 0.9, 0.95), Vector3(0, 0.45, -0.28)], [Vector3(0.6, 0.8, 0.5), Vector3(-1.0, 0.4, 0.55)], [0.08, 2.2, Vector3(-1.45, 0, 0.95)], [0.08, 2.2, Vector3(1.45, 0, 0.95)], [0.08, 2.0, Vector3(-1.45, 0, -0.95)], [0.08, 2.0, Vector3(1.45, 0, -0.95)]], "level": 0.42},
	"ls_board": {"r": 0.8, "solid": [[Vector3(1.6, 1.9, 0.16), Vector3(0, 0.95, 0)]], "level": 0.5},
	"ls_pole": {"r": 0.5, "solid": [[0.13, 7.0, Vector3.ZERO]], "level": 0.6},
	"ls_bell": {"r": 1.1, "solid": [[Vector3(1.8, 2.6, 0.3), Vector3(0, 1.3, 0)]], "level": 0.6},
	"ls_stop": {"r": 1.0, "low": 1.2, "solid": [[0.1, 2.7, Vector3.ZERO], [Vector3(1.9, 0.5, 0.4), Vector3(0, 0.25, 0.45)]], "level": 0.6},
	"ls_mount": {"r": 1.3, "low": 1.0, "level": 0.9},
	"sw_stone": {"r": 1.25, "solid": [[Vector3(1.2, 3.0, 0.62), Vector3(0, 1.5, 0)], [Vector3(1.7, 0.30, 1.3), Vector3(0, 0.10, -0.05)]], "level": 0.6, "far": 260.0},
	# These come in rows, three metres at a time.
	"pl_wall": {"row": true, "solid": [[Vector3(3.0, 1.0, 0.5), Vector3(0, 0.45, 0)]], "level": 0.9, "far": 150.0},
	"pl_wall_end": {"r": 0.9, "solid": [[Vector3(1.6, 0.7, 0.5), Vector3(-0.1, 0.3, 0)]], "level": 0.5, "far": 120.0},
	"pl_fence": {"row": true, "solid": [[Vector3(3.0, 0.95, 0.14), Vector3(0, 0.45, 0)]], "level": 0.8, "far": 110.0},
	"pl_ropefence": {"row": true, "solid": [[Vector3(3.0, 0.95, 0.12), Vector3(0, 0.45, 0)]], "level": 0.8, "far": 110.0},
	"pl_boardwalk": {"row": true, "along": true, "wet": true, "solid": [[Vector3(1.7, 0.14, 3.0), Vector3(0, 0.40, 0)]], "level": 3.0, "far": 130.0},
}
# Trees: how much room, and how thick the trunk is.
const TREES := {"oak": [1.6, 0.62, 5.0], "slim": [0.7, 0.16, 4.0], "cypress": [0.8, 0.45, 5.0], "palm": [0.8, 0.20, 3.0]}
const LIMBS := [[0.3, 2.5, 4.5], [1.7, 2.7, 3.9], [2.9, 2.3, 4.8], [4.1, 2.8, 4.0], [5.3, 2.2, 4.9], [0.9, 0.7, 5.6], [2.3, 1.2, 5.3]]
const TWIGS := [[0.5, 2.5], [2.4, 2.9], [4.4, 3.3], [1.4, 3.7], [3.4, 4.1], [5.5, 4.4]]

# What each isle's for. Everything's measured from the middle of the isle: [what, x, z, which way it faces in
# degrees (or "in", "out", or a spot to look at), size, colours]. "row" goes along a line; "way" is a path; "grove" is trees.
const RED := Color(0.72, 0.22, 0.18)
const TEAL := Color(0.18, 0.44, 0.48)
const COAL := {13: Color(0.20, 0.18, 0.19), 7: Color(0.22, 0.20, 0.22), 14: Color(0.26, 0.24, 0.26)}
const LAVA := {13: Color(0.22, 0.19, 0.20), 7: Color(0.95, 0.42, 0.12, 1.6), 14: Color(0.26, 0.22, 0.24)}
const PLANS := {
	"Home Isle": [      # a harbour village
		["way", [[13, 1.2], [8.5, 1.2], [4, 2.6], [0, 1.2], [-4.4, -2.6], [-8.6, -9.4]], 9.0], ["way", [[0, 1.2], [1.2, 9.0], [2.0, 17.0], [4.4, 24.0], [7.4, 30.6]], 10.0],
		["pl_croft", 15.8, 31.4, [8, 31], 0.92, {9: TEAL}], ["pl_croft", 1.0, 36.4, [8, 32], 0.90, {9: RED}], ["pl_croft", 9.4, 40.6, [8, 33], 0.86, {9: Color(0.86, 0.66, 0.26)}], ["pl_shed", 13.0, 23.4, [8, 27], 0.86, {9: Color(0.72, 0.62, 0.42)}],
		["tree", "oak", 6.6, 34.2, 0.95], ["pl_table", 10.6, 34.0, 30], ["pl_washing", 2.4, 30.6, 60], ["pl_washing", 16.6, 25.6, 100], ["pl_bunting", 7.8, 29.0, 20], ["pl_bunting", 5.6, 38.2, -20], ["pl_cart", 11.6, 28.4, 200], ["pl_shrine", 18.6, 36.4, "out"], ["pl_lamp", 11.2, 31.4, 90],
		["row", "pl_wall", [[-1.6, 31.6], [-1.6, 37.6], [2.6, 41.6]]], ["row", "pl_wall", [[13.6, 40.6], [19.0, 37.0], [22.0, 31.0]]], ["row", "pl_fence", [[8.4, 22.8], [15.6, 20.6]]], ["jetty", 108.0], ["pl_rowboat", 3.0, 44.0, 40, 1.0, {9: RED}], ["pl_dryrack", 13.6, 37.4, 30],
		["pl_pots", 11.6, 4.4, 20, 0.8], ["pl_rowboat", -13.4, 6.4, 60, 1.0, {9: TEAL}], ["pl_dryrack", 4.0, 15.6, 100],
		["pl_cart", 5.6, 0.2, 160], ["pl_bunting", 6.4, 3.4, 10], ["row", "pl_fence", [[-6.0, 10.9], [-0.6, 11.2]]], ["row", "pl_wall", [[-3.0, -12.8], [9.0, -11.6]]], ["row", "pl_ropefence", [[-19.0, -22.6], [-24.0, -26.6]]],
		["tree", "oak", -10.6, 5.6, 0.90], ["tree", "oak", 2.0, -10.0, 0.86], ["grove", "slim", -17, -10, 5.0, 6], ["grove", "palm", -20, 17, 4.0, 4], ["grove", "palm", 17.0, 40.0, 4.0, 4]],
	"Breezy Isle": [      # a mill farm
		["way", [[2.5, 12.0], [1.4, 8.2]], 0.0], ["way", [[-9, -1], [-12.5, 4], [-16, 6.5]], 9.0], ["way", [[9.6, 1.4], [17, 3], [23, 6], [30, 8.6]], 10.0],
		["pl_croft", 34.6, 9.8, [29, 6], 0.94, {9: Color(0.86, 0.62, 0.24)}], ["pl_barn", 37.0, -0.6, [31, 5], 0.90], ["pl_shed", 26.4, 13.6, [30, 7], 0.86, {9: RED}], ["pl_haystack", 28.0, 0.6, 0], ["pl_haystack", 31.4, -1.4, 40, 0.85], ["pl_haystack", 25.6, -0.6, 80, 0.9], ["pl_haystack", 30.4, 14.6, 0, 0.8],
		["pl_cart", 30.4, 4.2, 200], ["tree", "oak", 25.0, 4.0, 0.95], ["pl_washing", 30.0, 13.4, 30], ["pl_gate", 20.4, 4.6, 65], ["row", "pl_fence", [[23.6, -3.4], [30.0, -5.0], [36.0, -5.4]]], ["row", "pl_fence", [[29.0, 2.0], [35.0, 3.0]]], ["row", "pl_wall", [[22.0, 13.0], [25.6, 17.6], [32.0, 18.4], [38.0, 15.6]]], ["row", "pl_wall", [[41.0, 9.0], [41.6, 2.0], [40.0, -3.0]]],
		["pl_haystack", 7.6, -10.0, 0, 0.9], ["pl_cart", 6.4, 9.2, 200], ["pl_bunting", 1.6, 10.6, 0], ["pl_table", -11.0, 1.4, 80], ["pl_shrine", -20.0, 6.6, 160], ["row", "pl_wall", [[-13.0, -9.4], [-9.6, -14.6], [-6.4, -20.0]]], ["row", "pl_fence", [[6.2, -13.4], [12.0, -11.4]]],
		["tree", "oak", -10.8, -11.4, 0.85], ["grove", "slim", 11.0, -3.0, 4.0, 4], ["grove", "slim", -15.0, 9.0, 4.0, 4], ["jetty", 100.0]],
	"Stone Isle": [      # what's left of a watch
		["way", [[1.4, 6.0], [0.6, 3.6], [-3.4, -3.6], [-3.0, -9.0]], 9.0], ["way", [[-8.4, -1.0], [-14.5, 0.5], [-21, 0], [-28, -1.2]], 10.0],
		["pl_towerstump", -35.2, -2.6, [-28, -2], 1.05], ["pl_arch", -20.6, 0.0, 82, 1.0], ["pl_corner", -27.0, -10.4, 200, 1.0], ["pl_corner", -26.4, 6.4, 20, 1.0], ["pl_colonnade", -33.6, -10.6, 150, 0.9], ["pl_colonnade", -33.0, 4.6, 40, 0.9], ["pl_floor", -28.4, -3.4, 10, 0.72], ["tree", "oak", -23.4, -5.6, 0.95], ["pl_shrine", -30.0, 6.4, [-28, 0]],
		["row", "pl_wall", [[-22.0, -9.6], [-19.0, -4.4]]], ["row", "pl_wall", [[-37.4, -9.0], [-40.4, -4.0], [-39.4, 2.4]]], ["pl_needle", -39.4, 5.6, 0, 0.9], ["pl_rocks_b", -21.0, 5.8, 70, 0.9],
		["pl_corner", 6.8, -10.6, 215, 0.85], ["pl_colonnade", 12.4, 3.8, 70, 0.72], ["pl_shrine", 4.6, -8.6, 190], ["pl_rocks_a", 11.6, 1.6, 20, 0.8], ["pl_needle", 22.4, -3.6, 0, 0.8], ["row", "pl_wall", [[4.6, -10.8], [-4.4, -11.2]]],
		["tree", "oak", -8.4, -8.8, 0.8], ["grove", "slim", 14.6, -1.0, 4.0, 5], ["grove", "slim", -9.0, -11.6, 4.0, 4]],
	"Ruin Isle": [      # the Windsmiths' temple
		["way", [[0.4, 13.4], [0, 9.6]], 0.0], ["way", [[0, -9.8], [0, -13.0]], 0.0], ["way", [[11.0, -7.4], [17.5, -12], [23, -16.5], [28, -20.4]], 10.0], ["way", [[-11.0, -8.0], [-18.5, -13], [-24.5, -16.5], [-30, -18.6]], 10.0],
		["pl_arch", 23.6, -15.4, 60, 1.05], ["pl_floor", 31.0, -18.6, 20, 1.0], ["pl_colonnade", 30.4, -27.0, 185, 1.0], ["pl_colonnade", 26.6, -11.6, 30, 0.95], ["pl_colonnade", 38.6, -13.0, -60, 0.95], ["pl_corner", 37.0, -22.0, 225, 1.0], ["pl_shrine", 35.4, -20.4, [30, -18]], ["pl_colonnade", 32.6, -8.4, 5, 0.9],
		["tree", "cypress", 26.0, -23.0, 1.0], ["tree", "cypress", 23.8, -20.0, 0.95], ["tree", "cypress", 35.4, -13.6, 1.0], ["tree", "cypress", 30.4, -11.6, 0.9], ["pl_wall_end", 40.4, -17.0, 90],
		["pl_corner", -33.4, -23.6, 30, 1.0], ["pl_colonnade", -36.6, -17.0, 100, 0.9], ["pl_towerstump", -30.6, -12.8, [-30, -19], 0.85], ["tree", "oak", -24.6, -19.6, 0.95], ["pl_rocks_b", -28.6, -20.4, 30],
		["pl_arch", 0.0, -14.4, 0, 1.0], ["pl_colonnade", -14.0, 3.0, 80, 0.85], ["pl_shrine", 9.6, 11.0, 150], ["pl_rocks_b", 12.4, -13.0, 30],
		["tree", "cypress", -3.4, -15.6, 0.95], ["tree", "cypress", 3.4, -15.6, 0.95], ["tree", "cypress", -3.6, -26.4, 0.95], ["tree", "cypress", 3.6, -27.4, 0.95], ["tree", "cypress", -5.4, 13.6, 0.9], ["tree", "cypress", 5.6, 13.6, 0.9], ["tree", "oak", -13.4, -9.0, 0.95], ["grove", "slim", 17.0, 2.0, 5.0, 5]],
	"Gull Rock": [      # a bird watchers' camp
		["way", [[3.0, 12.0], [2.4, 8.6]], 0.0], ["way", [[9.4, 1.0], [18, 0.5], [27, 1.4], [29.4, 1.6]], 10.0],
		["pl_watchtower", 40.0, 2.8, [34, 1], 1.0], ["pl_croft", 35.0, -7.0, [33, 0], 0.88, {9: Color(0.30, 0.46, 0.60)}], ["pl_shed", 36.0, 10.2, [35, 4], 0.80, {9: Color(0.86, 0.84, 0.76)}], ["pl_table", 27.6, -1.4, 40], ["pl_washing", 30.2, -3.6, 80], ["pl_dryrack", 31.6, 8.6, 40], ["pl_lamp", 24.4, 3.8, 180],
		["row", "pl_ropefence", [[42.0, -4.0], [44.0, 1.6], [42.4, 7.6]]], ["row", "pl_ropefence", [[28.0, 7.4], [30.4, 11.6]]], ["pl_rocks_a", 28.4, -6.6, 60, 0.9], ["jetty", 12.0],
		["pl_table", 9.6, 4.6, 40], ["pl_rowboat", 7.0, 11.4, 40, 1.0, {9: Color(0.90, 0.86, 0.76)}], ["pl_dryrack", -10.4, 9.6, 60], ["pl_pots", -8.0, 12.8, 10], ["pl_rocks_b", -12.0, 5.0, 30, 0.9], ["pl_rocks_a", 4.6, -13.4, 60, 1.0], ["row", "pl_ropefence", [[-20.4, 1.6], [-26.0, 2.2]]], ["row", "pl_ropefence", [[-33.0, -5.0], [-34.6, -12.0]]], ["row", "pl_wall", [[8.6, -9.0], [17.0, -9.8]]],
		["tree", "oak", -11.0, 12.0, 0.8], ["grove", "slim", 20.0, -4.0, 5.0, 6]],
	"Brawler's Ring": [      # fight night
		["way", [[10.6, 4.2], [18.5, 7.5], [26, 10], [33, 11.8]], 8.0],
		["pl_gate", 25.4, 9.8, 70, 1.1, {15: Color(0.92, 0.76, 0.34)}], ["pl_watchtower", 37.8, 13.4, [33, 8], 0.95, {9: RED}], ["pl_shed", 36.6, 2.0, [34, 8], 0.90, {9: RED}], ["pl_shed", 30.0, 17.4, [33, 11], 0.86, {9: TEAL}], ["pl_table", 32.6, 7.4, 40], ["pl_table", 35.6, 7.0, 100], ["pl_table", 33.6, 14.0, 10], ["pl_haystack", 28.6, 5.6, 0, 0.8], ["pl_haystack", 41.4, 6.0, 0, 0.75], ["pl_cart", 29.4, 13.0, 200],
		["pl_bunting", 31.0, 10.0, 20], ["pl_bunting", 36.0, 10.4, -40], ["pl_bunting", 34.4, 4.6, 0], ["pl_lamp", 28.0, 8.6, 0], ["pl_lamp", 38.6, 8.6, 90], ["row", "pl_fence", [[27.0, 2.6], [32.0, -0.6]]], ["row", "pl_fence", [[41.6, 0.6], [44.0, 6.0]]],
		["pl_bunting", -5.0, 11.6, 20], ["pl_bunting", 5.0, 11.6, -20], ["pl_bunting", -11.4, 7.4, 60], ["pl_bunting", 11.4, 7.4, -60], ["pl_lamp", -12.6, 1.0, -90], ["pl_lamp", 12.6, 1.0, 90], ["pl_table", -15.0, 5.4, 70], ["pl_haystack", -16.6, 3.4, 0, 0.75], ["pl_rocks_b", -19.6, 4.6, 20, 0.9], ["pl_needle", 23.4, -7.0, 10, 0.9], ["pl_needle", -24.0, -9.0, 60, 0.9], ["tree", "oak", 16.6, 11.0, 0.82], ["grove", "slim", 38.0, 17.6, 3.0, 3]],
	"Clinker's Rock": [      # a yard, and a hole where the rest of the rock was
		["way", [[-7.4, 3.8], [-14.5, 7.5], [-21.5, 10.5], [-28, 12.8]], 9.0],
		["pl_shed", -35.0, 14.0, [-29, 13], 0.90, {9: Color(0.34, 0.30, 0.28)}], ["pl_barn", -33.6, 21.6, [-30, 15], 0.80, {3: Color(0.36, 0.28, 0.23), 7: Color(0.40, 0.34, 0.30)}], ["pl_crane", -27.0, 6.6, 200, 1.0], ["pl_crane", -24.6, 17.0, 60, 0.95], ["pl_cart", -29.6, 10.0, 120, 1.0, COAL], ["pl_cart", -26.0, 13.4, 40, 1.0, COAL], ["pl_table", -29.4, 16.4, 60], ["pl_rocks_a", -33.4, 7.0, 0, 1.0], ["pl_rocks_b", -22.0, 15.0, 40], ["pl_rocks_a", -28.0, 21.0, 100, 0.9], ["pl_lamp", -30.0, 13.4, 90],
		["row", "pl_wall", [[-36.6, 8.0], [-40.0, 13.0], [-39.6, 19.0]]], ["row", "pl_ropefence", [[-30.6, 4.4], [-24.4, 3.6]]], ["tree", "oak", -21.0, 7.0, 0.8],
		["way", [[0.4, 9.6], [0.2, 5.0]], 0.0], ["pl_crane", 8.0, -9.0, 200, 0.85], ["pl_cart", 7.6, 5.6, 120, 1.0, COAL], ["pl_rocks_a", 0.0, -13.0, 0, 0.9], ["pl_rocks_b", -6.0, 12.0, 40], ["row", "pl_wall", [[2.0, -10.2], [-6.4, -9.6]]], ["pl_shrine", -9.4, 16.0, 190], ["grove", "slim", 4.0, -12.0, 3.6, 4]],
	"Windspire Islet": [      # where you waited for the wind
		["way", [[0.4, 8.4], [0.2, 4.6]], 0.0], ["way", [[-6.0, 1.8], [-11.5, 4], [-17.5, 6], [-23, 6.8]], 8.0],
		["pl_arch", -17.0, 5.8, 80, 1.0], ["pl_floor", -23.4, 5.4, 15, 0.90], ["pl_colonnade", -28.6, 2.0, 125, 0.95], ["pl_colonnade", -25.0, 12.0, 10, 0.85], ["pl_shrine", -27.6, 6.6, [-23, 5]], ["pl_corner", -30.4, 7.4, 70, 0.8], ["tree", "cypress", -19.0, 9.4, 0.9], ["tree", "cypress", -19.4, 2.0, 0.9], ["tree", "cypress", -31.0, 3.6, 1.0], ["pl_rocks_a", -20.6, 11.6, 0, 0.8], ["row", "pl_ropefence", [[-32.0, 9.4], [-28.0, 13.6]]],
		["pl_colonnade", -8.4, -2.4, 60, 0.72], ["pl_floor", 7.0, -6.6, 15, 0.60], ["pl_rocks_b", -7.6, 6.6, 80, 0.7], ["row", "pl_ropefence", [[-13.6, -12.0], [-15.4, -17.4]]], ["tree", "cypress", -3.6, 6.8, 0.75], ["tree", "oak", 5.6, -3.6, 0.6]],
	"Redsail Fort": [      # somebody else's fort
		["way", [[11.0, 7.2], [17, 11], [23, 14.5], [28.4, 16.8]], 9.0],
		["pl_gate", 21.8, 13.8, 60, 1.1, {15: RED}], ["pl_watchtower", 34.2, 19.0, [28, 13], 1.0, {9: Color(0.16, 0.14, 0.16)}], ["pl_barn", 37.0, 8.4, [31, 13], 0.86, {3: Color(0.38, 0.27, 0.20), 7: Color(0.48, 0.14, 0.12)}], ["pl_shed", 26.4, 22.0, [29, 16], 0.88, {9: RED}], ["pl_table", 30.0, 12.6, 40], ["pl_table", 28.0, 17.4, 100], ["pl_crane", 40.4, 14.0, 90, 0.95], ["pl_cart", 32.6, 9.0, 100], ["pl_pots", 36.0, 15.6, 0, 1.0, {9: RED}], ["pl_haystack", 25.0, 17.4, 0, 0.7], ["pl_bunting", 29.4, 10.4, 0, 1.0, {9: Color(0.12, 0.10, 0.12), 13: RED}],
		["row", "pl_fence", [[23.6, 9.0], [27.6, 5.6], [33.0, 4.0]]], ["row", "pl_fence", [[22.0, 20.0], [24.0, 25.6], [30.6, 26.4]]], ["pl_lamp", 32.0, 14.6, 0], ["jetty", 28.0],
		["pl_table", -1.6, 5.6, 40], ["pl_crane", 14.6, 5.6, 120, 0.9], ["pl_cart", 5.4, 3.4, 100], ["pl_haystack", -6.6, 3.4, 0, 0.7], ["pl_lamp", 3.0, 12.4, 0], ["pl_rocks_a", -13.4, -3.6, 0], ["pl_rocks_b", 9.6, 13.4, 40], ["pl_needle", 33.0, -25.0, 20], ["pl_fallentree", 6.0, 15.4, 20, 0.85], ["grove", "slim", -10.0, -13.0, 4.0, 5], ["grove", "slim", 2.0, -14.4, 3.0, 3]],
	"Hookspire": [      # the rigging yard
		["way", [[-4.0, -8.0], [-8.5, -15], [-13, -21.5], [-16.6, -27]], 9.0], ["way", [[0.4, 8.4], [-1.0, 3.0]], 0.0],
		["pl_watchtower", -19.8, -30.8, [-18, -25], 0.95], ["pl_shed", -25.0, -28.0, [-19, -26], 0.92, {9: Color(0.22, 0.46, 0.50)}], ["pl_barn", -12.0, -31.6, [-17, -26], 0.80, {7: Color(0.30, 0.42, 0.44)}], ["pl_crane", -27.0, -21.0, 160, 1.0], ["pl_crane", -19.4, -18.4, 40, 0.95], ["pl_cart", -15.4, -24.4, 210], ["pl_table", -21.0, -24.0, 20], ["pl_pots", -23.6, -20.0, 0], ["pl_dryrack", -11.6, -26.0, 60], ["pl_bunting", -18.0, -22.6, 30], ["row", "pl_ropefence", [[-30.0, -26.0], [-28.6, -31.6], [-24.0, -34.6]]], ["pl_lamp", -17.6, -28.0, 0], ["jetty", 215.0],
		["pl_crane", 8.6, 8.4, 160, 0.95], ["pl_crane", -9.8, -8.6, 40, 0.9], ["pl_shed", -8.0, 3.4, 110, 0.80, {9: Color(0.22, 0.46, 0.50)}], ["pl_cart", -4.0, 6.8, 210], ["pl_table", -4.6, -1.6, 20], ["pl_pots", 4.6, -9.0, 0], ["pl_bunting", 0.4, 9.0, 0], ["pl_rocks_a", 11.6, -7.4, 0, 1.0], ["row", "pl_ropefence", [[22.4, 11.6], [29.6, 13.0]]], ["row", "pl_ropefence", [[5.0, 30.6], [11.6, 33.0]]],
		["tree", "oak", 5.0, -15.0, 0.9], ["grove", "slim", 8.0, -17.6, 3.6, 4], ["grove", "slim", -4.0, 18.4, 3.6, 3]],
	"Emberwick Isle": [      # the old works
		["way", [[0.8, 12.6], [0.4, 10.4], [0.2, 7.2]], 0.0], ["way", [[12.0, -1.4], [19, -4], [26, -7.5], [32, -10.6]], 9.0],
		["pl_towerstump", 37.2, -12.4, [31, -8], 1.0], ["pl_corner", 30.6, -17.6, 190, 1.0], ["pl_corner", 40.6, -3.4, 250, 0.95], ["pl_colonnade", 33.0, -1.0, 10, 0.90], ["pl_arch", 24.6, -6.8, 65, 1.0], ["pl_crane", 28.0, -13.4, 100, 0.9], ["pl_cart", 32.4, -6.6, 40, 1.0, LAVA], ["pl_cart", 35.6, -4.6, 120, 1.0, LAVA], ["pl_rocks_a", 28.0, -2.4, 0, 1.0], ["pl_rocks_b", 41.4, -9.0, 30, 0.9], ["pl_floor", 31.0, -9.4, 20, 0.70], ["row", "pl_wall", [[25.4, -13.0], [27.0, -18.0]]], ["pl_lamp", 34.0, -8.6, 90], ["pl_fallentree", 36.6, 0.4, 70, 0.8],
		["pl_corner", 14.6, -12.6, 230, 0.9], ["pl_colonnade", -17.0, 4.0, 80, 0.85], ["pl_wall_end", 9.6, 13.6, 160], ["row", "pl_wall", [[-15.6, 1.0], [-14.6, 6.0]]], ["pl_rocks_a", 14.6, 4.0, 0, 1.0], ["pl_rocks_b", 4.0, -19.0, 30, 1.0], ["pl_needle", -17.4, -28.4, 0, 0.9], ["pl_needle", -30.0, -7.0, 90, 0.8], ["pl_crane", -14.6, -1.8, 100, 0.8], ["pl_cart", -5.4, 12.4, 40, 1.0, LAVA], ["pl_shrine", -8.6, 27.0, 180], ["pl_fallentree", 2.0, -23.0, 70, 0.8]],
	"Wreckers' Reach": [      # somewhere to keep what turns up
		["way", [[7.0, -8.0], [12, -15.5], [17, -22.5], [21.4, -28.2]], 9.0], ["way", [[0.8, 12.0], [0.2, 8.6], [-3.0, 3.0]], 0.0],
		["pl_stilt", 25.0, -32.0, [21, -27], 1.0], ["pl_stilt", 29.6, -24.0, [23, -26], 0.95], ["pl_shed", 16.6, -31.0, [21, -27], 0.88, {9: Color(0.40, 0.44, 0.40)}], ["pl_crane", 24.0, -21.4, 60, 1.0], ["pl_rowboat", 20.0, -34.6, 80, 1.0, {9: Color(0.42, 0.38, 0.32)}], ["pl_pots", 21.6, -24.6, 0], ["pl_dryrack", 19.0, -26.6, 60], ["pl_table", 23.4, -27.4, 10], ["row", "pl_boardwalk", [[31.0, -27.0], [38.0, -30.0]]], ["pl_lamp", 20.0, -29.6, 0], ["row", "pl_fence", [[13.0, -26.4], [14.6, -31.4]]],
		["pl_stilt", 17.0, 7.0, 220, 0.85], ["pl_shed", 10.4, -10.6, 220, 0.86, {9: Color(0.40, 0.44, 0.40)}], ["pl_crane", -10.6, 9.4, 150, 0.95], ["pl_rowboat", 9.6, 10.6, 80, 1.0, {9: Color(0.42, 0.38, 0.32)}], ["pl_rowboat", -14.0, 9.0, 20, 1.0, {9: Color(0.30, 0.42, 0.40)}], ["pl_pots", 6.4, 10.0, 0], ["pl_pots", -8.0, -9.6, 60, 1.0, {9: RED}], ["pl_dryrack", 11.0, 5.6, 60], ["pl_rocks_a", -12.6, -9.0, 0], ["pl_rocks_b", 14.0, -1.4, 40, 0.9], ["pl_fallentree", -2.0, -12.0, 30, 0.8], ["row", "pl_fence", [[-13.2, -1.0], [-11.6, 4.0]]], ["grove", "slim", -17.0, -13.0, 4.0, 4]],
	"Rimehold": [      # a village that's used to it
		["way", [[-12.4, 5.2], [-19, 8.5], [-26, 11.5], [-32.6, 13.8]], 8.0],
		["pl_hut", -38.4, 15.6, [-33, 12], 1.0, {7: Color(0.80, 0.62, 0.26)}], ["pl_hut", -30.0, 20.4, [-32, 13], 0.95, {7: TEAL}], ["pl_hut", -40.4, 6.0, [-34, 10], 0.92], ["pl_hut", -32.6, 4.4, [-33, 11], 0.88, {7: Color(0.40, 0.30, 0.50)}], ["pl_gate", -25.0, 11.0, 65, 1.1, {15: Color(0.80, 0.86, 0.90)}], ["pl_dryrack", -35.6, 19.6, 40], ["pl_table", -32.4, 10.0, 30], ["pl_washing", -27.6, 7.6, 80, 1.0, {15: Color(0.86, 0.92, 0.98)}], ["pl_cart", -28.6, 15.4, 200], ["pl_lamp", -30.6, 12.0, 90], ["pl_lamp", -36.6, 11.4, -60], ["row", "pl_fence", [[-26.0, 18.6], [-26.6, 23.6], [-32.0, 25.6]]], ["row", "pl_fence", [[-43.6, 11.0], [-43.0, 17.0], [-39.6, 21.6]]], ["tree", "cypress", -27.4, 4.4, 0.9], ["tree", "cypress", -36.4, 1.6, 1.0], ["tree", "cypress", -42.6, 2.4, 0.9],
		["pl_hut", -14.6, 7.6, 130, 0.88, {7: TEAL}], ["pl_dryrack", 7.6, 11.4, 40], ["pl_cart", -6.4, 13.6, 200], ["pl_table", 8.6, 1.0, 30], ["pl_shrine", 9.6, -24.6, 210], ["pl_rocks_a", -15.0, -5.6, 0, 1.1], ["pl_rocks_b", 20.2, -6.6, 70, 0.9], ["pl_needle", -26.0, -30.4, 0, 0.9], ["row", "pl_fence", [[-15.6, 13.0], [-10.6, 17.0]]], ["row", "pl_ropefence", [[-15.6, -34.6], [-19.0, -39.0]]], ["pl_lamp", 2.4, 11.0, 90], ["pl_lamp", 6.4, -2.0, 60], ["tree", "cypress", -12.0, 18.0, 0.9], ["tree", "cypress", -6.0, 20.0, 0.8], ["tree", "cypress", 17.6, -9.0, 0.9]],
	"Wolf Skerry": [      # nobody stays
		["pl_hut", 6.0, -3.0, 220, 0.72], ["pl_needle", 23.0, -20.0, 0, 0.8], ["pl_needle", -7.0, 2.0, 40, 0.7], ["pl_rocks_a", 3.6, 6.0, 0, 0.8], ["pl_rocks_b", 15.0, -31.0, 60, 0.8], ["pl_fallentree", -4.6, -6.0, 60, 0.7]],
	"Lanternmire": [      # on legs
		["pl_stilt", -25.0, -7.4, 100, 1.0], ["pl_stilt", -17.0, -22.6, 150, 0.95], ["pl_stilt", 16.6, -24.4, 210, 0.95], ["pl_stilt", -19.6, 19.6, 60, 0.95], ["pl_stilt", 14.4, 7.0, 230, 0.9], ["pl_rowboat", 13.6, 12.6, 30], ["pl_rowboat", -20.6, -24.4, 100, 1.0, {9: Color(0.42, 0.30, 0.46)}], ["pl_pots", 12.0, -9.6, 0],
		["row", "pl_boardwalk", [[-17.0, -5.0], [-37.0, -13.0]]], ["row", "pl_boardwalk", [[-13.0, -14.0], [-18.6, -25.0]]], ["row", "pl_boardwalk", [[9.0, -15.0], [17.6, -27.0]]], ["row", "pl_boardwalk", [[-13.0, 11.0], [-22.0, 22.0]]], ["row", "pl_boardwalk", [[-2.0, -18.0], [2.0, -31.0]]], ["pl_fallentree", -6.0, 14.6, 20, 0.9], ["pl_lamp", -15.6, -7.6, 0], ["pl_lamp", -11.0, -16.0, 40], ["pl_lamp", 11.6, -15.4, 0], ["pl_lamp", -14.8, 13.8, 0], ["pl_shrine", -39.0, -11.6, 90]],
	"Lenswick": [      # a garden for looking at the sky in
		["way", [[-2.8, -12.0], [-5.5, -20], [-7.5, -27.5], [-8.8, -35]], 8.0], ["way", [[0.4, 13.4], [0.4, 10.0]], 0.0],
		["pl_colonnade", -9.4, -41.0, [-7, -33], 0.95], ["pl_floor", -2.0, -36.6, 20, 0.95], ["pl_colonnade", -2.6, -44.0, 165, 0.90], ["pl_colonnade", 2.6, -41.0, 130, 0.90], ["pl_arch", -7.0, -28.0, 15, 1.05], ["pl_arch", 0.6, -36.4, 90, 0.95], ["pl_shrine", -13.4, -36.6, [-9, -38]], ["pl_corner", -15.6, -39.0, 80, 0.85], ["pl_table", -4.0, -35.4, 10],
		["tree", "cypress", -10.4, -30.4, 0.95], ["tree", "cypress", -4.6, -30.4, 0.95], ["tree", "cypress", -11.4, -34.0, 0.9], ["tree", "cypress", -5.4, -33.4, 0.9], ["tree", "cypress", -8.0, -23.6, 0.9], ["tree", "cypress", -3.4, -23.0, 0.9], ["tree", "cypress", -6.6, -19.0, 0.85], ["tree", "cypress", -2.0, -18.0, 0.85], ["tree", "oak", 1.0, -40.0, 0.9],
		["pl_colonnade", -13.0, -10.4, 60, 0.95], ["pl_arch", 21.6, 2.4, 90, 1.0], ["pl_corner", -9.4, 14.6, 60, 0.85], ["pl_shrine", 40.4, 23.6, 250], ["pl_rocks_b", -11.6, 9.6, 0, 0.9], ["pl_rocks_a", 13.6, -10.0, 0, 0.9], ["tree", "cypress", -2.8, 13.6, 0.85], ["tree", "cypress", 4.0, 14.6, 0.85], ["tree", "cypress", 24.6, -0.4, 0.9], ["tree", "cypress", 30.4, 2.0, 0.95], ["tree", "oak", 10.0, 13.4, 0.92], ["grove", "slim", 5.0, 18.0, 5.0, 5], ["grove", "slim", 24.0, 40.0, 4.0, 4]],
	"The Plot": [      # going spare
		["way", [[10.8, 1.3], [19, 3.5], [27, 6], [33, 7.8]], 12.0],
		["tree", "oak", 40.0, 9.4, 1.15], ["pl_table", 36.4, 7.4, 40], ["pl_corner", 31.0, 15.4, 20, 0.9], ["pl_wall_end", 28.4, 12.0, 130], ["pl_shrine", 41.0, 15.4, [36, 11]], ["pl_fallentree", 34.6, 2.0, 40, 0.9], ["pl_rocks_a", 40.0, 3.4, 0, 0.9], ["pl_cart", 32.0, 10.4, 60], ["grove", "slim", 37.0, 16.0, 4.6, 7], ["grove", "slim", 29.0, 2.6, 3.0, 3], ["row", "pl_wall", [[26.4, 10.4], [28.6, 16.0], [33.0, 19.6]]], ["row", "pl_fence", [[30.0, 0.4], [36.0, -0.6], [41.6, 2.0]]], ["jetty", 60.0],
		["pl_shrine", 27.0, -16.6, 220], ["pl_rowboat", -13.6, 19.0, 100, 1.0, {9: Color(0.90, 0.80, 0.56)}], ["pl_rocks_b", -15.0, 1.6, 30, 0.9], ["row", "pl_fence", [[-12.6, 9.0], [-9.0, 13.0]]], ["grove", "slim", 17.6, -4.6, 4.0, 4]],
	"The Mainland": [      # crofts, and the people in them
		["way", [[6.4, 11.0], [9.0, 17.5], [13.8, 25.0]], 9.0],
		["pl_croft", 14.4, 30.4, [13, 24], 0.95, {9: RED}], ["pl_croft", 19.6, 23.4, [14, 24], 0.92, {9: TEAL}], ["pl_haystack", 9.4, 28.0, 0, 0.9], ["pl_washing", 17.4, 19.6, 70], ["pl_cart", 13.6, 21.6, 120], ["row", "pl_wall", [[7.4, 25.0], [7.8, 31.0], [11.6, 34.0]]], ["row", "pl_wall", [[20.0, 32.0], [23.4, 27.0], [23.4, 21.0]]],
		["pl_croft", -42.6, 27.4, [-37, 23], 1.0, {9: Color(0.80, 0.60, 0.26)}], ["pl_haystack", -45.4, 23.0, 0, 0.9], ["pl_haystack", -38.4, 31.0, 0, 0.85], ["pl_washing", -37.6, 26.4, 40], ["tree", "oak", -58.6, 28.4, 0.9], ["row", "pl_wall", [[-34.0, 28.0], [-36.4, 33.0], [-37.6, 37.0]]],
		["pl_haystack", 0.6, -21.0, 0], ["pl_haystack", 10.0, -26.0, 40, 0.85], ["pl_cart", 6.0, -16.4, 120], ["pl_table", 9.6, -6.0, 20], ["pl_shrine", -46.0, 1.6, 90], ["pl_gate", -16.0, 6.0, 40, 1.0], ["pl_gate", 11.4, -14.6, 20, 0.95],
		["row", "pl_wall", [[-6.0, -23.0], [-6.4, -29.0], [0.0, -30.4]]], ["row", "pl_wall", [[9.6, -29.4], [13.4, -33.0], [18.0, -35.0]]], ["row", "pl_wall", [[-21.0, 19.6], [-26.6, 27.6], [-34.0, 31.0]]], ["row", "pl_wall", [[-44.0, 20.6], [-52.0, 26.6]]], ["row", "pl_fence", [[12.6, -9.0], [13.0, -15.0]]], ["row", "pl_ropefence", [[-58.0, -42.6], [-63.0, -38.6]]],
		["pl_rocks_a", -36.0, -22.0, 90, 1.2], ["pl_rocks_a", -64.6, 41.0, 0, 1.1], ["pl_rocks_b", 36.0, 29.0, 60, 0.9], ["pl_needle", -48.0, -42.0, 40], ["pl_needle", -83.0, -24.0, 70, 1.0], ["pl_fallentree", -12.0, 31.0, 30], ["pl_fallentree", -30.0, 5.0, 100, 0.9],
		["tree", "oak", 6.6, 21.6, 0.95], ["tree", "oak", -10.0, 19.0, 1.1], ["tree", "oak", -8.0, -14.0, 1.0], ["tree", "oak", -35.4, 41.6, 1.0], ["grove", "slim", 26.0, 27.0, 5.0, 6], ["grove", "slim", -51.0, 53.0, 3.0, 4], ["grove", "slim", -65.0, 37.0, 3.0, 3], ["grove", "slim", 14.0, -30.0, 5.0, 6], ["grove", "slim", -15.0, 34.0, 5.0, 5], ["jetty", 18.0]],
}
# What you get if you knock.
const KNOCKS := ["\"Not today.\"", "\"We've got one.\"", "\"It's open.\"\nIt isn't.", "\"Was that the wind?\"\n\"It's always the wind.\"",
	"\"If it's about the goat, it was like that when we got it.\"", "It goes very quiet in there. It's the sort of quiet that takes three people.",
	"\"Leave it on the step.\"\n\"Leave what?\"\n\"Whatever it is.\"", "\"Who is it?\"\nYou tell them.\n\"Never heard of you. Well done.\"", "\"We're not in.\"",
	"\"I'm in the bath.\"\n\"So am I,\" says somebody else.", "\"Wipe your feet!\"\nThe door stays shut.", "\"He doesn't live here. He never did. What's he done?\"",
	"Something falls over. Then something else falls over, more carefully, to make it sound deliberate.", "\"You'll be wanting next door.\"\nThere isn't a next door.",
	"\"Come in!\"\n\"Don't come in!\"\nThere's some discussion.", "A small voice says they're not allowed to answer the door, and then tells you where everybody is, and when they'll be back, and where the biscuits are."]

# Who's moved in. They walk up and down the way to the new bit, and go in when it's dark.
const NEIGHBOURS := {
	"Home Isle": [{"person": "pell", "name": "Winnie Thatch", "look": {0: Color(0.90, 0.68, 0.55), 1: Color(0.62, 0.60, 0.58), 2: Color(0.40, 0.30, 0.46), 12: Color(0.84, 0.70, 0.36)}, "size": 0.95, "pace": 0.9, "says": [
		"Three cottages and a tree. We're calling it a village. Nobody's told the tree.", "This was all grass when I was a girl. I preferred it, but you can't live in grass.", "Somebody's had my washing again. It's always the one sock. Somewhere there's a person with one warm foot."]},
		{"person": "ollie", "name": "Tib", "look": {0: Color(0.62, 0.42, 0.30), 1: Color(0.16, 0.11, 0.10), 2: Color(0.86, 0.60, 0.20), 12: Color(0.24, 0.46, 0.50)}, "size": 0.80, "pace": 2.3, "from": 4, "says": [
		"I'm not allowed in the sea, or on the roof, or near the goat. There's not a lot left.", "I'm going to be a captain. I've got the shouting done. I'm just waiting on the boat.", "I can hold my breath for a minute. I did it yesterday. Everybody was very cross."]}],
	"Breezy Isle": [{"person": "mags", "name": "Farmer Oatley", "look": {0: Color(0.86, 0.62, 0.48), 1: Color(0.70, 0.52, 0.30), 2: Color(0.34, 0.46, 0.30), 12: Color(0.88, 0.74, 0.44)}, "size": 1.05, "pace": 0.95, "says": [
		"You don't sow, up here. You let go of it, and hope it was pointing at the field.", "That's a good haystack, that. It was over there this morning.", "People say the wind's free. They've never had to go and fetch a barn back."]}],
	"Ruin Isle": [{"person": "tess", "name": "Miss Lintel", "look": {0: Color(0.78, 0.55, 0.42), 1: Color(0.20, 0.14, 0.12), 2: Color(0.74, 0.70, 0.60), 12: Color(0.40, 0.52, 0.44)}, "pace": 0.8, "says": [
		"I'm drawing it as it was. So far I've got the grass.", "That pillar's holding up the sky. The other two are just stood there.", "The Professor says it's a temple. I say it's got a drain in it. We're not speaking."]}],
	"Gull Rock": [{"person": "quill", "name": "Mr Plover", "look": {0: Color(0.88, 0.68, 0.56), 1: Color(0.80, 0.78, 0.74), 2: Color(0.30, 0.42, 0.34), 12: Color(0.30, 0.42, 0.34), 15: Color(0.90, 0.88, 0.80)}, "pace": 0.75, "says": [
		"There are nine hundred gulls on this rock, and I've named every one of them Steven.", "Shh. ...No, he's seen you. That's Tuesday gone.", "The tower's so I can watch them. I've since found out what it's for from their side."]}],
	"Brawler's Ring": [{"person": "tamsin", "name": "Bettina Odds", "look": {0: Color(0.92, 0.72, 0.60), 1: Color(0.76, 0.28, 0.18), 2: Color(0.18, 0.40, 0.42), 12: Color(0.94, 0.78, 0.34)}, "pace": 1.0, "says": [
		"Evens on you. Evens on the other one, as well. It's a living.", "I don't bet. I hold the hat. Nobody ever lost anything holding the hat.", "Marlo's never lost. He's been put down eleven times, but he won't have it written up as losing."]}],
	"Clinker's Rock": [{"person": "ollie", "name": "Young Ash", "look": {0: Color(0.84, 0.62, 0.50), 1: Color(0.86, 0.52, 0.22), 2: Color(0.34, 0.28, 0.26), 12: Color(0.24, 0.22, 0.24)}, "size": 0.92, "pace": 1.3, "says": [
		"Ma says I can use the big hammer when I can lift the big hammer.", "I carry the coal over there, and then she burns it, and then I carry some more. I think I've spotted the problem.", "I'm the apprentice. The last apprentice is fine. He's just shorter."]}],
	"Hookspire": [{"person": "tamsin", "name": "Joan Halyard", "look": {0: Color(0.44, 0.29, 0.21), 1: Color(0.12, 0.09, 0.09), 2: Color(0.72, 0.42, 0.20), 12: Color(0.86, 0.82, 0.70)}, "pace": 1.15, "says": [
		"That tower's for looking out. So far what we've seen out is out.", "Give me enough rope and I'll give you it back, coiled. I can't leave rope like that.", "Everything on a boat's a rope, and none of them's called a rope. That's how you know it's a trade."]}],
	"Rimehold": [{"person": "halla", "name": "Ragna", "look": {0: Color(0.93, 0.74, 0.66), 1: Color(0.86, 0.66, 0.38), 2: Color(0.40, 0.28, 0.24), 12: Color(0.44, 0.58, 0.70)}, "pace": 1.0, "says": [
		"This isn't cold. This is fresh. You'll know cold when you can't say cold.", "We've eleven words for snow. Nine of them are rude.", "I put the washing out in spring. It's nearly ready."]}],
	"The Mainland": [{"person": "wren", "name": "Auntie Flo", "look": {0: Color(0.92, 0.72, 0.62), 1: Color(0.92, 0.90, 0.88), 2: Color(0.60, 0.28, 0.30), 12: Color(0.36, 0.46, 0.60)}, "size": 1.0, "pace": 0.7, "says": [
		"That's my croft, that's my wall, and that's my sheep. The sheep disagrees.", "I've lived here ninety years. I'm hoping to be asked to stay.", "Muckle's goats got in the kitchen garden. There's a kitchen, now."]}],
}
# The five little ones haven't got names, so it goes by where they are.
const SCRAPS := [
	["tree", "palm", -1.8, 1.6, 0.9], ["tree", "palm", 1.2, -2.2, 0.8], ["pl_shrine", 2.2, -0.6, "out"]]

signal finished

var main: Node
var done := false
var lamps: Array = []          # where there's a flame, after dark
var pool: Array = []           # and the few lights that go round being them
var dropped: Array = []        # what there wasn't room for
var stood := 0
var glass := {}
var why := {}
var top := 0.0                 # and how high the highest bit of the last place it looked was
var tick := 0.0
var stones := {}               # isle: where its trial stone went
var built := {}                # isle: what's been put up on it, for whoever moves in
var g := RandomNumberGenerator.new()


func build() -> void:
	for i in 3:
		await get_tree().physics_frame      # once there's a floor, and benches on it
	if not is_inside_tree():
		return
	for isl in main.islands:
		if not isl.has("body"):
			continue
		if PLANS.has(isl.name):
			_isle(isl, PLANS[isl.name])
		elif isl.name == "" and isl.r < 7.0 and isl.get("body") != null and not isl.land.is_empty():
			g.seed = hash(isl.pos)
			_isle(isl, SCRAPS.filter(func(_q): return g.randf() < 0.8))
	Join.forget()
	_move_in()
	done = true
	finished.emit()
	for i in 6:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.74, 0.42)
		l.omni_range = 8.5
		l.light_energy = 0.0
		l.visible = false
		add_child(l)
		pool.append(l)


# ---------------------------------------------------------------- finding somewhere to put it

class Plot:
	var isl: Dictionary
	var here: Vector3
	var root: StaticBody3D
	var busy: Array = []       # [where, how much room]
	var mown: Array = []
	var tufts: Array = []      # and what can be mown to make some
	var paint := {}
	var space: PhysicsDirectSpaceState3D


func _isle(isl: Dictionary, list: Array) -> void:
	var p := Plot.new()
	p.isl = isl
	p.here = isl.pos
	p.space = get_world_3d().direct_space_state
	p.root = StaticBody3D.new()
	p.root.collision_layer = 1
	p.root.collision_mask = 0
	p.root.position = isl.pos
	add_child(p.root)
	g.seed = hash(isl.name if isl.name != "" else str(isl.pos))
	var wide: float = isl.r * 1.4 + 70.0
	for q in main.interactables:
		if q.pos.distance_to(p.here) < wide:
			p.busy.append([Vector2(q.pos.x - p.here.x, q.pos.z - p.here.z), 1.9])
	for n in main.get_children():
		# Anybody who's already stood there, and anything that's been left for you to find.
		if n is Node3D and n.get_script() != null and n.position != Vector3.ZERO and not n in [main.player, main.boat] and n.position.distance_to(p.here) < wide:
			var kind: String = n.get_script().resource_path.get_file()
			if kind == "tuft.gd":
				p.tufts.append(n)
			else:
				p.busy.append([Vector2(n.position.x - p.here.x, n.position.z - p.here.z), 0.8 if kind == "pickup.gd" else 3.6 if kind == "updraft.gd" else 2.8 if kind == "haul.gd" else 1.3])
	for q in isl.body.get_meta("trees", []):
		p.busy.append([Vector2(q.x, q.z), 0.9])
	for a in main.fauna.get_children():
		if a is Node3D and a.get("home") is Vector3 and a.home.distance_to(p.here) < wide:
			p.busy.append([Vector2(a.home.x - p.here.x, a.home.z - p.here.z), 2.2])
	for town in main.get_children():
		if town.get_script() != FolkScript or town.position.distance_to(p.here) > wide:
			continue
		# Wherever anybody walks about of a morning.
		for one in town.folk:
			var way: Array = one.get("path", []).duplicate()
			if one.has("round"):
				for i in 16:
					way.append(one.round + Vector3(sin(i * TAU / 16.0), 0, cos(i * TAU / 16.0)) * one.out)
			for i in way.size():
				var a: Vector3 = town.position + way[i] - p.here
				var b: Vector3 = town.position + way[(i + 1) % way.size()] - p.here
				var n := maxi(int(a.distance_to(b)), 1)
				for k in n:
					var on := a.lerp(b, float(k) / n)
					p.busy.append([Vector2(on.x, on.z), 0.8])
	var ground: Dictionary = isl.body.get_meta("ground", {})
	var rock: Color = ground.get("rock", Color(0.52, 0.51, 0.48))
	p.paint = {0: rock.lerp(Color(0.66, 0.64, 0.58), 0.45), 1: rock.darkened(0.28), 2: Color(0.38, 0.52, 0.26).lerp(ground.get("grass", Color(0.38, 0.52, 0.26)), 0.6), 5: Color(1.0, 0.78, 0.42, 1.7), 6: ground.get("leaf", Color(0.34, 0.54, 0.27)).darkened(0.08), 8: Color(0.92, 0.74, 0.40)}
	if isl.name in ["Rimehold", "Wolf Skerry"]:
		p.paint.merge({2: Color(0.90, 0.94, 0.98), 6: Color(0.22, 0.38, 0.34), 13: Color(0.82, 0.86, 0.90)}, true)
	elif isl.name == "Gull Rock":
		p.paint.merge({0: Color(0.84, 0.82, 0.75), 1: Color(0.56, 0.55, 0.52)}, true)
	elif isl.name == "Emberwick Isle":
		p.paint.merge({0: Color(0.36, 0.33, 0.35), 1: Color(0.22, 0.20, 0.23), 2: Color(0.34, 0.27, 0.25), 3: Color(0.32, 0.25, 0.22), 4: Color(0.20, 0.16, 0.16), 6: Color(0.44, 0.26, 0.16)}, true)
	# Where somebody big does his fighting. You want to be able to see him coming.
	match isl.name:
		"The Mainland":
			p.busy.append([main.mainland.RING, 11.0])
			p.mown.append([main.mainland.RING, 7.5])
		"Rimehold":
			p.busy.append([Vector2(main.rimehold.arena.x - p.here.x, main.rimehold.arena.z - p.here.z), 7.5])
		"Lanternmire":
			p.busy.append([Vector2.ZERO, 8.0])
	var cramped: bool = isl.name == "Windspire Islet"
	if cramped:
		main.lease.furnish(self, p)
	for q in list:
		match q[0]:
			"row": _row(p, q[1], q[2], q[3] if q.size() > 3 else {})
			"way": _way(p, q[1], q[2])
			"grove": _grove(p, q[1], Vector2(q[2], q[3]), q[4], q[5])
			"tree": _tree_at(p, q[1], Vector2(q[2], q[3]), q[4])
			"jetty": _jetty(p, deg_to_rad(q[1]))
			_: _piece(p, q)
	var trial: Dictionary = main.TrialsScript.at_isle(isl.name)
	if not trial.is_empty():
		_trial_stone(p, trial)
	if not cramped:
		main.lease.furnish(self, p)
	main.works.mark_out(self, p)
	# Nothing grows up through the floor.
	for n in p.tufts:
		var at := Vector2(n.position.x - p.here.x, n.position.z - p.here.z)
		for q in p.mown:
			if q[0].distance_to(at) < q[1]:
				n.queue_free()
				break
	Join.run(p.root, [], 22.0)


func _trial_stone(p: Plot, trial: Dictionary) -> void:
	## It wants somewhere to stand, and so do you, in front of it.
	var how: Dictionary = PIECES.sw_stone
	var want := Vector2(trial.stone[0], trial.stone[1])
	var mid := Vector2(trial.mid[0], trial.mid[1])
	var level := _land(p, mid)
	for low in [0.9, 1.8, 9.0]:
		if _stone_near(p, how, want, mid, level - low):
			return
	dropped.append([p.isl.name, "sw_stone", want.x, want.y, why])


func _stone_near(p: Plot, how: Dictionary, want: Vector2, mid: Vector2, low: float) -> bool:
	var d := 0.0
	while d < 13.0:
		var n := 1 if d == 0.0 else int(6.0 + d * 2.0)
		for i in n:
			var at := want + Vector2.from_angle(i * TAU / n + d) * d
			var y := _suits(p, at, how.r, how)
			if y < -8.0 or y < low:
				continue
			for turn in [0.0, 0.6, -0.6, 1.2, -1.2, 2.0, -2.0, PI]:
				var look: Vector2 = (mid - at).normalized().rotated(turn)
				var front := _suits(p, at + look * 1.9, 0.8, how)
				if front < -8.0 or absf(front - y) > 0.5 or _suits(p, at + look * 3.4, 0.6, how) < -8.0:
					continue
				var yaw := atan2(-look.x, -look.y)
				_stand(p, "sw_stone", Vector3(at.x, y - 0.03, at.y), yaw, 1.0, {5: Color(0.55, 1.0, 0.88, 1.3)})
				stones[p.isl.name] = {"at": p.here + Vector3(at.x, y, at.y), "yaw": yaw}
				p.busy.append([at, how.r])
				p.busy.append([at + look * 1.9, 1.2])
				p.mown.append([at, 1.5])
				p.mown.append([at + look * 1.6, 1.2])
				return true
		d += 0.7
	return false


func clear_front(p: Plot, model: String, want: Vector2) -> Dictionary:
	## Somewhere for a table, with room to queue in front of it. The nearest to where it was wanted.
	var how: Dictionary = PIECES[model]
	why = {}
	var d := 0.0
	while d < 24.0:
		var n := 1 if d == 0.0 else int(6.0 + d * 2.0)
		for i in n:
			var at := want + Vector2.from_angle(i * TAU / n + d) * d
			var y := _suits(p, at, how.r, how)
			if y < -8.0:
				continue
			var level := top
			for turn in [0.0, 0.6, -0.6, 1.2, -1.2, 2.0, -2.0, PI]:
				var look: Vector2 = (at.normalized() if at.length() > 0.5 else Vector2(0, 1)).rotated(turn)
				var ok := true
				for k in [2.6, 4.2]:
					var front := _suits(p, at + look * k, 1.1, how)
					ok = ok and front > -8.0 and absf(front - y) < 0.7
				if not ok:
					continue
				var yaw := atan2(-look.x, -look.y)
				_block(p, how, Vector3(at.x, level, at.y), yaw)
				p.busy.append([at, how.r])
				p.busy.append([at + look * 2.6, 1.5])
				p.mown.append([at, how.r + 0.4])
				p.mown.append([at + look * 2.4, 1.8])
				return {"at": p.here + Vector3(at.x, level, at.y), "yaw": yaw}
		d += 0.7
	return {}


func force_front(p: Plot, model: String, want: Vector2) -> Dictionary:
	## There has to be one. The levellest dry bit there is, whatever else is there.
	var best := {}
	var least := 99.0
	for k in 400:
		var at := want + Vector2.from_angle(k * 2.39996) * 0.9 * sqrt(float(k))
		var low := 99.0
		var high := -99.0
		for i in 9:
			var y := _floor(p, at + (Vector2.ZERO if i == 8 else Vector2.from_angle(i * TAU / 8.0) * 2.0))
			low = minf(low, y)
			high = maxf(high, y)
		if low > 1.0 and high - low + k * 0.004 < least:
			least = high - low + k * 0.004
			best = {"at": p.here + Vector3(at.x, high, at.y), "yaw": atan2(-at.x, -at.y)}
	if not best.is_empty():
		var q: Vector3 = best.at - p.here
		_block(p, PIECES[model], q, best.yaw)
		p.busy.append([Vector2(q.x, q.z), PIECES[model].r])
		p.mown.append([Vector2(q.x, q.z), PIECES[model].r + 0.6])
	return best


func find_for(p: Plot, model: String, want: Vector2, most := 8.0, yaw := 0.0) -> Dictionary:
	## And for anything that isn't fussy which way it faces.
	var how: Dictionary = PIECES[model]
	var at := _seek(p, want, how.r, how, most)
	if at.y < -50.0:
		dropped.append([p.isl.name, model, want.x, want.y, why])
		return {}
	_block(p, how, at, yaw)
	p.busy.append([Vector2(at.x, at.z), how.r])
	p.mown.append([Vector2(at.x, at.z), how.r + 0.2])
	return {"at": p.here + at}


func _knock(count: Array) -> void:
	main.play_sfx("hit")
	count[0] += 1
	main.open_dialog("The door", [KNOCKS[absi(count[0]) % KNOCKS.size()]])


func _move_in() -> void:
	for isl in main.islands:
		if not NEIGHBOURS.has(isl.name) or isl.get("land", {}).get("path", []).is_empty():
			continue
		var town := FolkScript.new()
		town.main = main
		town.position = isl.pos
		main.add_child(town)
		# There and back.
		var line: Array = isl.land.path.back() if isl.name != "The Mainland" else isl.land.path[-2]
		var way: Array = []
		for i in range(2, line.size() / 3):
			way.append(Vector3(line[i * 3], Land.y_at(isl.land, line[i * 3], line[i * 3 + 1]), line[i * 3 + 1]))
		for i in range(way.size() - 2, 0, -1):
			way.append(way[i])
		for who in NEIGHBOURS[isl.name]:
			var one: Dictionary = who.duplicate()
			one.path = way.slice(int(who.get("from", 0))) + way.slice(0, int(who.get("from", 0)))
			one.erase("from")
			one.unless = func(): return main.night > 0.55
			town.add(one)


func _floor(p: Plot, at: Vector2) -> float:
	## How high the ground is there, or -9 if there isn't any.
	var from := Vector3(p.here.x + at.x, p.here.y + 60.0, p.here.z + at.y)
	var hit := p.space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - Vector3.UP * 62.0, 1))
	return hit.position.y - p.here.y if not hit.is_empty() else -9.0


func _land(p: Plot, at: Vector2) -> float:
	## And how high it's supposed to be, before anybody built on it.
	var y := Land.y_at(p.isl.get("land", {}), at.x, at.y)
	return maxf(y, 1.84) if at.length() < p.isl.r * 0.70 else y


func _suits(p: Plot, at: Vector2, r: float, how: Dictionary, yaw := 0.0) -> float:
	## The height to put it at, or -9 if it won't do.
	var low := 99.0
	var high := -99.0
	var spots := [Vector2.ZERO]
	for i in (4 if r < 1.0 else 8):
		spots.append(Vector2.from_angle(i * TAU / (4.0 if r < 1.0 else 8.0)) * r * 0.82)
	for o in spots:
		var y := _floor(p, at + o)
		low = minf(low, y)
		high = maxf(high, y)
	if low < how.get("low", 1.55):
		why["low"] = why.get("low", 0) + 1
		return -9.0
	if high - low > how.get("level", 0.5):
		why["level"] = why.get("level", 0) + 1
		return -9.0
	# Not on top of something, either.
	if at.length() > p.isl.r * 0.55 and absf(low - _land(p, at)) > 0.9 + how.get("level", 0.5):
		why["land"] = why.get("land", 0) + 1
		return -9.0
	for q in p.busy:
		if q[0].distance_to(at) < q[1] + (r if not how.get("span", false) else 0.3):
			why["busy"] = why.get("busy", 0) + 1
			return -9.0
	if how.get("solid") is Array:
		# Legs are allowed to stand wide of it, but not on anybody.
		for b in how.solid:
			if not b[0] is Vector3 and Vector2(b[2].x, b[2].z).length() > r * 0.7:
				var leg := at + Vector2(b[2].x, b[2].z).rotated(-yaw)
				for q in p.busy:
					if q[0].distance_to(leg) < q[1] * 0.85 + b[0]:
						why["busy"] = why.get("busy", 0) + 1
						return -9.0
				if not how.get("span", false) and Land.off_path(p.isl.get("land", {}), leg) < 1.1 + b[0]:
					why["path"] = why.get("path", 0) + 1
					return -9.0
	# By the path isn't on the path.
	if (how.has("off") or not how.get("way", false)) and Land.off_path(p.isl.get("land", {}), at) < how.get("off", r + 0.9):
		why["path"] = why.get("path", 0) + 1
		return -9.0
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = 2.0
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = shape
	ask.collision_mask = 1
	ask.transform = Transform3D(Basis(), p.here + Vector3(at.x, high + 1.5, at.y))
	# Somebody walking past isn't scenery.
	if p.space.intersect_shape(ask, 6).any(func(h): return h.collider is StaticBody3D and not h.collider is AnimatableBody3D):
		why["solid"] = why.get("solid", 0) + 1
		return -9.0
	top = high
	return low


func _seek(p: Plot, at: Vector2, r: float, how: Dictionary, most := 8.0, yaw := 0.0) -> Vector3:
	## The nearest place to where it was meant to go that'll have it.
	var d := 0.0
	why = {}
	while d <= most:
		var n := 1 if d == 0.0 else int(6.0 + d * 2.0)
		for i in n:
			var q := at + Vector2.from_angle(i * TAU / n + d) * d
			var y := _suits(p, q, r, how, yaw)
			if y > -8.0:
				return Vector3(q.x, y, q.y)
		d += 0.7
	return Vector3(0, -99, 0)


func _over_path(p: Plot, at: Vector2) -> Vector3:
	## The middle of the nearest path, and which way to face to be square across it; z is -99 if there isn't one.
	var best := 3.2
	var out := Vector3(0, 0, -99)
	for line in p.isl.get("land", {}).get("path", []):
		for i in line.size() / 3 - 1:
			var a := Vector2(line[i * 3], line[i * 3 + 1])
			var b := Vector2(line[i * 3 + 3], line[i * 3 + 4])
			var q := Geometry2D.get_closest_point_to_segment(at, a, b)
			if q.distance_to(at) < best:
				best = q.distance_to(at)
				var d := (b - a).normalized()
				out = Vector3(q.x, q.y, atan2(d.x, d.y))
	return out


func _yaw(which: Variant, at: Vector2) -> float:
	if which is String:
		return atan2(at.x, at.y) + (PI if which == "out" else 0.0)
	if which is Array:
		return atan2(at.x - which[0], at.y - which[1])
	return deg_to_rad(float(which))


func _piece(p: Plot, q: Array) -> void:
	var how: Dictionary = PIECES[q[0]]
	var s: float = q[4] if q.size() > 4 else 1.0
	var want := Vector2(q[1], q[2])
	var yaw := _yaw(q[3] if q.size() > 3 else 0.0, want)
	if how.get("span", false):
		var over := _over_path(p, want)
		if over.z > -50.0:
			want = Vector2(over.x, over.y)
			yaw = over.z
	var at := Vector3(0, -99, 0)
	if not how.get("span", false):
		at = _seek(p, want, how.r * s, how, 8.0, yaw)
	else:
		# It has to be over the path, so it can only go along it.
		why = {}
		for k in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, 3.4, -3.4, 4.6, -4.6]:
			var along: Vector2 = want + Vector2(sin(yaw), cos(yaw)) * k
			var near := _over_path(p, along)
			var spot := Vector2(near.x, near.y) if near.z > -50.0 else along
			var turn := near.z if near.z > -50.0 else yaw
			var y := _suits(p, spot, how.r * s, how, turn)
			if y > -8.0:
				at = Vector3(spot.x, y, spot.y)
				yaw = turn
				break
	if at.y < -50.0:
		dropped.append([p.isl.name, q[0], q[1], q[2], why])
		return
	if q.size() > 3 and not q[3] is float and not q[3] is int:
		yaw = _yaw(q[3], Vector2(at.x, at.z))
	if how.has("door"):
		# There's got to be something outside the front door.
		for t in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.6, -1.6, 2.2, -2.2, PI]:
			var good := true
			for k in [0.0, 1.0, 1.9]:
				var step: Vector3 = Basis(Vector3.UP, yaw + t) * ((how.door as Vector3) * Vector3(1, 0, 1) - Vector3(0, 0, k)) * s
				good = good and absf(_floor(p, Vector2(at.x + step.x, at.z + step.z)) - top) < 0.34 + k * 0.28
			if good:
				yaw += t
				break
	if how.has("base") and top - at.y > 0.10:
		# Made level with whatever stone was lying about.
		var low := at.y - 0.35
		at.y = top
		var size := Vector3(how.base[0] * s, at.y - low, how.base[1] * s)
		var mi := Toon.add(p.root, Toon.box(size), p.paint[1].lightened(0.12), Vector3(at.x, low + size.y * 0.5 - 0.02, at.z), Vector3(0, rad_to_deg(yaw), 0))
		mi.material_override = Toon.mat_surface(p.paint[1].lightened(0.12), 3)
		_solid(p, size, Vector3(at.x, low + size.y * 0.5, at.z), yaw)
	_stand(p, q[0], at - Vector3(0, 0.03, 0), yaw, s, q[5] if q.size() > 5 else {})
	if not built.has(p.isl.name):
		built[p.isl.name] = []
	built[p.isl.name].append({"model": q[0], "at": p.here + at, "off": Vector2(at.x, at.z), "yaw": yaw, "s": s})
	p.busy.append([Vector2(at.x, at.z), how.r * s * 0.9])
	p.mown.append([Vector2(at.x, at.z), how.r * s + 0.2])


func _stand(p: Plot, model: String, at: Vector3, yaw: float, s: float, over := {}, tilt := 0.0) -> Node3D:
	var how: Dictionary = PIECES.get(model, {})
	var mi := Beasts._scenery(p.root, "isle", DressScript.BASE, model, at, yaw, s, p.paint.merged(over, true))
	if tilt != 0.0:
		mi.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT if how.get("along", false) else Vector3.BACK, tilt) * Basis.from_scale(Vector3.ONE * s)
	if how.has("far"):
		mi.visibility_range_end = how.far
		mi.set_meta("vr", how.far)
	var turn := Basis(Vector3.UP, yaw)
	_block(p, how, at, yaw, s, tilt)
	if how.has("door"):
		var step: Vector3 = p.here + at + turn * (how.door as Vector3) * s
		main.add_interactable(step, 1.5, "E  Knock", _knock.bind([hash(step.round())]), func(): return not main.player.in_boat)
		p.busy.append([Vector2(step.x - p.here.x, step.z - p.here.z), 1.3])
	if how.has("panes"):
		# The same light the cottage has in its windows, and at the same time of day.
		var lit := Toon.add(p.root, _panes(model, how.panes), Color.WHITE, at, Vector3(0, rad_to_deg(yaw), 0), Vector3.ONE * s)
		lit.material_override = main.window_mat
		lit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lit.visibility_range_end = 160.0
	if how.has("lamp"):
		lamps.append(p.here + at + turn * (how.lamp as Vector3) * s)
	if how.has("smoke") and g.randf() < 0.8:
		_smoke(p, at + turn * (how.smoke as Vector3) * s)
	stood += 1
	return mi


func _block(p: Plot, how: Dictionary, at: Vector3, yaw: float, s := 1.0, tilt := 0.0) -> void:
	## What you can't walk through.
	var turn := Basis(Vector3.UP, yaw)
	var solid: Variant = how.get("solid", [])
	if solid is String:
		# A ring of wall, with a way in.
		for i in 11:
			var a := 0.45 + i * (TAU - 0.9) / 10.0 + PI
			_solid(p, Vector3(1.25, 3.4, 0.6) * s, at + turn * (Vector3(sin(a), 0, cos(a)) * 2.0 + Vector3(0, 1.6, 0)) * s, yaw + a)
	else:
		for b in solid:
			if b[0] is Vector3:
				_solid(p, b[0] * s, at + turn * (b[1] as Vector3) * s, yaw, tilt, how.get("along", false))
			else:
				var c := CylinderShape3D.new()
				c.radius = b[0] * s
				c.height = b[1] * s
				var cs := CollisionShape3D.new()
				cs.shape = c
				cs.position = at + turn * ((b[2] as Vector3) + Vector3(0, b[1] * 0.5, 0)) * s
				p.root.add_child(cs)
	if how.has("gable"):
		# A roof you can stand on is one that slopes. How far out, how high there, how high in the middle, and from where to where.
		var g_: Array = how.gable
		var pts := PackedVector3Array()
		for z in [g_[3], g_[4]]:
			for q in [Vector3(-g_[0], g_[1], z), Vector3(g_[0], g_[1], z), Vector3(0, g_[2], z), Vector3(-g_[0] * 0.8, g_[1] - 0.6, z), Vector3(g_[0] * 0.8, g_[1] - 0.6, z)]:
				pts.append(q * s)
		var roof := ConvexPolygonShape3D.new()
		roof.points = pts
		var on := CollisionShape3D.new()
		on.shape = roof
		on.position = at
		on.rotation.y = yaw
		p.root.add_child(on)


func _panes(model: String, list: Array) -> ArrayMesh:
	if not glass.has(model):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q in list:
			st.append_from(Toon.box(q[1]), 0, Transform3D(Basis(), q[0]))
		glass[model] = st.commit()
	return glass[model]


func _solid(p: Plot, size: Vector3, at: Vector3, yaw: float, tilt := 0.0, along := false) -> void:
	var b := BoxShape3D.new()
	b.size = size
	var cs := CollisionShape3D.new()
	cs.shape = b
	cs.position = at
	cs.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT if along else Vector3.BACK, tilt)
	p.root.add_child(cs)


func _row(p: Plot, model: String, line: Array, over: Dictionary) -> void:
	## Three metres at a time along a line, going up and down with the ground. Gaps where it can't.
	var how: Dictionary = PIECES[model]
	var along: bool = how.get("along", false)
	for i in line.size() - 1:
		var a := Vector2(line[i][0], line[i][1])
		var b := Vector2(line[i + 1][0], line[i + 1][1])
		var n := maxi(roundi(a.distance_to(b) / 3.0), 1)
		var d := (b - a).normalized()
		for k in n:
			var mid := a + d * (3.0 * k + 1.5)
			var y0 := _floor(p, mid - d * 1.4)
			var y1 := _floor(p, mid + d * 1.4)
			var ym := _floor(p, mid)
			if how.get("wet", false):
				# Boards go over the water, and don't mind what's under it.
				y0 = maxf(y0, 0.72)
				y1 = maxf(y1, 0.72)
				ym = maxf(ym, 0.72)
			elif minf(y0, y1) < 0.9 or absf(y0 - y1) > how.level or absf(ym - (y0 + y1) * 0.5) > 0.35:
				continue
			var blocked := false
			for q in p.busy:
				if Geometry2D.get_closest_point_to_segment(q[0], mid - d * 1.5, mid + d * 1.5).distance_to(q[0]) < minf(q[1], 1.5):
					blocked = true
			if not along:
				for path in p.isl.get("land", {}).get("path", []):
					for j in path.size() / 3 - 1:
						var near := Geometry2D.get_closest_points_between_segments(Vector2(path[j * 3], path[j * 3 + 1]), Vector2(path[j * 3 + 3], path[j * 3 + 4]), mid - d * 1.5, mid + d * 1.5)
						if near[0].distance_to(near[1]) < 1.3:
							blocked = true
			var box := BoxShape3D.new()
			box.size = Vector3(2.8, 1.2, 0.5)
			var ask := PhysicsShapeQueryParameters3D.new()
			ask.shape = box
			ask.collision_mask = 1
			ask.transform = Transform3D(Basis(Vector3.UP, -d.angle()), p.here + Vector3(mid.x, maxf(y0, y1) + 1.15, mid.y))
			if blocked or not p.space.intersect_shape(ask, 1).is_empty():
				continue
			var slope := atan2(y1 - y0, 2.8)
			var y := (y0 + y1 + ym) / 3.0 - 0.05
			if along:
				_stand(p, model, Vector3(mid.x, y, mid.y), atan2(d.x, d.y), 1.0, over, -slope)
			else:
				_stand(p, model, Vector3(mid.x, y, mid.y), -d.angle(), 1.0, over, slope)
			for k2 in [-1.1, 0.0, 1.1]:
				p.mown.append([mid + d * k2, 0.75])


func _way(p: Plot, line: Array, lamp_every: float) -> void:
	## Flagstones, a bit apart and not quite straight; and a lamp now and then, on alternate sides.
	var gone := 0.0
	var next_lamp := lamp_every * 0.5
	var side := 1.0
	for i in line.size() - 1:
		var a := Vector2(line[i][0], line[i][1])
		var b := Vector2(line[i + 1][0], line[i + 1][1])
		var d := (b - a).normalized()
		var long := a.distance_to(b)
		var x := 0.7
		while x < long:
			var at := a + d * x + d.orthogonal() * g.randf_range(-0.22, 0.22)
			var y0 := _floor(p, at - d * 0.7)
			var y1 := _floor(p, at + d * 0.7)
			var clear := true
			for q in p.busy:
				clear = clear and q[0].distance_to(at) > 1.0
			if y0 > 1.5 and y1 > 1.5 and absf(y0 - y1) < 0.4 and absf(y0 - _land(p, at)) < 0.5 and clear and g.randf() < 0.93:
				_stand(p, "pl_flags", Vector3(at.x, (y0 + y1) * 0.5 - 0.005, at.y), atan2(d.x, d.y) + g.randf_range(-0.2, 0.2) + PI * 0.5 * (g.randi() % 4), g.randf_range(0.86, 1.05))
			x += 1.95
		if lamp_every > 0.0:
			while next_lamp < gone + long:
				var at := a + d * (next_lamp - gone) + d.orthogonal() * 1.7 * side
				_piece(p, ["pl_lamp", at.x, at.y, rad_to_deg(atan2(d.orthogonal().x * side, d.orthogonal().y * side))])
				side = -side
				next_lamp += lamp_every
		gone += long


func _jetty(p: Plot, a: float) -> void:
	## Out over the water from wherever the shore is, that way.
	for turn in [0.0, 0.14, -0.14, 0.28, -0.28, 0.42, -0.42, 0.6, -0.6]:
		var d := Vector2(cos(a + turn), sin(a + turn))
		var r: float = p.isl.r * 0.6
		while r < p.isl.r * 1.3 + 60.0 and _floor(p, d * r) > 0.78:
			r += 0.4
		var root := d * (r - 1.0)
		var y := _floor(p, root)
		var fits := y > 0.7 and y < 1.9
		# Water under all of it, and nobody else's boat.
		for k in [5.0, 6.5, 8.5, 11.0]:
			fits = fits and _floor(p, d * (r - 1.0 + k)) < 0.45
		var end := p.here + Vector3(d.x * (r + 6.0), 0, d.y * (r + 6.0))
		fits = fits and end.distance_to(main.BOAT_DOCK) > 22.0
		for q in p.busy:
			fits = fits and Geometry2D.get_closest_point_to_segment(q[0], root, root + d * 9.0).distance_to(q[0]) > 1.6
		if not fits:
			continue
		var top := maxf(y + 0.10, 0.95)
		var yaw := atan2(-d.x, -d.y)
		_stand(p, "pl_jetty", Vector3(root.x, top, root.y), yaw, 1.0)
		var mid := Vector3(root.x, top - 0.10, root.y) + Vector3(d.x, 0, d.y) * 4.0
		_solid(p, Vector3(2.1, 0.20, 8.0), mid, yaw)
		# A ramp up on to it, for feet; and something for a hull to come up against.
		_solid(p, Vector3(2.1, 0.16, 2.2), Vector3(root.x - d.x * 0.8, top - 0.22, root.y - d.y * 0.8), yaw, 0.16, true)
		var post := StaticBody3D.new()
		post.collision_layer = 2
		post.collision_mask = 0
		p.root.add_child(post)
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(2.4, 5.0, 8.2)
		cs.shape = b
		cs.position = Vector3(mid.x, 0, mid.z)
		cs.rotation.y = yaw
		post.add_child(cs)
		p.busy.append([root + d * 4.0, 3.0])
		_piece(p, ["pl_lamp", root.x + d.orthogonal().x * 1.9 - d.x, root.y + d.orthogonal().y * 1.9 - d.y, rad_to_deg(yaw)])
		return
	dropped.append([p.isl.name, "jetty", rad_to_deg(a), 0])


# ---------------------------------------------------------------- trees

func _grove(p: Plot, kind: String, at: Vector2, r: float, n: int) -> void:
	for i in n:
		var o := Vector2.from_angle(i * 2.39996 + g.randf()) * r * sqrt((i + 0.6) / n)
		_tree_at(p, kind, at + o, g.randf_range(0.78, 1.15), 2.5)


func _tree_at(p: Plot, kind: String, want: Vector2, s: float, most := 5.0) -> void:
	var t: Array = TREES[kind]
	var at := _seek(p, want, t[0] * s, {"level": 0.9, "low": 0.75 if kind == "palm" else 1.6}, most)
	if at.y < -50.0:
		dropped.append([p.isl.name, kind, snappedf(want.x, 0.1), snappedf(want.y, 0.1), why])
		return
	p.busy.append([Vector2(at.x, at.z), t[0] * s * 1.3])
	p.mown.append([Vector2(at.x, at.z), t[1] * s + 0.6])
	var root := Node3D.new()
	root.position = at
	root.rotation.y = g.randf() * TAU
	root.scale = Vector3.ONE * s
	p.root.add_child(root)
	root.set_meta("fixed", true)
	var leaf: Color = p.paint[6].lightened(0.08).lerp(Color(0.47, 0.56, 0.29), 0.32 + g.randf() * 0.28)
	leaf = leaf.darkened(snappedf(g.randf_range(0.0, 0.12), 0.04))
	match kind:
		"oak":
			_wood(p, root, "tr_oak")
			for i in LIMBS.size():
				var q: Array = LIMBS[i]
				_leaves(root, leaf.darkened(0.04 * (i % 3)), Vector3(sin(q[0]) * q[1], q[2] + 0.35, cos(q[0]) * q[1]), 1.55 - 0.10 * (i % 3), i)
		"slim":
			_wood(p, root, "tr_slim", {15: Color(0.88, 0.86, 0.80)})
			for i in TWIGS.size():
				var q: Array = TWIGS[i]
				_leaves(root, leaf.lightened(0.05 * (i % 3)), Vector3(sin(q[0]) * 0.85, q[1] + 0.65, cos(q[0]) * 0.85), 0.74 - 0.04 * i, i)
			_leaves(root, leaf.lightened(0.08), Vector3(0.05, 5.45, 0.02), 0.62, 3)
		"cypress":
			_wood(p, root, "tr_cypress", {6: p.paint[6].darkened(0.16)})
		"palm":
			_wood(p, root, "tr_palmtrunk")
			var top := Toon.add(root, Toon.model("tr_fronds"), leaf, Vector3(1.95, 5.22, 0))
			top.material_override = Toon.mat_double_sway(Color(0.40, 0.58, 0.24).lerp(leaf, 0.35), 0.035, -3.0)
	var c := CylinderShape3D.new()
	c.radius = t[1] * s
	c.height = t[2] * s
	var cs := CollisionShape3D.new()
	cs.shape = c
	cs.position = at + Vector3(0, t[2] * s * 0.5, 0)
	p.root.add_child(cs)
	# There'll be ferns, in the shade of it.
	var body: Node = p.isl.body
	var trees: Array = body.get_meta("trees", [])
	trees.append(at)
	body.set_meta("trees", trees)


func _wood(p: Plot, root: Node3D, model: String, over := {}) -> void:
	Beasts._scenery(root, "isle", DressScript.BASE, model, Vector3.ZERO, 0.0, 1.0, p.paint.merged({4: Color(0.40, 0.29, 0.21)}, true).merged(over, true))


func _leaves(root: Node3D, c: Color, at: Vector3, s: float, i: int) -> void:
	var mi := Toon.add(root, Toon.model("tr_leafy"), c, at, Vector3(0, i * 73.0, 0), Vector3.ONE * s)
	mi.material_override = Toon.mat_sway(c, 0.02, -4.0, 8)


func _smoke(p: Plot, at: Vector3) -> void:
	var f := CPUParticles3D.new()
	f.amount = 10
	f.lifetime = 4.0
	f.preprocess = 4.0
	f.direction = Vector3(0.3, 1, 0)
	f.spread = 10.0
	f.gravity = Vector3(0.35, 0.25, 0.1)
	f.initial_velocity_min = 0.5
	f.initial_velocity_max = 0.9
	f.scale_amount_min = 0.6
	f.scale_amount_max = 1.4
	f.mesh = Toon.smoke(Color(0.90, 0.90, 0.90, 0.60), 1.25)
	f.position = at
	f.visibility_range_end = 140.0
	p.root.add_child(f)


# ---------------------------------------------------------------- after dark

func _process(delta: float) -> void:
	tick -= delta
	if pool.is_empty() or main.cam_rig == null:
		return
	if tick <= 0.0:
		tick = 0.4
		var from: Vector3 = main.cam_rig.global_position
		var lit: bool = main.night > 0.15 and not main.in_cave
		var near: Array = lamps.filter(func(q): return q.distance_squared_to(from) < 1600.0) if lit else []
		near.sort_custom(func(a, b): return a.distance_squared_to(from) < b.distance_squared_to(from))
		var most := pool.size() if int(main.settings.get("gfx", 1.0)) > 0 else 2
		for i in pool.size():
			pool[i].visible = i < mini(near.size(), most)
			if i < near.size():
				pool[i].global_position = near[i]
	for i in pool.size():
		if pool[i].visible:
			pool[i].light_energy = main.night * (2.3 + 0.16 * sin(main.time * 7.0 + i * 2.1) + 0.06 * sin(main.time * 17.0 + i))
