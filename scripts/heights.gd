extends Node3D
## What's up there. A cairn on the top of every isle, wanting one more stone; chests on the reefs
## and headlands nobody goes to; and the things that make the wild parts look lived in, or died on.

const Toon = preload("res://scripts/toon.gd")
const Land = preload("res://scripts/land.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")

# isle: what the top of it's called, and what there is to say about it
const TOPS := {
	"home": ["Lamp Hill", "You can see your own front door. It's open."],
	"breezy": ["The Downs", "Nothing up here but wind. There's plenty of that."],
	"stone": ["The Lid", "Right on top of the cave. Something underneath knocks."],
	"ruin": ["The Third Step", "Whatever stood here, it liked being looked up at."],
	"gull": ["Chalk Table", "The gulls would like it back."],
	"windspire": ["The Short Needle", "The others don't look any shorter from here."],
	"lenswick": ["Rimside", "You look at the lagoon. The lagoon looks at you."],
	"ring": ["The Cheap Seats", "Best view in the house. Worst company."],
	"plot": ["Nobody's Hill", "It's yours, if you've got the deed."],
	"hookspire": ["Far Mesa", "You could spit on a pirate from here. People have."],
	"fort": ["Powder Head", "They can't aim this high. Probably."],
	"reach": ["First Wreck", "You can count eleven masts. Don't."],
	"ember": ["Cinder Back", "Warm underfoot. That's the hill, not your boots."],
	"mire": ["High Ground", "Three metres. The mire's very proud of it."],
	"clinker": ["The Tip", "Everything Ma's ever thrown away. It's a nice view of it."],
	"rimehold": ["The Long Stair", "You can see every isle there is from here. You can see the cold, as well."],
	"skerry": ["The Barb", "The wolves have been sitting here. It's still warm."],
	"calving": ["Blue Table", "It creaks. It's thinking about leaving."],
	"mainland": ["The Tor", "Thirty-seven metres. You can see the whole of the Mainland from here. That's the trouble with it."],
	"islet_2": ["The Stub", "Room for one. Two, if you're friends."],
	"islet_3": ["Tide's End", "You walked here. Check you can walk back."],
}
# isle, where on it, what's in it, how much
const CHESTS := [
	["home", Vector2(-24.0, 25.0), "glass", 40], ["breezy", Vector2(-20.6, 9.4), "glass", 50], ["stone", Vector2(21.6, -11.4), "glass", 70],
	["ruin", Vector2(32.4, 7.6), "iron", 2], ["gull", Vector2(11.6, -25.6), "glass", 80], ["lenswick", Vector2(10.6, 37.0), "iron", 2],
	["plot", Vector2(-16.0, 22.6), "glass", 50], ["hookspire", Vector2(14.6, 30.5), "glass", 110], ["fort", Vector2(-12.6, -24.4), "iron", 3],
	["reach", Vector2(66.8, -14.0), "glass", 140], ["ember", Vector2(16.4, -25.4), "iron", 3], ["mire", Vector2(-48.0, -28.0), "iron", 3],
	["rimehold", Vector2(-31.6, -29.4), "glass", 120], ["skerry", Vector2(7.0, -28.4), "iron", 3], ["islet_0", Vector2(-17.6, -2.4), "glass", 40],
	["islet_4", Vector2(-20.8, 9.0), "glass", 60],
]
const GLASSES := {2: Color(0.70, 0.44, 0.30), 8: Color(0.86, 0.66, 0.30), 9: Color(0.62, 0.90, 1.0)}
const LEGS := 6                # cairns before the hills get easier
const GRIP := 12               # and before you stop minding the drop

var main: Node
var done: Array = []           # isles whose cairn has your stone on it
var cairns := {}
var spin: Array = []


func build() -> void:
	var dice: int = main.rng.state
	for isl in main.islands:
		var land: Dictionary = isl.get("land", {})
		if land.is_empty() or not isl.has("body"):
			continue
		if TOPS.has(land.key):
			_cairn(isl)
		_dress(isl)
	for q in CHESTS:
		var isl := _isle(q[0])
		if not isl.is_empty():
			main._chest(_on(isl, q[1]), "land_" + q[0], q[2], q[3])
	main.rng.state = dice


