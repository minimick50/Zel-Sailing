extends Node3D
## The Plot: one empty isle, south-east of home, with a notice on it. Buy the deed and
## there's a table with plans; everything on the plans can be built, and everything built
## is some use. What you've beaten goes up on the wall.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Gear = preload("res://scripts/gear.gd")
const DressScript = preload("res://scripts/dress.gd")
const FX = preload("res://scripts/fx.gd")

const POS := Vector3(92, 0, 68)
const R := 16.0
const Y := 1.85
const DEED := 150
# id, name, where, which way it faces, doubloons, planks, storm iron, what it's for, what you say when it's up
const PLANS := [
	{"id": "cottage", "name": "A Cottage", "at": Vector2(0, -8.6), "yaw": 0.0, "coin": 200, "plank": 12, "iron": 0, "what": "Somewhere to sleep: you wake with four more health, for a good while. There's a wardrobe, too.", "say": "It has a door. You can close it. Nobody else in these isles can say that about their weather."},
	{"id": "garden", "name": "A Kitchen Garden", "at": Vector2(-9.0, 4.6), "yaw": 1.1, "coin": 120, "plank": 6, "iron": 0, "what": "Three things for the pot, every morning.", "say": "You don't remember planting the crab claws."},
	{"id": "jetty", "name": "A Jetty", "at": Vector2(17.5, 0), "yaw": 0.0, "coin": 100, "plank": 8, "iron": 0, "what": "Five planks wash up against it every morning.", "say": "Things turn up at a jetty. It's what they're for."},
	{"id": "smoke", "name": "A Smokehouse", "at": Vector2(-9.2, -4.4), "yaw": 0.95, "coin": 180, "plank": 10, "iron": 0, "what": "Every meal does you good for half as long again.", "say": "It smells of breakfast from half a mile out."},
	{"id": "store", "name": "A Storehouse", "at": Vector2(9.4, -4.6), "yaw": -1.0, "coin": 250, "plank": 14, "iron": 0, "what": "Carry five meals, ten more planks and five more bombs.", "say": "It used to be somebody's boat. Now it's upside down, and so are they, probably."},
	{"id": "bench", "name": "A Melting Bench", "at": Vector2(9.0, 4.6), "yaw": -2.1, "coin": 300, "plank": 10, "iron": 3, "what": "Once a day, melt a hundred doubloons and two planks down into two storm iron.", "say": "Ma Clinker's old one. She threw it in for nothing. She threw it quite hard."},
	{"id": "wall", "name": "A Trophy Wall", "at": Vector2(-3.6, 9.6), "yaw": PI, "coin": 150, "plank": 12, "iron": 0, "what": "Something from every great foe you've beaten, up where you can see it. You hit one part in a hundred harder for each.", "say": "Room for all of them. That's either confidence or it's a threat."},
	{"id": "vane", "name": "A Weathercock", "at": Vector2(5.4, 9.4), "yaw": 0.0, "coin": 220, "plank": 6, "iron": 4, "what": "Point it, and the wind does as it's told for ten minutes.", "say": "Windsmiths' work. It squeaks, and somewhere a long way off, something sighs and turns round."},
]
const TROPHIES := {
	"mother": ["beast", "toad_crown", 0.62], "ironshell": ["beast", "shellback", 0.30], "barnacle": ["beast", "barnacle_plate", 0.52], "phantom": ["ghost", "ghost_figure", 0.42], "redmane": ["gear", "hat_tricorn", 1.15],
	"hawk": ["beast", "divebird", 0.62], "gulper": ["beast", "gulper", 0.42], "coil": ["beast", "tidecoil_head", 0.24], "shipback": ["isle", "anchor_iron", 0.42], "jarl": ["gear", "jarl_axe", 0.40],
	"sexton": ["isle", "chapel_bell", 0.40], "foreman": ["gear", "hat_bowler", 1.15], "laird": ["beast", "laird", 0.34], "undermanager": ["beast", "undermanager", 0.36], "loft": ["gear", "hat_flyer", 1.15], "mothilda": ["beast", "mothilda", 0.34], "many": ["beast", "kr_arm", 0.20], "king": ["beast", "storm_crown", 0.62], "adjudicator": ["beast", "adjudicator", 0.17], "crake": ["gear", "hat_bicorne", 1.15],
}
const REST := 480.0

