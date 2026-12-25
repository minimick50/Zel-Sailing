extends "res://scripts/work.gd"
## The Night Market. Three punts and some lamps, from dusk. One of them sells what's in the bag. One
## of them sells wind, in jars. One of them tells you what's going to happen, and has generally just
## been to look. There's soup at the far end. Nobody's in charge of the soup.

const Indoors = preload("res://scripts/indoors.gd")
const BAG := 40
const SOUP := 35
const PAPER := [Color(0.93, 0.34, 0.24), Color(0.98, 0.70, 0.26), Color(0.32, 0.72, 0.70), Color(0.95, 0.88, 0.70), Color(0.66, 0.40, 0.72)]
const JAR := 25
const TELL := 15
# how likely, what it says, and what it does.
const INSIDE := [
	[3, "Forty doubloons, in a bag. You've paid forty doubloons for a bag.", {"coin": 40}],
	[3, "A bag. Inside the bag there's a smaller bag, and inside that there's an onion.", {"food": "puffcap"}],
	[2, "It's heavy. It's a hundred doubloons, wet. \"Don't dry them near anybody,\" says the bag man.", {"coin": 100}],
	[2, "Storm iron. Three lumps of it, still buzzing.", {"iron": 3}],
	[2, "Planks. How did they get PLANKS in it?", {"plank": 8}],
	[2, "Four fire shot, wrapped in somebody's vest.", {"fire": 4}],
	[2, "A cat. It gets out, looks at you, and goes back to the bag man. \"She's not for sale,\" he says.", {}],
	[1, "It's your own hat. You're wearing your hat. It's BOTH your hat.", {"coin": 25}],
	[1, "Two hundred and fifty doubloons, and a note that says SORRY.", {"coin": 250}],
	[1, "A fish, in very good condition. It asks to be put back. Fine. You put it back. There's a splash, and a purse lands on your foot.", {"coin": 80}],
	[2, "Another bag man. A very small one. He sells you a bag.", {"coin": 40}],
]

const HEARD := [
	"\"Is it cheese?\"  \"It's a bag.\"  \"Does it SMELL of cheese?\"  \"It smells of bag.\"",
	"\"I bought a South here last week.\"  \"Any good?\"  \"It blew my shed into your garden.\"  \"THAT'S whose shed that is.\"",
	"\"I'm not here,\" says the one with the red stripes. \"If the Admiral asks, I'm at a funeral.\"  He's got soup down him.",
	"\"What did she say was going to happen?\"  \"I'd be fifteen doubloons worse off.\"  \"And?\"  \"She's very good.\"",
	"Somebody's trying to swap a wet dog for a dry one.",
	"\"What's in the soup?\"  \"What isn't?\"  \"No, but what IS?\"  \"...Tuesday, mostly.\"",
	"\"I had a boat when I got here,\" somebody's saying. \"I've got a very good bag now, though.\"",
]

var stalls: Array = []         # everything that's only there after dark
var out := false
var lamps: Array = []
var paper: Array = []          # [the lanterns, lit, and put out]
var afloat: MultiMesh
var bobbing: Array = []
var spinner: Node3D
var folk: Array = []           # [who, which way, and how far round they look]
var heard := 0


