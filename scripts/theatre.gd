extends Node3D
## The Driftmarket Players. A barge, a curtain, and B. Flounce, who writes plays about the great
## foes you've beaten from what he's overheard. You're in all of them. He's short of a lead.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Fighter = preload("res://scripts/fighter.gd")
const NpcScript = preload("res://scripts/npc.gd")
const Kit = preload("res://scripts/hud_kit.gd")
const Keys = preload("res://scripts/key_names.gd")

const WHO := "Flounce the Director"
const DECK := 1.35
const MID := Vector3(30.4, 0, 0.6)      # the middle of the barge, from the middle of the market
const STAGE := 2.35                     # how high the boards are
const MARK := Vector3(34.4, STAGE, -1.9)
const WING := Vector3(35.0, STAGE, 3.4)
const CLOSE := 0.17                     # seconds either side for a rose
const NEAR := 0.36                      # and for not being pelted
const CUES := {
	"swing": ["attack", "Click", "SWING!"], "hop": ["jump", "Space", "HOP!"], "duck": ["roll", "Shift", "DUCK!"],
	"block": ["shield", "F", "SHIELD!"], "say": ["interact", "E", "SAY SOMETHING!"], "noble": ["", "", "LOOK NOBLE"],
}
# foe: the play, and what B. Flounce has to say while it's going on
const PLAYS := {
	"mother": ["The Toad in the Hole", ["It is dark. It is damp. It is a cave. Do try to imagine it.", "Nine hundred children she had, and not one of them ever wrote.", "And then the hole was quiet. Apart from all the other toads."]],
	"ironshell": ["Much Ado About a Door", ["A door! But who is it a door TO? Don't shout out.", "It would not open. It could not open. It was a CRAB.", "And the hinges were heard to weep."]],
	"barnacle": ["The King Who Was Stuck to Things", ["He was stuck to the throne. He was also stuck to the floor.", "\"Unhand me!\" he cried, though it was very much the other way round.", "It took nine men and a chisel."]],
	"phantom": ["She Sails at Midnight, Weather Permitting", ["A ghost ship! We only had the one sheet.", "\"Whooo,\" said the ship. That's all it says. It's a short part.", "You can still see through it, if you stand at the back."]],
	"redmane": ["Red Hair, Red Sail, Red Face", ["He was seven feet tall and he had a hat for each foot.", "\"Never!\" he said. Nobody had asked him anything.", "He's said to be taking it well. He's said it a LOT."]],
	"hawk": ["The Very Large Pigeon", ["High above the clouds! We've used the ladder.", "It had come for the crumbs. They all come for the crumbs.", "It's in a better place now. The roof."]],
	"gulper": ["Something He Ate", ["The swamp! Whoever's brought the smell, well done.", "It swallowed our hero! Then it thought better of it.", "He never did get his boot back. This is that boot."]],
	"coil": ["The Long Bit in the Middle", ["This play is forty yards long. We've cut most of the snake.", "Round and round it went, like a dog on a rug.", "And they never did find the other end."]],
	"shipback": ["Whose Boat Is That", ["A wreck! Or IS it? It isn't. It's a crab again.", "\"I've got a ship on my back,\" it said, \"and nobody ever asks.\"", "We asked. It's a long story."]],
	"jarl": ["A Cold Man Comes Downstairs", ["Snow, please. SNOW. Thank you. That's flour.", "He only wanted people to shut the door.", "Somebody has since shut the door."]],
	"sexton": ["Dig", ["He dug all day. He dug all night. That's the first act.", "He'd a plot with everybody's name on it. He couldn't spell most of them.", "He has filled it in himself, to save anybody the trouble."]],
	"foreman": ["Six Till Six", ["The whistle blows! It's this one. It's all we could get.", "\"You're LATE,\" it said. He was. He'd stopped for a pie.", "Everybody went home. The machine did not know where that was."]],
	"laird": ["A Winter's Goat", ["The part of the stone will be played by this stone.", "He charged! He missed! He charged again! It's in his nature.", "He's a lovely ram really. He's in tonight. Row three."]],
	"undermanager": ["The Mole Who Would Be Middle", ["Deep, deep below, somebody was filling in a form.", "\"I'll have to take that upstairs,\" he said. There was no upstairs.", "He leaves a wife, eleven hundred worms, and a hat."]],
	"loft": ["A Fall Before the Interval", ["High above the sea! Nobody look down. Nobody look UP, either, there's a man on a ladder.", "He was tied to the ship. The ship was tied to nothing. That's the tragedy.", "He lives in a cellar now. He says the view's much better."]],
	"mothilda": ["Something in the Wardrobe", ["An attic! It's mostly the cupboard under the stairs, but UP.", "She only wanted something warm. She'd had eleven of them.", "She's got a job with us now. She does the curtains. We've got fewer curtains."]],
	"many": ["Arms, and the Man", ["We've eight arms for this one. Two are Gerald's.", "\"Hands to yourself!\" our hero cried. It had never been told before.", "It let go of nearly everything."]],
	"king": ["The Weather, a Tragedy", ["He was the wind! He was the rain! He was, at times, a light drizzle.", "He wore a crown of storms. This one's a colander.", "And it was fine by the Thursday."]],
	"adjudicator": ["Marks Out of Ten", ["A court! All rise. Not you, madam, you're holding up the scenery.", "\"NOBODY MOVE,\" it said, and nobody did, and that was most of the second act.", "It gave us all a four. We've put it on the poster. FOUR, it says."]],
	"crake": ["The Admiral Regrets", ["He'd set aside the whole afternoon. He'd even had it ironed.", "\"I have never lost,\" he said, and then there was a pause.", "He's asked us not to do this one. So we do it twice on Sundays."]],
}
const SPEECH := ["HAVE AT YOU!", "NOT TODAY, SIR!", "BEHOLD! AN ELBOW!", "I KNEW YOUR MOTHER!", "FOR THE MORTGAGE!", "YOU'LL NEVER GUESS WHAT I HAD FOR LUNCH!", "UNHAND THAT PUDDING!", "IS THIS THING SHARP? IT IS!"]
const MOODS := {
	"short": "They want to get home tonight. Keep the last line SHORT.",
	"sad": "They've come for a good cry tonight. Make the last line a SAD one.",
	"daft": "They've been at the punch. Finish on something DAFT.",
}
const LAST := {
	"short": ["\"Next.\"", "\"Well. That's that.\"", "\"Ow.\"", "\"Goodnight.\""],
	"sad": ["\"And yet... who will water its plants?\"", "\"It was somebody's little boy, once. A very big one.\"", "\"I came for treasure. I leave with a cough, and regrets.\"", "\"Look. It kept my letter.\""],
	"daft": ["\"Who wants SOUP?\"", "\"And THAT is why I never wear socks!\"", "\"Quick, somebody, hold this eel!\"", "\"I've left the oven on! It's a BOAT!\""],
}
const CROWN_AT := 3