func _isle(key: String) -> Dictionary:
	for isl in main.islands:
		if isl.get("land", {}).get("key", "") == key:
			return isl
	return {}


func _on(isl: Dictionary, at: Vector2) -> Vector3:
	return isl.pos + Vector3(at.x, maxf(Land.y_at(isl.land, at.x, at.y), 0.2), at.y)


# ---------------------------------------------------------------- the cairns

func _cairn(isl: Dictionary) -> void:
	var key: String = isl.land.key
	var at := _on(isl, Vector2(isl.land.look[0], isl.land.look[1]))
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var g := RandomNumberGenerator.new()
	g.seed = hash(key)
	n.rotation.y = g.randf() * TAU
	var tint: Color = isl.body.get_meta("ground", {}).get("rock", Color(0.55, 0.53, 0.50))
	tint = tint.lightened(0.12)
	var y := 0.0
	for q in [["rock_a", 0.86, 0.46], ["rock_c", 0.68, 0.40], ["rock_b", 0.55, 0.34], ["rock_d", 0.40, 0.28], ["rock_a", 0.28, 0.20]]:
		Toon.add(n, Toon.model(q[0]), tint.darkened(g.randf() * 0.14), Vector3(g.randf_range(-0.06, 0.06), y + q[2] * 0.34, g.randf_range(-0.06, 0.06)), Vector3(g.randf_range(-5, 5), g.randf() * 360.0, g.randf_range(-5, 5)), Vector3(q[1], q[2], q[1])).material_override = Toon.mat(tint.darkened(g.randf() * 0.14))
		y += q[2] * 1.02
	main._collider(isl.body, at - isl.pos + Vector3(0, 0.8, 0), main._cyl_shape(0.55, 1.6))
	# Yours, and a ribbon, so it can be seen from the boat.
	var mine := Node3D.new()
	n.add_child(mine)
	Toon.add(mine, Toon.model("rock_c"), Color(0.92, 0.88, 0.78), Vector3(0, y + 0.06, 0), Vector3(0, 40, 0), Vector3(0.20, 0.17, 0.20))
	Toon.add(mine, Toon.cyl(0.035, 0.05, 2.3, 6), Color(0.45, 0.31, 0.20), Vector3(0.10, 1.9, 0.10), Vector3(4, 0, -6))
	Toon.flag(mine, Vector2(1.1, 0.34), [Color(0.86, 0.28, 0.22), Color(0.95, 0.74, 0.28), Color(0.22, 0.52, 0.60)][absi(hash(key)) % 3], Vector3(0.22, 2.85, 0.02), 0.0)
	mine.visible = done.has(key)
	cairns[key] = mine
	main.add_interactable(at, 2.2, "E  Put a stone on the pile", add_stone.bind(key), func(): return not done.has(key) and not main.player.in_boat)


func add_stone(key: String) -> void:
	if done.has(key):
		return
	done.append(key)
	cairns[key].visible = true
	var isl := _isle(key)
	var at: Vector3 = _on(isl, Vector2(isl.land.look[0], isl.land.look[1]))
	main.play_sfx("clang")
	main.play_sfx("chime")
	main.spawn_burst(at + Vector3.UP * 2.0, Color(1.0, 0.92, 0.6), 16, 0.12)
	main.glass += 15
	main.hud.show_card(TOPS[key][0], TOPS[key][1], "%d m up      Cairns  %d of %d" % [int(round(at.y)), done.size(), TOPS.size()])
	# You can see a long way from the top of things.
	var seen: Array = []
	for other in main.islands:
		var n: String = other.name
		if n == "" or n == isl.name or main.visited.has(n) or main.rumours.has(n) or main.IsleLore.KNOWN.has(n):
			continue
		if other.pos.distance_to(isl.pos) < 90.0 + at.y * 11.0:
			main.rumours.append(n)
			main.hud.mark_fresh(n)
			seen.append(n)
	if not seen.is_empty():
		main.hud.toast("From up here you can see %s. Marked on your chart." % ", ".join(seen), "quest", 6.0)
	if done.size() == LEGS:
		main.hud.toast("Hill legs! You run a bit faster from now on.", "quest", 7.0)
	elif done.size() == GRIP:
		main.hud.toast("You've stopped minding the drop. You go up a rope half as fast again.", "quest", 7.0)
		main.might.earn(4, "a dozen cairns")
	elif done.size() == TOPS.size():
		main.glass += 250
		main.might.earn(6, "every top there is")
		main.hud.toast("Every cairn on every isle has your stone on it. +250 doubloons, and a sail dye with Pell: Skyline.", "quest", 9.0)
	main.save_game()


