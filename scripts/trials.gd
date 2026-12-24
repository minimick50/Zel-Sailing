extends Node3D
## The Seaward Trials. The Windsmiths liked a competition, and they liked winning it more, so they put
## a stone on every isle and something different behind each one. You stand in front of it, you say
## you'll have a go, and a round bit of floor comes up out of the sea to have it on.
## Medals are 1 to 3: bronze, silver, gold. What goes on during a go is in the trial_*.gd files.

const Toon = preload("res://scripts/toon.gd")
const Land = preload("res://scripts/land.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const Fighter = preload("res://scripts/fighter.gd")
const PlacesScript = preload("res://scripts/places.gd")
const CourtScript = preload("res://scripts/court.gd")
const KINDS := {"run": preload("res://scripts/trial_run.gd"), "herd": preload("res://scripts/trial_herd.gd"), "hush": preload("res://scripts/trial_hush.gd"),
	"chimes": preload("res://scripts/trial_chimes.gd"), "aim": preload("res://scripts/trial_aim.gd"), "gust": preload("res://scripts/trial_gust.gd"),
	"barrels": preload("res://scripts/trial_barrels.gd"), "hunt": preload("res://scripts/trial_hunt.gd"), "plates": preload("res://scripts/trial_plates.gd"),
	"ice": preload("res://scripts/trial_ice.gd"), "beat": preload("res://scripts/trial_beat.gd")}
const MEDALS := ["", "Bronze", "Silver", "Gold"]
const TINTS := [Color(0.40, 0.38, 0.36), Color(0.80, 0.48, 0.26), Color(0.82, 0.85, 0.90), Color(1.0, 0.80, 0.28)]
const TOP := 1.30              # how far the ground stands out of the water
const RISE := 2.1
const STEADY_AT := 8
const ROSETTE := "Rosette"
# mid: the middle of the new bit of the isle; stone: about where the stone goes; sea: where the ground comes up.
# marks: what you want for bronze, silver and gold. low: less is better.
const LIST := [
	{"id": "bread", "isle": "Home Isle", "name": "The Bread Round", "kind": "run", "mid": [14.0, 30.0], "stone": [18.6, 33.4], "n": 6, "reach": 60.0, "low": true, "marks": [45.0, 33.0, 25.0], "unit": "Loaves", "pays": 60, "who": "Winnie Thatch",
		"say": "Six loaves, six stops, all of them hot. The flags are where people have been told to stand. They won't be, but the flags will.",
		"how": "Touch every flag before the bread's cold. Any order. It's your legs.",
		"lines": ["\"ON THE STEP\"", "\"IS IT SEEDED?\"", "\"YOU'RE LATE\"", "\"I ORDERED TWO\"", "\"OOH, STILL WARM\"", "\"THAT'S NEXT DOOR'S\""], "after": ["Cold. They've gone and eaten a biscuit.", "Lukewarm. Nobody's said anything, which is how you know.", "Warm all the way through. Winnie'll have you again.", "They burnt their fingers. Every one of them. It's the highest praise there is."]},
	{"id": "hens", "isle": "Breezy Isle", "name": "Hens, Home", "kind": "herd", "mid": [33.0, 2.0], "stone": [38.6, 6.4], "beast": "hen", "big": 0.8, "n": 5, "low": true, "marks": [120.0, 78.0, 48.0], "unit": "Hens", "pays": 60, "who": "Farmer Oatley",
		"say": "Five hens. One pen. The hens know where the pen is. That isn't the difficulty.",
		"how": "They run away from you, so stand where you'd rather they weren't. Go gently: roll or swing at them and they'll go everywhere.",
		"lines": ["ONE", "TWO", "THREE", "FOUR", "FIVE"], "after": ["They've gone to bed in the hedge. They think they've won.", "In. Eventually. One of them's telling the others about it.", "In, and nobody ruffled. Oatley'd shake your hand if they weren't both full of hen.", "They went in as if they'd thought of it. You could do this for a living. You'd smell of it."]},
	{"id": "gran", "isle": "Stone Isle", "name": "Grandmother Stone", "kind": "hush", "mid": [-32.0, -6.0], "stone": [-37.4, -3.4], "sea": [-54.0, 8.0], "n": 9, "low": true, "marks": [70.0, 48.0, 33.0], "unit": "Wool", "pays": 70, "who": "the stones",
		"say": "She's having five minutes, and she's dropped her wool. Nine balls of it. There's a basket. If she looks up and you're moving, she'll have something to say.",
		"how": "While she hums, run about. When she stops humming, stop. You can carry three. If she catches you, she has back whatever you're holding.",
		"after": ["She's woken up. She's asked who let you in.", "All nine. She counted them twice. She was a bit pointed about it.", "All nine, and she only opened one eye.", "She never knew you were there. She's told the others the wool came back by itself."]},
	{"id": "winds", "isle": "Ruin Isle", "name": "The Four Winds", "kind": "chimes", "mid": [-31.0, -19.0], "stone": [-34.0, -25.0], "sea": [-39.0, -42.0], "n": 4, "marks": [5, 7, 9], "unit": "Notes", "pays": 80, "who": "the Windsmiths", "look": "bell",
		"tints": [Color(0.55, 0.85, 1.0), Color(1.0, 0.78, 0.36), Color(0.95, 0.46, 0.34), Color(0.60, 0.88, 0.52)],
		"say": "Four winds, four chimes. They play you something. You play it back. Then they put another one on the end, because they can't leave a tune alone.",
		"how": "Watch and listen, then hit them in the same order. A blade does it. So does a bullet. You can get one wrong.",
		"after": ["The winds would like to know what that was.", "You've got the start of it. Everybody's got the start of it.", "Hummable. The east wind's humming it.", "Note perfect. They've asked if you do weddings."]},
	{"id": "birds", "isle": "Gull Rock", "name": "Wooden Birds", "kind": "aim", "mid": [37.0, -2.0], "stone": [40.0, -5.0], "sea": [34.0, -26.0], "marks": [9, 15, 22], "unit": "Birds", "pays": 80, "who": "Mr Plover", "look": "bird",
		"say": "Nobody's to shoot at the birds. That's the rule on Gull Rock, and it's a good one. These are plywood.",
		"how": "Aim and fire. Forty-five seconds. The gold ones are worth three, and know it.",
		"after": ["The gulls have started coming to watch. It's not out of respect.", "You've winged a few. They're plywood. They're ALL wing.", "Good shooting. A real gull just left, quite quickly.", "There's nothing left but sawdust. Mr Plover's had to sit down."]},
	{"id": "stand", "isle": "Windspire Islet", "name": "Stand Your Ground", "kind": "gust", "mid": [-26.0, 3.0], "stone": [-30.4, 0.6], "sea": [-38.0, -18.0], "marks": [18.0, 32.0, 48.0], "unit": "Seconds", "pays": 90, "who": "the wind",
		"say": "The wind would like you to leave. It's prepared to be quite firm about it.",
		"how": "The arrows say which way it's about to blow. Get upwind first. Hold your shield up to dig in. Mind the washing.",
		"after": ["Off you went. It didn't even have to try.", "You stood there for a bit. The wind's stood there for ten thousand years, but it's a start.", "Well rooted. There are trees that'd be proud of that.", "It's given up. It's gone to bother somebody else. That's the first time that's ever happened."]},
	{"id": "stars", "isle": "Lenswick", "name": "Name That Star", "kind": "chimes", "mid": [-3.0, -38.0], "stone": [-10.6, -42.6], "sea": [-18.0, -60.0], "n": 6, "marks": [5, 7, 9], "unit": "Stars", "pays": 130, "who": "the lens-grinder", "look": "star",
		"tints": [Color(1.0, 0.86, 0.52), Color(0.62, 0.80, 1.0), Color(1.0, 0.56, 0.44), Color(0.72, 1.0, 0.76), Color(0.90, 0.66, 1.0), Color(0.96, 0.96, 1.0)],
		"say": "Six stars, on posts, for convenience. They come out one after another, in an order. It's always a different order. That's astronomy.",
		"how": "Watch them light, then hit them in the same order. One slip's allowed. Nobody'll write it down.",
		"after": ["Those are stars. The ones you wanted were the other stars.", "You know your way about up there, as far as the corner.", "A steady hand and a good head. They'd have let you hold the telescope.", "They've named one after you. It's a small one. It's behind the big one."]},
	{"id": "kegs", "isle": "Brawler's Ring", "name": "Barrel Night", "kind": "barrels", "mid": [36.0, 7.0], "stone": [40.6, 10.4], "sea": [58.0, 18.0], "marks": [22.0, 38.0, 54.0], "unit": "Seconds", "pays": 90, "who": "Bettina Odds",
		"say": "Every barrel's empty by the end of fight night, and somebody's got to put them somewhere. It's here. They're putting them here.",
		"how": "Jump them, roll through them, stand between them or hit them. Three times over and you're out. Red ones bounce.",
		"after": ["Bettina had you down for eleven seconds. She's done very well out of you.", "Still upright for a while there. There's money changing hands.", "They've run out of barrels twice. Somebody's gone to drink some more.", "Bettina's paid out. She's NEVER paid out. She's looking at you like weather."]},
	{"id": "spoons", "isle": "The Plot", "name": "Somebody's Spoons", "kind": "hunt", "mid": [37.0, 13.0], "stone": [42.0, 8.0], "n": 6, "reach": 13.0, "low": true, "marks": [110.0, 75.0, 52.0], "unit": "Spoons", "pays": 70, "who": "whoever was here before", "look": "spoon",
		"say": "Whoever had this place before buried the good spoons, so nobody'd have them. Then they had nothing to eat with, and left. There are six.",
		"how": "Walk about. It'll tell you if you're getting warmer. When you're stood on it, dig.",
		"lines": ["A SPOON", "ANOTHER SPOON", "HALF A SET", "A BENT ONE", "THE POSH ONE", "THE SUGAR SPOON!"], "after": ["You've dug up most of it now. It could do with it.", "Six spoons. You could have a party, if everybody had soup.", "The whole set. You've a nose for cutlery.", "Six for six, and hardly a wasted hole. The moles are taking notes."]},
	{"id": "rigger", "isle": "Hookspire", "name": "The Rigger's Round", "kind": "run", "mid": [-22.0, -24.0], "stone": [-22.6, -32.6], "n": 7, "reach": 62.0, "low": true, "marks": [40.0, 28.0, 21.0], "unit": "Knots", "pays": 90, "who": "Joan Halyard", "tint": Color(0.22, 0.46, 0.50),
		"say": "Seven knots want checking before the wind gets up. They're all done up. They were done up yesterday. That's not the point of checking.",
		"how": "Touch every flag, and don't go the way you came.",
		"lines": ["TIGHT", "THAT'S A GRANNY", "TIGHT", "WHO TIED THIS?", "THAT'S A BOW", "TIGHT", "THAT'S HOLDING UP THE SHED", "ALL FAST"], "after": ["The wind got up. So did the shed.", "Checked. Joan's going to check them again, but she'd do that anyway.", "All seven before the kettle boiled. That's a rigger's round.", "Joan never even put her knife down. She's thinking of putting it down now."]},
	{"id": "gate", "isle": "Redsail Fort", "name": "Gate Practice", "kind": "aim", "mid": [34.0, 13.0], "stone": [37.6, 15.6], "sea": [53.0, 28.0], "marks": [9, 15, 22], "unit": "Redsails", "pays": 110, "who": "Tess", "look": "board",
		"say": "They come up, you put them down. That's how the Redsails train. They've painted themselves on, look, which is either very brave or nobody told them. One of the boards is somebody's mum.",
		"how": "Forty-five seconds. Shoot the raiders. Do NOT shoot Mum. She's three off.",
		"after": ["You've been offered a job by the other side.", "Not bad. You can tell a raider from a lady with knitting, most of the time.", "Quick and careful. The gate's as good as shut.", "Not a mark on Mum. She's knitted you something. It's got three arms."]},
	{"id": "finders", "isle": "Wreckers' Reach", "name": "Finders", "kind": "hunt", "mid": [26.0, -26.0], "stone": [25.4, -34.0], "n": 7, "reach": 14.0, "low": true, "marks": [130.0, 90.0, 62.0], "unit": "Medals", "pays": 130, "who": "the last lot", "look": "medal",
		"say": "The Wreckers won this trial eleven years running, on account of having buried everybody else's medals. Seven of them. They're still down there.",
		"how": "Warmer, colder, dig. Listen to the ticking.",
		"lines": ["THIRD PLACE", "THIRD PLACE", "BEST IN SHOW. FOR A DOG", "SECOND PLACE", "TOOK PART", "SECOND PLACE", "FIRST! IT'S SOMEBODY ELSE'S"], "after": ["The Wreckers retain the title. They're not even here.", "All seven. You can't wear them. It'd be rude.", "Dug like a terrier. A well brought up one.", "Seven up before the tide turned. The Wreckers'd be furious, if they were the sort to write."]},
	{"id": "plates", "isle": "Emberwick Isle", "name": "The Floor's On", "kind": "plates", "mid": [36.0, -6.0], "stone": [40.4, -11.0], "sea": [61.0, -11.0], "marks": [8, 13, 19], "unit": "Goes", "pays": 110, "who": "the old works",
		"say": "The Windsmiths heated their floors. It was very advanced. They never found where you turn it down.",
		"how": "The flags that glow are about to go off. Stand on ones that don't. Three scorches and you're done. In every sense.",
		"after": ["Medium rare.", "A bit crisp at the edges. You could eat your dinner off you.", "Light on your feet. Your soles'll want seeing to.", "Not so much as a warm sock. The floor's sulking."]},
	{"id": "iron", "isle": "Clinker's Rock", "name": "Strike While It's Hot", "kind": "beat", "mid": [-32.0, 17.0], "stone": [-37.6, 15.4], "sea": [-56.0, 14.0], "marks": [44, 64, 82], "unit": "Work", "pays": 60, "who": "Ma Clinker",
		"say": "Ma Clinker says anybody can hit a thing. It's WHEN. She's said it for forty years, and she's usually holding a hammer when she says it.",
		"how": "Stand at the anvil. When the ring in the air meets the ring on the floor, hit it. It gets quicker, and then it gets funny.",
		"after": ["It was meant to be a horseshoe. It's more of a feeling.", "It's a horseshoe. For quite a strange horse.", "Good and square. Ma's turned it over twice and not said anything. That's a yes.", "It rang. You could hear it on Home Isle. Ma's gone to stand outside for a minute."]},
	{"id": "ice", "isle": "Rimehold", "name": "Thin Ice", "kind": "ice", "mid": [-37.0, 9.0], "stone": [-41.6, 12.0], "sea": [-63.0, 15.0], "marks": [8, 14, 20], "unit": "Fish", "pays": 160, "who": "Ragna",
		"say": "The fish jump on to the ice, because they think it's the sky. You've got about as long as they have.",
		"how": "Run through the fish. Don't stand about: it cracks, and it doesn't mend. If a bit goes under, another bit turns up. Falling in costs you six seconds and your dignity.",
		"after": ["You're the one that got away. Mostly downwards.", "Enough for supper. Not a sit-down supper.", "A proper catch, and dry above the knee. Ragna's impressed. That was the face.", "They've started jumping into your arms. Ragna says her grandfather could do that. Ragna's grandfather was a seal."]},
	{"id": "sheep", "isle": "The Mainland", "name": "Sheep, Reluctantly", "kind": "herd", "mid": [-41.0, 26.0], "stone": [-47.0, 31.0], "beast": "sheep", "n": 6, "low": true, "marks": [140.0, 95.0, 62.0], "unit": "Sheep", "pays": 110, "who": "Auntie Flo",
		"say": "Six sheep, going in there. They've been told. They said they'd think about it, and they're thinking about it over by the wall.",
		"how": "Walk round behind them. They like to go about together, apart from Kevin.",
		"lines": ["ONE", "TWO", "THREE", "FOUR", "FIVE"], "after": ["You've been out-thought by mutton.", "In, more or less in the order they felt like.", "In, and at a walk. Auntie Flo's put the good biscuits out.", "Six in a string, and Kevin led. KEVIN. Nobody's ever going to believe you."]},
]

static var _books := {}

var main: Node
var best := {}                 # id: 1 to 3
var marks := {}                # id: the best you've done, whatever it was measured in
var had: Array = []            # what you've been given for it
var beaten := false            # the last one
var met := false
var on := ""
var phase := ""                # rise, count, go, after, court
var t := 0.0
var game: Node3D
var ground: Node3D
var floor_: StaticBody3D
var stones := {}               # id: {"at", "yaw", "medal"}
var count := 0
var court: Node3D
var court_best := 0.0
var flames: Array = []
var crowd: Array = []          # whoever's come down to watch


static func info(id: String) -> Dictionary:
	if _books.is_empty():
		for q in LIST:
			_books[q.id] = q
	return _books.get(id, {})


static func at_isle(isle: String) -> Dictionary:
	for q in LIST:
		if q.isle == isle:
			return q
	return {}


func won() -> int:
	return best.values().filter(func(m): return int(m) > 0).size()


func golds() -> int:
	return best.values().filter(func(m): return int(m) >= 3).size()


func steady() -> bool:
	return had.has("steady")


func _isle(id: String) -> Dictionary:
	var n: String = info(id).isle
	for isl in main.islands:
		if isl.name == n:
			return isl
	return {}


func middle(id: String) -> Vector3:
	var q := info(id)
	var isl := _isle(id)
	return isl.pos + Vector3(q.mid[0], Land.y_at(isl.land, q.mid[0], q.mid[1]), q.mid[1])


func beside(id: String) -> Vector3:
	## In front of the stone, where you'd be if you'd just been reading it.
	var s: Dictionary = stones[id]
	for far in [1.5, 1.9, 1.2, 2.4]:
		for a in [0.0, 0.5, -0.5, 0.9, -0.9]:
			var at: Vector3 = s.at + Vector3(sin(s.yaw + PI + a), 0, cos(s.yaw + PI + a)) * far
			var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.2, at + Vector3.DOWN * 2.0, 1))
			if not hit.is_empty() and hit.normal.y > 0.75 and absf(hit.position.y - s.at.y) < 1.1:
				return hit.position + Vector3.UP * 0.08
	return s.at + Vector3(sin(s.yaw + PI), 0, cos(s.yaw + PI)) * 1.5 + Vector3.UP * 0.6