var main: Node
var body: StaticBody3D
var owned := false
var built: Array = []
var picked := -1                # the last morning the garden was seen to
var landed := -1                # and the jetty
var melted := -1                # and the bench
var rested := 0.0
var notice: Node3D
var table: Node3D
var sites := {}
var hung := {}                  # trophies up: id: node
var arrow: Node3D
var look_t := 0.0


func build() -> void:
	body = main._island(POS, R, false, "The Plot")
	notice = Node3D.new()
	notice.position = Vector3(1.6, Y, 5.4)
	notice.rotation.y = 0.2
	notice.set_meta("loose", true)
	body.add_child(notice)
	for x in [-0.7, 0.7]:
		Toon.add(notice, Toon.cyl(0.07, 0.09, 2.3, 7), Color(0.40, 0.29, 0.20), Vector3(x, 1.0, 0))
	Toon.add(notice, Toon.box(Vector3(1.9, 1.05, 0.09)), Color(0.92, 0.86, 0.70), Vector3(0, 1.65, 0.05), Vector3(0, 0, -2.5))
	var says := Label3D.new()
	says.visibility_range_end = 90.0
	says.text = "FOR SALE\nONE ISLE"
	says.font = preload("res://fonts/PirataOne-Regular.ttf")
	says.font_size = 110
	says.pixel_size = 0.0036
	says.modulate = Color(0.55, 0.14, 0.10)
	says.outline_size = 0
	says.position = Vector3(0, 1.65, 0.11)
	says.rotation_degrees.z = -2.5
	notice.add_child(says)
	main.add_interactable(POS + Vector3(1.6, Y + 0.5, 5.6), 2.6, "E  Read the notice", _read, func(): return not owned)
	table = Node3D.new()
	table.position = Vector3(0, Y, 0.4)
	table.set_meta("loose", true)
	body.add_child(table)
	Beasts._scenery(table, "plot", DressScript.BASE, "dg_bench", Vector3.ZERO, 0.0, 0.9, {})
	Toon.add(table, Toon.box(Vector3(1.1, 0.02, 0.7)), Color(0.94, 0.90, 0.78), Vector3(0.05, 0.92, 0.0), Vector3(0, 6, 0))
	table.visible = owned
	main.add_interactable(POS + Vector3(0, Y + 0.5, 0.4), 2.2, "E  Look at the plans", plans, func(): return owned)
	for p in [Vector3(13.2, 0.7, -8.4), Vector3(-14.6, 0.7, -0.6), Vector3(-5.2, 0.7, -14.6), Vector3(4.6, 0.7, 14.2), Vector3(-11.6, 0.7, 9.6)]:
		main._palm(body, p, main.rng.randf_range(4.5, 6.2))
	for pl in PLANS:
		_site(pl)
	_dress()


static func plan(id: String) -> Dictionary:
	for p in PLANS:
		if p.id == id:
			return p
	return {}


func has(id: String) -> bool:
	return built.has(id)


# ---------------------------------------------------------------- buying and building

func _read() -> void:
	main.open_dialog("", ["PLOT FOR SALE. One isle, unfurnished. Sea views, all sides. One careful owner, since eaten.", "Enquire within. (There is no within. That's the attraction.)"],
		["Buy the deed  (%d doubloons)" % DEED, "Think about it"], func(c: int):
			if c != 0:
				return
			if main.glass < DEED:
				main.hud.show_message("You're %d doubloons short of being a landowner." % (DEED - main.glass), 2.5)
				return
			main.glass -= DEED
			owned = true
			main.play_sfx("win")
			main.hud.show_card("The Plot", "It's yours. All of it. Even the crabs.")
			_dress()
			main.save_game())


func plans() -> void:
	_counter(["A table, some string, and the plans. %d of %d built." % [built.size(), PLANS.size()]])