func build() -> void:
	deck(2.6, 11.4)
	var set_ := [[Vector3(2.45, 0, -3.0), 0.0, TEAL, "clinker"], [Vector3(-2.45, 0, -5.8), PI, Color(0.46, 0.24, 0.48), "nyx"], [Vector3(2.45, 0, -8.6), 0.0, Color(0.72, 0.42, 0.18), "zuzu"]]
	var keepers := ["fitch", "pike", "nyx"]
	var signs := ["BAGS", "WIND", "WHAT NEXT"]
	for i in 3:
		var n := Node3D.new()
		add_child(n)
		n.position = set_[i][0] + Vector3(0, -position.y + 0.02, 0)
		n.rotation.y = set_[i][1]
		piece("wk_punt", Vector3.ZERO, 0.0, 1.0, {7: set_[i][2], 9: Color(0.90, 0.74, 0.36), 5: Color(1.0, 0.74, 0.36, 2.0)}, n)
		Fighter.crew(n, keepers[i], ["lookout", "sit", "stir"][i], Vector3(0.15, 0.18, 0.4), PI * 0.5, 0.92)
		var g := OmniLight3D.new()
		g.position = Vector3(-0.3, 1.7, 0.6)
		g.light_color = Color(1.0, 0.72, 0.40)
		g.omni_range = 5.5
		g.light_energy = 1.3
		g.distance_fade_enabled = true
		g.distance_fade_begin = 36.0
		n.add_child(g)
		var l := Label3D.new()
		l.text = signs[i]
		l.font_size = 48
		l.pixel_size = 0.0062
		l.outline_size = 12
		l.modulate = PARCH
		l.position = Vector3(-1.06, 1.12, 0.2)
		l.rotation.y = -PI * 0.5
		l.visibility_range_end = 40.0
		n.add_child(l)
		stalls.append(n)
	_wares()
	_lanterns()
	_far_end()
	_passing_by()
	Toon.add(self, Toon.cyl(0.05, 0.06, 2.0, 6), DARK, Vector3(-1.15, 0.9, 0.34))
	Toon.add(self, Toon.box(Vector3(1.5, 0.62, 0.06)), DARK, Vector3(-1.15, 1.75, 0.30))
	label("NIGHT MARKET\nopen when it's dark", Vector3(-1.15, 1.76, 0.35), 0.0045, PARCH, 0.0)
	var dark := func(): return out
	spot(Vector3(1.0, 0.6, -3.0), 1.5, "E  What's in the bag?", _bag, dark)
	spot(Vector3(-1.0, 0.6, -5.8), 1.5, "E  Buy some wind", _jar, dark)
	spot(Vector3(1.0, 0.6, -8.2), 1.4, "E  Ask what's next", _tell, dark)
	spot(Vector3(-0.35, 0.6, -8.4), 1.3, "E  Have the soup", _soup, dark)
	spot(Vector3(-0.75, 0.6, -2.9), 1.3, "E  Listen in", _listen, dark)
	_dusk(main.night > 0.35)


func _sack(under: Node3D, at: Vector3, s: float) -> void:
	Toon.add(under, Toon.sphere(0.17, 12, 8), Color(0.62, 0.50, 0.34), at + Vector3(0, 0.13 * s, 0), Vector3.ZERO, Vector3(s, s * 0.95, s))
	Toon.add(under, Toon.cyl(0.09, 0.05, 0.12, 9), Color(0.68, 0.56, 0.38), at + Vector3(0, 0.33 * s, 0))
	Toon.add(under, Toon.torus(0.04, 0.07, 12, 6), Color(0.72, 0.18, 0.16), at + Vector3(0, 0.28 * s, 0))