# ---------------------------------------------------------------- the stones

func build() -> void:
	court = CourtScript.new()
	court.main = main
	court.trials = self
	court.best = court_best
	add_child(court)
	if not main.places.done:
		await main.places.finished
	for q in LIST:
		if not main.places.stones.has(q.isle):
			push_warning("no room for the stone on " + q.isle)
			continue
		var s: Dictionary = main.places.stones[q.isle]
		var n := Node3D.new()
		add_child(n)
		n.global_position = s.at + Vector3(0, 2.34, 0)
		n.rotation.y = s.yaw
		stones[q.id] = {"at": s.at, "yaw": s.yaw, "medal": n}
		_hang(q.id)
		main.add_interactable(s.at + Vector3(sin(s.yaw + PI), 0, cos(s.yaw + PI)) * 1.35, 2.0, "E  Read the stone", ask.bind(q.id), func(): return on == "" and not main.player.in_boat and not main.player.riding)


func _hang(id: String) -> void:
	## Your medal, in the hole in the stone, where people can see it.
	var n: Node3D = stones[id].medal
	for c in n.get_children():
		c.queue_free()
	var m := int(best.get(id, 0))
	if m > 0:
		var c: Color = TINTS[m]
		Beasts._scenery(n, "isle", DressScript.BASE, "sw_medal", Vector3(0, -0.10, 0), 0.0, 1.15, {8: Color(c, 0.35), 7: Color(0.78, 0.24, 0.20), 9: Color(0.94, 0.90, 0.80)})


