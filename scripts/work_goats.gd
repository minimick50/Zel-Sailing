extends "res://scripts/work.gd"
## The House of Goats. Six members, one Speaker, one bench eaten. They'll put three bills to you of a
## morning and pass whichever one you nod at. It's the law till breakfast.

const BILLS := {
	"jump": ["The Jumping (Reform) Bill", "Everybody to jump a third as high again. There was a feeling the old height wasn't enough."],
	"heads": ["The Big Heads Bill", "Everyone's head to be nearly twice the size. Nobody could say what for. It went through on the nod, which took some doing."],
	"slow": ["The Go-Slow Bill", "All Redsails to walk a quarter slower, out of respect."],
	"shove": ["The Shoving (Encouragement) Bill", "Anybody who's shoved to go half as far again. They tried it on each other, in the chamber."],
	"bang": ["The Louder Kegs Bill", "Powder kegs to go off with half as much bang again. The member for the Tor voted twice."],
	"found": ["The Finders Bill", "Half as much money again off anybody you knock down. The House felt it was only fair, and asked for some."],
	"wind": ["The Following Wind Bill", "The wind to be behind you, wherever you're going, all day. It was told in person."],
	"quiet": ["The Minute's Silence Bill", "No Redsail squadron to set out till tomorrow. It's a very long minute."],
	"goat": ["The Goats Go First Bill", "Crumb to butt whoever she likes, and twice as often. She proposed it. She seconded it."],
	"skip": ["The Tomorrow Bill", "Today's cancelled. It'll be tomorrow, straight away. Everybody's to say good morning."],
}
const REPEAL := {"heads": "Everybody's head has gone back down. A lot of hats have fallen off."}
const COATS := [{}, {0: Color(0.36, 0.30, 0.26), 2: Color(0.24, 0.20, 0.18)}, {0: Color(0.90, 0.88, 0.84)}, {0: Color(0.58, 0.42, 0.28), 2: Color(0.40, 0.28, 0.20)}, {0: Color(0.70, 0.66, 0.62)}, {0: Color(0.22, 0.20, 0.22), 1: Color(0.86, 0.82, 0.76)}]

var house: Array = []          # [goat, where, clock]
var aye := 0.0


func build() -> void:
	piece("wk_rostrum", Vector3(0, 0, 2.6), 0.0, 1.0, {2: Color(0.26, 0.44, 0.28), 0: Color(0.62, 0.60, 0.54)})
	solid(Vector3(1.9, 0.34, 1.6), Vector3(0, 0.13, 2.6))
	solid(Vector3(1.2, 1.2, 0.5), Vector3(0, 0.75, 2.2))
	var n := 0
	for s in [-1.0, 1.0]:
		for k in 2:
			# Two sides, so there's something to be on.
			var a: float = s * (0.62 + 0.0 * k)
			var at := Vector3(s * (1.9 + 0.95 * k), 0, 0.15 - 0.55 * k)
			piece("wk_pew", at, -s * PI * 0.5 + s * 0.16, 0.92)
			solid(Vector3(0.7, 0.9, 2.6), at + Vector3(s * 0.1, 0.45, 0), s * 0.16)
	for i in 6:
		var s := -1.0 if i < 3 else 1.0
		var k := i % 3
		var g: Node3D = Beasts.make(self, "goat", COATS[i])
		g.scale = Vector3.ONE * 0.74
		g.position = Vector3(s * (1.80 if k < 2 else 2.78), 0.42, [0.75, -0.45, -0.35][k])
		g.rotation.y = s * PI * 0.5
		house.append([g, g.position, randf() * 9.0])
	who("wren", "lookout", Vector3(0, 0.30, 2.95), 0.0)
	label("ORDER", Vector3(0, 1.62, 2.08), 0.0050)
	spot(Vector3(0, 0.6, 1.2), 2.2, "E  Address the House", _house)


func idle(delta: float) -> void:
	aye = maxf(aye - delta, 0.0)
	for q in house:
		q[2] += delta * (1.0 if aye <= 0.0 else 3.0)
		var g: Node3D = q[0]
		g.position.y = q[1].y + (0.16 * absf(sin(q[2] * 5.0)) if aye > 0.0 else 0.012 * sin(q[2] * 2.0))
		g.rotation.z = 0.06 * sin(q[2] * 0.7)
		var head: Variant = g.joints.get("head") if "joints" in g else null
		if head is Node3D:
			head.rotation.x = 0.25 * sin(q[2] * 0.9) + (0.12 * sin(q[2] * 9.0) if fmod(q[2], 8.0) < 3.0 else 0.0)


func bills() -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = 5 + main.day_count * 104729
	var all: Array = BILLS.keys()
	var out: Array = []
	for i in 3:
		out.append(all.pop_at(g.randi() % all.size()))
	return out


func _house() -> void:
	main.sounds.at("baa", global_position + Vector3.UP, 2.0)
	if works.law() != "":
		main.open_dialog("The Speaker", ["\"MEHH.\"", "(Auntie Flo leans over.)\n\"That's 'we've done one'. It's %s, till breakfast. They're eating the minutes now.\"" % BILLS[works.law()][0].trim_prefix("The ").insert(0, "the ")])
		return
	if works.used(id):
		main.open_dialog("The Speaker", ["\"Mehh.\"\n(Come back tomorrow.)"])
		return
	var some := bills()
	var rows: Array = []
	for b in some:
		rows.append({"text": BILLS[b][0], "price": 0, "note": BILLS[b][1], "can": true})
	rows.append("Not yet")
	main.open_dialog("Auntie Flo", ["\"The House is sitting. That's not a figure of speech, it took all morning. There's three bills. You nod at the one you want.\""], rows, func(c: int):
		if c < some.size():
			pass_(some[c]))


func pass_(b: String) -> void:
	works.use(id)
	works.today["law"] = b
	aye = 3.0
	main.sounds.at("baa", global_position + Vector3.UP, 4.0)
	main.play_sfx("win")
	main.hud.show_card("The Ayes Have It", BILLS[b][0], "Law of the isles, until breakfast")
	match b:
		"wind":
			main.play_sfx("wind")
		"heads":
			main.hud.toast("Mind the door.", "quest", 4.0)
		"skip":
			get_tree().create_timer(3.4).timeout.connect(func():
				main.hud.flash(Color(0, 0, 0, 1), 1.6)
				works.today.erase("law")
				main.sleep_until(0.27)
				main.hud.show_message("It's tomorrow. Good morning.", 3.0)
				main.save_game())
	main.save_game()


func repeal(b: String) -> void:
	if REPEAL.has(b):
		main.hud.toast(REPEAL[b], "quest", 5.0)
