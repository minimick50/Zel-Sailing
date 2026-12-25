extends "res://scripts/work.gd"
## The Night Market. Three punts and some lamps, from dusk. One of them sells what's in the bag. One
## of them sells wind, in jars. One of them tells you what's going to happen, and has generally just
## been to look.

const BAG := 40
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

var stalls: Array = []         # everything that's only there after dark
var out := false
var lamps: Array = []


func build() -> void:
	deck(2.6, 11.4)
	var set_ := [[Vector3(2.45, 0, -3.0), 0.0, TEAL, "clinker"], [Vector3(-2.45, 0, -5.8), PI, Color(0.46, 0.24, 0.48), "nyx"], [Vector3(2.45, 0, -8.6), 0.0, Color(0.72, 0.42, 0.18), "zuzu"]]
	var folk := ["fitch", "pike", "nyx"]
	var signs := ["BAGS", "WIND", "WHAT NEXT"]
	for i in 3:
		var n := Node3D.new()
		add_child(n)
		n.position = set_[i][0] + Vector3(0, -position.y + 0.02, 0)
		n.rotation.y = set_[i][1]
		piece("wk_punt", Vector3.ZERO, 0.0, 1.0, {7: set_[i][2], 9: Color(0.90, 0.74, 0.36), 5: Color(1.0, 0.74, 0.36, 2.0)}, n)
		Fighter.crew(n, folk[i], ["lookout", "sit", "stir"][i], Vector3(0.15, 0.18, 0.4), PI * 0.5, 0.92)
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
	# What's on the counters.
	for k in 3:
		_sack(stalls[0], Vector3(-0.80, 0.83, -0.6 + 0.75 * k), 0.8 + 0.12 * k)
		var jar := Toon.add(stalls[1], Toon.cyl(0.11, 0.13, 0.34, 12), Color(0.62, 0.86, 0.90), Vector3(-0.80, 1.0, -0.5 + 0.6 * k))
		jar.material_override = Toon.soft(Color(0.66, 0.90, 0.94, 0.6))
		Toon.add(stalls[1], Toon.cyl(0.08, 0.08, 0.07, 10), DARK, Vector3(-0.80, 1.20, -0.5 + 0.6 * k))
	Toon.add(stalls[2], Toon.sphere(0.20, 18, 12), Color(0.60, 0.92, 0.86, 1.2), Vector3(-0.80, 1.05, 0.3))
	Toon.add(stalls[2], Toon.cyl(0.16, 0.20, 0.10, 12), DARK, Vector3(-0.80, 0.86, 0.3))
	for i in 4:
		# Lamps along the edge, so nobody has to be fished out.
		var at := Vector3(1.22 * (1 if i % 2 else -1), 0, -1.4 - 3.0 * i)
		Toon.add(self, Toon.cyl(0.04, 0.05, 1.5, 6), DARK, at + Vector3(0, 0.7, 0))
		var f := Toon.add(self, Toon.sphere(0.13, 10, 7), Color(1.0, 0.76, 0.36), at + Vector3(0, 1.55, 0))
		lamps.append(f)
	Toon.add(self, Toon.cyl(0.05, 0.06, 2.0, 6), DARK, Vector3(-1.15, 0.9, 0.34))
	Toon.add(self, Toon.box(Vector3(1.5, 0.62, 0.06)), DARK, Vector3(-1.15, 1.75, 0.30))
	label("NIGHT MARKET\nopen when it's dark", Vector3(-1.15, 1.76, 0.35), 0.0045, PARCH, 0.0)
	var dark := func(): return out
	spot(Vector3(1.0, 0.6, -3.0), 1.5, "E  What's in the bag?", _bag, dark)
	spot(Vector3(-1.0, 0.6, -5.8), 1.5, "E  Buy some wind", _jar, dark)
	spot(Vector3(1.0, 0.6, -8.6), 1.5, "E  Ask what's next", _tell, dark)
	_dusk(main.night > 0.35)


func _sack(under: Node3D, at: Vector3, s: float) -> void:
	Toon.add(under, Toon.sphere(0.17, 12, 8), Color(0.62, 0.50, 0.34), at + Vector3(0, 0.13 * s, 0), Vector3.ZERO, Vector3(s, s * 0.95, s))
	Toon.add(under, Toon.cyl(0.09, 0.05, 0.12, 9), Color(0.68, 0.56, 0.38), at + Vector3(0, 0.33 * s, 0))
	Toon.add(under, Toon.torus(0.04, 0.07, 12, 6), Color(0.72, 0.18, 0.16), at + Vector3(0, 0.28 * s, 0))


func _dusk(yes: bool) -> void:
	out = yes
	for n in stalls:
		n.visible = yes
	for f in lamps:
		f.material_override = Toon.unshaded(Color(1.0, 0.80, 0.42)) if yes else null


func idle(_delta: float) -> void:
	var dark: bool = main.night > 0.35
	if dark != out:
		_dusk(dark)
	if out:
		for i in 3:
			var at: Vector3 = stalls[i].global_position
			stalls[i].position.y = -position.y + 0.02 + 0.5 * main.wave_height(at.x, at.z)
			stalls[i].rotation.z = 0.03 * sin(main.time * 1.1 + i)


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