func _process(delta: float) -> void:
	var eye: Vector3 = main.cam_rig.global_position if main.cam_rig else Vector3.ZERO
	for id in stones:
		var n: Node3D = stones[id].medal
		n.visible = n.global_position.distance_squared_to(eye) < 4900.0
		if n.visible:
			n.rotation.y += delta * 0.9
	for f in flames:
		if is_instance_valid(f):
			f.scale = Vector3.ONE * (1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.013 + f.position.x))


func value(q: Dictionary, x: float) -> String:
	if q.kind in ["run", "herd", "hush", "hunt", "gust", "barrels"]:
		return "%.1f s" % x
	return str(int(x))


func _table(q: Dictionary) -> String:
	var s := []
	for i in 3:
		s.append("%s %s" % [MEDALS[i + 1], value(q, float(q.marks[i]))])
	return "      ".join(s)


func ask(id: String) -> void:
	var q := info(id)
	var m := int(best.get(id, 0))
	var pages: Array = []
	if not met:
		met = true
		pages.append("The writing's old, and somebody's kept the moss out of it.\n\"THE SEAWARD TRIALS. Sixteen stones. All comers. Bring your own knees.\"")
		pages.append("\"The Windsmiths have won every year since we started. Entries open until somebody else does.\"\nUnderneath, in chalk: \"are they still going? — asking for a friend\"")
	pages.append("THE SEAWARD TRIALS\n\"%s\"\n%s" % [q.name, q.say])
	pages.append("%s\n%s%s" % [q.how, _table(q), "" if m == 0 else "\nYou've had %s here: %s." % [MEDALS[m].to_lower(), value(q, float(marks.get(id, 0.0)))]])
	var opts := ["Have a go", "Not now"]
	if court.open_now():
		opts.insert(1, "The Last Trial")
		pages[-1] += "\nThere's another line at the bottom of the stone. It wasn't there before."
	main.open_dialog("", pages, opts, func(c: int):
		if c == 0:
			begin.call_deferred(id)
		elif opts[c] == "The Last Trial":
			court.ask.call_deferred(id))


