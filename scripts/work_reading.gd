extends "res://scripts/work.gd"
## The Reading Room. The Redsails wrote everything down, including where they saw things and who'd
## walked past them. Once a day the Professor looks up one that was you.

const LINES := {
	"chest": ["\"'One chest, wooden, locked. Did not open it. No form for opening it.' That's their whole report. It's still there.\"", "\"They counted it in. They never counted it out. A chest, and I'll put a cross where.\""],
	"page": ["\"'Found: a sheet of paper, covered in writing. Not ours. Put it back.' Put it BACK! It's a page of the daybook!\"", "\"A page of the Windsmiths' own diary, filed under 'litter'. I've had to have a biscuit.\""],
	"washing": ["\"'Item: washing, one piece, in a high wind.' They've drawn it. It's a good drawing.\"", "\"Somebody's washing's been up there since the spring. There's a clerk who looked at it every day for a month.\""],
	"cairn": ["\"'Hill, one. Went up it. Came down it. Pile of stones on top.' You want to put one on that pile. It does people good.\"", "\"There's a hill you haven't been up. They sent a man up it with a flag. He liked it so much he resigned.\""],
	"bench": ["\"'Bench. Sat on it. Was told off.' That's the best view on the isles, and he had eleven minutes of it.\"", "\"There's a bench you haven't sat on. I've sat on it. That's all I'm going to say.\""],
	"camp": ["\"There's a camp of theirs round the back that you haven't called on. It's all in here. It's mostly complaints about the food.\"", "\"'Morale: poor. Tent: poor. Soup: see morale.' It's a camp, and they'd thank you.\""],
}

var pin := {}


func build() -> void:
	piece("wk_globe", Vector3.ZERO, 0.0, 1.0, {9: Color(0.24, 0.50, 0.58), 13: Color(0.84, 0.74, 0.50)})
	piece("ls_shelf", Vector3(0.0, 0, 1.75), 0.0, 1.0, {})
	round_(0.78, 1.8, Vector3(-0.95, 0.9, 0.1))
	solid(Vector3(1.7, 0.85, 0.95), Vector3(0.95, 0.42, 0))
	solid(Vector3(2.4, 2.3, 0.5), Vector3(0, 1.15, 1.75))
	# A cloth over the top, in case of weather.
	for s in [-1.0, 1.0]:
		for z in [-0.9, 2.15]:
			Toon.add(self, Toon.cyl(0.045, 0.06, 2.9, 7), DARK, Vector3(2.0 * s, 1.45, z))
			round_(0.09, 2.9, Vector3(2.0 * s, 1.45, z))
	var cloth := Toon.add(self, Toon.box(Vector3(4.3, 0.05, 3.4)), Color(0.86, 0.80, 0.64), Vector3(0, 2.92, 0.62), Vector3(-4, 0, 0))
	cloth.material_override = Toon.mat_cloth(Color(0.86, 0.80, 0.64), Color(0, 0, 0, 0), Color(0, 0, 0, 0), 5.0)
	who("quill", "stir", Vector3(1.0, 0, 0.78), 0.0)
	glow(Vector3(1.5, 1.3, 0.1), Color(1.0, 0.86, 0.56), 5.0, 0.8)
	spot(Vector3(0.6, 0.6, -1.2), 2.0, "E  What have I walked past?", _ask)
	var kept: Variant = works.note(id).get("pin")
	if typeof(kept) == TYPE_ARRAY and kept.size() == 5:
		pin = {"at": Vector3(float(kept[0]), float(kept[1]), float(kept[2])), "what": str(kept[3]), "isle": str(kept[4])}


func missed() -> Array:
	## Everything there is, less everything you've had. [what, where, which isle]
	var out: Array = []
	for ch in get_tree().get_nodes_in_group("chests"):
		if ch.get("opened") != true and ch.is_visible_in_tree():
			out.append(["chest", ch.global_position])
	for g in [["pages", "page"], ["washing", "washing"]]:
		for n in get_tree().get_nodes_in_group(g[0]):
			out.append([g[1], n.global_position])
	for key in main.heights.cairns:
		if not main.heights.done.has(key):
			out.append(["cairn", main.heights.cairns[key].global_position])
	for q in main.benches.seats:
		if not main.benches.sat.has(q.id):
			out.append(["bench", q.at])
	for k in main.camps.sites:
		if not main.camps.mine.has(k):
			out.append(["camp", main.camps.sites[k].at])
	var known: Array = []
	for q in out:
		var at: Vector3 = q[1]
		if absf(at.x) > 420.0 or absf(at.z) > 420.0 or at.y > 90.0 or at.y < -3.0:
			continue
		for isl in main.islands:
			if isl.name != "" and main.visited.has(isl.name) and Vector2(at.x - isl.pos.x, at.z - isl.pos.z).length() < Land.reach(isl, at) + 14.0:
				known.append([q[0], at, isl.name])
				break
	return known


func _ask() -> void:
	if not pin.is_empty() and _still():
		main.open_dialog("The Professor", ["\"You haven't been and got the last one yet! %s. I put a RING round it, on your chart.\"" % pin.isle])
		return
	if works.used(id):
		main.open_dialog("The Professor", ["\"One a day. It isn't you, it's the handwriting. I have to go and look at something green afterwards.\""])
		return
	var all := missed()
	if all.is_empty():
		main.open_dialog("The Professor", ["\"I've been through the lot. There's nothing on any isle you've set foot on that you haven't already picked up, sat on or stood on.\"", "\"I'm going to put the kettle on. I may be some time.\""])
		return
	works.use(id)
	# Whichever's nearest home first, more or less, and not always the same sort of thing.
	var kinds := {}
	for q in all:
		kinds[q[0]] = kinds.get(q[0], []) + [q]
	var order: Array = kinds.keys()
	var kind: String = order[main.day_count % order.size()]
	var some: Array = kinds[kind]
	some.sort_custom(func(a, b): return a[1].distance_to(global_position) < b[1].distance_to(global_position))
	var pick: Array = some[randi() % mini(some.size(), 3)]
	set_pin(pick)
	main.open_dialog("The Professor", [LINES[kind][main.day_count % 2], "\"%s. There. I've put a ring round it on your chart.\"" % pick[2]])
	main.save_game()


func set_pin(pick: Array) -> void:
	pin = {"at": pick[1], "what": pick[0], "isle": pick[2]}
	works.note(id)["pin"] = [pick[1].x, pick[1].y, pick[1].z, pick[0], pick[2]]


func _still() -> bool:
	return missed().any(func(q): return q[0] == pin.what and q[1].distance_to(pin.at) < 3.0)


func idle(_delta: float) -> void:
	pass


func check() -> void:
	## Had it? Then it wasn't walked past.
	if pin.is_empty() or main.player.global_position.distance_to(pin.at) > 14.0 or _still():
		return
	pin = {}
	works.note(id).erase("pin")
	main.glass += 25
	main.play_sfx("chime")
	main.hud.toast("That's the one the Professor found. He pays for being right.  +25 doubloons", "quest", 5.0)
