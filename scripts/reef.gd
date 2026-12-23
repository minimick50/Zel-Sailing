extends Node3D
## Nettie's Buckets. You put one on your head and there's air in it. There are three places she knows
## of to go down, and she isn't allowed past her knees, so you'll have to tell her what's there.

const Toon = preload("res://scripts/toon.gd")
const Join = preload("res://scripts/join.gd")
const Land = preload("res://scripts/land.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const Kit = preload("res://scripts/dungeonkit.gd")
const Fighter = preload("res://scripts/fighter.gd")
const Gear = preload("res://scripts/gear.gd")
const ShoalScript = preload("res://scripts/shoal.gd")
const CritterScript = preload("res://scripts/critter.gd")
const JellyScript = preload("res://scripts/jelly.gd")
const MorayScript = preload("res://scripts/moray.gd")

const WHO := "Nettie"
const BASE := Vector3(1500, 300, 2600)
const PRICE := 15
const HOLDS := [0.0, 42.0, 62.0, 90.0]         # seconds in a bucket, by how good a bucket
const BUCKETS := ["", "A Bucket", "A Bucket Without a Hole", "The Good Bucket"]
const HALF := 46.0                             # how much sea bed there is each way
const ROPE := 37.0                             # and how much rope
const SITES := [
	{"id": "tub", "name": "The Bathtub", "line": "It's quite warm. Don't ask her why.", "at": Vector3(18, 0, -28), "deep": 13.5, "danger": 1, "seed": 5,
		"water": Color(0.07, 0.42, 0.50), "fog": 0.026, "sun": 0.68, "sand": Color(0.69, 0.59, 0.42), "rock": Color(0.66, 0.55, 0.52), "kelp": 0, "grass": 260,
		"mounds": [[-11, -9, 7.5, 3.4], [12, -12, 8.5, 4.6], [3, -25, 9.0, 3.8], [-20, 9, 8.0, 3.0], [19, 10, 7.0, 3.2], [-3, 21, 7.5, 2.4], [-27, -16, 9.0, 6.0], [28, -10, 8.5, 5.6]],
		"vents": [Vector2(-3, -10), Vector2(17, -1), Vector2(-15, 18), Vector2(8, -30)], "marbles": [Vector3(-11, 0.5, -9), Vector3(20, 0.5, -17), Vector3(-25, 0.5, 4), Vector3(4.5, 1.7, -15.5), Vector3(-6, 0.5, 27)], "chest": Vector2(3, -26), "loot": ["glass", 90],
		"perches": []},
	{"id": "grass", "name": "The Long Grass", "line": "Something in it's looking at you. Most of it's hats.", "at": Vector3(-84, 0, -102), "deep": 20.0, "danger": 2, "seed": 11,
		"water": Color(0.05, 0.29, 0.25), "fog": 0.040, "sun": 0.62, "sand": Color(0.58, 0.57, 0.40), "rock": Color(0.42, 0.45, 0.40), "kelp": 210, "grass": 320,
		"mounds": [[-14, -14, 9.0, 4.2], [15, -8, 8.0, 3.6], [-8, 16, 8.5, 3.0], [22, 17, 9.0, 5.4], [0, -29, 10.0, 6.0], [-29, 5, 8.5, 5.0]],
		"vents": [Vector2(4, -7), Vector2(-20, -2), Vector2(12, 13), Vector2(-5, -20), Vector2(25, -14)], "marbles": [Vector3(-14, 0.5, -14), Vector3(23, 0.5, 18), Vector3(0, 0.5, -30), Vector3(-30, 0.5, 6), Vector3(9, 6.5, 2)], "chest": Vector2(-15, -26), "loot": ["glass", 150],
		"perches": [Vector2(-14, -14), Vector2(15, -8), Vector2(-8, 16), Vector2(0, -28), Vector2(20, 15)]},
	{"id": "riddance", "name": "The Good Riddance", "line": "Lost with all hands. The hands were delighted.", "at": Vector3(212, 0, 100), "deep": 23.0, "danger": 3, "seed": 23,
		"water": Color(0.03, 0.20, 0.34), "fog": 0.033, "sun": 0.58, "sand": Color(0.60, 0.60, 0.54), "rock": Color(0.40, 0.42, 0.50), "kelp": 26, "grass": 140,
		"mounds": [[-22, -20, 11.0, 7.0], [24, -24, 10.0, 6.0], [25, 14, 9.0, 4.4], [-25, 15, 9.0, 4.8], [0, 26, 8.0, 2.6]],
		"vents": [Vector2(9, 9), Vector2(-12, -12), Vector2(-14, 12), Vector2(15, -17), Vector2(1, -31)], "marbles": [Vector3(-7.5, 0.5, -4), Vector3(0.6, 7.2, -9), Vector3(17, 0.8, -20), Vector3(-26, 0.5, 15), Vector3(6, 0.5, -24)], "chest": Vector2(-3.4, 16.5), "loot": ["heart_container", 0],
		"perches": []},
]
# What there is to see, what she's called it, what she'll write down, and where.
const BOOK := {
	"plate": ["Breakfast Fish", "Shape of a plate. It's got a stripe, so you know which end's looking.", "tub"],
	"landlady": ["The Landlady", "Lives in a thing that stings. Won't have visitors.", "tub"],
	"gran": ["Gran", "Very old, very slow, and won't be told.", "tub"],
	"horse": ["Wrong Horse", "Somebody's got a horse wrong.", "tub"],
	"orange": ["Cross Orange", "Goes like that if you say boo to it.", "tub"],
	"star": ["Lost Star", "Fell in. Hasn't said anything.", "tub"],
	"spoons": ["Spoons", "All of them go the same way. Nobody's said which.", "grass"],
	"best": ["Sunday Best", "It's not going anywhere. It just likes to be ready.", "grass"],
	"arms": ["Mister Arms", "Shy. Leaves a mess when he goes.", "grass"],
	"lamp": ["Wet Lamp", "Don't touch it when it's on.", "grass"],
	"him": ["Him", "DON'T.", "grass"],
	"hats": ["Hats", "There's nobody under them. I'd check, though.", "grass"],
	"mouth": ["The Mouth", "It's got a pearl. It knows you know.", "grass"],
	"blanket": ["The Blanket", "It went dark, and then it had gone past.", "riddance"],
	"stairs": ["Stair Snake", "Lives in the windows. Doesn't pay for the windows.", "riddance"],
	"moon": ["Day Off", "That's the moon. That's where it goes.", "riddance"],
	"rich": ["Show-off", "Gold ALL OVER.", "riddance"],
}

var main: Node
var inside := false
var site: Dictionary = {}
var bed: Node3D
var beds := {}
var air := 0.0
var bucket := 0
var marbles: Array = []        # which you've found, as "tub0"
var paid := 0                  # how many of those she's had back
var book: Array = []
var been: Array = []
var clams := {}
var kept := {}
var gasp := 0.0
var beep := 0.0
var clock := 0.0
var from_boat := false
var looked := {}               # how long you've been looking at each thing
var look_at: Array = []        # [what, how to ask where it is]
var balls := {}
var ui: CanvasLayer
var dial: Control
var muffle: AudioEffectLowPassFilter
var bubbles: CPUParticles3D
var specks: CPUParticles3D
var glow: DirectionalLight3D
var lamp: OmniLight3D
var pail: Node3D
var nettie: Node3D
var raft: Node3D
var floats: Array = []
var ink := 0.0
var told_wet := false


func build() -> void:
	_raft()
	for i in [1, 2]:
		_buoy(i)
	_build_ui()


# ---------------------------------------------------------------- up top

func _raft() -> void:
	var at := Land.afloat(SITES[0].at, 6.0)
	raft = StaticBody3D.new()
	raft.position = at
	add_child(raft)
	var g := RandomNumberGenerator.new()
	g.seed = 3
	for i in 8:
		var c := Color(0.60, 0.45, 0.30).darkened(g.randf() * 0.18)
		Toon.add(raft, Toon.box(Vector3(5.6 + g.randf_range(-0.3, 0.3), 0.20, 0.66)), c, Vector3(g.randf_range(-0.12, 0.12), 0.86, -2.45 + i * 0.70), Vector3(0, g.randf_range(-1.5, 1.5), 0)).material_override = Toon.mat_surface(c, 4)
	for x in [-1.9, 1.9]:
		for z in [-1.7, 0.0, 1.7]:
			Toon.add(raft, Toon.model("barrel_body"), Color(0.46, 0.32, 0.22), Vector3(x, 0.32, z), Vector3(90, 0, 0), Vector3(1.0, 1.3, 1.0))
			Toon.add(raft, Toon.model("barrel_hoops"), Color(0.30, 0.28, 0.28), Vector3(x, 0.32, z), Vector3(90, 0, 0), Vector3(1.0, 1.3, 1.0))
	_solid(raft, Vector3(5.6, 1.1, 5.7), Vector3(0, 0.41, 0))
	# The stall, the stock, and the sign.
	for s in [-1.0, 1.0]:
		Toon.add(raft, Toon.cyl(0.06, 0.08, 2.7, 7), Color(0.44, 0.31, 0.21), Vector3(2.2 * s, 2.3, -2.2))
	for i in 7:
		var c: Color = [Color(0.94, 0.88, 0.74), Color(0.20, 0.52, 0.60)][i % 2]
		Toon.add(raft, Toon.box(Vector3(0.70, 0.06, 1.7)), c, Vector3(-2.1 + i * 0.70, 3.62 - 0.05 * absf(i - 3), -1.75), Vector3(16, 0, 0))
	Toon.add(raft, Toon.box(Vector3(3.6, 0.10, 0.75)), Color(0.66, 0.50, 0.34), Vector3(0, 1.72, -2.05)).material_override = Toon.mat_surface(Color(0.66, 0.50, 0.34), 4)
	for s in [-1.0, 1.0]:
		Toon.add(raft, Toon.box(Vector3(0.12, 0.8, 0.6)), Color(0.50, 0.37, 0.25), Vector3(1.6 * s, 1.34, -2.05))
	_solid(raft, Vector3(3.6, 0.9, 0.8), Vector3(0, 1.38, -2.05))
	for q in [[Vector3(-1.4, 1.78, -2.05), 0.0, 0], [Vector3(-0.8, 1.78, -2.10), 0.6, 1], [Vector3(-1.1, 2.12, -2.06), 1.0, 2], [Vector3(2.0, 0.97, 0.6), 0.0, 1], [Vector3(2.1, 0.97, 1.2), 2.0, 0], [Vector3(2.05, 1.32, 0.9), 0.4, 2], [Vector3(-2.2, 0.97, 1.7), 0.3, 0]]:
		var b := _pail(q[2])
		b.position = q[0]
		b.rotation.y = q[1]
		raft.add_child(b)
	var board := Toon.add(raft, Toon.box(Vector3(2.5, 0.95, 0.08)), Color(0.88, 0.80, 0.62), Vector3(0, 4.42, -1.3), Vector3(0, 0, 2.5))
	board.material_override = Toon.mat_surface(Color(0.88, 0.80, 0.62), 4)
	for s in [0.0, PI]:
		var l := Label3D.new()
		l.text = "NETTIE'S BUCKETS\ndrowning is EXTRA"
		l.font = preload("res://fonts/PirataOne-Regular.ttf")
		l.font_size = 64
		l.pixel_size = 0.0056
		l.modulate = Color(0.60, 0.16, 0.14)
		l.outline_size = 0
		l.position = Vector3(0, 4.42, -1.3 + (0.06 if s == 0.0 else -0.06))
		l.rotation = Vector3(0, s, deg_to_rad(2.5 if s == 0.0 else -2.5))
		raft.add_child(l)
	Toon.flag(raft, Vector2(1.3, 0.7), Color(0.94, 0.72, 0.28), Vector3(2.2, 3.9, -2.2), 0.0, Color(0.20, 0.52, 0.60), 3, Color(0.2, 0.5, 0.6), 0.0, 0.25)
	Join.run(raft)
	nettie = Fighter.crew(raft, "tess", "wave", Vector3(-0.4, 0.97, -0.9), PI, 0.66, {0: Color(0.80, 0.55, 0.40), 1: Color(0.24, 0.13, 0.09), 12: Color(0.24, 0.13, 0.09), 2: Color(0.93, 0.68, 0.24), 5: Color(0.26, 0.36, 0.52)})
	nettie.auto = true
	main.islands.append({"pos": at, "r": 6.0, "name": ""})
	main.add_interactable(at + Vector3(-0.4, 1.2, -0.7), 2.3, "E  Talk to " + WHO, talk)
	main.add_interactable(at + Vector3(0, 1.0, 2.4), 1.7, "E  Bucket on, and in", func(): go_down(0), func(): return bucket > 0)
	main.add_interactable(at + Vector3(0, 0, 0), 5.0, "E  Climb out", func():
		main.player.global_position = at + Vector3(0.6, 1.2, 1.4)
		main.player.velocity = Vector3.ZERO
		main.play_sfx("splash"), func(): return main.player.swimming)
	floats.append([raft, at, 0.0])


func _pail(paint: int) -> Node3D:
	var n := Node3D.new()
	var tin: Color = [Color(0.62, 0.66, 0.72), Color(0.70, 0.50, 0.32), Color(0.78, 0.30, 0.24)][paint]
	Toon.add(n, Toon.cyl(0.25, 0.19, 0.38, 18), tin, Vector3(0, 0.19, 0))
	Toon.add(n, Toon.torus(0.225, 0.275, 20, 6), tin.lightened(0.15), Vector3(0, 0.38, 0))
	Toon.add(n, Toon.torus(0.200, 0.225, 20, 6), tin.darkened(0.2), Vector3(0, 0.12, 0))
	Toon.add(n, Toon.cyl(0.215, 0.215, 0.02, 18), tin.darkened(0.55), Vector3(0, 0.375, 0))
	return n


func _buoy(i: int) -> void:
	var at := Land.afloat(SITES[i].at, 6.0)
	var n := Node3D.new()
	n.position = at
	add_child(n)
	Toon.add(n, Toon.model("barrel_body"), Color(0.20, 0.52, 0.60), Vector3(0, 0.15, 0), Vector3.ZERO, Vector3.ONE * 1.5)
	Toon.add(n, Toon.model("barrel_hoops"), Color(0.94, 0.88, 0.74), Vector3(0, 0.15, 0), Vector3.ZERO, Vector3.ONE * 1.5)
	Toon.add(n, Toon.cyl(0.05, 0.07, 2.6, 7), Color(0.44, 0.31, 0.21), Vector3(0, 1.9, 0))
	Toon.flag(n, Vector2(1.2, 0.65), Color(0.94, 0.72, 0.28), Vector3(0, 2.9, 0), 0.0, Color(0.20, 0.52, 0.60), 3, Color(0.2, 0.5, 0.6), 0.0, 0.25)
	Toon.add(n, Toon.cyl(0.03, 0.03, 0.8, 5), Color(0.44, 0.31, 0.21), Vector3(0.34, 2.1, 0), Vector3(0, 0, 90))
	var b := _pail(i % 3)
	b.position = Vector3(0.66, 1.55, 0)
	n.add_child(b)
	var wall := StaticBody3D.new()
	wall.collision_layer = 2
	wall.collision_mask = 0
	n.add_child(wall)
	main._collider(wall, Vector3(0, 0, 0), main._cyl_shape(0.9, 3.0))
	main.add_interactable(at, 4.0, "E  Bucket on, and down", func(): go_down(i), func(): return bucket > 0 and main.player.swimming)
	floats.append([n, at, 1.0])


func near_buoy() -> int:
	## Which one your boat's alongside, or none of them.
	if bucket <= 0 or not main.player.in_boat or main.race_state != "" or main.hud.boss_name != "":
		return -1
	for i in [1, 2]:
		var d: Vector3 = main.boat.global_position - floats[i][1]
		if Vector2(d.x, d.z).length() < 8.0:
			return i
	return -1


# ---------------------------------------------------------------- Nettie

func talk() -> void:
	main.play_sfx("tick")
	if bucket == 0:
		main.open_dialog(WHO, ["\"BUCKETS! Get your BUCKETS! You put it on your head and there's AIR in it! I worked it out in the BATH!\"",
			"\"I'd go down myself, only Mum says not past my knees. So I need somebody who's allowed. Are you allowed?\"",
			"\"It's fifteen doubloons. That's to KEEP. It's cheap because it's got a hole in it. It's only a LITTLE hole.\""], ["Buy a bucket  (%d doubloons)" % PRICE, "Not past the knees"], func(c: int):
				if c == 0:
					if main.glass < PRICE:
						main.open_dialog.call_deferred(WHO, ["\"You haven't GOT fifteen. You've got %d. ...All right, you can have it for that. Don't tell anybody.\"\n(You got A BUCKET! Stand at the front of the raft, or by one of the blue barrels out at sea, and put it on.)" % main.glass])
						main.glass = 0
						_give()
					else:
						main.glass -= PRICE
						_give()
						main.open_dialog.call_deferred(WHO, ["\"NO refunds! You just stand on the edge and jump. You go up by going up.\"\n(You got A BUCKET! Stand at the front of the raft, or by one of the blue barrels out at sea, and put it on.)",
							"\"And look at EVERYTHING. I'm writing a book. It's called What's Down There, by Nettie. And if you see any MARBLES, they're mine. I've lost them. NOT like that.\""]))
		return
	var pages: Array = []
	var new_ := marbles.size() - paid
	if new_ > 0:
		pages.append(_hand_over(new_))
	pages.append(["\"What's it LIKE? Is it all just wet?\"", "\"I held my breath for a whole MINUTE yesterday. Nobody was counting.\"", "\"If I had longer knees I could go further out.\"", "\"Mum says I've got to be home by dark. I said it's ALWAYS dark down there and she said that's not the point.\""][randi() % 4] if pages.is_empty() else "\"You can go down off the front, or there's a blue barrel by the islets north-west, and one a long way south-east, past the Plot. That one's got a BOAT in it. By accident.\"")
	main.open_dialog(WHO, pages, ["Down I go", "How's the book?", "See you later"], func(c: int):
		if c == 0:
			go_down.call_deferred(0)
		elif c == 1:
			_read.call_deferred())


func _give() -> void:
	bucket = 1
	main.play_sfx("pearl")
	main.save_game()


func _hand_over(n: int) -> String:
	var had := paid
	paid = marbles.size()
	main.glass += n * 12
	main.play_sfx("chime")
	var say := "\"MARBLES! That's %s of mine! %s\"\n(+%d doubloons. %d of 15.)" % ["one" if n == 1 else str(n), ["That one's called Kevin!", "I don't even like that one. Give it here.", "You've been ages."][n % 3], n * 12, paid]
	for step in [[5, 2], [10, 3]]:
		if had < step[0] and paid >= step[0] and bucket < step[1]:
			bucket = step[1]
			main.play_sfx("pearl")
			say += "\n\n\"You can have this one. %s\"\n(You got %s! There's %d seconds of air in it.%s)" % ["It hasn't got a hole. I thought they all had holes." if step[1] == 2 else "It's my GOOD bucket. It's got a candle in the top, and it's got my name in.", BUCKETS[step[1]].to_upper(), int(HOLDS[step[1]]), " And a light." if step[1] == 3 else ""]
	if had < 15 and paid >= 15:
		main.might.iron += 5
		main.glass += 150
		main.play_sfx("cheer")
		say += "\n\n\"That's ALL of them. That's all my marbles. I've got ALL MY MARBLES.\"\n(She plays you for them. You lose. You win it back in storm iron: +5, and 150 doubloons.)"
	main.save_game()
	return say


func _read() -> void:
	var pages: Array = ["\"WHAT'S DOWN THERE, by Nettie. It's got %d things in it. I need %d.\"" % [book.size(), BOOK.size()] if book.size() < BOOK.size() else "\"WHAT'S DOWN THERE, by Nettie, AND YOU. It's finished. I've sold two. One was Mum.\""]
	for s in SITES:
		var got := ""
		for id in BOOK:
			if BOOK[id][2] == s.id:
				got += ("%s:  %s\n" % [BOOK[id][0], BOOK[id][1]]) if book.has(id) else "?\n"
		pages.append("%s\n%s" % [str(s.name).to_upper(), got.strip_edges()])
	main.open_dialog("What's Down There", pages)


func noted(id: String) -> void:
	if book.has(id) or not BOOK.has(id):
		return
	book.append(id)
	main.glass += 10
	main.play_sfx("chime")
	main.hud.toast("%s. \"%s\"  (+10 doubloons. %d of %d in Nettie's book.)" % [BOOK[id][0].to_upper(), BOOK[id][1], book.size(), BOOK.size()], "quest", 6.0)
	if book.size() == BOOK.size():
		main.heart_upgrades += 1
		main.player.max_health += 2
		main.player.health = main.player.max_health
		main.play_sfx("pearl")
		main.hud.show_message("That's everything! WHAT'S DOWN THERE, by Nettie, AND YOU.\n(You got a VIGOR CHARM. She'd been using it as a bookmark.)", 6.0)
	main.save_game()


# ---------------------------------------------------------------- down, and up

func go_down(i: int) -> void:
	if inside or bucket <= 0:
		return
	from_boat = main.player.in_boat
	if from_boat:
		main._leave_boat()
	site = SITES[i]
	if not beds.has(site.id):
		beds[site.id] = _make(i)
	bed = beds[site.id]
	main.in_cave = true
	inside = true
	air = HOLDS[bucket]
	looked = {}
	ink = 0.0
	main._teleport(origin() + Vector3(0, site.deep - 3.2, 5.0), 0.0)
	main.player.velocity = Vector3(0, -3.0, 0)
	_wet(true)
	main.hud.flash(Color(0.75, 0.98, 1.0, 1), 1.2)
	main.hud.show_card(site.name, site.line, "Danger %d" % site.danger)
	main.play_sfx("splash")
	if not been.has(site.id):
		been.append(site.id)
	if is_instance_valid(main.phantom):
		main.phantom.leaving = true
	if main.might.told("bucket"):
		main.hud.toast("Jump to swim up. Your bucket fills itself again anywhere there are bubbles coming up.", "quest", 8.0)


func come_up() -> void:
	inside = false
	main.in_cave = false
	_wet(false)
	var i := SITES.find(site)
	var top: Vector3 = floats[i][1]
	main._teleport(top + (Vector3(0, 1.2, 1.6) if i == 0 else Vector3(2.0, 0.2, 2.0)), PI if i == 0 else 0.0)
	main.hud.flash(Color(0.8, 0.98, 1.0, 1), 1.0)
	main.play_sfx("splash")
	main.apply_hat()
	if from_boat and i > 0:
		main._board_boat()
	main.save_game()


func origin() -> Vector3:
	return BASE + Vector3(SITES.find(site) * 400.0, 0, 0)


func here() -> Vector3:
	return main.player.global_position - origin()


func _wet(on: bool) -> void:
	for id in beds:
		beds[id].visible = on and beds[id] == bed
	ui.visible = on
	var env: Environment = main.env
	if on:
		kept = {"fog_d": env.fog_density, "bg": env.background_mode, "sun": main.sun.visible, "col": env.background_color}
		env.background_mode = Environment.BG_COLOR
		main.sun.visible = false
		muffle = AudioEffectLowPassFilter.new()
		muffle.cutoff_hz = 1700.0
		AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), muffle)
		main.player.set_hat("")
		pail = _pail(bucket - 1)
		main.player.head_node.add_child(pail)
		pail.transform = Transform3D(Basis(Vector3.RIGHT, PI + 0.10).scaled(Vector3.ONE * 1.42), Vector3(0, 0.80, 0.02))
	elif not kept.is_empty():
		env.fog_density = kept.fog_d
		env.background_mode = kept.bg
		env.background_color = kept.col
		main.sun.visible = kept.sun
		kept = {}
		RenderingServer.global_shader_parameter_set("sea_light", 0.0)
		var bus := AudioServer.get_bus_index("SFX")
		for i in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
			if AudioServer.get_bus_effect(bus, i) == muffle:
				AudioServer.remove_bus_effect(bus, i)
		if is_instance_valid(pail):
			pail.queue_free()
		pail = null