# ---------------------------------------------------------------- having a go

func begin(id: String) -> void:
	_clear()
	var q := info(id)
	var isl := _isle(id)
	if q.has("sea"):
		var spot := Vector3(isl.pos.x + q.sea[0], 0, isl.pos.z + q.sea[1])
		if (main.boat.global_position - spot).length() < 13.5:
			main.open_dialog("", ["The water off the point bulges, thinks about it, and goes down again.\nYour boat's parked on it."], ["I'll move it", "Move it for me"], func(c: int):
				if c == 1:
					main.boat.global_position = Land.afloat(spot + (main.boat.global_position - spot).normalized() * 17.0 + Vector3(0.1, 0, 0), 5.0)
					main.play_sfx("splash")
					begin.call_deferred(id))
			return
	on = id
	main.player.controls_enabled = false
	main.player.clear_buffers()
	if q.has("sea"):
		_raise(q, isl)
		phase = "rise"
		t = 0.0
		var way: Vector3 = ground.global_position - main.player.global_position
		main.cam_rig.yaw = atan2(-way.x, -way.z)
		main.player.facing = (way * Vector3(1, 0, 1)).normalized()
		main.play_sfx("thunder")
		main.sounds.at("groan", ground.global_position, 8.0, 120.0)
	else:
		_set_out()