func _wares() -> void:
	## What's on the counters, and what's fallen off them.
	for k in 3:
		_sack(stalls[0], Vector3(-0.80, 0.83, -0.6 + 0.75 * k), 0.8 + 0.12 * k)
	for k in 4:
		_sack(stalls[0], Vector3(0.55 - 0.34 * (k % 2), 0.20, -1.25 + 0.30 * k), 0.95 - 0.10 * (k % 3))
	# North, south, east and west. They're different colours so nobody has to sniff them.
	for k in 4:
		var col: Color = [Color(0.55, 0.82, 1.0), Color(1.0, 0.66, 0.40), Color(0.72, 0.95, 0.62), Color(0.88, 0.62, 0.96)][k]
		var jar := Beasts._scenery(stalls[1], "room", Indoors.PAINT, "rm_jar", Vector3(-0.80, 0.83, -0.72 + 0.46 * k), k * 1.3, 1.25, {13: Color(col.r, col.g, col.b, 1.7), 9: DARK})
		jar.visibility_range_end = 60.0
	Beasts._scenery(stalls[1], "room", Indoors.PAINT, "rm_bottles", Vector3(0.62, 0.22, -0.9), 1.1, 1.5, {}).visibility_range_end = 60.0
	spinner = piece("pinwheel", Vector3(0.35, 0.3, -1.55), PI * 0.5, 0.75, {}, stalls[1])
	Toon.add(stalls[2], Toon.sphere(0.20, 24, 16), Color(0.60, 0.92, 0.86, 1.2), Vector3(-0.80, 1.05, 0.3)).material_override = Toon.mat(Color(0.52, 0.90, 0.86), Color(0.30, 0.80, 0.76, 0.75))
	Toon.add(stalls[2], Toon.cyl(0.16, 0.20, 0.10, 16), DARK, Vector3(-0.80, 0.86, 0.3))
	for q in [[-0.80, 0.83, -0.35, 1.5], [-0.78, 0.83, -0.62, 1.15], [-0.84, 0.83, 0.86, 1.35]]:
		Beasts._scenery(stalls[2], "room", Indoors.PAINT, "rm_candle", Vector3(q[0], q[1], q[2]), q[2] * 5.0, q[3], {}).visibility_range_end = 60.0
	Beasts._scenery(stalls[2], "room", Indoors.PAINT, "rm_basket", Vector3(0.60, 0.22, -0.95), 0.6, 1.3, {}).visibility_range_end = 60.0


static func _lantern() -> ArrayMesh:
	## Paper, over hoops.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 20
	var round_ := 18
	for i in rows + 1:
		var v := float(i) / rows
		var y := 0.17 - 0.34 * v
		var bulge := sqrt(maxf(1.0 - pow(absf(y) / 0.215, 2.4), 0.0))
		var hoop := absf(sin(v * PI * 6.0))
		var r := 0.165 * bulge * (0.955 + 0.045 * hoop)
		var tip := (absf(y) / 0.17) * signf(y) * 0.9 + cos(v * PI * 6.0) * signf(sin(v * PI * 6.0)) * 0.22
		for k in round_ + 1:
			var a := TAU * k / round_
			st.set_color(Color(1, 0.72 + 0.28 * hoop, 0.5))
			st.set_normal(Vector3(cos(a), tip, sin(a)).normalized())
			st.add_vertex(Vector3(cos(a) * r, y, sin(a) * r))
	for i in rows:
		for k in round_:
			var a := i * (round_ + 1) + k
			for q in [a, a + 1, a + round_ + 1, a + 1, a + round_ + 2, a + round_ + 1]:
				st.add_index(q)
	# A lid, and something for the lid to be the lid of.
	for y in [0.175, -0.175]:
		st.append_from(Toon.cyl(0.085, 0.085, 0.035, 14), 0, Transform3D(Basis(), Vector3(0, y, 0)))
	return st.commit()


func _hung(at: Array, col: Color, mesh: Mesh) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 200.0
	add_child(mi)
	paper.append([mi, Toon.mat(col, Color(col.r, col.g, col.b, 0.42)), Toon.mat(col.lerp(Color(0.6, 0.6, 0.58), 0.25))])
	return mi