var main: Node
var market: Node3D
var best := {}                 # play: the most roses it's had
var played := {}               # play: the morning it was last put on
var on := false
var play := ""
var level := 2
var state := ""                # hush, cue, gap, last, bow
var t := 0.0
var cue := ""
var due := 1.0
var left := 0                  # cues to go
var total := 0
var score := 0
var bag: Array = []
var mood := "short"
var told := 0
var judged := ""
var judged_t := 0.0
var cam: Camera3D
var layer: CanvasLayer
var board: Control
var curtains: Array = []
var open_ := 0.0
var waves: Array = []
var sun: Node3D
var pup: Node3D
var hand: Node3D
var prop: Node3D
var prop_kind := ""
var crowd: Array = []
var lights: Array = []
var spot: SpotLight3D
var thrown: Array = []
var kick := 0.0
var clap := 0.0
var paint: StandardMaterial3D    # the scenery: painted, and lit from the front


func build() -> void:
	market = main.driftmarket
	position = market.POS
	main.add_child(self)
	main.islands.append({"pos": market.POS + MID, "r": 12.0, "name": ""})
	_barge()
	_stage()
	_house()
	cam = Camera3D.new()
	cam.fov = 50.0
	cam.far = 900.0
	add_child(cam)
	cam.position = Vector3(21.2, DECK + 3.3, 0.5)
	cam.look_at_from_position(global_position + cam.position, global_position + Vector3(35.0, STAGE + 2.35, 0.6), Vector3.UP)
	layer = CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	board = Control.new()
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.draw.connect(_draw_board)
	layer.add_child(board)
	layer.visible = false


# ---------------------------------------------------------------- the barge

func _barge() -> void:
	var base: Node3D = market.base
	market._solid(MID + Vector3(0, DECK - 0.3, 0), Vector3(18, 0.6, 17))
	market._bridge(Vector3(19.7, DECK, 2.4), PI * 0.5)
	var r := RandomNumberGenerator.new()
	r.seed = 1604
	for ix in 3:
		for iz in 3:
			var c := MID + Vector3(-6.0 + ix * 6.0, DECK - 0.13 + r.randf_range(-0.012, 0.012), -5.66 + iz * 5.66)
			var wood := Color(0.50, 0.36, 0.27).darkened(r.randf_range(0.0, 0.16))
			Toon.add(base, Toon.box(Vector3(5.96, 0.26, 5.62)), wood, c, Vector3(0, r.randf_range(-0.5, 0.5), 0)).material_override = Toon.mat_surface(wood, 4)
	for ix in 5:
		for z in [-8.1, 9.3]:
			for q in [["barrel_body", Color(0.44, 0.31, 0.21)], ["barrel_hoops", Color(0.27, 0.26, 0.27)]]:
				Toon.add(base, Toon.model(q[0]), q[1], Vector3(23.2 + ix * 3.6, 0.35, z), Vector3(90, 0, 90), Vector3(1.0, 1.6, 1.0))
	# Posts and a rope, so the back row stays the back row.
	var post := Color(0.36, 0.25, 0.17)
	for side in [-7.7, 8.9]:
		market._rail(Vector3(21.6, 0, side), Vector3(39.2, 0, side))
		for k in 6:
			var x := 21.8 + k * 2.1
			Toon.add(base, Toon.cyl(0.07, 0.09, 1.1, 7), post, Vector3(x, DECK + 0.5, side))
			if k < 5:
				Toon.add(base, Toon.cyl(0.03, 0.03, 2.12, 5), Color(0.80, 0.68, 0.46), Vector3(x + 1.05, DECK + 0.86, side), Vector3(0, 0, 90))
	market._rail(Vector3(39.2, 0, -7.7), Vector3(39.2, 0, 8.9))
	for q in [[Vector3(21.6, 0, -7.7), Vector3(21.6, 0, 1.2)], [Vector3(21.6, 0, 3.6), Vector3(21.6, 0, 8.9)]]:
		market._rail(q[0], q[1])
		var a: Vector3 = q[0]
		var b: Vector3 = q[1]
		Toon.add(base, Toon.cyl(0.03, 0.03, a.distance_to(b), 5), Color(0.80, 0.68, 0.46), (a + b) * 0.5 + Vector3(0, DECK + 0.86, 0), Vector3(90, 0, 0))
		for p in [a, b, (a + b) * 0.5]:
			Toon.add(base, Toon.cyl(0.07, 0.09, 1.1, 7), post, p + Vector3(0, DECK + 0.5, 0))
	var wall := StaticBody3D.new()
	wall.collision_layer = 2
	wall.collision_mask = 0
	base.add_child(wall)
	main._collider(wall, MID, main._box_shape(Vector3(19.4, 6, 18.4)))
	for q in [Vector3(40.4, 0, 0.6), Vector3(26.0, 0, 10.0), Vector3(36.0, 0, 10.0), Vector3(26.0, 0, -8.8), Vector3(36.0, 0, -8.8)]:
		var at: Vector3 = market.POS + q
		main.add_interactable(at, 6.0, "E  Climb up", func():
			main.player.global_position = market.POS + Vector3(minf(q.x, 30.4), DECK + 0.4, clampf(q.z, -6.4, 7.6))
			main.player.velocity = Vector3.ZERO
			main.play_sfx("splash"), func(): return main.player.swimming)