func _raise(q: Dictionary, isl: Dictionary) -> void:
	ground = Node3D.new()
	add_child(ground)
	ground.global_position = Vector3(isl.pos.x + q.sea[0], TOP - 6.0, isl.pos.z + q.sea[1])
	_gather(q, isl)
	if q.kind == "ice":
		return
	lay(ground, _paint(q.isle), q.kind != "hush" and q.kind != "beat")


func _gather(q: Dictionary, isl: Dictionary) -> void:
	## Whoever lives there comes down to the edge to see how you get on, and brings somebody.
	var s: Dictionary = stones[q.id]
	var out: Vector3 = ((ground.global_position - s.at) * Vector3(1, 0, 1)).normalized()
	var who: Array = PlacesScript.NEIGHBOURS.get(isl.name, []).map(func(n): return [n.person, n.look, float(n.get("size", 1.0))])
	for n in [["mags", {0: Color(0.80, 0.58, 0.46), 1: Color(0.26, 0.17, 0.12), 2: Color(0.52, 0.30, 0.24), 12: Color(0.86, 0.80, 0.62)}, 0.98], ["ollie", {0: Color(0.92, 0.72, 0.58), 1: Color(0.72, 0.42, 0.20), 2: Color(0.30, 0.44, 0.52), 12: Color(0.84, 0.62, 0.28)}, 0.82], ["wren", {1: Color(0.90, 0.89, 0.86), 2: Color(0.38, 0.44, 0.34), 12: Color(0.70, 0.38, 0.32)}, 0.94], ["pell", {0: Color(0.52, 0.35, 0.26), 1: Color(0.14, 0.11, 0.11), 2: Color(0.66, 0.50, 0.30), 12: Color(0.30, 0.46, 0.48)}, 1.0]]:
		who.append(n)
	var space := get_world_3d().direct_space_state
	var took: Array = []
	for far in [2.2, 3.4, 4.6, 6.0, 7.4]:
		for a in [0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
			if took.size() >= mini(who.size(), 5):
				return
			var at: Vector3 = s.at + out.rotated(Vector3.UP, a) * far
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.4, at + Vector3.DOWN * 3.0, 1))
			if hit.is_empty() or hit.normal.y < 0.84 or hit.position.y < 1.0 or absf(hit.position.y - s.at.y) > 1.8 or took.any(func(o): return o.distance_to(hit.position) < 1.0):
				continue
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(hit.position + Vector3.UP, hit.position + Vector3.UP + out * 1.4, 1)).is_empty():
				continue
			var one: Array = who[took.size()]
			var f: Node3D = Fighter.crew(self, one[0], "idle", Vector3.ZERO, 0.0, one[2], one[1])
			f.global_position = hit.position
			var to: Vector3 = ground.global_position - hit.position
			f.rotation.y = atan2(-to.x, -to.z) + randf_range(-0.2, 0.2)
			took.append(hit.position)
			crowd.append(f)


