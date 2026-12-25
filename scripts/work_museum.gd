extends "res://scripts/work.gd"
## The Museum of Things They Left. Every isle you've had back sends whatever the Redsails forgot to
## pack, and Brine writes the labels.

const Indoors = preload("res://scripts/indoors.gd")
const GearScript = preload("res://scripts/gear.gd")
const EACH := 4                # doubloons a day in the tin, for each thing on show

# isle: which model, whose paint, any colours, how it's turned, what it says on the label.
const SHOW := [
	["Home Isle", "rm_form", "room", {}, 0.0, "FORM NINE", "\"Permission to Ask for Form Nine.\" It was Mr Twill's. He'd filled in his name, and then he'd put \"sorry\"."],
	["Breezy Isle", "rm_book", "room", {}, 0.3, "A LEDGER", "The tenth. The other nine went over the cliff. This one's tied to a brick, and the brick's in the accounts."],
	["Stone Isle", "ls_shackle", "isle", {}, 0.0, "STONE NO. 4,012", "The last one counted. It's got a number on the bottom. We've put it with the number underneath, so it can have some privacy."],
	["Gull Rock", "hat_bowler", "gear", {}, 0.4, "MR NESBIT'S HAT", "What's left of it. Note the holes. Note that they go all the way round, which means they were taking turns."],
	["Clinker's Rock", "rm_pans", "room", {}, 0.0, "HER PANS", "These were confiscated. Ma went and got them back. The man who'd confiscated them was still holding one, so we've got a dent of him."],
	["Ruin Isle", "rm_bust", "room", {}, -0.3, "SOMEBODY IMPORTANT", "It was on the Deputy Registrar's desk. It isn't the Admiral, and it isn't him. He dusted it every morning. Nobody liked to ask."],
	["Windspire Islet", "rm_cushion", "room", {}, 0.0, "A CUSHION, WITH NAIL", "Miss Paperweight sat on it for two years. She's got the other half of the nail."],
	["Hookspire", "rm_chair", "room", {}, 0.5, "THE ROPE CHAIR", "It took three of us to get Mr Hitch out of it. Do not sit in the chair. Mr Hitch says so, and he'd know."],
	["Emberwick Isle", "rm_boots", "room", {}, 0.2, "MR SINGE'S SHOES", "They were a size eleven. They've dried."],
	["Brawler's Ring", "rm_starter", "room", {}, 0.0, "A WHISTLE, SWALLOWED", "Mr Purvis blew it to stop a fight. It was returned to him after a few days by the winner."],
	["Lanternmire", "rm_jar", "room", {}, 0.0, "MARSH", "A whole jar of it. Mr Damp was sending some to his mother, to explain."],
	["Lenswick", "rm_frame", "room", {}, PI, "A PORTRAIT", "It's called \"Our Founder, in Profile\". It's the wrong way round on purpose. You'd have done the same."],
	["Wreckers' Reach", "rm_shipbottle", "room", {}, 0.0, "A SHIP IN A BOTTLE", "It was sunk when they found it. In the bottle. Nobody at the Reach will say how that was done."],
	["The Mainland", "rm_teaset", "room", {}, 0.0, "THE MANAGER'S TEA SET", "One cup's been eaten. We know who by. He's got a seat in parliament now."],
	["Rimehold", "rm_candle", "room", {}, 0.0, "A CANDLE", "Miss Numb had one candle for the winter. She'd drawn a line on it for each day. She'd drawn some of them quite close together."],
	["Redsail Fort", "ls_safe", "isle", {}, 0.0, "HEAD OFFICE SAFE", "We got it open. It had a second safe in it. That one had a note in it, saying \"I told you nobody would look. - WAINSCOT\"."],
]

const BACK := Vector3(0, 0.02, -2.6)

var shown := {}
var place: Node3D
var read := {}