func _cost(p: Dictionary) -> String:
	return "%d planks%s" % [p.plank, "" if int(p.iron) == 0 else ", %d iron" % p.iron]


func _counter(pages: Array) -> void:
	var left: Array = PLANS.filter(func(p): return not has(p.id))
	if left.is_empty():
		main.open_dialog("The Plans", ["That's everything. There's a note in the margin, in your own handwriting: \"Stop here. It's nice.\""])
		return
	var rows: Array = []
	for p in left:
		var short: Array = []
		if main.planks < p.plank:
			short.append("%d planks" % main.planks)
		if main.might.iron < p.iron:
			short.append("%d storm iron" % main.might.iron)
		rows.append({"text": p.name, "price": p.coin, "extra": _cost(p), "note": p.what + ("" if short.is_empty() else "  You've %s." % " and ".join(short)), "can": short.is_empty() and main.glass >= p.coin})
	rows.append("Roll them up")
	main.open_dialog("The Plans", pages, rows, func(c: int):
		if c < left.size():
			raise_(left[c].id))


func raise_(id: String) -> bool:
	var p := plan(id)
	if has(id):
		return false
	if main.glass < p.coin or main.planks < p.plank or main.might.iron < p.iron:
		_counter(["That wants %d doubloons, %s." % [p.coin, _cost(p)]])
		return false
	main.glass -= p.coin
	main.planks -= p.plank
	main.might.iron -= p.iron
	built.append(id)
	_put_up(p, true)
	main.meadow.again("plot")
	main.save_game()
	main.hud.show_card(p.name, p.say)
	return true


func _site(p: Dictionary) -> void:
	var n := Node3D.new()
	n.position = Vector3(p.at.x, Y, p.at.y)
	n.rotation.y = p.yaw
	n.set_meta("loose", true)
	body.add_child(n)
	sites[p.id] = {"node": n, "stakes": null, "plan": p}


func _dress() -> void:
	## Puts the isle in whatever state it should be in.
	notice.visible = not owned
	table.visible = owned
	for id in sites:
		var s: Dictionary = sites[id]
		if has(id):
			if not s.has("up"):
				_put_up(s.plan, false)
		elif owned and s.stakes == null and id != "jetty":
			_stake(s)


func _stake(s: Dictionary) -> void:
	var st := Node3D.new()
	s.node.add_child(st)
	s.stakes = st
	var w: float = {"cottage": 2.9, "store": 2.3, "wall": 3.3, "vane": 0.8}.get(s.plan.id, 2.0)
	var d: float = {"cottage": 2.3, "store": 1.9, "wall": 0.6, "vane": 0.8}.get(s.plan.id, 1.6)
	var c := [Vector3(-w, 0, -d), Vector3(w, 0, -d), Vector3(w, 0, d), Vector3(-w, 0, d)]
	for i in 4:
		Toon.add(st, Toon.cyl(0.035, 0.05, 0.7, 5), Color(0.52, 0.38, 0.25), c[i] + Vector3(0, 0.28, 0), Vector3(4 * sin(i * 3.0), 0, 5 * cos(i * 2.0)))
		var a: Vector3 = c[i] + Vector3(0, 0.5, 0)
		var b: Vector3 = c[(i + 1) % 4] + Vector3(0, 0.5, 0)
		var rope := Toon.add(st, Toon.cyl(0.014, 0.014, a.distance_to(b), 4), Color(0.88, 0.80, 0.60), (a + b) * 0.5)
		rope.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))


func _put_up(p: Dictionary, now: bool) -> void:
	var s: Dictionary = sites[p.id]
	s["up"] = true
	if s.stakes != null:
		s.stakes.queue_free()
		s.stakes = null
	var n: Node3D = s.node
	match p.id:
		"cottage": _cottage(n)
		"garden": _garden(n)
		"jetty": _jetty(n)
		"smoke": _smokehouse(n)
		"store": _store(n)
		"bench": _bench(n)
		"wall": _wall(n)
		"vane": _vane(n)
	if now:
		main.play_sfx("boom")
		main.shake_camera(0.3)
		main.spawn_burst(n.global_position + Vector3.UP * 0.6, Color(0.80, 0.72, 0.56), 40, 0.3)
		for i in 5:
			get_tree().create_timer(0.16 * i).timeout.connect(func(): main.play_sfx("clang" if i % 2 else "hit"))
		n.scale = Vector3(1, 0.05, 1)
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		main.crew.refresh()