func legs() -> float:
	return (1.08 if done.size() >= LEGS else 1.0) * main.works.legs()


func grip() -> float:
	## How fast you go up a rope, against how fast you did.
	return (1.5 if done.size() >= GRIP else 1.0) * main.works.grip()


# ---------------------------------------------------------------- the wild parts

func _put(isl: Dictionary, model: String, at: Vector2, yaw: float, s: float, over := {}, sink := 0.08, solid := 0.0, high := 2.0) -> Node3D:
	var p: Vector3 = _on(isl, at) - isl.pos - Vector3(0, sink * s, 0)
	var mi := Beasts._scenery(isl.body, "isle", DressScript.BASE, model, p, yaw, s, over)
	if solid > 0.0:
		main._collider(isl.body, p + Vector3(0, high * 0.5, 0), main._cyl_shape(solid, high))
	return mi


func _mast(isl: Dictionary, at: Vector2, h: float, yaw: float, lean: float) -> void:
	## All that's left showing of somebody's ship.
	var n := Node3D.new()
	n.position = _on(isl, at) - isl.pos - Vector3(0, 1.0, 0)
	n.rotation = Vector3(lean * 0.6, yaw, lean)
	isl.body.add_child(n)
	n.set_meta("fixed", true)
	var wood := Color(0.40, 0.32, 0.25)
	Toon.add(n, Toon.cyl(0.13, 0.26, h, 9), wood, Vector3(0, h * 0.5, 0)).material_override = Toon.mat_surface(wood, 4)
	Toon.add(n, Toon.cyl(0.08, 0.10, h * 0.62, 7), wood.darkened(0.12), Vector3(0.3, h * 0.72, 0.12), Vector3(0, 0, 84))
	if h > 7.5:
		Toon.add(n, Toon.model("crows_nest"), wood.lightened(0.06), Vector3(0, h * 0.84, 0), Vector3.ZERO, Vector3.ONE * 1.25)
	var rag: Color = [Color(0.72, 0.24, 0.20), Color(0.78, 0.74, 0.64), Color(0.34, 0.40, 0.46)][absi(hash(at)) % 3]
	var sail := Toon.flag(n, Vector2(h * 0.30, h * 0.26), rag, Vector3(0.12, h * 0.56, 0.1), 0.0)
	sail.set_meta("loose", true)
	main._collider(isl.body, n.position + Vector3(0, 2.0, 0), main._cyl_shape(0.35, 4.0))