func _stage() -> void:
	paint = Toon.unshaded(Color.WHITE)
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var base: Node3D = market.base
	var wood := Color(0.62, 0.45, 0.30)
	var red := Color(0.62, 0.13, 0.15)
	var gold := Color(0.93, 0.70, 0.30)
	market._solid(Vector3(35.6, DECK + 0.5, 0.6), Vector3(6.6, 1.0, 13.0))
	for k in 11:
		Toon.add(base, Toon.box(Vector3(6.6, 0.12, 1.15)), wood, Vector3(35.6, STAGE - 0.06, -5.3 + k * 1.18)).material_override = Toon.mat_surface(wood.darkened(0.05 * (k % 3)), 4)
	Toon.add(base, Toon.box(Vector3(0.10, 0.94, 13.0)), red.darkened(0.25), Vector3(32.32, DECK + 0.45, 0.6))
	for k in 7:
		Toon.add(base, Toon.cyl(0.34, 0.34, 0.05, 20), gold, Vector3(32.26, DECK + 0.46, -5.0 + k * 1.87), Vector3(0, 0, 90))
	# Up at the side, for people who are in it.
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(-31.0))
	Toon.add(base, Toon.box(Vector3(1.5, 0.12, 2.1)), wood.darkened(0.1), Vector3.ZERO).transform = Transform3D(tilt, Vector3(33.6, DECK + 0.44, -6.75))
	var ramp := CollisionShape3D.new()
	var rs := BoxShape3D.new()
	rs.size = Vector3(1.5, 0.12, 2.1)
	ramp.shape = rs
	ramp.transform = Transform3D(tilt, Vector3(33.6, DECK + 0.44, -6.75))
	base.add_child(ramp)
	# The arch.
	for z in [-5.95, 7.15]:
		Toon.add(base, Toon.box(Vector3(0.55, 6.4, 0.62)), red.darkened(0.18), Vector3(32.7, STAGE + 2.2, z))
		for q in [[0.1, 0.80], [4.9, 0.80], [2.5, 0.70]]:
			Toon.add(base, Toon.box(Vector3(0.70, 0.22, q[1])), gold, Vector3(32.7, STAGE + q[0], z))
		Toon.add(base, Toon.sphere(0.34, 14, 8), gold, Vector3(32.7, STAGE + 5.7, z))
		market._solid(Vector3(32.7, STAGE + 2.0, z), Vector3(0.6, 6.0, 0.7))
	Toon.add(base, Toon.box(Vector3(0.50, 0.85, 13.6)), red.darkened(0.18), Vector3(32.7, STAGE + 5.0, 0.6))
	Toon.add(base, Toon.box(Vector3(0.62, 0.14, 13.8)), gold, Vector3(32.7, STAGE + 5.46, 0.6))
	Toon.add(base, Toon.box(Vector3(0.62, 0.12, 13.8)), gold, Vector3(32.7, STAGE + 4.56, 0.6))
	var crest := PackedVector2Array()
	for i in 17:
		var a := PI * i / 16.0
		crest.append(Vector2(-cos(a) * 3.6, sin(a) * 1.5))
	_board(base, crest, gold, Vector3(32.68, STAGE + 5.5, 0.6), false)
	var inner := PackedVector2Array()
	for p in crest:
		inner.append(p * Vector2(0.93, 0.88) + Vector2(0, 0.04))
	_board(base, inner, red, Vector3(32.62, STAGE + 5.5, 0.6), false)
	for q in [["THE DRIFTMARKET", 0.86, 92], ["PLAYERS", 0.36, 104]]:
		var lb := Label3D.new()
		lb.text = q[0]
		lb.font = preload("res://fonts/PirataOne-Regular.ttf")
		lb.font_size = q[2]
		lb.pixel_size = 0.0058
		lb.modulate = Color(1.0, 0.88, 0.58)
		lb.outline_modulate = Color(0.20, 0.05, 0.05)
		lb.outline_size = 12
		lb.position = Vector3(32.55, STAGE + 5.5 + q[1], 0.6)
		lb.rotation.y = -PI * 0.5
		lb.visibility_range_end = 90.0
		add_child(lb)
	# What's behind it all: some sky, some hills, and a sea on sticks.
	var sky := SurfaceTool.new()
	sky.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [[-6.3, 0.0], [6.3, 0.0], [6.3, 5.4], [-6.3, 0.0], [6.3, 5.4], [-6.3, 5.4]]:
		sky.set_color(Color(1.0, 0.80, 0.52).lerp(Color(0.30, 0.55, 0.72), clampf(v[1] / 5.0, 0.0, 1.0)))
		sky.set_normal(Vector3.LEFT)
		sky.add_vertex(Vector3(38.85, STAGE + v[1], 0.6 + v[0]))
	var cloth := MeshInstance3D.new()
	cloth.mesh = sky.commit()
	cloth.material_override = paint
	add_child(cloth)
	Toon.add(base, Toon.box(Vector3(0.10, 5.6, 12.8)), wood.darkened(0.35), Vector3(38.95, STAGE + 2.7, 0.6))
	for q in [[Color(0.44, 0.56, 0.60), 38.7, 1.9, 2.1, 0.0], [Color(0.32, 0.46, 0.42), 38.55, 1.2, 1.5, 1.7]]:
		var hill := PackedVector2Array([Vector2(-6.2, 0)])
		for i in 25:
			var z := -6.2 + i * 12.4 / 24.0
			hill.append(Vector2(z, q[2] + 0.55 * sin(z * q[3] * 0.5 + q[4]) + 0.25 * sin(z * q[3] + 1.0)))
		hill.append(Vector2(6.2, 0))
		_board(self, hill, q[0], Vector3(q[1], STAGE, 0.6))
	for k in 3:
		var w := PackedVector2Array([Vector2(-7.4, -0.3)])
		for i in 75:
			var z := -7.4 + i * 0.2
			w.append(Vector2(z, 0.62 - 0.12 * k + 0.26 * absf(sin(z * 1.9 + k))))
		w.append(Vector2(7.4, -0.3))
		var n := Node3D.new()
		n.position = Vector3(37.9 - k * 0.42, STAGE, 0.6)
		add_child(n)
		_board(n, w, [Color(0.16, 0.42, 0.52), Color(0.20, 0.52, 0.60), Color(0.30, 0.64, 0.68)][k], Vector3.ZERO)
		waves.append(n)
	sun = Node3D.new()
	sun.position = Vector3(38.3, STAGE + 3.6, -2.6)
	add_child(sun)
	var disc := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		disc.append(Vector2(cos(a), sin(a)) * (0.78 if i % 2 else 0.60))
	_board(sun, disc, Color(1.0, 0.82, 0.34), Vector3.ZERO)
	Toon.add(sun, Toon.cyl(0.015, 0.015, 4.0, 4), Color(0.3, 0.25, 0.2), Vector3(0, 2.5, 0))
	for q in [[Vector3(38.2, STAGE + 4.1, 2.4), 1.0], [Vector3(38.35, STAGE + 3.3, 4.6), 0.7]]:
		var puff := PackedVector2Array()
		for i in 40:
			var a := TAU * i / 40.0
			puff.append(Vector2(cos(a) * 1.25, sin(a) * 0.50) * (1.0 + 0.16 * absf(sin(a * 3.5))) * q[1])
		_board(self, puff, Color(0.97, 0.94, 0.88), q[0])
	# The curtains, and the frill along the top.
	var velvet := Toon.mat(Color(0.52, 0.08, 0.11))
	for s in [-1.0, 1.0]:
		var half := MeshInstance3D.new()
		half.mesh = _drape(6.2, 4.6, 13)
		half.material_override = velvet
		half.position = Vector3(33.15, STAGE + 0.02, 0.6 + s * 6.2)
		half.scale.z = -s
		add_child(half)
		curtains.append(half)
	for k in 6:
		var frill := MeshInstance3D.new()
		frill.mesh = _drape(2.15, 0.85, 4, true)
		frill.material_override = velvet
		frill.position = Vector3(32.95, STAGE + 3.72, -5.85 + k * 2.15)
		add_child(frill)
	for k in 7:
		var at := Vector3(32.62, STAGE + 0.02, -4.7 + k * 1.77)
		Toon.add(base, Toon.sphere(0.17, 10, 6), gold.darkened(0.2), at, Vector3.ZERO, Vector3(0.7, 1.0, 1.1))
		var glow := Toon.add(base, Toon.sphere(0.10, 8, 5), Color.WHITE, at + Vector3(0.13, 0.05, 0))
		glow.material_override = market.bulbs
	for z in [-2.4, 3.6]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.80, 0.52)
		l.omni_range = 9.0
		l.light_energy = 0.8
		l.position = Vector3(33.4, STAGE + 1.4, z)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 70.0
		l.distance_fade_length = 15.0
		add_child(l)
		lights.append(l)
	spot = SpotLight3D.new()
	spot.light_color = Color(1.0, 0.95, 0.82)
	spot.light_energy = 0.0
	spot.spot_range = 22.0
	spot.spot_angle = 11.0
	add_child(spot)
	spot.look_at_from_position(global_position + Vector3(22.0, DECK + 7.5, 0.6), global_position + MARK + Vector3(0, 0.9, 0), Vector3.UP)
	# Lamps from the arch back over the house.
	for z in [-7.0, 8.2]:
		Toon.add(base, Toon.cyl(0.08, 0.12, 5.2, 8), Color(0.36, 0.25, 0.17), Vector3(22.2, DECK + 2.6, z))
		market._block(Vector3(22.2, DECK + 1.5, z), main._cyl_shape(0.15, 3.0))
		market._string(Vector3(22.2, DECK + 5.1, z), Vector3(32.7, STAGE + 5.6, -5.9 if z < 0.0 else 7.1), true, 1.2)
	market._string(Vector3(22.2, DECK + 5.1, -7.0), Vector3(22.2, DECK + 5.1, 8.2), false, 1.3)