func _solid(n: Node3D, p: Vector3, shape: Shape3D) -> void:
	var at := n.transform * p
	main._collider(body, at, shape, Vector3(0, rad_to_deg(n.rotation.y), 0))


func _spot(n: Node3D, p: Vector3, r: float, says: String, does: Callable) -> void:
	main.add_interactable(POS + n.transform * p, r, says, does)


func _scene(n: Node3D, model: String, p: Vector3, yaw := 0.0, s := 1.0, over := {}) -> MeshInstance3D:
	return Beasts._scenery(n, "plot", DressScript.BASE, model, p, yaw, s, over)


# ---------------------------------------------------------------- what each one is

func _cottage(n: Node3D) -> void:
	var trim := Color(0.94, 0.88, 0.72)
	var paint := Color(0.62, 0.22, 0.18)
	var foot := Color(0.55, 0.53, 0.50)
	Toon.add(n, Toon.box(Vector3(5.5, 0.55, 4.4)), foot, Vector3(0, 0.1, 0)).material_override = Toon.mat_surface(foot, 3)
	var h := Node3D.new()
	h.position.y = -0.16
	n.add_child(h)
	Toon.add(h, Toon.box(Vector3(4.8, 2.9, 3.8)), Color(0.2, 0.14, 0.1), Vector3(0, 1.95, 0))
	for q in [["cot_logs", Color(0.56, 0.40, 0.27), 4], ["cot_logends", Color(0.80, 0.63, 0.44), -1], ["cot_gable", Color(0.62, 0.46, 0.31), 4], ["cot_roofdeck", Color(0.34, 0.25, 0.18), -1], ["cot_slate_a", Color(0.46, 0.27, 0.22), -1], ["cot_slate_b", Color(0.56, 0.33, 0.26), -1], ["cot_trim", trim, -1], ["cot_chimney", Color(0.6, 0.57, 0.53), 3]]:
		Toon.part(h, q[0], q[1], Vector3.ZERO, q[2])
	for q in [["arch_door", paint], ["arch_straps", Color(0.2, 0.2, 0.22)], ["arch_frame", trim]]:
		Toon.add(h, Toon.model(q[0]), q[1], Vector3(0.0, 0.52, 2.14), Vector3.ZERO, Vector3(1.05, 1.12, 1.0))
	for wx in [-1.5, 1.6]:
		var pane := MeshInstance3D.new()
		pane.mesh = Toon.box(Vector3(0.9, 0.8, 0.06))
		pane.material_override = main.window_mat
		pane.position = Vector3(wx, 1.85, 2.12)
		h.add_child(pane)
		Toon.add(h, Toon.model("cot_winframe"), trim, Vector3(wx, 1.85, 2.15))
		for s in [-1.0, 1.0]:
			Toon.add(h, Toon.model("cot_shutter"), paint, Vector3(wx + s * 0.78, 1.43, 2.17), Vector3(0, s * 12.0, 0))
		Toon.add(h, Toon.model("cot_flowerbox"), Color(0.55, 0.38, 0.24), Vector3(wx, 1.1, 2.3))
		for f in 6:
			var fp := Vector3(wx - 0.42 + f * 0.17, 1.44, 2.3 + 0.05 * sin(f * 3.0))
			Toon.add(h, Toon.sphere(0.1, 8, 4), Color(0.3, 0.55, 0.26), fp - Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(1.2, 0.8, 1.2))
			Toon.add(h, Toon.sphere(0.065, 8, 4), [Color(1.0, 0.85, 0.35), Color(0.95, 0.95, 0.9), Color(0.95, 0.5, 0.4)][f % 3], fp + Vector3(0, 0.05, 0))
	_smoke(h, Vector3(-1.6, 6.35, -0.9), 0.8)
	_solid(n, Vector3(0, 1.5, 0), main._box_shape(Vector3(5, 3, 4)))
	var step: Vector3 = POS + n.transform * Vector3(0, 0.45, 2.95)
	main.indoors.door("own", step, n.transform.basis * Vector3(0, 0, 1), "E  Go home", 2.0)