func _dress(isl: Dictionary) -> void:
	var b: StaticBody3D = isl.body
	var g := RandomNumberGenerator.new()
	g.seed = hash(isl.land.key) + 5
	match isl.land.key:
		"home":
			_put(isl, "lw_telescope", Vector2(-18.4, -27.2), 0.5, 1.0, GLASSES, 0.0, 0.3)
			_put(isl, "drift_log", Vector2(-24.6, 21.0), 1.2, 1.6, {3: Color(0.74, 0.66, 0.56)})
		"breezy":
			var i := 0
			for q in [Vector2(-0.6, -21.5), Vector2(8.4, -24.0), Vector2(3.4, -31.4), Vector2(-19.0, 7.0), Vector2(7.6, -17.0)]:
				main.dressing._pinwheel(b, _on(isl, q) - isl.pos - Vector3(0, 0.05, 0), 1.0 + 0.15 * (i % 3), i)
				i += 1
		"stone":
			for q in [[Vector2(-13.6, -13.6), 1.25], [Vector2(-16.4, -15.4), 1.0], [Vector2(20.6, -4.0), 1.2], [Vector2(21.8, -8.4), 0.95], [Vector2(-10.4, 20.4), 1.35]]:
				_put(isl, "menhir", q[0], atan2(q[0].x, q[0].y), q[1], {0: Color(0.52, 0.53, 0.56)}, 0.05, 0.42, 2.6)
		"ruin":
			for q in [Vector2(-3.6, -15.6), Vector2(3.6, -15.6), Vector2(-4.2, -20.6), Vector2(4.2, -20.6)]:
				_put(isl, "menhir", q, atan2(q.x, 0.0) * 0.5, 0.95, {5: Color(0.95, 0.80, 0.42, 1.5)}, 0.05, 0.36, 2.2)
			var k := 0
			for a in [200.0, 235.0, 270.0, 305.0, 340.0]:
				var at := Vector2(cos(deg_to_rad(a)) * 6.4, -34.6 + sin(deg_to_rad(a)) * 5.4)
				main._pillar(b, _on(isl, at) - isl.pos - Vector3(0, 0.1, 0), [4.6, 2.2, 4.6, 4.6, 2.8][k], k in [1, 4])
				k += 1
			_put(isl, "statue_hand", Vector2(30.6, 8.8), 2.1, 1.3, {}, 0.3, 0.45, 2.6)
		"gull":
			for q in [Vector2(-24.4, -8.6), Vector2(-35.0, -6.8), Vector2(-33.6, -14.8), Vector2(-20.4, -10.6), Vector2(10.0, -28.4), Vector2(-28.0, -1.8)]:
				_put(isl, "gull_nest", q, g.randf() * TAU, 1.35, {}, 0.0)
		"windspire":
			for q in [[Vector2(-15.6, -12.6), 1.4], [Vector2(13.6, -8.0), 1.2]]:
				_put(isl, "wind_pine", q[0], g.randf() * TAU, q[1], {6: Color(0.47, 0.37, 0.60)}, 0.05, 0.22)
			_put(isl, "sky_rock", Vector2(11.0, -5.4), 1.0, 1.6, {6: Color(0.47, 0.37, 0.60)}, 0.3, 0.7, 1.4)
		"lenswick":
			_put(isl, "lw_shard", Vector2(36.4, 28.6), 2.4, 1.3, {9: Color(0.62, 0.90, 1.0), 8: Color(0.86, 0.66, 0.30)}, 0.1, 1.2, 2.0)
			_put(isl, "lw_telescope", Vector2(33.6, 11.4), 3.6, 1.1, GLASSES, 0.0, 0.3)
		"ring":
			for q in [Vector2(-20.4, -9.0), Vector2(20.4, -9.0)]:
				_put(isl, "totem", q, atan2(-q.x, -q.y) + PI, 1.5, {}, 0.05, 0.55, 3.0)
		"plot":
			_put(isl, "wind_pine", Vector2(27.0, -19.6), 0.8, 1.5, {}, 0.05, 0.24)
			_put(isl, "drift_log", Vector2(-17.6, 26.0), 0.4, 1.3, {3: Color(0.74, 0.66, 0.56)})
		"hookspire":
			_put(isl, "crows_nest", Vector2(29.4, 7.4), 0.0, 1.5, {}, 0.0)
			for q in [Vector2(22.4, 0.6), Vector2(8.0, 23.6)]:
				_put(isl, "rope_coil", q, g.randf() * TAU, 1.2, {}, 0.0)
		"fort":
			for q in [[Vector2(31.0, -21.0), -0.9], [Vector2(27.6, -26.4), -2.2]]:
				var p: Vector3 = _on(isl, q[0]) - isl.pos
				Toon.add(b, Toon.model("gun_carriage"), Color(0.46, 0.31, 0.19), p + Vector3(0, 0.02, 0), Vector3(0, rad_to_deg(q[1]), 0))
				Toon.add(b, Toon.model("naval_gun"), Color(0.24, 0.24, 0.28), p + Vector3(0, 0.62, 0), Vector3(0, rad_to_deg(q[1]), 0))
				main._collider(b, p + Vector3(0, 0.5, 0), main._cyl_shape(0.8, 1.0))
			_put(isl, "shot_stack", Vector2(24.6, -21.6), 0.6, 1.05, {}, 0.0, 0.8, 0.9)
		"reach":
			for q in [[Vector2(43.0, 6.4), 9.0, 0.5, 0.20], [Vector2(57.4, -4.0), 7.0, 2.4, -0.26], [Vector2(-41.0, 20.0), 8.0, 4.0, 0.16], [Vector2(-8.4, -26.0), 10.0, 1.2, -0.13], [Vector2(35.6, 0.4), 6.0, 3.2, 0.30], [Vector2(30.4, 4.6), 8.0, 5.0, -0.34]]:
				_mast(isl, q[0], q[1], q[2], q[3])
			for q in [[Vector2(40.4, 8.0), 0.9, 1.0], [Vector2(-24.0, 12.6), 2.6, 0.8]]:
				_put(isl, "storm_wreck", q[0], q[1], q[2], {3: Color(0.42, 0.34, 0.27), 4: Color(0.27, 0.21, 0.18)}, 0.5, 1.6, 2.4)
			for q in [Vector2(38.6, 1.2), Vector2(-25.4, 7.4), Vector2(54.0, 1.6), Vector2(-5.0, -20.0)]:
				_put(isl, "wreck_plank", q, g.randf() * TAU, 1.6, {}, 0.0)
		"ember":
			for q in [[Vector2(-29.4, -8.6), 1.5], [Vector2(-24.4, 18.6), 1.7], [Vector2(-8.8, 30.6), 1.4], [Vector2(15.0, -23.0), 1.6], [Vector2(-16.0, -28.4), 1.8]]:
				_put(isl, "basalt_columns", q[0], g.randf() * TAU, q[1], {}, 0.3, 0.8 * q[1], 1.4 * q[1])
			for q in [Vector2(-22.0, -5.0), Vector2(-17.6, 14.0), Vector2(-5.6, 24.4), Vector2(12.6, -19.4)]:
				_put(isl, "obsidian", q, g.randf() * TAU, 1.4, {}, 0.05, 0.4, 1.2)
		"mire":
			for q in Land.grown(isl.land, Land.TREE):
				if g.randf() < 0.45:
					main.lanternmire._mangrove(q[0] - Vector3(0, 0.3, 0), q[2] * 0.42, q[1])
				else:
					Beasts.mire(b, "shroom_tall", q[0] - Vector3(0, 0.05, 0), q[1], q[2] * 0.48)
					main._collider(b, q[0] + Vector3(0, q[2] * 0.4, 0), main._cyl_shape(0.07 * q[2], q[2] * 0.8))
			for q in Land.grown(isl.land, Land.FLOWER):
				if g.randf() < 0.6:
					Beasts.mire(b, "shroom_cluster", q[0], q[1], q[2] * g.randf_range(0.6, 1.2), {2: Color(0.26, 0.42, 0.62), 4: Color(0.45, 0.75, 1.0, 1.7)} if g.randf() < 0.35 else {})
		"clinker":
			for q in [[Vector2(-7.6, 20.6), 1.3], [Vector2(-9.6, 16.0), 1.0], [Vector2(-17.0, -6.0), 1.2]]:
				_put(isl, "basalt_columns", q[0], g.randf() * TAU, q[1], {}, 0.25, 0.8 * q[1], 1.3 * q[1])
		"rimehold", "skerry":
			for q in Land.grown(isl.land, Land.TREE):
				Beasts.frost(b, "snow_pine", q[0] - Vector3(0, 0.08, 0), q[1], q[2] * 0.40)
				main._collider(b, q[0] + Vector3(0, 1.2, 0), main._cyl_shape(0.26, 2.6))
			for q in Land.grown(isl.land, Land.FLOWER).slice(0, 7):
				Beasts.frost(b, "ice_spikes", q[0], q[1], q[2] * g.randf_range(0.7, 1.4))
		"calving":
			for q in Land.grown(isl.land, Land.FLOWER) + Land.grown(isl.land, Land.TUFT).slice(0, 5):
				Beasts.frost(b, "ice_spikes", q[0], q[1], g.randf_range(0.8, 1.7))


func pack() -> Dictionary:
	return {"done": done}


func unpack(d: Dictionary) -> void:
	done = Array(d.get("done", [])).filter(func(k): return TOPS.has(k))
	for key in cairns:
		cairns[key].visible = done.has(key)