func _house() -> void:
	## Benches, and people who've paid.
	var base: Node3D = market.base
	var wood := Color(0.52, 0.38, 0.26)
	for row in 3:
		for half in [-3.1, 4.3]:
			var at := Vector3(24.6 + row * 2.05, DECK, half)
			Toon.add(base, Toon.box(Vector3(0.62, 0.10, 4.6)), wood, at + Vector3(0, 0.50, 0)).material_override = Toon.mat_surface(wood, 4)
			for z in [-1.8, 1.8]:
				Toon.add(base, Toon.box(Vector3(0.44, 0.45, 0.14)), wood.darkened(0.25), at + Vector3(0, 0.23, z))
			market._solid(at + Vector3(0, 0.28, 0), Vector3(0.62, 0.56, 4.6))
	var looks := [["ollie", {1: Color(0.70, 0.68, 0.66), 2: Color(0.34, 0.30, 0.46)}], ["tess", {1: Color(0.15, 0.11, 0.10), 12: Color(0.15, 0.11, 0.10), 2: Color(0.56, 0.24, 0.30), 0: Color(0.50, 0.33, 0.24)}],
		["pell", {1: Color(0.30, 0.18, 0.12), 12: Color(0.30, 0.18, 0.12), 2: Color(0.24, 0.46, 0.42)}], ["ollie", {1: Color(0.40, 0.22, 0.10), 2: Color(0.66, 0.46, 0.20), 0: Color(0.80, 0.56, 0.42)}],
		["tamsin", {2: Color(0.44, 0.24, 0.38), 0: Color(0.84, 0.62, 0.48), 1: Color(0.60, 0.32, 0.14)}], ["wren", {1: Color(0.80, 0.78, 0.76), 2: Color(0.26, 0.36, 0.50), 12: Color(0.70, 0.36, 0.24)}],
		["tess", {1: Color(0.82, 0.62, 0.30), 12: Color(0.82, 0.62, 0.30), 2: Color(0.32, 0.50, 0.32)}], ["ollie", {1: Color(0.12, 0.10, 0.10), 2: Color(0.20, 0.40, 0.46), 0: Color(0.46, 0.30, 0.22)}],
		["pell", {1: Color(0.62, 0.60, 0.60), 12: Color(0.62, 0.60, 0.60), 2: Color(0.60, 0.34, 0.24)}]]
	var seats := [[0, -4.4], [0, -2.0], [0, 3.2], [0, 5.6], [1, -3.3], [1, 2.9], [1, 4.8], [2, -2.2], [2, 5.2]]
	for i in seats.size():
		var f = Fighter.crew(base, looks[i][0], "sit", Vector3(24.62 + seats[i][0] * 2.05, DECK + 0.50, seats[i][1]), -PI * 0.5, 0.96, looks[i][1])
		f.set_meta("home", f.position)
		crowd.append(f)
		market.crowd.append(f)
	var n := NpcScript.new()
	n.main = main
	n.style = "scholar"
	n.who = WHO
	n.over = {0: Color(0.88, 0.66, 0.54), 1: Color(0.42, 0.16, 0.12), 2: Color(0.18, 0.36, 0.34), 3: Color(0.80, 0.58, 0.24), 12: Color(0.62, 0.20, 0.34), 9: Color(0.92, 0.72, 0.30)}
	n.position = market.POS + Vector3(23.2, DECK, 0.4)
	main.add_child(n)
	main.add_interactable(n.position, 2.8, "E  Talk to " + WHO, talk, func(): return not on)
	main._sign(base, Vector3(12.5, DECK, -4.7), "\"TONIGHT! And most other nights!\nTHE DRIFTMARKET PLAYERS. Over the red ship, mind the step.\nBring something soft to throw.\"")