func build() -> void:
	# Out over the water, with its back to the sea, so nothing blows off the shelves.
	deck(7.4, 5.6)
	place = Node3D.new()
	place.position = BACK
	place.rotation.y = PI
	add_child(place)
	piece("wk_museum", Vector3.ZERO, 0.0, 1.0, {7: Color(0.70, 0.18, 0.16), 9: TEAL}, place)
	for q in [[Vector3(7.0, 0.3, 3.05), Vector3(0, -0.02, 0)], [Vector3(6.4, 1.5, 0.62), Vector3(0, 0.75, 0.98)], [Vector3(6.4, 0.8, 0.60), Vector3(0, 0.40, 0.18)], [Vector3(7.0, 2.5, 0.16), Vector3(0, 1.2, 1.46)],
			[Vector3(0.12, 2.0, 1.2), Vector3(3.4, 1.0, 0.85)], [Vector3(0.12, 2.0, 1.2), Vector3(-3.4, 1.0, 0.85)]]:
		solid(q[0], _in(q[1]))
	for x in [-3.35, -1.15, 1.15, 3.35]:
		round_(0.11, 2.9, _in(Vector3(x, 1.45, -1.38)))
	var sign_ := label("THINGS THEY LEFT", _in(Vector3(0, 3.24, -1.56)), 0.0062, PARCH, 0.0)
	sign_.visibility_range_end = 60.0
	who("brine", "lookout", Vector3(3.2, 0.0, 0.3), PI)
	for k in 3:
		spot(_in(Vector3(-2.2 + 2.2 * k, 0.6, -0.85)), 1.35, "E  Read the labels", _labels.bind(k))
	spot(_in(Vector3(2.72, 0.6, -1.5)), 1.2, "E  Empty the tin", _tin)
	_fill()


func _in(at: Vector3) -> Vector3:
	return BACK + Vector3(-at.x, at.y, -at.z)


func _where(i: int) -> Vector3:
	return Vector3(2.8 - 0.8 * (i % 8), 0.78 if i < 8 else 1.34, 0.18 if i < 8 else 0.98)


func _fill() -> void:
	for i in SHOW.size():
		var q: Array = SHOW[i]
		if shown.has(i) or not (main.lease.ours(q[0]) or works.note(id).has(q[0])):
			continue
		works.note(id)[q[0]] = 1
		var base: Dictionary = Indoors.PAINT if q[2] == "room" else DressScript.BASE
		var mi: MeshInstance3D
		if q[2] == "gear":
			mi = GearScript.make(place, q[1])
		else:
			mi = Beasts._scenery(place, "room" if q[2] == "room" else "isle", base, q[1], Vector3.ZERO, 0.0, 1.0, q[3])
		var box := mi.mesh.get_aabb()
		var s := minf(0.60 / maxf(box.size.x, box.size.z), 0.46 / box.size.y)
		mi.scale = Vector3.ONE * s
		mi.rotation.y = q[4]
		var mid := box.get_center()
		mi.position = _where(i) - (Basis(Vector3.UP, q[4]) * Vector3(mid.x, box.position.y, mid.z)) * s
		mi.visibility_range_end = 60.0
		shown[i] = mi


func idle(_delta: float) -> void:
	if near < 40.0 and Engine.get_process_frames() % 90 == 0:
		_fill()


func _labels(part: int) -> void:
	# A third of the shelf at a time, and whatever's new first.
	var mine: Array = shown.keys().filter(func(i): return int((i % 8) * 3 / 8) == 2 - part)
	if mine.is_empty():
		main.open_dialog("", ["(There's a label, and nothing by it.)\n\"THIS SPACE IS FOR SOMETHING OF THEIRS. GO AND GET IT. - B.\""])
		return
	mine.sort_custom(func(a, b): return int(read.get(a, 0)) < int(read.get(b, 0)) or int(read.get(a, 0)) == int(read.get(b, 0)) and a < b)
	var i: int = mine[0]
	read[i] = int(read.get(i, 0)) + 1
	main.open_dialog("", ["%s\n(%s)" % [SHOW[i][5], SHOW[i][0]], SHOW[i][6]])


func _tin() -> void:
	if works.used(id):
		main.hud.show_message("One button, and a note that says IOU.", 2.4)
		return
	works.use(id)
	var n: int = EACH * shown.size()
	main.glass += n
	main.play_sfx("chime")
	main.hud.show_message("%d doubloons, a button, and somebody's ticket from somewhere else." % n if n > 0 else "Nobody pays to look at a shelf.", 3.0)
	main.save_game()