func _crowd(act: String) -> void:
	for i in crowd.size():
		if is_instance_valid(crowd[i]):
			crowd[i].act = act if act == "idle" or i % 3 != 2 else "idle"


func _paint(isle: String) -> Dictionary:
	match isle:
		"Emberwick Isle": return {0: Color(0.40, 0.36, 0.38), 1: Color(0.24, 0.22, 0.25), 5: Color(1.0, 0.50, 0.18, 1.8), 6: Color(0.40, 0.30, 0.20)}
		"Rimehold": return {0: Color(0.62, 0.66, 0.72), 1: Color(0.40, 0.44, 0.52), 2: Color(0.92, 0.95, 1.0), 5: Color(0.45, 0.92, 1.0, 1.6)}
		"Gull Rock": return {0: Color(0.64, 0.62, 0.56), 1: Color(0.44, 0.43, 0.41), 5: Color(1.0, 0.80, 0.42, 1.5)}
		"Redsail Fort": return {0: Color(0.60, 0.55, 0.52), 1: Color(0.36, 0.33, 0.34), 5: Color(1.0, 0.46, 0.30, 1.6)}
	return {0: Color(0.54, 0.52, 0.47), 1: Color(0.35, 0.34, 0.34), 5: Color(0.55, 1.0, 0.88, 1.5)}


func lay(under: Node3D, paint: Dictionary, face := true) -> StaticBody3D:
	## The Trial Ground itself: eight slices, a face in the middle, and a light to each slice.
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	under.add_child(b)
	main._collider(b, Vector3(0, -1.0, 0), main._cyl_shape(8.35, 2.0))
	for i in 8:
		var a := i * TAU / 8.0
		Beasts._scenery(under, "isle", DressScript.BASE, "sw_wedge", Vector3.ZERO, a, 1.0, paint)
		var o := Vector3(sin(a + TAU / 16.0), 0, cos(a + TAU / 16.0)) * 8.05
		Beasts._scenery(under, "isle", DressScript.BASE, "sw_post", o + Vector3(0, 0.2, 0), a + TAU / 16.0, 0.72, paint)
		main._collider(b, o + Vector3(0, 0.8, 0), main._cyl_shape(0.24, 1.6))
		var c: Color = paint.get(5, Color(0.55, 1.0, 0.88))
		var f := Toon.add(under, Toon.sphere(0.17, 10, 7), c, o + Vector3(0, 1.60, 0), Vector3.ZERO, Vector3(1, 1.5, 1))
		f.material_override = Toon.unshaded(Color(c.r, c.g, c.b))
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flames.append(f)
	Toon.add(under, Toon.cyl(8.0, 7.2, 2.4, 32), paint.get(1, Color(0.4, 0.4, 0.4)), Vector3(0, -1.55, 0))
	if face:
		Beasts._scenery(under, "isle", DressScript.BASE, "sw_boss", Vector3.ZERO, 0.0, 1.0, paint)
	else:
		Toon.add(under, Toon.cyl(1.9, 1.9, 0.3, 28), paint.get(1, Color(0.4, 0.4, 0.4)).lightened(0.15), Vector3(0, -0.155, 0))
	return b