func _board(parent: Node3D, outline: PackedVector2Array, color: Color, at: Vector3, lit := true) -> void:
	## A flat bit of scenery, cut out with a saw, facing the house. x is along the stage.
	var idx := Geometry2D.triangulate_polygon(outline)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in idx:
		st.set_color(color.darkened(0.12 * clampf(1.0 - outline[i].y * 0.8, 0.0, 1.0)))
		st.set_normal(Vector3.LEFT)
		st.add_vertex(Vector3(0, outline[i].y, outline[i].x))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = paint if lit else market._bunting()
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _drape(wide: float, high: float, folds: int, scallop := false) -> ArrayMesh:
	## Cloth hanging in folds: along z from 0 to wide, up from 0 to high.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := folds * 6
	var at := func(i: int, top: bool) -> Vector3:
		var k := float(i) / n
		var fold := 0.13 * cos(k * folds * TAU)
		var low := 0.42 * (1.0 - sin(k * PI)) * (1.0 if scallop else 0.0)
		return Vector3(fold * (0.55 if top else 1.0), high if top else low, k * wide)
	for i in n:
		var k := (i + 0.5) / n
		var slope := -0.13 * folds * TAU * sin(k * folds * TAU) / wide
		for v in [[i, false], [i, true], [i + 1, true], [i, false], [i + 1, true], [i + 1, false]]:
			st.set_normal(Vector3(-1.0, 0.05, slope).normalized())
			st.add_vertex(at.call(v[0], v[1]))
	var m := st.commit()
	return m


# ---------------------------------------------------------------- B. Flounce

func bill() -> Array:
	## What there is to put on: everybody great you've beaten, easiest first.
	var out: Array = PLAYS.keys().filter(func(k): return main.might.has_beaten(k))
	out.sort_custom(func(a, b): return main.might.GREAT[a][2] < main.might.GREAT[b][2])
	return out


func full_houses() -> int:
	return best.values().filter(func(r): return int(r) >= 5).size()


func talk() -> void:
	var what := bill()
	if what.is_empty():
		main.open_dialog(WHO, ["A stage! A curtain! A sea, on STICKS! And not one thing to put on it.", "I write about deeds. Great ones. With a big animal in, for preference. Has anybody DONE any? Come back when you have. Then tell me none of the details."])
		return
	var pages: Array = ["You! YOU'RE the one it's about! I've written it all down. I wasn't there, so it's better.", "My lead's got a boil. You'll do. You just do as the card says, WHEN it says, and they throw flowers. If you don't, they throw the other thing."] if best.is_empty() else [["Places! Places! That's your place. No. That one.", "They're in! They've sat down! They've brought VEGETABLES!", "I've made a few changes since last time. You're taller."][randi() % 3]]
	var opts: Array = []
	var recent: Array = what.duplicate()
	recent.reverse()
	for k in recent:
		opts.append("%s   %s" % [PLAYS[k][0], ("%d of 5 roses" % int(best[k])) if best.has(k) else "(never been done)"])
	opts.append("Not tonight")
	main.open_dialog(WHO, pages, opts, func(c: int):
		if c < recent.size():
			start.call_deferred(recent[c]))


# ---------------------------------------------------------------- the show

func start(which: String) -> void:
	play = which
	level = int(main.might.GREAT[which][2])
	on = true
	total = 7 + level
	left = total
	score = 0
	told = 0
	bag = []
	cue = ""
	judged_t = 0.0
	mood = MOODS.keys()[randi() % MOODS.size()]
	state = "hush"
	t = 0.0
	var p: Node3D = main.player
	main.set_lock(null)
	p.get_down()
	p.global_position = global_position + MARK
	p.facing = Vector3(0, 0, 1)
	p.velocity = Vector3.ZERO
	_make_puppet()
	cam.make_current()
	layer.visible = true
	main.hud.set_prompt("")
	main.crew.subs.line("Flounce", MOODS[mood], 4.4)
	main.play_sfx("cheer")
	clap = 1.4


func stop() -> void:
	## Curtain, one way or another.
	if not on:
		return
	on = false
	state = ""
	layer.visible = false
	if cam.current:
		main.cam_rig.cam.make_current()
	_no_prop()
	if is_instance_valid(pup):
		pup.queue_free()
	if is_instance_valid(hand):
		hand.queue_free()
	for q in thrown:
		if is_instance_valid(q.node): q.node.queue_free()
	thrown.clear()
	spot.light_energy = 0.0
	for f in crowd:
		f.act = "sit"
		f.position = f.get_meta("home")
	if main.player.health > 0 and not main.in_cave:
		main.player.global_position = global_position + Vector3(23.6, DECK + 0.1, 2.4)
		main.player.velocity = Vector3.ZERO
		main.player.facing = Vector3(1, 0, 0)
		main.cam_rig.yaw = -PI * 0.5
		main.cam_rig.snap()


func _make_puppet() -> void:
	## Whoever it is, sawn out of a plank and painted. It's quite good, from the front.
	pup = Node3D.new()
	add_child(pup)
	var flat := Node3D.new()
	flat.scale = Vector3(0.14, 1, 1)
	pup.add_child(flat)
	var turn := Node3D.new()
	turn.rotation.y = 0.55
	flat.add_child(turn)
	match play:
		"mother": Beasts.make(turn, "toad", {})
		"ironshell": Beasts.make(turn, "shellback")
		"barnacle": Beasts.make(turn, "crab_king")
		"phantom": Toon.add(turn, Toon.model("ghost_figure"), Color(0.62, 0.90, 0.92))
		"redmane", "crake", "jarl", "loft": Fighter.crew(turn, play, "idle", Vector3.ZERO)
		"hawk": Beasts.make(turn, "thunderhawk")
		"coil": Beasts.make(turn, "tidecoil_head")
		"shipback": Beasts.make(turn, "hermit")
		"many": Beasts.make(turn, "kr_head")
		"king": Beasts.piece(turn, "storm_crown")
		_: Beasts.make(turn, play)
	# Whatever size it was, it's this size now.
	var box := AABB()
	var first := true
	for mi in turn.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = turn.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	var s := minf(2.7 / maxf(box.size.y, 0.1), 3.1 / maxf(maxf(box.size.x, box.size.z), 0.1))
	turn.scale = Vector3.ONE * s
	turn.position.y = -box.position.y * s + 0.12
	if play in ["mother", "king"]:
		var crown := Beasts.piece(flat, "toad_crown" if play == "mother" else "storm_crown", {}, Vector3(0, 2.75, 0.2))
		crown.visible = play == "mother"
	for z in [-0.35, 0.35]:
		Toon.add(pup, Toon.cyl(0.035, 0.035, 2.2, 6), Color(0.60, 0.46, 0.30), Vector3(0.24, 0.3, z))
	pup.position = WING + Vector3(0, 0, 3.1)
	hand = Fighter.crew(self, "ollie", "wave", WING + Vector3(0.7, 0, 3.1), 0.9, 0.92, {0: Color(0.10, 0.09, 0.12), 1: Color(0.08, 0.07, 0.10), 2: Color(0.10, 0.09, 0.13), 3: Color(0.10, 0.09, 0.13), 4: Color(0.10, 0.09, 0.13), 5: Color(0.10, 0.09, 0.13), 12: Color(0.08, 0.07, 0.10)})