func _lanterns() -> void:
	## Up one side, down the other, and back and forth over your head.
	var tops: Array = []
	for i in 8:
		var at := Vector3(1.34 * (1 if i % 2 else -1), 0, -0.5 - 3.05 * (i / 2))
		Toon.add(self, Toon.cyl(0.04, 0.065, 3.1, 8), DARK, at + Vector3(0, 1.4, 0))
		Toon.add(self, Toon.sphere(0.075, 10, 7), DARK, at + Vector3(0, 2.98, 0))
		tops.append(at + Vector3(0, 2.9, 0))
	var runs := [[0, 2], [2, 4], [4, 6], [1, 3], [3, 5], [5, 7], [0, 3], [3, 4], [4, 7], [6, 7]]
	var rope := SurfaceTool.new()
	rope.begin(Mesh.PRIMITIVE_TRIANGLES)
	var by := [[], [], [], [], []]
	var g := RandomNumberGenerator.new()
	g.seed = 5
	var n := 0
	for q in runs:
		var a: Vector3 = tops[q[0]]
		var b: Vector3 = tops[q[1]]
		var sag := 0.13 * a.distance_to(b)
		var dip := func(u: float) -> Vector3: return a.lerp(b, u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0)
		for k in 14:
			var c: Vector3 = dip.call(k / 14.0)
			var d: Vector3 = dip.call((k + 1) / 14.0)
			rope.append_from(Toon.cyl(0.011, 0.011, c.distance_to(d) * 1.03, 5), 0, Transform3D(Basis(Quaternion(Vector3.UP, (d - c).normalized())), (c + d) * 0.5))
		var many := int(a.distance_to(b) / 0.72)
		for k in many:
			var s := g.randf_range(0.72, 1.12)
			by[n % 5].append(Transform3D(Basis(Vector3.UP, g.randf() * TAU).scaled(Vector3(s, s * g.randf_range(0.86, 1.12), s)), dip.call((k + 0.5) / many) - Vector3(0, 0.20 * s, 0)))
			n += 1
	var r := MeshInstance3D.new()
	r.mesh = rope.commit()
	r.material_override = Toon.mat(DARK)
	r.visibility_range_end = 70.0
	add_child(r)
	var mesh := _lantern()
	for k in 5:
		_hung(by[k], PAPER[k], mesh)
	for z in [-2.0, -5.2, -8.6]:
		lamps.append(glow(Vector3(0, 2.4, z), Color(1.0, 0.70, 0.42), 6.5, 1.1))
	# And some that got away.
	var out_there: Array = []
	for i in 14:
		var at := Vector3(g.randf_range(3.6, 10.5) * (1 if i % 2 else -1), 0, g.randf_range(-15.0, -1.5))
		if i > 9:
			at.x = g.randf_range(-3.0, 3.0)
			at.z = g.randf_range(-19.0, -12.5)
		bobbing.append(at)
		out_there.append(Transform3D(Basis(), at))
	var fl := _hung(out_there, PAPER[1], mesh)
	fl.custom_aabb = AABB(Vector3(-12, -5, -21), Vector3(24, 9, 23))
	afloat = fl.multimesh
	stalls.append(fl)


func _far_end() -> void:
	## The soup.
	piece("cook_pot", Vector3(0.25, 0.0, -9.35), 0.6, 0.86)
	round_(0.42, 1.0, Vector3(0.25, 0.5, -9.35))
	var n := Node3D.new()
	add_child(n)
	stalls.append(n)
	var steam := smoke(Vector3(0.25, 1.0, -9.35), Color(0.92, 0.94, 0.96, 0.26), 8, 0.7)
	steam.reparent(n)
	lamps.append(glow(Vector3(0.25, 0.7, -9.35), Color(1.0, 0.50, 0.20), 4.5, 1.5))
	var grey := {1: Color(0.74, 0.73, 0.70), 2: Color(0.44, 0.36, 0.30), 0: Color(0.72, 0.50, 0.38)}
	folk.append([Fighter.crew(n, "ollie", "stir", Vector3(1.02, 0.02, -9.55), -PI * 0.5 - 0.2, 0.96, grey), -PI * 0.5 - 0.2, 0.0])
	for q in [["wren", Vector3(-0.72, 0.36, -9.72), 1.0, {1: Color(0.28, 0.20, 0.16), 2: Color(0.34, 0.46, 0.40), 12: Color(0.70, 0.42, 0.22)}], ["ollie", Vector3(-0.98, 0.36, -8.95), 1.7, {1: Color(0.14, 0.11, 0.11), 2: Color(0.56, 0.50, 0.30), 0: Color(0.44, 0.29, 0.21)}]]:
		piece("crate_frame", q[1] - Vector3(0, 0.36, 0), q[2], 0.40, {}, n)
		folk.append([Fighter.crew(n, q[0], "sit", q[1], q[2], 0.94, q[3]), q[2], 0.25])