func _set_out() -> void:
	## Everything where it goes, you where you go, and then a moment to look at it.
	var q := info(on)
	if is_instance_valid(game):
		game.queue_free()
	game = KINDS[q.kind].new()
	game.main = main
	game.trials = self
	game.q = q
	game.isl = _isle(on)
	add_child(game)
	game.global_position = ground.global_position if ground != null else stones[on].at
	game.g.randomize()
	game.set_up()
	var at: Vector3 = game.from()
	var look: Vector3 = (game.global_position if ground != null else middle(on)) - at
	if game.facing() != Vector3.ZERO:
		look = game.facing()
	if Vector2(look.x, look.z).length() < 0.5:
		look = Vector3.FORWARD
	main._teleport(at, atan2(-look.x, -look.z))
	main.player.facing = (look * Vector3(1, 0, 1)).normalized()
	phase = "count"
	t = 0.0
	count = 4


func _physics_process(delta: float) -> void:
	if on == "":
		return
	var p: CharacterBody3D = main.player
	if phase == "court":
		return
	if p.in_boat or p.health <= 0 or main.in_cave or main.state == "title":
		_clear()
		return
	if main.state != "play":
		return
	t += delta
	p.invuln = maxf(p.invuln, 0.15)      # nobody else gets a go
	match phase:
		"rise":
			p.controls_enabled = false
			var u := smoothstep(0.1, RISE - 0.2, t)
			ground.global_position.y = lerpf(TOP - 6.0, TOP, u) + 0.05 * sin(t * 40.0) * (1.0 - u)
			if t < RISE - 0.5 and fmod(t, 0.16) < delta:
				var a := randf() * TAU
				main.spawn_burst(Vector3(ground.global_position.x + cos(a) * 8.6, 0.2, ground.global_position.z + sin(a) * 8.6), Color(0.9, 0.97, 1.0), 12, 0.24)
				main.shake_camera(0.12)
			if t >= RISE and t - delta < RISE:
				main.hud.blackout(0.0, 0.28)
			if t > RISE + 0.36:
				ground.global_position.y = TOP
				_set_out()
				main.hud.flash(Color(0, 0, 0, 1), 0.45)
		"count":
			p.controls_enabled = false
			p.velocity.x = 0.0
			p.velocity.z = 0.0
			var n := 3 - int(t / 0.75)
			if n != count:
				count = n
				if n > 0:
					main.play_sfx("tick")
					main.hud.show_message(info(on).name if n == 3 else str(n + 0), 0.7)
				else:
					phase = "go"
					t = 0.0
					p.controls_enabled = true
					p.clear_buffers()
					main.play_sfx("horn")
					main.hud.show_message("GO", 0.8)
					_crowd("wave")
					get_tree().create_timer(2.4).timeout.connect(_crowd.bind("idle"))
					game.start()
		"go":
			game.t += delta
			if ground != null and (p.swimming or p.global_position.y < 0.15 and p.velocity.y <= 0.0 and not p.is_on_floor() and p.global_position.y < -0.4):
				game.wet()
				if not game.over:
					return
				main.play_sfx("splash")
			if not game.over:
				game.play(delta)
			if ground == null and p.global_position.distance_to(stones[on].at) > float(info(on).get("reach", 30.0)) + 45.0:
				main.hud.toast("You've wandered off. The stone doesn't say anything. It's a stone.", "quest", 4.0)
				_clear()
				return
			if game.over:
				_finish()
		"after":
			if t > 1.5:
				_again()


func grade(q: Dictionary, x: float) -> int:
	var m := 0
	for i in 3:
		if x <= float(q.marks[i]) + 0.0001 if q.get("low", false) else x >= float(q.marks[i]):
			m = i + 1
	return m