func _next() -> void:
	if left <= 0:
		state = "last"
		t = 0.0
		return
	if bag.is_empty():
		bag = CUES.keys()
		if level < 3:
			bag.erase("noble")
		bag.shuffle()
		if bag[0] == cue:
			bag.push_back(bag.pop_front())
	cue = bag.pop_front()
	left -= 1
	state = "cue"
	t = 0.0
	due = lerpf(1.75, 1.05, clampf((level - 2) / 5.0, 0.0, 1.0)) * randf_range(0.92, 1.08)
	_make_prop()
	match cue:
		"hop": main.play_sfx("whirr")
		"duck": main.play_sfx("wind")
		"swing": main.play_sfx("snarl")
	var at := int(floorf(3.0 * (total - left - 1) / total))
	if at >= told and told < 3:
		main.crew.subs.line("Flounce", PLAYS[play][1][told], 3.8)
		told += 1


func _judge(how: String) -> void:
	## lovely, good, or not.
	judged = how
	judged_t = 0.75
	state = "gap"
	var at: Vector3 = main.player.global_position + Vector3.UP * 1.2
	match how:
		"lovely", "good":
			score += 2 if how == "lovely" else 1
			main.play_sfx("chime" if how == "lovely" else "tick")
			if how == "lovely":
				_throw(true)
				clap = 0.9
				if randf() < 0.5:
					main.play_sfx("cheer")
			if cue in ["swing", "block"]:
				kick = 1.0
				main.play_sfx("clang")
				main.spawn_burst(at + Vector3(0, 0.2, 0.9), Color(1.0, 0.86, 0.45), 14, 0.16)
			if cue == "say":
				main.hitmarks.shout(SPEECH[randi() % SPEECH.size()], at + Vector3.UP * 1.1)
		_:
			_throw(false)
			if randf() < 0.6:
				main.play_sfx("boo")
			if cue != "noble" and cue != "say":
				main.play_sfx("pop")
				main.shake_camera(0.15)
	t = 0.0


func _physics_process(_delta: float) -> void:
	if not on:
		return
	# On your mark. You can do what you like with your arms.
	var p: CharacterBody3D = main.player
	var mark := global_position + MARK
	p.global_position = Vector3(mark.x, maxf(p.global_position.y, mark.y), mark.z)
	if p.roll_timer <= 0.0:
		p.facing = Vector3(0, 0, 1)


func _process(delta: float) -> void:
	var d: float = main.cam_rig.global_position.distance_to(global_position + MID) if main.cam_rig != null else 999.0
	if d > 150.0 and not on:
		return
	var tt: float = main.time
	for i in waves.size():
		waves[i].position.z = 0.6 + 0.45 * sin(tt * (0.9 + 0.25 * i) + i * 1.9)
		waves[i].position.y = STAGE - 0.05 + 0.07 * sin(tt * 1.7 + i)
	sun.rotation.x = 0.10 * sin(tt * 0.8)
	open_ = move_toward(open_, 1.0 if on and state != "bow" and not (state == "hush" and t < 2.6) else 0.0, delta * 0.9)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		curtains[i].scale.z = -s * lerpf(1.0, 0.17, smoothstep(0.0, 1.0, open_))
	paint.albedo_color = Color(0.94, 0.94, 0.94).lerp(Color(0.40, 0.40, 0.52), main.night).lerp(Color(1.0, 0.95, 0.88), 0.8 if on else 0.25 * main.night)
	for l in lights:
		l.light_energy = 0.7 + 1.3 * main.night + (1.1 if on else 0.0)
	clap = maxf(clap - delta, 0.0)
	_run_thrown(delta)
	if not on:
		return
	if main.player.health <= 0 or main.in_cave or main.player.in_boat or main.state == "title":
		stop()
		return
	board.queue_redraw()
	for i in crowd.size():
		var f: Node3D = crowd[i]
		f.act = "wave" if clap > 0.0 and (state == "bow" or i % 2 == 0) else "sit"
	if main.state != "play":
		return
	t += delta
	judged_t = maxf(judged_t - delta, 0.0)
	kick = maxf(kick - delta * 1.6, 0.0)
	spot.light_energy = move_toward(spot.light_energy, 9.0 if state == "cue" and cue in ["noble", "say"] else 2.2, delta * 24.0)
	match state:
		"hush":
			if t > 4.6:
				_next()
		"cue":
			_run_cue()
		"gap":
			if t > lerpf(0.85, 0.5, clampf((level - 2) / 5.0, 0.0, 1.0)):
				_no_prop()
				_next()
		"last":
			if t > 0.5:
				state = "asking"
				_ask_last()
		"bow":
			if t > 4.2:
				_notices()
	_move_puppet(delta)


func _run_cue() -> void:
	var want: String = CUES[cue][0]
	for a in ["attack", "jump", "roll", "shield", "interact"]:
		if not Input.is_action_just_pressed(a):
			continue
		var early := due - t
		if early > 0.75:
			continue            # still finishing the last one
		if a != want:
			_judge("fidget" if cue == "noble" else "wrong")
			return
		if absf(early) <= CLOSE:
			_judge("lovely")
		elif absf(early) <= NEAR:
			_judge("good")
		else:
			_judge("soon")
		return
	if cue == "noble" and t >= due + 0.25:
		_judge("lovely")
	elif t > due + NEAR:
		_judge("late")