func _passing_by() -> void:
	## Nobody knows anybody here. They've all agreed on that.
	var n := Node3D.new()
	add_child(n)
	stalls.append(n)
	var off_duty := Fighter.raider(41)
	folk.append([Fighter.crew(n, str(off_duty.get("who", "redsail")), "lookout", Vector3(0.72, 0.02, -4.35), -2.3, 0.96, off_duty), -2.3, 0.5])
	folk.append([Fighter.crew(n, "wren", "lookout", Vector3(-0.92, 0.02, -2.35), 2.5, 0.94, {1: Color(0.72, 0.60, 0.42), 2: Color(0.52, 0.30, 0.44), 12: Color(0.86, 0.76, 0.52)}), 2.5, 0.45])
	folk.append([Fighter.crew(n, "ollie", "wave", Vector3(-0.55, 0.02, -3.45), 0.2, 0.95, {1: Color(0.50, 0.22, 0.12), 2: Color(0.24, 0.38, 0.46), 0: Color(0.92, 0.70, 0.58)}), 0.2, 0.35])


func _dusk(yes: bool) -> void:
	out = yes
	for n in stalls:
		n.visible = yes
	for l in lamps:
		l.visible = yes
	for q in paper:
		q[0].material_override = q[1 if yes else 2]


func idle(delta: float) -> void:
	var dark: bool = main.night > 0.35 and is_open
	if dark != out:
		_dusk(dark)
	if not out:
		return
	for i in 3:
		var at: Vector3 = stalls[i].global_position
		stalls[i].position.y = -position.y + 0.02 + 0.5 * main.wave_height(at.x, at.z)
		stalls[i].rotation.z = 0.03 * sin(main.time * 1.1 + i)
	if near > 90.0:
		return
	spinner.rotation.z += delta * 2.6
	for i in bobbing.size():
		var q: Vector3 = to_global(bobbing[i] + Vector3(sin(main.time * 0.13 + i), 0, cos(main.time * 0.11 + i * 2.0)) * 0.8)
		q.y = main.wave_height(q.x, q.z) + 0.13
		afloat.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, 0.09 * sin(main.time * 1.3 + i * 1.7)).scaled(Vector3(1.05, 0.9, 1.05)), to_local(q)))
	for i in folk.size():
		if folk[i][2] > 0.0:
			folk[i][0].rotation.y = folk[i][1] + folk[i][2] * sin(main.time * 0.23 + i * 2.1) * absf(sin(main.time * 0.09 + i))


func _listen() -> void:
	main.hud.show_message(HEARD[heard % HEARD.size()], 5.0)
	heard += 1


func _soup() -> void:
	main.open_dialog("The Soup", ["\"It's soup,\" says a man with a ladle. \"I don't know. I just stir it. It was going when I got here.\""], [{"text": "A bowl, then", "price": SOUP, "note": "It's something different every time.", "can": main.glass >= SOUP}, "I've eaten"], func(c: int):
		if c == 0:
			ladle())


func ladle(which := -1) -> void:
	## Whatever comes up on the ladle. It all does you good.
	main.glass -= SOUP
	var all: Array = main.galley.MENU
	var d: Dictionary = all[which if which >= 0 else randi() % (all.size() - 1)]
	main.galley.eat(d.id)
	main.player.health = main.player.max_health
	main.hud.show_message("It's %s, more or less.  %s" % [d.name, d.what], 4.6)