func _finish() -> void:
	var q := info(on)
	var x: float = snappedf(game.score, 0.1) if q.kind in ["run", "herd", "hush", "hunt", "gust", "barrels"] else float(game.score)
	var m := 0 if game.out else grade(q, x)
	var was := int(best.get(on, 0))
	phase = "after"
	t = 0.0
	game.set_meta("medal", m)
	if m > 0:
		_crowd("dance" if m == 3 else "wave")
		if not crowd.is_empty():
			main.sounds.at("cheer", crowd[0].global_position, 6.0, 90.0)
	if not game.out and (not marks.has(on) or (x < float(marks[on]) if q.get("low", false) else x > float(marks[on]))):
		marks[on] = x
	if m > was:
		best[on] = m
		var pay := 0
		for k in range(was + 1, m + 1):
			pay += int(q.pays * [0.0, 0.5, 0.7, 1.0][k])
		main.glass += pay
		main.play_sfx("pearl" if m == 3 else "chime")
		if m == 3:
			main.sounds.at("fanfare", main.player.global_position, 2.0)
		main.hud.show_card("%s: %s" % [q.name, MEDALS[m]], q.after[m], "%s      +%d doubloons      Stones  %d of %d" % [value(q, x), pay, won(), LIST.size()])
		_hang(on)
		_standing()
	else:
		main.play_sfx("chime" if m > 0 else "groan")
		main.hud.show_message("%s\n%s" % [q.after[m], "%s." % value(q, x) if not game.out else "Out of time."], 3.4)
	main.save_game()


func _again() -> void:
	phase = "asked"
	var q := info(on)
	var m: int = game.get_meta("medal")
	var next := ""
	if m < 3:
		next = "%s would be %s." % [value(q, float(q.marks[m])), MEDALS[m + 1].to_lower()]
	else:
		next = "There isn't anything better than gold. They did look."
	main.open_dialog("", ["%s  %s\n%s" % [q.name, "" if m == 0 else "- " + MEDALS[m].to_lower(), next]], ["Again", "That'll do"], func(c: int):
		if on == "":
			return
		if c == 0:
			main.hud.flash(Color(0, 0, 0, 1), 0.4)
			_set_out.call_deferred()
		else:
			_home.call_deferred())


func _home() -> void:
	var id := on
	var wet: bool = ground != null
	_clear()
	if wet:
		main._teleport(beside(id), stones[id].yaw + PI)
		main.hud.flash(Color(0, 0, 0, 1), 0.5)


func _clear() -> void:
	if on != "" and main.state != "title" and main.player.health > 0 and not main.player.in_boat:
		main.player.controls_enabled = main.state == "play"
	on = ""
	phase = ""
	if is_instance_valid(game):
		game.queue_free()
	game = null
	if is_instance_valid(ground):
		main.spawn_burst(ground.global_position * Vector3(1, 0, 1), Color(0.9, 0.97, 1.0), 20, 0.4)
		ground.queue_free()
	ground = null
	for f in crowd:
		if is_instance_valid(f):
			f.queue_free()
	crowd.clear()
	flames = flames.filter(func(f): return is_instance_valid(f) and not f.is_queued_for_deletion())


func line() -> String:
	if phase == "court":
		return court.line()
	if on == "" or not is_instance_valid(game):
		return ""
	return game.line() if phase == "go" else info(on).name


# ---------------------------------------------------------------- what you get for it

func _standing() -> void:
	var n := won()
	if n >= 4 and not had.has("rosette"):
		had.append("rosette")
		main.sail_dyes.append(ROSETTE)
		main.hud.toast("Four stones. That's a ROSETTE: Pell'll put it on your sail for nothing. It doesn't say what for.", "coin", 9.0)
	if n >= STEADY_AT and not had.has("steady"):
		had.append("steady")
		main.hud.toast("Eight stones. You've got STEADY FEET: blows only knock you half as far.", "quest", 9.0)
	if n >= 12 and not had.has("iron"):
		had.append("iron")
		main.might.earn(5, "twelve stones, and the Windsmiths' compliments")
	if n >= LIST.size() and not had.has("court"):
		had.append("court")
		main.hud.toast("Sixteen stones. There's a new line at the bottom of every one of them. It says THE LAST TRIAL.", "quest", 12.0)
	if golds() >= LIST.size() and not had.has("golds"):
		had.append("golds")
		main.glass += 800
		main.hud.toast("Sixteen GOLDS. The Windsmiths never managed that, and they made it up. +800 doubloons.", "coin", 12.0)


func pack() -> Dictionary:
	return {"best": best, "marks": marks, "had": had, "beaten": beaten, "met": met, "court": court.best if court else 0.0}


func unpack(d: Dictionary) -> void:
	var b: Variant = d.get("best", {})
	if typeof(b) == TYPE_DICTIONARY:
		for id in b:
			if not info(str(id)).is_empty():
				best[str(id)] = clampi(int(b[id]), 0, 3)
	var k: Variant = d.get("marks", {})
	if typeof(k) == TYPE_DICTIONARY:
		for id in k:
			marks[str(id)] = float(k[id])
	had = Array(d.get("had", []))
	beaten = bool(d.get("beaten", false))
	met = bool(d.get("met", false))
	court_best = float(d.get("court", 0.0))