func _ask_last() -> void:
	var opts: Array = []
	var kinds: Array = MOODS.keys()
	kinds.shuffle()
	for k in kinds:
		opts.append(LAST[k][randi() % LAST[k].size()])
	main.open_dialog("Your last line", ["The %s lies still. Somebody coughs. They're all looking at you." % str(main.might.GREAT[play][1]).trim_prefix("The ")], opts, func(c: int):
		var good: bool = kinds[c] == mood
		if good:
			score += maxi(int(round(total * 0.2)), 1)
		main.hitmarks.shout(str(opts[c]).trim_prefix("\"").trim_suffix("\""), main.player.global_position + Vector3.UP * 2.3)
		main.play_sfx("cheer" if good or roses() >= 3 else "boo")
		state = "bow"
		t = 0.0
		clap = 4.0 if roses() >= 3 else 0.0
		for i in roses() * 2:
			_throw(true))


func roses() -> int:
	return clampi(int(floorf(5.0 * score / (total * 2.0) + 0.25)), 0, 5)


func _notices() -> void:
	## What they thought, and what you get.
	var r := roses()
	var which := play
	var had := int(best.get(which, 0))
	var pay := maxi(r - had, 0) * level * 6
	if int(played.get(which, -1)) != main.day_count:
		pay += r * level * 2
	played[which] = main.day_count
	best[which] = maxi(had, r)
	main.glass += pay
	stop()
	var crowned := false
	if full_houses() >= CROWN_AT and not main.hats_owned.has("Paper Crown"):
		main.hats_owned.append("Paper Crown")
		crowned = true
		main.play_sfx("pearl")
	main.save_game()
	var said: String = ["They want their money back. I've told them it's a comedy.", "One of them stayed awake. I'll frame it.", "\"It happened.\" That's from a REVIEW.", "They liked the wave. You were near it. Well done.", "Did you HEAR them? One of them dropped his PIE!", "They're standing on the BENCHES! They're CRYING! He's crying on HER!"][r]
	var pages: Array = [said, "\"%s\"\n%d of 5 roses.%s" % [PLAYS[which][0], r, ("  Your share: %d doubloons." % pay) if pay > 0 else "  They'd all seen it today, so there's no takings."]]
	if crowned:
		pages.append("Three full houses! Here, have the crown. It's only paper. It's been on some very good heads.\n(You got the PAPER CROWN! Wear it from Pell's hats, or your wardrobe.)")
	main.open_dialog(WHO, pages)


# ---------------------------------------------------------------- props, and things that are thrown

func _make_prop() -> void:
	_no_prop()
	prop_kind = cue
	match cue:
		"hop":
			prop = Node3D.new()
			for q in [["barrel_body", Color(0.56, 0.38, 0.24)], ["barrel_hoops", Color(0.30, 0.28, 0.28)]]:
				Toon.add(prop, Toon.model(q[0]), q[1], Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE * 0.9)
		"duck":
			prop = Node3D.new()
			Toon.add(prop, Toon.sphere(0.34, 16, 10), Color(0.16, 0.15, 0.19), Vector3(0, -3.0, 0))
			Toon.add(prop, Toon.cyl(0.02, 0.02, 3.0, 4), Color(0.75, 0.66, 0.48), Vector3(0, -1.5, 0))
		"block":
			prop = Node3D.new()
			var fish := Beasts.make(prop, "gildfin")
			fish.scale = Vector3.ONE * 0.8
	if prop != null:
		add_child(prop)
		prop.visible = false


func _no_prop() -> void:
	if is_instance_valid(prop):
		prop.queue_free()
	prop = null
	prop_kind = ""


func _throw(rose: bool) -> void:
	var n := Node3D.new()
	add_child(n)
	if rose:
		Toon.add(n, Toon.cyl(0.012, 0.012, 0.42, 5), Color(0.24, 0.50, 0.24), Vector3(0, -0.2, 0))
		Toon.add(n, Toon.sphere(0.085, 10, 6), Color(0.90, 0.16, 0.24))
	else:
		Toon.add(n, Toon.sphere(0.14, 12, 7), Color(0.86, 0.20, 0.13), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.86, 1))
	var from: Vector3 = (crowd[randi() % crowd.size()].get_meta("home") as Vector3) + Vector3(0.3, 1.2, 0)
	var to := MARK + (Vector3(randf_range(-1.6, -0.9), 0.08, randf_range(-1.4, 2.6)) if rose else Vector3(-0.25, 1.35, randf_range(-0.1, 0.1)))
	thrown.append({"node": n, "from": from, "to": to, "t": -randf() * 0.25, "rose": rose})


func _run_thrown(delta: float) -> void:
	for q in thrown.duplicate():
		q.t += delta
		var k := clampf(q.t / 0.7, 0.0, 1.0)
		if q.t < 0.7:
			q.node.position = (q.from as Vector3).lerp(q.to, k) + Vector3.UP * sin(k * PI) * 1.9
			q.node.rotation = Vector3(q.t * 9.0, 0, q.t * 5.0)
		elif q.rose:
			q.node.rotation = Vector3(0, q.to.z, PI * 0.5)
			if q.t > 16.0:
				q.node.queue_free()
				thrown.erase(q)
		else:
			main.play_sfx("pop")
			main.spawn_burst(q.node.global_position, Color(0.90, 0.24, 0.15), 16, 0.13)
			q.node.queue_free()
			thrown.erase(q)