func _garden(n: Node3D) -> void:
	_scene(n, "veg_patch", Vector3(-0.2, -0.03, -0.9), 0.0, 1.05)
	_scene(n, "veg_patch", Vector3(-0.2, -0.03, 1.1), 0.0, 1.05, {2: Color(0.56, 0.42, 0.30), 6: Color(0.50, 0.62, 0.24)})
	_scene(n, "hives", Vector3(2.5, -0.05, -0.2), -PI * 0.5, 0.9)
	_scene(n, "dg_sacks", Vector3(-2.3, 0.0, 0.2), 0.7, 0.7)
	_solid(n, Vector3(2.5, 0.5, -0.2), main._box_shape(Vector3(0.7, 1.0, 1.6)))
	_spot(n, Vector3(0, 0.4, 0.1), 2.6, "E  See what's come up", _pick)


func _jetty(n: Node3D) -> void:
	var wood := Color(0.56, 0.42, 0.29)
	for i in 14:
		Toon.add(n, Toon.box(Vector3(0.66, 0.10, 2.2)), wood.darkened(0.07 * float(i % 3)), Vector3(-4.6 + i * 0.72, -0.95, 0), Vector3(0, 1.5 * sin(i * 2.7), 0)).material_override = Toon.mat_surface(wood.darkened(0.07 * float(i % 3)), 4)
	for i in 4:
		for s in [-1.0, 1.0]:
			Toon.add(n, Toon.cyl(0.13, 0.16, 3.4, 8), wood.darkened(0.3), Vector3(-3.6 + i * 2.8, -1.9, 1.0 * s))
			Toon.add(n, Toon.torus(0.13, 0.20), Color(0.82, 0.72, 0.5), Vector3(-3.6 + i * 2.8, -0.62, 1.0 * s))
	_solid(n, Vector3(0.1, -1.05, 0), main._box_shape(Vector3(10.4, 0.3, 2.2)))
	_scene(n, "dg_crates", Vector3(3.6, -0.90, -0.55), 0.3, 0.5)
	_scene(n, "rope_coil", Vector3(2.5, -0.90, 0.6), 0.0, 0.8)
	_spot(n, Vector3(3.4, -0.6, 0.2), 2.3, "E  See what's washed up", _haul)


func _smokehouse(n: Node3D) -> void:
	var f := Node3D.new()
	f.position.y = 0.35
	n.add_child(f)
	var t := Color(0.46, 0.34, 0.25)
	Toon.part(f, "sh_posts", t.darkened(0.2), Vector3.ZERO, 4)
	Toon.part(f, "sh_deck", t.lightened(0.05), Vector3.ZERO, 4)
	Toon.add(f, Toon.box(Vector3(2.5, 2.0, 2.1)), Color(0.10, 0.07, 0.06), Vector3(0, 1.1, 0))
	Toon.part(f, "sh_wall_a", t, Vector3.ZERO, 4)
	Toon.part(f, "sh_wall_b", t.darkened(0.12), Vector3.ZERO, 4)
	Toon.part(f, "sh_roof_a", Color(0.30, 0.28, 0.30))
	Toon.part(f, "sh_roof_b", Color(0.38, 0.32, 0.30))
	_smoke(f, Vector3(0.2, 3.3, 0), 1.4)
	_scene(n, "net_rack", Vector3(2.7, -0.05, 0.8), 0.4, 0.8)
	_solid(n, Vector3(0, 1.3, 0), main._box_shape(Vector3(3.2, 2.8, 2.8)))