func _exit_tree() -> void:
	if inside:
		inside = false
		_wet(false)


func inked() -> void:
	ink = 1.0


# ---------------------------------------------------------------- the bottom of the sea

func _solid(b: Node3D, size: Vector3, pos: Vector3, yaw := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	cs.position = pos
	cs.rotation.y = yaw
	b.add_child(cs)


func _piece(parent: Node3D, model: String, pos: Vector3, yaw := 0.0, s := 1.0, paint := {}) -> MeshInstance3D:
	return Beasts._scenery(parent, "quiet", DressScript.BASE, model, pos, yaw, s, main.quiet.PAINT if paint.is_empty() else paint)


static var _hills := {}

func ground(s: Dictionary, x: float, z: float) -> float:
	## How high the bottom is. Lumpy, with banks coming up all round the outside.
	if not _hills.has(s.id):
		var n := FastNoiseLite.new()
		n.seed = s.seed
		n.frequency = 0.045
		_hills[s.id] = n
	var n: FastNoiseLite = _hills[s.id]
	var h := n.get_noise_2d(x, z) * 1.7 + n.get_noise_2d(x * 3.1 + 50.0, z * 3.1) * 0.35
	for m in s.mounds:
		var d := Vector2(x - m[0], z - m[1]).length() / float(m[2])
		h += float(m[3]) * smoothstep(1.0, 0.12, d + n.get_noise_2d(x * 2.4, z * 2.4 + 90.0) * 0.16)
	var r := Vector2(x, z).length()
	h += smoothstep(27.0, 46.0, r + n.get_noise_2d(x * 1.3 + 20.0, z * 1.3) * 5.0) * (float(s.deep) * 0.78)
	if s.id == "riddance":
		# She made a bit of a dent.
		h -= 1.4 * smoothstep(13.0, 5.0, Vector2(x, z * 0.45).length())
	return h * smoothstep(0.0, 5.0, r + 1.5)


func on(s: Dictionary, x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, ground(s, x, z) + up, z)


func _make(i: int) -> Node3D:
	var s: Dictionary = SITES[i]
	var root := Node3D.new()
	root.position = BASE + Vector3(i * 400.0, 0, 0)
	add_child(root)
	bed = root
	var g := RandomNumberGenerator.new()
	g.seed = s.seed * 31
	_floor(root, s)
	_top(root, s)
	_rocks(root, s, g)
	_corals(root, s, g)
	if s.kelp > 0:
		_kelp(root, s, g)
	for v in s.vents:
		_vent(root, on(s, v.x, v.y))
	for q in [[-9.0, -2.0, 3.0], [7.0, -9.0, 2.4], [-2.0, -20.0, 3.4], [16.0, 6.0, 2.6], [-17.0, -12.0, 2.8], [3.0, 13.0, 2.2]]:
		_beam(root, on(s, q[0], q[1]), q[2], s)
	# The way home: a rope, with a rag on it.
	Toon.add(root, Toon.cyl(0.045, 0.045, s.deep, 6), Color(0.84, 0.74, 0.52), Vector3(0, s.deep * 0.5, 0))
	for k in 4:
		Toon.add(root, Toon.box(Vector3(0.5, 0.26, 0.03)), [Color(0.94, 0.72, 0.28), Color(0.84, 0.28, 0.24)][k % 2], Vector3(0.27, 2.2 + k * (s.deep - 4.0) / 4.0, 0), Vector3(0, k * 40.0, -8))
	var a := origin_of(i)
	main.add_interactable(a + Vector3(0, 1.4, 0), 2.6, "E  Up the rope", come_up, func(): return inside and site == s)
	call("_life_" + str(s.id), root, s, g)
	for k in s.marbles.size():
		var id := "%s%d" % [s.id, k]
		if marbles.has(id):
			continue
		var m: Vector3 = s.marbles[k]
		var at := on(s, m.x, m.z, m.y) if m.y < 3.0 else m
		var ball := Node3D.new()
		ball.position = at
		root.add_child(ball)
		var hue := Color.from_hsv(fmod(k * 0.23 + i * 0.37, 1.0), 0.75, 1.0)
		var glass := Toon.add(ball, Toon.sphere(0.24, 18, 10), Color.WHITE)
		glass.material_override = Toon.unshaded(Color(0.86, 1.0, 1.0, 0.36), true)
		Toon.add(ball, Toon.sphere(0.12, 12, 8), Color.WHITE, Vector3.ZERO, Vector3(0, 0, 40), Vector3(0.45, 1.5, 0.9)).material_override = Toon.unshaded(hue)
		var l := OmniLight3D.new()
		l.light_color = hue
		l.omni_range = 3.0
		l.light_energy = 0.55
		ball.add_child(l)
		balls[id] = ball
	var c := on(s, s.chest.x, s.chest.y)
	main._chest(root.position + c + Vector3(0, 0.02, 0), "reef_" + str(s.id), s.loot[0], s.loot[1])
	return root


func origin_of(i: int) -> Vector3:
	return BASE + Vector3(i * 400.0, 0, 0)


func _floor(root: Node3D, s: Dictionary) -> void:
	var n := 74
	var step := HALF * 2.0 / n
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in n + 1:
		for i in n + 1:
			var x := -HALF + i * step
			var z := -HALF + j * step
			pts.append(on(s, x, z))
			nrm.append(Vector3(ground(s, x - 0.6, z) - ground(s, x + 0.6, z), 1.2, ground(s, x, z - 0.6) - ground(s, x, z + 0.6)).normalized())
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			idx.append_array([a, a + 1, a + n + 2, a, a + n + 2, a + n + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	var sand := Toon.mat_surface(s.sand, 2)
	sand.set_shader_parameter("can_fade", false)
	mi.material_override = sand
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var body := StaticBody3D.new()
	root.add_child(body)
	var cs := CollisionShape3D.new()
	cs.shape = m.create_trimesh_shape()
	body.add_child(cs)
	root.set_meta("body", body)


func _top(root: Node3D, s: Dictionary) -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(150, 150)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/undersea.gdshader")
	m.set_shader_parameter("deep", (s.water as Color).lightened(0.05))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = s.deep
	root.add_child(mi)
	root.set_meta("top", m)


func _rock(heap: Array, root: Node3D, s: Dictionary, g: RandomNumberGenerator, at: Vector3, big: float, solid := true) -> void:
	if solid:
		# Not on top of anything you came for.
		for m in s.marbles + [Vector3(s.chest.x, 0, s.chest.y)] + (s.vents + s.perches).map(func(v): return Vector3(v.x, 0, v.y)):
			if Vector2(m.x - at.x, m.z - at.z).length() < big + 0.9 and at.y - big < ground(s, m.x, m.z) + 1.0:
				return
	var c: Color = (s.rock as Color).lightened(g.randf_range(-0.05, 0.10)).lerp(Color(0.72, 0.42, 0.56), g.randf() * 0.22)
	var tall := g.randf_range(0.75, 1.15) if solid else g.randf_range(1.0, 1.9)
	var tip := Vector3(g.randf_range(-0.22, 0.22), 1.0, g.randf_range(-0.22, 0.22)).normalized()
	heap.append([Transform3D(Basis(Quaternion(Vector3.UP, tip)) * Basis(Vector3.UP, g.randf() * TAU) * Basis.from_scale(Vector3(big, big * tall, big)), at + Vector3(0, big * 0.12, 0)), c])
	if solid:
		var ball := SphereShape3D.new()
		ball.radius = big * 0.80
		main._collider(root.get_meta("body"), at + Vector3(0, big * 0.22, 0), ball)


func _rocks(root: Node3D, s: Dictionary, g: RandomNumberGenerator) -> void:
	var heap: Array = []
	for m in s.mounds:
		for k in 5:
			var a := g.randf() * TAU
			var d: float = m[2] * g.randf_range(0.30, 0.95)
			_rock(heap, root, s, g, on(s, m[0] + cos(a) * d, m[1] + sin(a) * d, -0.2), g.randf_range(0.6, 1.8))
	for k in 58:
		# All round the outside, so that it looks as if there's no more of it.
		var a := k * TAU / 29.0 + g.randf_range(-0.12, 0.12)
		var d := g.randf_range(33.0, 38.0) if k < 29 else g.randf_range(40.0, 45.0)
		_rock(heap, root, s, g, on(s, cos(a) * d, sin(a) * d, -0.6), g.randf_range(2.0, 4.2) if k < 29 else g.randf_range(3.6, 6.0), false)
	if s.id == "tub":
		# A bridge nobody built.
		for k in 11:
			var a := PI * (k + 0.5) / 11.0
			_rock(heap, root, s, g, Vector3(4.5 + cos(a) * 6.2, on(s, 4.5, -15.5).y - 0.8 + sin(a) * 5.0, -15.5 + 0.5 * sin(k * 2.0)), g.randf_range(1.15, 1.6))
	for v in s.vents:
		# A chimney for each lot of bubbles.
		for k in 7:
			var a := k * TAU / 7.0
			_rock(heap, root, s, g, on(s, v.x + sin(a) * 0.85, v.y + cos(a) * 0.85, -0.05), g.randf_range(0.30, 0.52), false)
	for k in 4:
		var some: Array = []
		for i in range(k, heap.size(), 4):
			some.append(heap[i])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = Toon.model("rock_" + "abcd"[k])
		mm.instance_count = some.size()
		for i in some.size():
			mm.set_instance_transform(i, some[i][0])
			mm.set_instance_color(i, Color(some[i][1], 1.0))
		var m := Toon.mat_surface(Color.WHITE, 3)
		m.set_shader_parameter("tinted", true)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m
		root.add_child(mi)


func _batch(root: Node3D, model: String, list: Array, sway := 0.0, far := 60.0, split := false) -> void:
	## list: [where, how big, which way, colour]
	if list.is_empty():
		return
	if list.size() > 12 and not split:
		# In patches, so that the far ones can be drawn plainer and the ones behind you not at all.
		var patches := {}
		for q in list:
			var cell := Vector2i(roundi(q[0].x / 23.0), roundi(q[0].z / 23.0))
			if not patches.has(cell):
				patches[cell] = []
			patches[cell].append(q)
		for cell in patches:
			_batch(root, model, patches[cell], sway, far, true)
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Toon.model(model)
	mm.instance_count = list.size()
	for i in list.size():
		var q: Array = list[i]
		var up: Vector3 = q[4] if q.size() > 4 else Vector3.UP
		mm.set_instance_transform(i, Transform3D((Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, q[2])).scaled(Vector3.ONE * q[1]), q[0]))
		mm.set_instance_color(i, Color(q[3].r, q[3].g, q[3].b, 1.0))
	var m := ShaderMaterial.new()
	m.shader = Toon.DOUBLE_SHADER
	m.set_shader_parameter("tinted", true)
	m.set_shader_parameter("surface", 0)
	m.set_shader_parameter("grain", 0.05)
	m.set_shader_parameter("can_fade", list[0][1] > 0.4)
	if sway > 0.0:
		m.set_shader_parameter("sway", sway)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.visibility_range_end = far
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if model == "rf_table" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


const HUES := {
	"rf_fan": [Color(0.86, 0.26, 0.56), Color(0.62, 0.34, 0.86), Color(0.98, 0.56, 0.22), Color(0.94, 0.80, 0.34)],
	"rf_brain": [Color(0.52, 0.76, 0.42), Color(0.90, 0.76, 0.40), Color(0.80, 0.54, 0.62)],
	"rf_stag": [Color(0.98, 0.84, 0.64), Color(0.72, 0.62, 0.96), Color(0.98, 0.56, 0.60), Color(0.42, 0.78, 0.90)],
	"rf_table": [Color(0.30, 0.68, 0.70), Color(0.86, 0.62, 0.42), Color(0.68, 0.52, 0.80)],
	"rf_tubes": [Color(0.98, 0.80, 0.26), Color(0.74, 0.42, 0.88), Color(0.96, 0.46, 0.34)],
	"rf_anem": [Color(0.98, 0.70, 0.80), Color(0.70, 0.96, 0.78), Color(0.90, 0.82, 1.0)],
}


func _corals(root: Node3D, s: Dictionary, g: RandomNumberGenerator) -> void:
	var lots := {}
	for k in HUES:
		lots[k] = []
	var thick: float = {"tub": 1.0, "grass": 0.45, "riddance": 0.55}[s.id]
	var dull: float = {"tub": 0.0, "grass": 0.28, "riddance": 0.22}[s.id]
	var taken: Array = []
	var sow := func(x: float, z: float) -> void:
		var kind: String = ["rf_fan", "rf_fan", "rf_brain", "rf_stag", "rf_stag", "rf_table", "rf_tubes", "rf_tubes", "rf_anem"][g.randi() % 9]
		var at := on(s, x, z, -0.05)
		if at.y > s.deep - 3.0 or Vector2(x, z).length() < 3.4:
			return
		var c: Color = HUES[kind][g.randi() % HUES[kind].size()]
		c = c.lerp(Color(0.40, 0.55, 0.55), dull)
		var up := Vector3(ground(s, x - 0.6, z) - ground(s, x + 0.6, z), 2.4, ground(s, x, z - 0.6) - ground(s, x, z + 0.6)).normalized()
		var big: float = {"rf_fan": 1.5, "rf_brain": 1.7, "rf_stag": 1.6, "rf_table": 1.7, "rf_tubes": 1.4, "rf_anem": 1.5}[kind] * g.randf_range(0.65, 1.35)
		var wide: float = big * {"rf_fan": 0.42, "rf_brain": 0.42, "rf_stag": 0.42, "rf_table": 0.62, "rf_tubes": 0.32, "rf_anem": 0.34}[kind]
		for q in taken:
			if q[0].distance_to(at) < (q[1] + wide) * 0.92:
				return
		taken.append([at, wide])
		lots[kind].append([at, big, g.randf() * TAU, c, up])
	for m in s.mounds:
		for k in int(34 * thick):
			var a := g.randf() * TAU
			var d: float = m[2] * sqrt(g.randf()) * 1.05
			sow.call(m[0] + cos(a) * d, m[1] + sin(a) * d)
	for k in int(150 * thick):
		var a := g.randf() * TAU
		var d := g.randf_range(24.0, 38.0)
		sow.call(cos(a) * d, sin(a) * d)
	for k in int(70 * thick):
		# Little clumps out on the flat.
		var a := g.randf() * TAU
		var d := g.randf_range(5.0, 25.0)
		for n in 3:
			sow.call(cos(a) * d + g.randfn(0, 0.8), sin(a) * d + g.randfn(0, 0.8))
	for k in lots:
		_batch(root, k, lots[k], {"rf_fan": 0.035, "rf_anem": 0.12}.get(k, 0.0))
	root.set_meta("anems", lots["rf_anem"])
	var turf: Array = []
	for k in int(s.grass) / 6:
		var mid := Vector2(g.randf_range(-30, 30), g.randf_range(-30, 30))
		for n in 6:
			var q := mid + Vector2(g.randfn(0, 0.9), g.randfn(0, 0.9))
			if q.length() < 34.0 and q.length() > 1.5:
				turf.append([on(s, q.x, q.y, -0.03), g.randf_range(0.8, 1.7), g.randf() * TAU, Color(0.36, 0.70, 0.36).lerp(Color(0.62, 0.78, 0.34), g.randf())])
	_batch(root, "rf_grass", turf, 0.22, 42.0)
	var stars: Array = []
	for k in 9:
		var a := g.randf() * TAU
		var d := g.randf_range(5.0, 27.0)
		stars.append([on(s, cos(a) * d, sin(a) * d, 0.0), g.randf_range(0.7, 1.3), g.randf() * TAU, [Color(0.96, 0.50, 0.28), Color(0.86, 0.30, 0.40), Color(0.60, 0.44, 0.88)][k % 3]])
	_batch(root, "rf_star", stars, 0.0, 34.0)
	var bits: Array = []
	var shells: Array = []
	for k in 260:
		var a := g.randf() * TAU
		var d := g.randf_range(1.5, 30.0)
		var c: Color = [(s.rock as Color).lightened(0.1), (s.sand as Color).darkened(0.25), Color(0.94, 0.86, 0.80), Color(0.92, 0.66, 0.58)][g.randi() % 4]
		(bits if k % 3 else shells).append([on(s, cos(a) * d, sin(a) * d, -0.01), g.randf_range(0.14, 0.42), g.randf() * TAU, c if k % 3 else [Color(0.98, 0.84, 0.76), Color(0.94, 0.56, 0.48), Color(0.80, 0.62, 0.86)][k / 3 % 3]])
	_batch(root, "rf_pebble", bits, 0.0, 30.0)
	_batch(root, "rf_shell", shells, 0.0, 30.0)
	root.set_meta("stars", stars)


func _kelp(root: Node3D, s: Dictionary, g: RandomNumberGenerator) -> void:
	var lots := {}
	for i in int(s.kelp):
		var p := Vector2(g.randf_range(-32, 32), g.randf_range(-32, 32))
		if p.length() < 5.0 or p.length() > 33.0:
			continue
		var clear := true
		for v in s.vents:
			clear = clear and v.distance_to(p) > 2.2
		if clear:
			var high: float = g.randf_range(2.2, 4.2) if s.id == "grass" else g.randf_range(1.2, 2.2)
			var cell := Vector3i(i % 4, roundi(p.x / 23.0), roundi(p.y / 23.0))
			if not lots.has(cell):
				lots[cell] = []
			root.set_meta("stalks", root.get_meta("stalks", []) + [Transform3D(Basis(), on(s, p.x, p.y))])
			lots[cell].append(Transform3D(Basis(Vector3.UP, g.randf() * TAU).scaled(Vector3(high * 0.62, high, high * 0.62)), on(s, p.x, p.y, -0.1)))
	var mats: Array = []
	for k in 4:
		var paint: Dictionary = main.quiet.PAINT.duplicate()
		paint[6] = [Color(0.42, 0.62, 0.22), Color(0.52, 0.60, 0.20), Color(0.32, 0.56, 0.26), Color(0.60, 0.58, 0.24)][k]
		paint[2] = (paint[6] as Color).darkened(0.25)
		mats.append(Toon.mat_pal(Beasts._pal(DressScript.BASE, paint)))
		mats[k].set_shader_parameter("sway", 0.045)
	for cell in lots:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Toon.model(["kelp_a", "kelp_b"][cell.x % 2])
		mm.instance_count = lots[cell].size()
		for i in lots[cell].size():
			mm.set_instance_transform(i, lots[cell][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mats[cell.x]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)


func perches() -> Array:
	## Where a shy person might sit.
	return site.get("perches", []).map(func(q): return on(site, q.x, q.y, 0.02))


func _sign(root: Node3D, s: Dictionary, x: float, z: float, up: float, yaw: float, text: String, wrong := false) -> void:
	## Nettie lets these down on a bit of string. It's as near as she's allowed.
	var n := Node3D.new()
	n.position = on(s, x, z, up)
	n.rotation = Vector3(0, yaw, PI + 0.06 if wrong else 0.05 * sin(x * 3.0))
	root.add_child(n)
	var wide := 0.0
	for line in text.split("\n"):
		wide = maxf(wide, line.length() * 0.125 + 0.4)
	var high := 0.36 * text.split("\n").size() + 0.22
	Toon.add(n, Toon.box(Vector3(wide, high, 0.06)), Color.WHITE, Vector3.ZERO).material_override = Toon.mat_surface(Color(0.86, 0.76, 0.56), 4)
	for side in [0.0, PI]:
		var l := Label3D.new()
		l.text = text
		l.font = preload("res://fonts/PirataOne-Regular.ttf")
		l.font_size = 64
		l.pixel_size = 0.0050
		l.modulate = Color(0.58, 0.14, 0.12)
		l.outline_size = 0
		l.position = Vector3(0, 0, 0.04 if side == 0.0 else -0.04)
		l.rotation.y = side
		n.add_child(l)
	var line_up: float = s.deep - n.position.y
	for x_ in [-0.4, 0.4]:
		var cord := Toon.add(root, Toon.cyl(0.012, 0.012, line_up, 5), Color(0.90, 0.84, 0.66), n.position + Vector3(cos(yaw), 0, -sin(yaw)) * wide * x_ + Vector3(0, line_up * 0.5, 0))
		cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# And a stone, so it stays put.
	Toon.add(root, Toon.cyl(0.012, 0.012, 0.5, 5), Color(0.90, 0.84, 0.66), n.position - Vector3(0, high * 0.5 + 0.25, 0))
	Toon.add(root, Toon.model("rf_pebble"), Color(0.52, 0.54, 0.58), n.position - Vector3(0, high * 0.5 + 0.56, 0), Vector3.ZERO, Vector3.ONE * 0.5)


func _hat(root: Node3D, item: String, at: Vector3, tip: Vector3, s := 1.0) -> void:
	var h := Gear.make(root, item)
	var mid := h.mesh.get_aabb().get_center()
	h.transform = Transform3D(Basis.from_euler(tip).scaled(Vector3.ONE * s), at) * Transform3D(Basis(), -mid)
	look_at.append(["hats", root, func(): return at])


func _vent(root: Node3D, v: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 34
	p.lifetime = 4.2
	p.preprocess = 4.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.35
	p.direction = Vector3.UP
	p.spread = 7.0
	p.gravity = Vector3(0, 0.6, 0)
	p.initial_velocity_min = 1.3
	p.initial_velocity_max = 2.4
	p.scale_amount_min = 0.35
	p.scale_amount_max = 1.2
	p.mesh = main.quiet._bubble_mesh(0.15)
	p.position = v + Vector3(0, 0.3, 0)
	root.add_child(p)


func _beam(root: Node3D, foot: Vector3, r: float, s: Dictionary) -> void:
	var mi := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	var high: float = s.deep - foot.y + 2.0
	cy.top_radius = r * 0.45
	cy.bottom_radius = r
	cy.height = high
	cy.radial_segments = 24
	cy.rings = 1
	cy.cap_top = false
	cy.cap_bottom = false
	mi.mesh = cy
	mi.material_override = Kit.fx_mat("dg_shaft", {"tint": (s.water as Color).lightened(0.55), "strength": 0.24 * float(s.sun), "half_len": high * 0.5, "blades": 0.0, "blade_spin": 0.0})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = foot + Vector3(high * 0.10, high * 0.5 - 0.2, 0.8)
	mi.rotation_degrees = Vector3(6, 0, -12)
	root.add_child(mi)
	root.set_meta("beams", root.get_meta("beams", []) + [mi])


# ---------------------------------------------------------------- who lives there

func _shoal(root: Node3D, id: String, kind: String, many: int, a: Color, b: Color, mid: Vector3, round_: Vector3, pace: float, spread: float, big := 1.0) -> void:
	var f := ShoalScript.new()
	f.level = self
	f.id = id
	f.kind = kind
	f.many = many
	f.first = a
	f.second = b
	f.mid = mid
	f.round_ = round_
	f.pace = pace
	f.spread = spread
	f.big = big
	root.add_child(f)
	if id != "":
		look_at.append([id, root, f.middle])


func _critter(root: Node3D, id: String, kind: String, mid: Vector3, room := 10.0) -> Node3D:
	var c := CritterScript.new()
	c.main = main
	c.level = self
	c.kind = kind
	c.id = id
	c.mid = mid
	c.room = room
	root.add_child(c)
	look_at.append([id, root, c.seen_at])
	return c


func _life_tub(root: Node3D, s: Dictionary, _g: RandomNumberGenerator) -> void:
	_shoal(root, "plate", "rf_fish_a", 22, Color(1.0, 0.86, 0.24), Color(0.16, 0.16, 0.26), on(s, -11, -9, 4.6), Vector3(7, 1.0, 6), 1.3, 1.0, 1.35)
	_shoal(root, "plate", "rf_fish_a", 16, Color(0.36, 0.72, 0.98), Color(0.98, 0.92, 0.40), on(s, 13, -12, 3.6), Vector3(8, 1.2, 7), 1.6, 0.9, 1.2)
	_shoal(root, "", "rf_fish_c", 34, Color(0.80, 0.92, 0.96), Color(0.24, 0.56, 0.78), Vector3(0, 8.2, -4), Vector3(17, 1.3, 14), 3.2, 1.3, 1.1)
	_shoal(root, "", "rf_fish_a", 14, Color(0.98, 0.46, 0.56), Color(1.0, 0.94, 0.86), on(s, 19, 10, 2.6), Vector3(5, 0.7, 5), 1.1, 0.8, 1.0)
	# Somebody at home in the three biggest stinging things.
	var homes: Array = root.get_meta("anems").filter(func(q): return q[0].y < 6.5 and Vector2(q[0].x, q[0].z).length() < 27.0)
	homes.sort_custom(func(a, b): return a[1] > b[1])
	for i in mini(4, homes.size()):
		_shoal(root, "landlady", "rf_fish_d", 4, Color(1.0, 0.52, 0.16), Color(1.0, 0.98, 0.94), homes[i][0] + Vector3(0, 0.75, 0), Vector3(0.35, 0.10, 0.35), 0.25, 0.26, 1.0)
	_critter(root, "gran", "turtle", Vector3(0, 7.0, -4), 15.0)
	_critter(root, "horse", "seahorse", on(s, -5.0, 6.5, 1.0), 0.8)
	_critter(root, "horse", "seahorse", on(s, 9.0, 17.0, 1.1), 0.7)
	_critter(root, "orange", "puffer", on(s, 7.0, -4.0, 1.9), 3.0)
	_critter(root, "orange", "puffer", on(s, -17.0, -1.0, 2.2), 2.6)
	for q in root.get_meta("stars"):
		var at: Vector3 = q[0]
		look_at.append(["star", root, func(): return at])
	_sign(root, s, 4.2, 4.6, 1.5, 0.5, "HELLO FISH")
	_sign(root, s, -9.5, -1.0, 1.6, -0.5, "THIS WAY UP", true)
	_sign(root, s, 13.0, 1.5, 1.5, -0.9, "I'M NETTIE. I'M NINE.\nWHAT ARE YOU?")
	_sign(root, s, 2.0, -9.5, 1.5, 0.1, "BRIDGE. (NOT MINE)")
	# And the bath.
	var tin := Color(0.86, 0.88, 0.90)
	var tub := Node3D.new()
	tub.position = on(s, -7.0, 12.0, 0.1)
	tub.rotation = Vector3(0.10, 0.7, 0.16)
	root.add_child(tub)
	Toon.add(tub, Toon.sphere(1.0, 24, 12), tin, Vector3(0, 0.45, 0), Vector3.ZERO, Vector3(0.80, 0.62, 1.45))
	Toon.add(tub, Toon.torus(0.93, 1.08, 30, 8), tin.lightened(0.05), Vector3(0, 0.72, 0), Vector3.ZERO, Vector3(0.80, 1.0, 1.42))
	Toon.add(tub, Toon.sphere(0.92, 22, 8), Color(0.30, 0.42, 0.46), Vector3(0, 0.72, 0), Vector3.ZERO, Vector3(0.78, 0.06, 1.40))
	Toon.add(tub, Toon.cyl(0.05, 0.05, 0.5, 8), Color(0.94, 0.74, 0.34), Vector3(0, 0.98, 1.34))
	Toon.add(tub, Toon.cyl(0.05, 0.05, 0.36, 8), Color(0.94, 0.74, 0.34), Vector3(0, 1.20, 1.18), Vector3(90, 0, 0))


func _life_grass(root: Node3D, s: Dictionary, _g: RandomNumberGenerator) -> void:
	_shoal(root, "spoons", "rf_fish_c", 46, Color(0.86, 0.92, 0.88), Color(0.36, 0.56, 0.52), Vector3(-4, 7.5, -4), Vector3(16, 1.6, 13), 3.6, 1.4, 1.25)
	_shoal(root, "best", "rf_fish_b", 9, Color(0.96, 0.96, 0.98), Color(0.12, 0.12, 0.18), on(s, 13, 2, 3.4), Vector3(6, 0.8, 7), 0.8, 1.1, 2.0)
	_shoal(root, "", "rf_fish_a", 18, Color(0.90, 0.62, 0.30), Color(0.40, 0.20, 0.22), on(s, -20, 8, 3.0), Vector3(6, 1.0, 6), 1.3, 1.0, 1.2)
	_critter(root, "arms", "octopus", perches()[0])
	_sign(root, s, -3.6, 4.4, 1.6, -0.5, "MIND THE GRASS")
	_sign(root, s, 3.0, -9.0, 1.6, 0.3, "IF YOU CAN SEE HIM\nHE CAN SEE YOU")
	_sign(root, s, 16.0, -1.0, 1.6, -0.9, "LOST: MARBLES.\nFOUND: HATS.")
	# Everybody's who ever leaned over the side to have a look.
	var stalks: Array = root.get_meta("stalks", [])
	var kinds := ["hat_straw", "hat_sailor", "hat_tricorn", "hat_bowler", "hat_straw", "hat_bicorne", "hat_sailor", "hat_bowler", "hat_tricorn", "hat_sailor", "hat_horned"]
	for i in kinds.size():
		var stalk: Transform3D = stalks[(i * 17 + 3) % stalks.size()]
		_hat(root, kinds[i], stalk.origin + Vector3(0.12 * sin(i * 2.0), 1.3 + 0.9 * (i % 4), 0.12 * cos(i * 2.0)), Vector3(0.35 * sin(i * 1.7), i * 1.3, 0.35 * cos(i * 2.3)), 1.15)
	_hat(root, "hat_straw", on(s, 8.0, 3.0, 0.16), Vector3(0.1, 0.5, 0.1), 1.2)
	_hat(root, "hat_tricorn", on(s, -5.0, 9.0, 0.16), Vector3(0.0, 2.0, 0.2), 1.2)
	_critter(root, "him", "snapfin", Vector3(4, 7.0, -16), 13.0)
	_critter(root, "mouth", "clam", on(s, 6.0, 20.0, -0.1))
	_critter(root, "mouth", "clam", on(s, -23.0, -9.0, -0.1))
	for q in [Vector3(-9, 6.0, 5), Vector3(8, 8.5, -13), Vector3(18, 6.5, 6), Vector3(-17, 8.0, -20)]:
		var j := JellyScript.new()
		j.main = main
		j.level = self
		j.position = q
		root.add_child(j)
		look_at.append(["lamp", root, func(): return j.position])


func _life_riddance(root: Node3D, s: Dictionary, _g: RandomNumberGenerator) -> void:
	_ship(root, s)
	_sign(root, s, 7.5, 5.0, 1.7, 0.9, "SORRY ABOUT YOUR BOAT")
	_sign(root, s, -8.5, 9.0, 1.7, -0.6, "I'VE NEVER BEEN ON A BOAT.\nIS IT USUALLY LIKE THIS?")
	# What fell off on the way down.
	var iron := Beasts._pal(DressScript.BASE, {7: Color(0.36, 0.20, 0.20), 11: Color(0.20, 0.24, 0.26), 9: Color(0.50, 0.46, 0.32)})
	for q in [[9.5, -4.0, 0.7, 0.10], [-9.0, 3.0, 2.4, -0.12], [12.0, 6.5, 4.0, 0.2], [-11.5, -8.0, 5.2, 0.05]]:
		var gun := Toon.sculpt(root, "naval_gun", iron, on(s, q[0], q[1], 0.22))
		gun.scale = Vector3.ONE * 1.35
		gun.rotation = Vector3(q[3], q[2], 0.4)
	for q in [[7.0, -8.0, 0.4], [-7.0, -9.5, 1.8], [10.5, 1.0, 2.9], [-10.0, 6.0, 0.9], [5.5, 14.0, 2.2]]:
		var keg := Toon.add(root, Toon.model("barrel_body"), Color(0.40, 0.33, 0.25), on(s, q[0], q[1], 0.25), Vector3(84, rad_to_deg(q[2]), 0), Vector3.ONE * 1.1)
		Toon.add(keg, Toon.model("barrel_hoops"), Color(0.24, 0.26, 0.26))
	_hat(root, "hat_bicorne", on(s, 3.0, 16.0, 0.16), Vector3(0.0, 1.0, 0.1), 1.2)
	_shoal(root, "", "rf_fish_c", 40, Color(0.74, 0.84, 0.94), Color(0.20, 0.34, 0.56), Vector3(0, 11.0, 0), Vector3(18, 2.0, 16), 3.4, 1.5, 1.2)
	_shoal(root, "", "rf_fish_b", 8, Color(0.98, 0.84, 0.42), Color(0.18, 0.22, 0.44), Vector3(6, 6.5, 4), Vector3(8, 1.0, 10), 0.9, 1.1, 1.8)
	_critter(root, "blanket", "ray", Vector3(0, 13.5, 0), 21.0)
	_critter(root, "moon", "moonfish", Vector3(-6, 12.0, 8), 13.0)
	_critter(root, "rich", "gildfin", Vector3(8, 7.0, -12), 12.0)
	_critter(root, "rich", "gildfin", Vector3(-12, 8.5, 2), 9.0)


func _ship(root: Node3D, s: Dictionary) -> void:
	## Down by the head, over on her side a bit, and not at all sorry.
	var ship := Node3D.new()
	ship.transform = Transform3D(Basis.from_euler(Vector3(0.10, 0.35, 0.24)), Vector3(0, 2.2, 0))
	root.add_child(ship)
	var body := StaticBody3D.new()
	ship.add_child(body)
	var hull := Node3D.new()
	hull.scale = Vector3(1.15, 1.1, 1.05)
	ship.add_child(hull)
	var wood := Color(0.30, 0.32, 0.28)
	for q in [["galleon_hull", wood], ["galleon_band", Color(0.44, 0.24, 0.24)], ["galleon_rail", wood.lightened(0.08)]]:
		Toon.add(hull, Toon.model(q[0]), q[1], Vector3(0, -2.3, -1.6), Vector3.ZERO, Vector3(7.0, 4.6, 27.0)).visibility_range_end = 0.0
	var paint := {2: Color(0.36, 0.50, 0.38), 3: Color(0.44, 0.44, 0.36), 4: Color(0.24, 0.24, 0.22), 5: Color(0.55, 0.95, 0.80, 1.2), 7: Color(0.40, 0.22, 0.24), 8: Color(0.58, 0.60, 0.36), 11: Color(0.20, 0.22, 0.24)}
	for q in [["maw_trim", Vector3.ZERO, 1.0], ["maw_deck", Vector3.ZERO, 1.0], ["maw_stern", Vector3(0, 0, 11.86), 2.3]]:
		Beasts._scenery(hull, "isle", DressScript.BASE, q[0], q[1], 0.0, q[2], paint)
	_solid(body, Vector3(7.3, 4.6, 23.4), Vector3(0, -2.3, 0))
	_solid(body, Vector3(7.3, 0.9, 4.9), Vector3(0, 0.44, 9.1))
	for x in [-1.0, 1.0]:
		_solid(body, Vector3(0.2, 1.0, 22.0), Vector3(3.55 * x, 0.6, -1.0))
	# One mast stood, one mast down, and what's left of the washing.
	Toon.add(ship, Toon.cyl(0.18, 0.28, 9.0, 10), wood.darkened(0.1), Vector3(0, 4.4, -6.0))
	Toon.add(ship, Toon.cyl(0.10, 0.12, 6.4, 8), wood.darkened(0.1), Vector3(0, 6.6, -6.0), Vector3(0, 12, 84))
	var rag := Toon.add(ship, Toon.model("maw_sail"), Color(0.52, 0.56, 0.48), Vector3(0.2, 4.4, -5.7), Vector3(0, 180, 0), Vector3(5.6, 3.8, 1.6))
	rag.material_override = Toon.mat_cloth(Color(0.52, 0.56, 0.48), Color(0.34, 0.36, 0.36), Color(0, 0, 0, 0), 6.0, 3, Color(0.3, 0.3, 0.3), true)
	Toon.add(ship, Toon.cyl(0.16, 0.26, 10.5, 10), wood.darkened(0.1), Vector3(5.2, -0.6, 3.6), Vector3(18, 0, 74))
	Toon.add(ship, Toon.cyl(0.24, 0.30, 1.3, 10), wood.darkened(0.1), Vector3(0, 0.6, 1.4), Vector3(4, 0, 8))
	for q in [[Vector3(-2.7, 0.45, -8.5), 20.0], [Vector3(2.6, 0.45, -2.4), 100.0], [Vector3(-2.6, 0.45, 3.6), 200.0]]:
		Toon.add(ship, Toon.model("barrel_body"), Color(0.36, 0.34, 0.28), q[0], Vector3(90, q[1], 0), Vector3.ONE * 0.95)
	Beasts._scenery(ship, "isle", DressScript.BASE, "anchor_iron", Vector3(-4.6, -3.4, -10.5), 0.7, 1.4, paint)
	var plate := Label3D.new()
	plate.text = "GOOD RIDDANCE"
	plate.font = preload("res://fonts/PirataOne-Regular.ttf")
	plate.font_size = 96
	plate.pixel_size = 0.0058
	plate.modulate = Color(0.86, 0.84, 0.52)
	plate.outline_modulate = Color(0.10, 0.14, 0.12)
	plate.outline_size = 14
	plate.position = Vector3(0, 1.08, 12.95)
	ship.add_child(plate)
	# In the stern windows, one each.
	for q in [Vector3(-1.75, -0.35, 12.5), Vector3(1.75, -0.35, 12.5), Vector3(0, -1.7, 12.6)]:
		var e := MorayScript.new()
		e.main = main
		e.level = self
		e.position = q
		e.rotation.y = PI
		ship.add_child(e)
		look_at.append(["stairs", root, func(): return root.to_local(e.global_position) if e.visible and e.mode != "hide" else Vector3(0, -99, 0)])
	# Things have moved in.
	var lots := {"rf_fan": [], "rf_tubes": [], "rf_anem": [], "rf_stag": []}
	var g := RandomNumberGenerator.new()
	g.seed = 4
	for i in 46:
		var side := -1.0 if i % 2 else 1.0
		var z := g.randf_range(-12.0, 11.0)
		var at := Vector3(3.7 * side + g.randf_range(-0.5, 0.1) * side, g.randf_range(-0.2, 1.0), z) if i < 26 else Vector3(g.randf_range(-3.0, 3.0), 0.0 if z < 6.6 else 0.9, z)
		var k: String = lots.keys()[g.randi() % 4]
		var c: Color = HUES[k][g.randi() % HUES[k].size()]
		var out := Vector3(side * 0.8, 1.0, 0).normalized() if i < 26 else Vector3.UP
		lots[k].append([ship.transform * at, g.randf_range(0.6, 1.25), g.randf() * TAU, c.lerp(Color(0.4, 0.55, 0.6), 0.18), (ship.transform.basis * out).normalized()])
	for k in lots:
		_batch(root, k, lots[k], {"rf_fan": 0.035, "rf_anem": 0.12}.get(k, 0.0))


# ---------------------------------------------------------------- breathing, and looking

func objective() -> String:
	var n := 0
	for m in marbles:
		n += 1 if str(m).begins_with(site.id) else 0
	var k := 0
	var all := 0
	for id in BOOK:
		if BOOK[id][2] == site.id:
			all += 1
			k += 1 if book.has(id) else 0
	return "%s:  %d of %d things seen,  %d of 5 marbles" % [site.name, k, all, n]


func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 1
	ui.visible = false
	add_child(ui)
	dial = Control.new()
	dial.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dial.draw.connect(_draw_air)
	ui.add_child(dial)
	bubbles = CPUParticles3D.new()
	bubbles.amount = 12
	bubbles.lifetime = 2.2
	bubbles.local_coords = false
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bubbles.emission_sphere_radius = 0.2
	bubbles.direction = Vector3.UP
	bubbles.spread = 22.0
	bubbles.gravity = Vector3(0, 1.4, 0)
	bubbles.initial_velocity_min = 0.7
	bubbles.initial_velocity_max = 1.4
	bubbles.scale_amount_min = 0.2
	bubbles.scale_amount_max = 0.7
	bubbles.mesh = main.quiet._bubble_mesh(0.15)
	bubbles.emitting = false
	add_child(bubbles)
	specks = CPUParticles3D.new()
	specks.amount = 110
	specks.lifetime = 8.0
	specks.preprocess = 8.0
	specks.local_coords = false
	specks.emitting = false
	specks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	specks.emission_box_extents = Vector3(13, 5, 13)
	specks.direction = Vector3(0.4, -0.3, 0.2)
	specks.spread = 80.0
	specks.gravity = Vector3.ZERO
	specks.initial_velocity_min = 0.05
	specks.initial_velocity_max = 0.3
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	q.material = Toon.soft(Color(0.86, 1.0, 0.96, 0.55))
	specks.mesh = q
	add_child(specks)
	glow = DirectionalLight3D.new()
	glow.light_color = Color(0.90, 1.0, 0.96)
	glow.rotation_degrees = Vector3(-68, 28, 0)
	glow.shadow_enabled = true
	glow.directional_shadow_max_distance = 40.0
	glow.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	glow.visible = false
	add_child(glow)
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.84, 0.56)
	lamp.omni_range = 9.0
	lamp.light_energy = 0.0
	add_child(lamp)


func _draw_air() -> void:
	var most: float = HOLDS[bucket]
	var n := int(most / 6.0)
	var left := air / most * n
	var low := air < 11.0
	var beat := absf(sin(clock * 5.0)) if low else 0.0
	var o := Vector2(dial.size.x * 0.5 - 11.5 * (mini(n, 15) - 1), 74)
	for i in n:
		var c := o + Vector2((i % 15) * 23.0, sin(clock * 2.0 + i * 0.7) * 1.8 + 24.0 * (i / 15))
		var f := clampf(left - i, 0.0, 1.0)
		dial.draw_circle(c, 9.6, Color(0.02, 0.10, 0.13, 0.62))
		if f > 0.0:
			var col := Color(0.62, 0.95, 1.0).lerp(Color(1.0, 0.45, 0.35), beat)
			dial.draw_circle(c, 8.4 * (0.45 + 0.55 * f), Color(col, 0.55))
			dial.draw_arc(c, 8.4 * (0.45 + 0.55 * f), 0.0, TAU, 20, Color(col.lightened(0.4), 0.95), 1.7, true)
			dial.draw_circle(c + Vector2(-3, -3.2) * f, 2.0 * f, Color(1, 1, 1, 0.9))
	if low:
		dial.draw_rect(Rect2(Vector2.ZERO, dial.size), Color(0.02, 0.04, 0.10, 0.22 * beat + 0.08))
	if ink > 0.0:
		# Mister Arms was here.
		for k in 9:
			var at := Vector2(dial.size.x * (0.12 + 0.76 * fmod(k * 0.382, 1.0)), dial.size.y * (0.15 + 0.7 * fmod(k * 0.618, 1.0)))
			dial.draw_circle(at, (90.0 + 50.0 * fmod(k * 0.7, 1.0)) * minf(ink * 1.4, 1.0), Color(0.06, 0.04, 0.10, 0.62 * ink))


func _process(delta: float) -> void:
	for f in floats:
		var at: Vector3 = f[1]
		var h: float = main.wave_height(at.x, at.z)
		f[0].position.y = at.y + h * (0.35 if f[2] == 0.0 else 0.95)
		if f[2] > 0.0:
			f[0].rotation = Vector3(0.10 * sin(clock * 1.1 + at.x), 0, 0.10 * cos(clock * 0.9 + at.z))
	clock += delta
	var near: float = main.player.global_position.distance_to(floats[0][1])
	if nettie.is_processing() != (near < 70.0):
		nettie.set_process(near < 70.0)
	if near < 70.0:
		var to: Vector3 = main.player.global_position - nettie.global_position
		nettie.act = "wave" if near > 7.0 and bucket == 0 else "idle"
		if near < 16.0:
			nettie.rotation.y = lerp_angle(nettie.rotation.y, atan2(-to.x, -to.z) - raft.rotation.y, clampf(3.0 * delta, 0.0, 1.0))
	if inside and not main.in_cave:
		# Carried home, one way or another.
		inside = false
		_wet(false)
		main.apply_hat()
	bubbles.emitting = false
	specks.emitting = inside
	glow.visible = inside
	if not inside:
		return
	dial.queue_redraw()
	ink = maxf(ink - delta * 0.28, 0.0)
	var dark: float = main.night
	var env: Environment = main.env
	var water: Color = site.water
	water = water.lerp(Color(water.r * 0.10, water.g * 0.18, water.b * 0.30), dark)
	# A plain background comes out paler than fog of the same colour.
	env.background_color = Color(pow(water.r, 1.65), pow(water.g, 1.65), pow(water.b, 1.65))
	env.fog_light_color = water
	env.fog_density = site.fog
	env.ambient_light_color = water.lightened(0.45)
	env.ambient_light_energy = lerpf(0.46, 0.30, dark)
	env.adjustment_saturation = 1.14
	glow.light_energy = lerpf(site.sun, 0.16, dark)
	RenderingServer.global_shader_parameter_set("sea_light", lerpf(0.62 * site.sun, 0.08, dark))
	bed.get_meta("top").set_shader_parameter("deep", water.lightened(0.05))
	bed.get_meta("top").set_shader_parameter("bright", Color(0.80, 1.0, 0.98).lerp(Color(0.16, 0.26, 0.44), dark))
	for b in bed.get_meta("beams", []):
		b.visible = dark < 0.6
	var cam: Vector3 = main.cam_rig.global_position
	specks.global_position = cam
	var p: CharacterBody3D = main.player
	var head := p.global_position + Vector3(0, 1.7, 0)
	bubbles.global_position = head
	bubbles.emitting = fmod(clock, 2.4) < 0.7 and p.health > 0
	if fmod(clock, 2.4) < delta and p.health > 0 and main.state == "play":
		main.play_sfx("blub")
	lamp.global_position = head + Vector3(0, 0.5, 0)
	lamp.light_energy = 1.7 if bucket >= 3 else 0.0
	if main.state != "play" or p.health <= 0:
		return
	var l := here()
	if l.y > site.deep - 1.7:
		come_up()
		return
	# Only so much rope.
	var out := Vector2(l.x, l.z).length()
	if out > ROPE:
		var back := Vector3(-l.x, 0, -l.z).normalized()
		p.velocity += back * (out - ROPE) * 9.0 * delta
		p.global_position += back * minf(out - ROPE, 1.0) * 5.0 * delta
	_collect(l)
	_watch(delta, cam)
	var fresh := Vector2(l.x, l.z).length() < 1.5
	for v in site.vents:
		if Vector2(l.x - v.x, l.z - v.y).length() < 1.6 and l.y < ground(site, v.x, v.y) + 7.0:
			fresh = true
	if fresh:
		if air < HOLDS[bucket] - 1.0 and fmod(clock, 0.45) < delta:
			main.play_sfx("glug")
		air = minf(air + delta * 26.0, HOLDS[bucket])
		gasp = 0.0
		return
	air = maxf(air - delta, 0.0)
	if air < 11.0:
		beep -= delta
		if beep <= 0.0:
			beep = lerpf(0.35, 1.1, air / 11.0)
			main.play_sfx("tick")
	if air <= 0.0:
		gasp += delta
		if gasp > 1.6:
			gasp = 0.0
			p.invuln = 0.0
			p.take_damage(1, Vector3.ZERO, true)


func _collect(l: Vector3) -> void:
	for id in balls.keys():
		if not str(id).begins_with(site.id):
			continue
		var b: Node3D = balls[id]
		b.rotation = Vector3(0.3, clock * 1.4, 0)
		if (l + Vector3(0, 0.8, 0)).distance_to(b.position) < 1.35:
			balls.erase(id)
			marbles.append(id)
			main.play_sfx("pearl")
			main.spawn_burst(b.global_position, Color(0.9, 1.0, 1.0), 18, 0.12)
			b.queue_free()
			main.hud.toast("One of Nettie's marbles.  (%d of 15)" % marbles.size(), "quest", 4.0)
			main.save_game()


func _watch(delta: float, cam: Vector3) -> void:
	## Look at a thing for long enough and it goes in the book.
	var ahead: Vector3 = -main.cam_rig.cam.global_transform.basis.z
	for q in look_at:
		if q[1] != bed or q[0] == "" or book.has(q[0]):
			continue
		var at: Vector3 = bed.position + q[2].call()
		var d: Vector3 = at - cam
		var you: float = at.distance_to(main.player.global_position + Vector3.UP)
		var reach := 9.0 if q[0] in ["blanket", "gran", "moon"] else 5.5
		if you < reach and d.normalized().dot(ahead) > 0.55:
			looked[q[0]] = float(looked.get(q[0], 0.0)) + delta
			if looked[q[0]] > 0.7:
				noted(q[0])
				return


func wet_powder() -> void:
	main.play_sfx("tick")
	if not told_wet:
		told_wet = true
		main.hud.show_message("Wet powder. Try the sword.", 2.4)


# ---------------------------------------------------------------- keeping it

func pack() -> Dictionary:
	return {"bucket": bucket, "marbles": marbles, "paid": paid, "book": book, "been": been, "clams": clams}


func unpack(d: Dictionary) -> void:
	bucket = clampi(int(d.get("bucket", 0)), 0, 3)
	marbles = []
	book = []
	been = []
	for q in [["marbles", marbles, func(v): return SITES.any(func(s): return str(v).begins_with(s.id))], ["book", book, func(v): return BOOK.has(str(v))], ["been", been, func(v): return SITES.any(func(s): return str(v) == s.id)]]:
		var list: Variant = d.get(q[0], [])
		if typeof(list) == TYPE_ARRAY:
			for v in list:
				if q[2].call(v) and not q[1].has(str(v)):
					q[1].append(str(v))
	paid = clampi(int(d.get("paid", 0)), 0, marbles.size())
	var c: Variant = d.get("clams", {})
	clams = c if typeof(c) == TYPE_DICTIONARY else {}