func _move_puppet(delta: float) -> void:
	if not is_instance_valid(pup):
		return
	var goal := WING + Vector3(0, 0.05 * sin(t * 5.0), 0.35 * sin(main.time * 1.3))
	var tip := 0.05 * sin(main.time * 3.1)
	var k := clampf(t / due, 0.0, 1.0)
	pup.visible = open_ > 0.12
	if is_instance_valid(hand):
		hand.visible = pup.visible
	if state == "hush" and t < 3.2:
		goal.z += 3.1
	if state == "cue":
		match cue:
			"swing":
				goal.z = lerpf(WING.z, MARK.z + 2.3, k * k)
				tip = -0.5 * k
			"block", "hop":
				tip = 0.35 * sin(minf(k * 2.0, 1.0) * PI)
			"say":
				goal.z = WING.z + 0.5
				tip = 0.14
			"noble":
				goal.z = WING.z + 0.9
	elif state == "last" or state == "asking" or state == "bow":
		tip = 1.35
		goal.y = STAGE + 0.1
	if kick > 0.0:
		goal.z = WING.z + 1.4 * kick
		tip = 0.7 * kick
	pup.position = pup.position.lerp(goal, clampf((16.0 if state == "cue" else 5.0) * delta, 0.0, 1.0))
	pup.rotation.x = lerpf(pup.rotation.x, tip, clampf(9.0 * delta, 0.0, 1.0))
	if is_instance_valid(hand):
		hand.position = Vector3(WING.x + 0.75, STAGE, pup.position.z + 0.2)
	if prop == null or not is_instance_valid(prop) or not (state in ["cue", "gap"]):
		return
	var u := t / due if state == "cue" else 1.0 + t
	prop.visible = u > 0.25
	var hit: bool = state == "gap" and judged in ["lovely", "good"]
	match prop_kind:
		"hop":
			prop.position = Vector3(MARK.x, STAGE + 0.42, lerpf(WING.z, MARK.z, clampf((u - 0.25) / 0.75, 0.0, 9.0)))
			prop.rotation.x = -prop.position.z * 2.2
		"duck":
			prop.position = Vector3(MARK.x, STAGE + 4.6, MARK.z)
			prop.rotation.x = lerpf(-1.35, 0.0, clampf((u - 0.25) / 0.75, 0.0, 1.0)) if u < 1.0 else 1.35 * sin(clampf((u - 1.0) * 2.0, 0.0, 1.0) * PI * 0.5)
		"block":
			if hit:
				prop.position += Vector3(-2.0, 5.0 - 14.0 * t, 5.0) * delta
				prop.rotation += Vector3(12, 5, 9) * delta
			else:
				var q := clampf((u - 0.25) / 0.75, 0.0, 1.0)
				prop.position = (WING + Vector3(0, 2.0, 0)).lerp(MARK + Vector3(0, 1.2, 0.5), q) + Vector3.UP * sin(q * PI) * 0.9
				prop.rotation.x = q * 7.0
				prop.visible = prop.visible and state == "cue"


# ---------------------------------------------------------------- the card

func _draw_board() -> void:
	var size := board.get_viewport_rect().size
	var mid := Vector2(size.x * 0.5, size.y - 86.0)
	if state == "hush":
		# What it is, on the curtain.
		var k := smoothstep(0.1, 0.5, t) * smoothstep(3.2, 2.6, t)
		Kit.text(board, Vector2(0, size.y * 0.47), PLAYS[play][0], 74, Color(1.0, 0.86, 0.52, k), HORIZONTAL_ALIGNMENT_CENTER, size.x, Kit.TITLE, 14)
		Kit.text(board, Vector2(0, size.y * 0.47 + 44), "by B. Flounce.  True, mostly.", 26, Color(0.98, 0.94, 0.86, k), HORIZONTAL_ALIGNMENT_CENTER, size.x, Kit.BODY, 8)
		return
	# Roses so far.
	var share := 5.0 * score / maxf(total * 2.0, 1.0) + 0.25
	for i in 5:
		var c := Vector2(mid.x - 76.0 + i * 38.0, 34.0)
		var got := share >= i + 1
		board.draw_line(c + Vector2(0, 6), c + Vector2(-3, 23), Color(0.26, 0.50, 0.26) if got else Color(0, 0, 0, 0.35), 2.5, true)
		for k in 5:
			board.draw_circle(c + Vector2.from_angle(TAU * k / 5.0 - 0.3) * 5.5, 6.2, Color(0.88, 0.14, 0.22) if got else Color(0.08, 0.05, 0.07, 0.42))
		board.draw_circle(c, 4.6, Color(0.62, 0.06, 0.14) if got else Color(0.08, 0.05, 0.07, 0.5))
	if state == "cue":
		var info: Array = CUES[cue]
		var word: String = info[2]
		var w := maxf(Kit.width(word, 40, Kit.TITLE) + (Kit.key_width(Keys.one(info[1])) + 18.0 if info[1] != "" else 0.0) + 64.0, 300.0)
		var r := Rect2(mid - Vector2(w * 0.5, 44), Vector2(w, 84))
		Kit.panel(board, "card", r)
		var x := r.position.x + (w - (w - 64.0)) * 0.5
		if info[1] != "":
			var cap := Keys.one(info[1])
			var span := Kit.key_width(cap) + 18.0 + Kit.width(word, 40, Kit.TITLE)
			x = mid.x - span * 0.5
			Kit.key(board, Vector2(x, r.position.y + 15), cap, Color.WHITE, Keys.pad)
			Kit.key_text(board, Vector2(x, r.position.y + 15), cap)
			Kit.text(board, Vector2(x + Kit.key_width(cap) + 18.0, r.position.y + 42), word, 40, Kit.GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.TITLE)
		else:
			Kit.text(board, Vector2(r.position.x, r.position.y + 42), word, 40, Kit.GOLD, HORIZONTAL_ALIGNMENT_CENTER, w, Kit.TITLE)
			Kit.text(board, Vector2(r.position.x, r.position.y + 66), "(touch nothing)", 17, Kit.DIM, HORIZONTAL_ALIGNMENT_CENTER, w)
		if cue != "noble":
			# It's time when the two of them meet.
			var y := r.end.y - 20.0
			var run := w * 0.5 - 34.0
			var gap := clampf((due - t) / maxf(due, 0.1), -0.2, 1.0) * run
			var near := absf(due - t) <= CLOSE
			board.draw_line(Vector2(mid.x - run, y), Vector2(mid.x + run, y), Kit.DIM, 2.0, true)
			board.draw_circle(Vector2(mid.x, y), 9.0, Color(0.88, 0.14, 0.22) if near else Color(0.55, 0.38, 0.24, 0.8))
			for s in [-1.0, 1.0]:
				board.draw_circle(Vector2(mid.x + s * maxf(gap, 0.0), y), 6.5, Kit.PARCH)
	elif judged_t > 0.0 and state == "gap":
		var words: String = {"lovely": "LOVELY!", "good": "They'll take it", "soon": "Too soon", "late": "Too late", "wrong": "That's not in the script", "fidget": "You FIDGETED"}[judged]
		var a := clampf(judged_t * 3.0, 0.0, 1.0)
		Kit.text(board, Vector2(0, mid.y + 6), words, 42, Color(1.0, 0.86, 0.45, a) if judged in ["lovely", "good"] else Color(1.0, 0.52, 0.42, a), HORIZONTAL_ALIGNMENT_CENTER, size.x, Kit.TITLE, 8)


# ---------------------------------------------------------------- keeping it

func pack() -> Dictionary:
	return {"best": best, "played": played}


func unpack(d: Dictionary) -> void:
	best = {}
	for k in d.get("best", {}):
		if PLAYS.has(k):
			best[k] = int(d.best[k])
	played = {}
	for k in d.get("played", {}):
		played[k] = int(d.played[k])