func _store(n: Node3D) -> void:
	Beasts.drift(n, "hull_house", Vector3(0, 0.05, 0), PI, 1.7, {})
	_scene(n, "dg_crates", Vector3(3.1, 0, 1.8), 0.5, 0.75)
	_scene(n, "dg_kegrack", Vector3(-3.3, 0, 0.9), 0.25, 0.7)
	_scene(n, "dg_sacks", Vector3(2.5, 0, 2.7), 1.1, 0.7)
	_solid(n, Vector3(0, 1.3, 0), main._box_shape(Vector3(4.08, 2.6, 3.3)))
	Beasts.hull_roof(body, n.transform * Vector3(0, 0.05, 0), n.rotation.y + PI, 1.7)
	_solid(n, Vector3(3.1, 0.5, 1.8), main._box_shape(Vector3(1.4, 1.0, 1.2)))
	_solid(n, Vector3(-3.3, 0.6, 1.2), main._box_shape(Vector3(1.7, 1.2, 0.6)))


func _bench(n: Node3D) -> void:
	_scene(n, "dg_bench", Vector3(0, 0, -0.7), PI, 1.0)
	_scene(n, "dg_anvil", Vector3(1.5, 0, 0.5), 0.5, 0.95)
	_scene(n, "fg_mould", Vector3(-1.5, 0, 0.4), 0.2, 0.9)
	_scene(n, "dg_rubble", Vector3(-1.9, 0, -0.9), 0.7, 0.7, {0: Color(0.13, 0.12, 0.14), 1: Color(0.08, 0.08, 0.10)})
	_solid(n, Vector3(0, 0.5, -0.7), main._box_shape(Vector3(2.4, 1.0, 1.0)))
	_solid(n, Vector3(1.5, 0.5, 0.5), main._box_shape(Vector3(0.9, 1.0, 0.7)))
	_spot(n, Vector3(0, 0.5, 0.5), 2.2, "E  Melt something down", _melt)


func _wall(n: Node3D) -> void:
	var wood := Color(0.44, 0.31, 0.22)
	for x in [-3.0, 0.0, 3.0]:
		Toon.add(n, Toon.box(Vector3(0.22, 3.5, 0.22)), wood.darkened(0.2), Vector3(x, 1.6, 0.0))
	for i in 7:
		var w := wood.lightened(0.05 * float(i % 3))
		Toon.add(n, Toon.box(Vector3(6.3, 0.40, 0.09)), w, Vector3(0, 0.55 + i * 0.42, 0.10), Vector3(0, 0, 0.4 * sin(i * 2.0))).material_override = Toon.mat_surface(w, 4)
	Toon.add(n, Toon.box(Vector3(6.9, 0.12, 0.9)), Color(0.44, 0.24, 0.20), Vector3(0, 3.42, 0.15), Vector3(8, 0, 0))
	var i := 0
	for k in main.might.GREAT:
		var p := Vector3(-2.52 + (i % 5) * 1.26, 2.72 - (i / 5) * 0.92, 0.17)
		Toon.add(n, Toon.cyl(0.36, 0.40, 0.06, 6), Color(0.62, 0.45, 0.30), p, Vector3(90, 0, 0))
		i += 1
	_solid(n, Vector3(0, 1.6, 0.05), main._box_shape(Vector3(6.3, 3.4, 0.3)))
	_hang()


func _hang() -> void:
	## Whatever's been beaten since you last looked.
	if not has("wall"):
		return
	var n: Node3D = sites["wall"].node
	var i := -1
	for k in main.might.GREAT:
		i += 1
		if hung.has(k) or not main.might.has_beaten(k) or not TROPHIES.has(k):
			continue
		var q: Array = TROPHIES[k]
		var h := Node3D.new()
		h.position = Vector3(-2.52 + (i % 5) * 1.26, 2.72 - (i / 5) * 0.92, 0.28)
		n.add_child(h)
		hung[k] = h
		var made: Node3D
		match q[0]:
			"beast":
				made = Beasts.piece(h, q[1]) if q[1] in Beasts.STILL else Beasts.make(h, q[1])
			"gear": made = Gear.make(h, q[1])
			"ghost": made = _scene(h, q[1], Vector3.ZERO, 0.0, 1.0, {0: Color(0.5, 1.0, 0.85, 1.4)})
			_: made = _scene(h, q[1], Vector3.ZERO)
		made.scale = Vector3.ONE * float(q[2])
		# Middle of the thing to the middle of the plaque, looking out at you.
		made.rotation.y = PI
		var box := _bounds(made)
		made.position = -(box.position + box.size * 0.5) + Vector3(0, 0, box.size.z * 0.35)