func _bag() -> void:
	var left := 3 - (int(works.note(id).get("bags", 0)) if works.used(id) else 0)
	if left <= 0:
		main.open_dialog("The Bag Man", ["\"That was the last one. I've still got the bag I came with. You're not having that. That's got my sandwiches in.\""])
		return
	main.open_dialog("The Bag Man", ["\"Forty doubloons, and it's whatever it is. I don't look. That's why it's forty. If I looked, some of them'd be more.\""], [{"text": "Buy the bag", "price": BAG, "note": "%d left tonight." % left, "can": main.glass >= BAG}, "No"], func(c: int):
		if c == 0:
			open_bag())


func open_bag(which := -1) -> void:
	main.glass -= BAG
	if not works.used(id):
		works.note(id)["bags"] = 0
	works.use(id)
	works.note(id)["bags"] = int(works.note(id).get("bags", 0)) + 1
	var sum := 0
	for q in INSIDE:
		sum += q[0]
	var r := randi() % sum
	var pick: Array = INSIDE[0]
	for q in INSIDE:
		r -= q[0]
		if r < 0:
			pick = q
			break
	if which >= 0:
		pick = INSIDE[which]
	var has: Dictionary = pick[2]
	main.glass += int(has.get("coin", 0))
	main.planks = mini(main.planks + int(has.get("plank", 0)), main.plank_cap())
	main.might.iron += int(has.get("iron", 0))
	main.fire_shot = mini(main.fire_shot + int(has.get("fire", 0)), main.AMMO_CAP)
	if has.has("food"):
		main.galley.larder[has.food] = int(main.galley.larder.get(has.food, 0)) + 1
	main.play_sfx("win" if int(has.get("coin", 0)) >= 100 else "pop")
	main.hud.show_message(pick[1], 4.6)
	main.save_game()


func _jar() -> void:
	main.open_dialog("The Wind Seller", ["\"North's fresh. South's been in there a while. They're all twenty-five. Hold it away from your face.\""], ["A jar of North", "A jar of South", "A jar of East", "A jar of West", "No"], func(c: int):
		if c >= 4:
			return
		if main.glass < JAR:
			main.hud.show_message("\"That's not twenty-five. That's a draught.\"", 2.6)
			return
		main.glass -= JAR
		# It's named for where it's from.
		main.set_wind([0.0, PI, -PI * 0.5, PI * 0.5][c], 720.0)
		main.play_sfx("gust")
		main.hud.show_message("You take the lid off. It's twelve minutes of %s, and it smells of somebody's washing." % ["north", "south", "east", "west"][c], 4.0))


func _tell() -> void:
	main.open_dialog("Nyx", ["\"Fifteen, and I'll tell you what's going to happen. I'm very good. I generally go and look first.\""], [{"text": "Go on, then", "price": TELL, "note": "", "can": main.glass >= TELL}, "I'll find out"], func(c: int):
		if c == 0:
			main.glass -= TELL
			main.play_sfx("chime")
			main.open_dialog.call_deferred("Nyx", ["\"%s\"" % fortune()]))


func fortune() -> String:
	## All of it's true. That's the trick.
	var all: Array = []
	var l: Node = main.lease
	if not l.supper.is_empty() and l.supper.has("to"):
		all.append("There's a boat full of supper on its way to %s. It'd be a shame if it sank." % l.supper.to)
	for q in l.squads:
		all.append("Red sails, and they're for %s. I'd be there, if I were you. I'm not, luckily." % q.to)
	if l.squads.is_empty() and l.count() > 1 and not l.beaten:
		all.append("They'll come at you again in about %d minutes. They always write it down first." % maxi(int(l.timer / 60.0), 1))
	if main.lodger != null and str(main.lodger.isle.get("name", "")) != "":
		all.append("There's a lighthouse that wasn't there yesterday, on %s. Don't stand on the doorstep. It hasn't got a doorstep." % main.lodger.isle.name)
	var n: String = l.next_isle()
	if n != "":
		all.append("%s is the soft one. %d of them, and they've stopped polishing things." % [n, l.roster(n)[0] + l.roster(n)[1]])
	all.append("You'll meet someone short, with strong opinions. It might be a goat.")
	return all[randi() % all.size()]