static func _bounds(of: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var todo: Array = [[of, of.transform]]
	while not todo.is_empty():
		var q: Array = todo.pop_back()
		var node: Node3D = q[0]
		if node is MeshInstance3D and node.mesh != null:
			var b: AABB = q[1] * node.mesh.get_aabb()
			out = b if first else out.merge(b)
			first = false
		for c in node.get_children():
			if c is Node3D:
				todo.append([c, q[1] * c.transform])
	return out


func _vane(n: Node3D) -> void:
	Toon.add(n, Toon.cyl(0.42, 0.52, 0.5, 9), Color(0.60, 0.58, 0.55), Vector3(0, 0.2, 0)).material_override = Toon.mat_surface(Color(0.60, 0.58, 0.55), 3)
	Toon.add(n, Toon.cyl(0.07, 0.11, 4.2, 8), Color(0.40, 0.29, 0.20), Vector3(0, 2.4, 0))
	var brass := Color(0.94, 0.72, 0.32)
	for q in [["N", Vector3(0, 0, -0.62)], ["S", Vector3(0, 0, 0.62)], ["E", Vector3(0.62, 0, 0)], ["W", Vector3(-0.62, 0, 0)]]:
		var arm := Toon.add(n, Toon.cyl(0.018, 0.018, 0.6, 5), Color(0.26, 0.26, 0.30), Vector3(0, 4.05, 0) + q[1] * 0.5)
		arm.basis = Basis(Quaternion(Vector3.UP, (q[1] as Vector3).normalized()))
		Toon.add(n, Toon.sphere(0.07, 8, 5), brass, Vector3(0, 4.05, 0) + q[1])
	arrow = Node3D.new()
	arrow.position.y = 4.65
	n.add_child(arrow)
	Toon.add(arrow, Toon.cyl(0.022, 0.022, 1.5, 6), brass, Vector3.ZERO, Vector3(90, 0, 0))
	Toon.add(arrow, Toon.cyl(0.0, 0.12, 0.30, 8), brass, Vector3(0, 0, -0.85), Vector3(-90, 0, 0))
	Toon.add(arrow, Toon.box(Vector3(0.02, 0.32, 0.34)), brass, Vector3(0, 0, 0.66))
	# It's a toad, not a cockerel. They had a favourite.
	var toad := Beasts.make(arrow, "toad", {0: brass, 1: brass.lightened(0.2), 2: brass.darkened(0.2), 3: brass, 4: brass, 5: brass.lightened(0.3), 6: brass.darkened(0.5)})
	toad.scale = Vector3.ONE * 0.46
	toad.position = Vector3(0, 0.03, 0.05)
	_solid(n, Vector3(0, 1.0, 0), main._cyl_shape(0.5, 2.0))
	_spot(n, Vector3(0, 0.5, 0), 2.2, "E  Point the weathercock", _point)


func _smoke(n: Node3D, at: Vector3, s: float) -> void:
	var p := CPUParticles3D.new()
	p.position = at
	p.amount = 12
	p.lifetime = 3.4
	p.direction = Vector3(0.3, 1, 0)
	p.spread = 12.0
	p.gravity = Vector3(0.4, 0.3, 0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.6
	p.mesh = Toon.smoke(Color(0.90, 0.88, 0.88, 0.64), 1.25 * s)
	n.add_child(p)


# ---------------------------------------------------------------- what each one does

func _sleep() -> void:
	main.open_dialog("", ["Your own bed. It's a bit short, but it's YOUR bit short."], ["Sleep until morning", "Sleep until nightfall", "Not yet"], func(c: int):
		if c >= 2:
			return
		main.hud.flash(Color(0, 0, 0, 1), 1.6)
		main.sleep_until(0.27 if c == 0 else 0.845)
		rested = REST * (2.0 if main.indoors.houses.partied else 1.0)
		main.crew.refresh()
		main.player.health = main.player.max_health
		main.play_sfx("chime")
		main.hud.show_message("You slept like a stone. A happy one.\nFour more health, until it wears off.", 3.5)
		main.save_game())


func hearts() -> int:
	return 4 if rested > 0.0 else 0


func edge() -> float:
	## The wall looks at you when you swing.
	return 1.0 + (0.01 * main.might.beaten() if has("wall") else 0.0)


func bag() -> int:
	## Meals you can carry at once.
	return 5 if has("store") else 3


func savour() -> float:
	return 1.5 if has("smoke") else 1.0


func _pick() -> void:
	if picked == main.day_count:
		main.hud.show_message("Nothing's come up since this morning. Give it a chance.", 2.2)
		return
	picked = main.day_count
	var got := {}
	for i in 3:
		var f: String = ["egg", "claw", "puffcap", "hardtack", "toadleg", "fine"][randi() % 6]
		got[f] = int(got.get(f, 0)) + 1
		main.galley.larder[f] = int(main.galley.larder.get(f, 0)) + 1
	main.play_sfx("pop")
	main.hud.show_message("This morning: %s." % main.galley._list(got), 3.0)
	main.save_game()


func _haul() -> void:
	if landed == main.day_count:
		main.hud.show_message("Just water. Try tomorrow.", 2.0)
		return
	landed = main.day_count
	main.planks = mini(main.planks + 5, main.plank_cap())
	main.play_sfx("splash")
	main.hud.show_message("Five good planks, and a boot. You leave the boot.", 3.0)
	main.save_game()


func _melt() -> void:
	if melted == main.day_count:
		main.hud.show_message("It's still glowing from the last lot. Tomorrow.", 2.2)
		return
	main.open_dialog("", ["Doubloons in one end, storm iron out of the other. Don't think about it too hard."], ["Melt 100 doubloons and 2 planks", "Not today"], func(c: int):
		if c != 0:
			return
		if main.glass < 100 or main.planks < 2:
			main.hud.show_message("You'd need a hundred doubloons and two planks.", 2.2)
			return
		melted = main.day_count
		main.glass -= 100
		main.planks -= 2
		FX.sparks(main, sites["bench"].node.global_position + Vector3.UP, Color(1.0, 0.75, 0.35), 24, 0.07)
		main.play_sfx("clang")
		main.might.earn(2, "the melting bench")
		main.save_game())


func _point() -> void:
	main.open_dialog("", ["The brass toad looks at you. Which way should it blow?"], ["To the north", "To the east", "To the south", "To the west", "Leave it be"], func(c: int):
		if c >= 4:
			return
		main.set_wind([PI, PI * 0.5, 0.0, -PI * 0.5][c], 600.0)
		main.play_sfx("wind")
		main.hud.show_message("It squeaks round. After a moment, so does everything else.", 3.0))


func _process(delta: float) -> void:
	if rested > 0.0 and main.state == "play":
		rested -= delta
		if rested <= 0.0:
			main.crew.refresh()
			main.hud.toast("You could do with another night in your own bed.", "quest", 4.0)
	look_t -= delta
	if arrow != null:
		var w: Vector3 = main.wind_dir
		arrow.rotation.y = lerp_angle(arrow.rotation.y, atan2(-w.x, -w.z) - sites["vane"].node.rotation.y, clampf(delta * 1.5, 0.0, 1.0)) + 0.002 * sin(main.time * 3.0)
	if look_t <= 0.0:
		look_t = 1.5
		_hang()


func pack() -> Dictionary:
	return {"owned": owned, "built": built, "picked": picked, "landed": landed, "melted": melted, "rested": rested}


func unpack(d: Dictionary) -> void:
	owned = bool(d.get("owned", false))
	built = Array(d.get("built", [])).filter(func(id): return not plan(id).is_empty())
	picked = int(d.get("picked", -1))
	landed = int(d.get("landed", -1))
	melted = int(d.get("melted", -1))
	rested = float(d.get("rested", 0.0))
	if notice != null:
		_dress()
