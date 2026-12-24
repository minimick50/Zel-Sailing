extends Node3D
## The Regatta. A committee boat lies off Home with Commodore Tibbs on it, six courses
## and three rivals who sail by the same wind you do. Each course is quicker than the
## last; finish first or second and the next one's yours to try.

const Toon = preload("res://scripts/toon.gd")
const Fighter = preload("res://scripts/fighter.gd")
const Bunting = preload("res://scripts/bunting.gd")
const RacerScript = preload("res://scripts/racer.gd")
const EchoScript = preload("res://scripts/echo.gd")

const POS := Vector3(50, 0, -66)
const WHO := "Commodore Tibbs"
const REACH := 9.0             # how near the middle of a gate counts
const WIDTH := 8.5             # from the middle to each buoy
# pace: how the quickest rival compares with a boat with nothing done to it. beats: gates after which the wind's in
# your teeth; everywhere else it comes round with you. gusts: [gate, how far on to the next, how far to one side]
const CHART := 3               # goes up when the marks are moved
const COURSES := [
	{"id": "harbour", "name": "The Harbour Dash", "laps": 2, "pace": 0.74, "beats": [], "coin": 80, "iron": 1,
		"about": "Twice round Home Isle. Mind the dock. The dock won't mind you.",
		"gates": [Vector2(34, -42), Vector2(48, -2), Vector2(34, 48), Vector2(-6, 67), Vector2(-52, 27), Vector2(-61, -42), Vector2(-16, -69)],
		"gusts": [[1, 0.5, 4.0], [4, 0.5, -4.0]]},
	{"id": "eight", "name": "The Figure of Eight", "laps": 1, "pace": 0.84, "beats": [], "coin": 120, "iron": 2,
		"about": "Round Breezy, across your own wake, and round Home the other way. Somebody always meets somebody in the middle.",
		"gates": [Vector2(62, -29), Vector2(82, -104), Vector2(136, -106), Vector2(170, -74), Vector2(167, -22), Vector2(120, -4), Vector2(56, -13), Vector2(33, 48), Vector2(-6, 68), Vector2(-52, 26), Vector2(-59, -45), Vector2(-14, -68)],
		"gusts": [[1, 0.5, 5.0], [5, 0.6, -4.0], [9, 0.5, 5.0]]},
	{"id": "needle", "name": "The Needle", "laps": 2, "pace": 0.92, "beats": [6], "coin": 170, "iron": 2,
		"about": "In and out of the water between here and Breezy. It's all corners. If you like corners, you'll be sick of them.",
		"gates": [Vector2(66, -20), Vector2(96, -4), Vector2(122, -18), Vector2(147, 6), Vector2(124, 30), Vector2(100, 14), Vector2(84, 18), Vector2(50, 14), Vector2(45, -7)],
		"gusts": [[1, 0.5, 4.0], [3, 0.5, 4.0], [8, 0.5, -4.0]], "gift": "keel"},
	{"id": "stones", "name": "The Three Lights", "laps": 1, "pace": 1.02, "beats": [7], "coin": 220, "iron": 3, "needs": "stones",
		"about": "Up past Stone Isle, down past the Ruins, and home. The old Windsmith run. Nobody's sung on it for a while.",
		"gates": [Vector2(28, -58), Vector2(-24, -68), Vector2(-74, -80), Vector2(-159, -78), Vector2(-170, -34), Vector2(-146, -8), Vector2(-120, 6), Vector2(-43, 16), Vector2(-27, 64), Vector2(-33, 108), Vector2(-9, 98), Vector2(18, 83), Vector2(48, 84), Vector2(35, 46), Vector2(43, 4), Vector2(52, -34)],
		"gusts": [[1, 0.5, 5.0], [5, 0.5, 5.0], [8, 0.5, -6.0], [11, 0.4, 5.0]]},
	{"id": "coil", "name": "The Coilwater Cup", "laps": 2, "pace": 1.12, "beats": [4], "coin": 280, "iron": 4, "needs": "tide_slain",
		"about": "Twice round the hole in the sea, outside the rocks, and round the Kettle for luck. The rocks are what's left of the last lot.",
		"gates": [Vector2(-91, -127), Vector2(-86, -177), Vector2(-116, -220), Vector2(-166, -226), Vector2(-205, -201), Vector2(-241, -170), Vector2(-238, -130), Vector2(-198, -112), Vector2(-143, -103)],
		"gusts": [[1, 0.5, 5.0], [3, 0.4, -5.0], [7, 0.5, 5.0]]},
	{"id": "long", "name": "The Long Way Round", "laps": 1, "pace": 1.22, "beats": [6, 15], "coin": 400, "iron": 6, "needs": "fort_freed",
		"about": "All of it. Every isle with a kettle on. My predecessor designed it. We found his hat.",
		"gates": [Vector2(64, -39), Vector2(82, -95), Vector2(123, -105), Vector2(176, -84), Vector2(184, -34), Vector2(177, 28), Vector2(195, 92), Vector2(145, 115), Vector2(110, 151), Vector2(62, 191), Vector2(2, 184), Vector2(-32, 126), Vector2(-26, 66), Vector2(-43, 16), Vector2(-92, 8), Vector2(-125, 4), Vector2(-150, -10), Vector2(-172, -37), Vector2(-152, -86), Vector2(-68, -78), Vector2(-4, -60)],
		"gusts": [[1, 0.5, 5.0], [4, 0.5, 6.0], [7, 0.5, -5.0], [9, 0.5, 5.0], [14, 0.5, 6.0], [18, 0.5, -5.0]], "gift": "wax"},
]
const RIVALS := [
	{"name": "Ferris Quick", "boat": "Second Helping", "edge": 1.0, "hull": Color(0.16, 0.34, 0.52), "sail": Color(0.97, 0.94, 0.86), "stripe": Color(0.90, 0.36, 0.22), "who": "ollie", "over": {2: Color(0.90, 0.36, 0.22), 12: Color(0.30, 0.18, 0.10), 1: Color(0.30, 0.18, 0.10)},
		"first": "Ferris Quick has already ordered.", "beaten": "\"Good race,\" says Ferris Quick, chewing."},
	{"name": "The Widow Tansy", "boat": "Not Again", "edge": 0.955, "hull": Color(0.22, 0.18, 0.26), "sail": Color(0.42, 0.34, 0.52), "stripe": Color(0.94, 0.88, 0.74), "who": "ines", "over": {2: Color(0.26, 0.20, 0.32)},
		"first": "The Widow Tansy wins, and looks no happier.", "beaten": "The Widow Tansy says her husband used to sail like that."},
	{"name": "Young Osk", "boat": "Mum's", "edge": 0.915, "hull": Color(0.72, 0.56, 0.24), "sail": Color(0.98, 0.84, 0.44), "stripe": Color(0.24, 0.52, 0.44), "who": "bex", "over": {2: Color(0.24, 0.52, 0.44)},
		"first": "Young Osk has WON! Somebody tell his mum. It's her boat.", "beaten": "Young Osk waves so hard he drops the tiller."},
]
const PLACES := ["1st", "2nd", "3rd", "4th"]

var main: Node
var best := {}                 # course: the best place you've had, from 1
var times := {}                # course: your quickest
var keel := false              # turns quicker, for good
var wax := false               # sails a little quicker, for good
var seen := false              # near enough to make out the flags, once
var second := false            # you've come second at least once
var state := ""                # "", "line", "race", "after"
var course := {}
var gates: Array = []          # Vector3, once each
var ways: Array = []           # which way each one's crossed
var marks: Array = []          # what you see of each
var gusts: Array = []
var racers: Array = []
var passed := 0
var clock := 0.0
var count := 0.0
var said := 9
var pushed := 0.0
var home_in := 0               # rivals finished
var barge: Node3D
var barge_t := 0.0
var gold: ShaderMaterial
var pale: ShaderMaterial
var spun := 0.0
var tracks := {}               # course: where you were, all the way round your best run
var splits := {}               # course: what the clock said at each buoy on it
var haunted := true            # bring your best run along
var echo: Node3D
var log_now := PackedInt32Array()
var log_t := 0.0
var split_now: Array = []
var gap_text := ""
var gap_t := 0.0
var glow: OmniLight3D
var lantern: StandardMaterial3D = Toon.unshaded(Color(1.0, 0.86, 0.52)).duplicate()


func build() -> void:
	## The committee boat: broad, painted, and flagged from end to end.
	barge = Node3D.new()
	barge.position = POS
	barge.rotation.y = 0.9
	add_child(barge)
	var hull := StaticBody3D.new()
	hull.collision_layer = 2
	hull.collision_mask = 0
	barge.add_child(hull)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(3.8, 4.0, 9.4)
	cs.shape = bx
	cs.position = Vector3(0, 0.5, -0.4)
	hull.add_child(cs)
	var white := Color(0.94, 0.92, 0.86)
	var red := Color(0.78, 0.22, 0.20)
	var wood := Color(0.42, 0.29, 0.19)
	Toon.ship_parts(barge, 3.6, 1.4, 9.6, Vector3(0, 0.4, -0.6), white, red, Color(0.72, 0.58, 0.40))
	for q in [["cabin_walls", white], ["cabin_roof", red], ["cabin_trim", wood], ["cabin_glass", Color(1.0, 0.86, 0.55)]]:
		Toon.add(barge, Toon.model(q[0]), q[1], Vector3(0, 0.95, 2.6), Vector3.ZERO, Vector3(2.8, 1.0, 1.9))
	for z in [-3.4, 0.4]:
		Toon.add(barge, Toon.cyl(0.10, 0.14, 7.0, 8), wood, Vector3(0, 4.2, z))
	var gay := [red, white, Color(0.20, 0.46, 0.62), Color(0.96, 0.76, 0.30)]
	Bunting.string(barge, Vector3(0, 7.6, -3.4), Vector3(0, 7.6, 0.4), 0.5, gay)
	Bunting.string(barge, Vector3(0, 1.9, -5.6), Vector3(0, 7.6, -3.4), 0.3, gay, Vector2(0.4, 0.5), 0.12, 0.0, 4)
	Bunting.string(barge, Vector3(0, 7.7, 0.4), Vector3(0, 7.7, 4.4), 0.2, gay, Vector2(0.4, 0.5), 0.12, 0.0, 7)
	Toon.add(barge, Toon.cyl(0.07, 0.10, 6.0, 7), wood, Vector3(0, 4.7, 4.4))
	# A chequered flag big enough to see from the dock.
	for i in 5:
		for k in 3:
			Toon.add(barge, Toon.box(Vector3(0.03, 0.62, 0.62)), Color(0.12, 0.12, 0.15) if (i + k) % 2 else white, Vector3(0, 6.7 - k * 0.62, 0.84 + i * 0.62))
	# The starting gun, and the man who's allowed to touch it.
	Toon.add(barge, Toon.model("gun_carriage"), wood, Vector3(0.9, 1.14, -2.4), Vector3(0, -90, 0), Vector3.ONE * 0.6)
	Toon.add(barge, Toon.model("naval_gun"), Color(0.86, 0.66, 0.30), Vector3(0.9, 1.58, -2.4), Vector3(0, -90, 0), Vector3.ONE * 0.6)
	Fighter.crew(barge, "brine", "lookout", Vector3(-0.5, 1.14, -1.4), 1.2, 1.0, {2: red, 1: Color(0.55, 0.32, 0.16), 12: white, 15: Color(0.55, 0.32, 0.16)})
	for q in [Vector3(0, 7.2, 0.62), Vector3(0, 7.2, -3.2), Vector3(0, 2.75, 1.35)]:
		Toon.add(barge, Toon.cyl(0.10, 0.13, 0.10, 8), Color(0.86, 0.66, 0.30), q + Vector3(0, 0.2, 0))
		var bulb := Toon.add(barge, Toon.sphere(0.17, 10, 6), Color.WHITE, q)
		bulb.material_override = lantern
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.80, 0.48)
	glow.omni_range = 13.0
	glow.light_energy = 0.0
	glow.position = Vector3(0, 4.4, -0.6)
	barge.add_child(glow)
	gold = Toon.mat_unique(Color(1.0, 0.82, 0.30))
	gold.set_shader_parameter("emission_color", Color(1.0, 0.76, 0.26, 0.75))
	pale = Toon.mat_unique(Color(0.62, 0.70, 0.80))


func on() -> bool:
	return state != ""


func can_hail() -> bool:
	var d: Vector3 = main.boat.global_position - POS
	return state == "" and main.race_state == "" and Vector2(d.x, d.z).length() < 13.0


func open_to_you(i: int) -> bool:
	return i == 0 or int(best.get(COURSES[i - 1].id, 9)) <= 2


func locked(c: Dictionary) -> String:
	match c.get("needs", ""):
		"stones":
			return "" if main.pearls >= 2 else "Not until two of the Lodestones are found. There's no lights to go round, otherwise."
		"tide_slain":
			return "" if main.tide_slain else "Not while there's something LIVING in it. We lost a whole Tuesday."
		"fort_freed":
			return "" if main.fort_freed else "It goes past Redsail Fort. They shoot at boats. We've written."
	return ""


func _matters(s: Node) -> bool:
	return s.is_in_group("prizes") or s == main.wanted_ship


func company() -> bool:
	## A ship close by with somebody on it who'd be missed.
	for s in get_tree().get_nodes_in_group("sloops"):
		if _matters(s) and not s.dead and s.global_position.distance_to(main.boat.global_position) < 110.0:
			return true
	return false


func hail() -> void:
	if company():
		main.open_dialog(WHO, ["Is that ship with YOU? No? Then I should see to it, if I were you. I'm not having it in the photographs."])
		return
	if main.cargo.active() or main.castaways.active():
		main.open_dialog(WHO, ["Not with that aboard! Deliver it first. Racing's for the unburdened."])
		return
	var pages := ["AHOY! Welcome to the committee boat! I'm the committee.", "Six courses, three rivals, one gun. I do the gun. Sail between the buoys, in order, and don't dawdle. First or second gets you the next one. And I've had a word with the wind: it'll come round with you. Mostly."] if best.is_empty() else ["AHOY! Back for more? The others are already insufferable."]
	var rows: Array = []
	for i in COURSES.size():
		var c: Dictionary = COURSES[i]
		var shut := locked(c)
		if not open_to_you(i):
			shut = "Come first or second in %s and we'll talk." % COURSES[i - 1].name
		var had: int = int(best.get(c.id, 0))
		var extra := "not sailed yet" if had == 0 else "%s   %.1f s" % [PLACES[had - 1], float(times.get(c.id, 0.0))]
		rows.append({"text": c.name, "extra": extra, "price": 0, "note": c.about if shut == "" else shut, "can": shut == ""})
	var had_run := not tracks.is_empty()
	if had_run:
		rows.append("Leave my echo ashore  (it sails your best run with you)" if haunted else "Bring my echo along  (it sails your best run with you)")
	rows.append("Just admiring the flags")
	main.open_dialog(WHO, pages, rows, func(k: int):
		if k < COURSES.size() and open_to_you(k) and locked(COURSES[k]) == "":
			start(COURSES[k])
		elif had_run and k == COURSES.size():
			haunted = not haunted
			main.hud.toast("Your echo's %s." % ("coming along" if haunted else "staying ashore"), "quest", 3.0)
			main.save_game())


# ---------------------------------------------------------------- getting ready

func start(c: Dictionary) -> void:
	stop()
	# Any raider that was after you is told to wait. Captains and cutters are left be.
	for g in ["sloops", "mines"]:
		for s in get_tree().get_nodes_in_group(g):
			if not _matters(s):
				s.queue_free()
	course = c
	state = "line"
	main.race_state = "regatta"
	passed = 0
	clock = 0.0
	count = 4.2
	said = 9
	home_in = 0
	pushed = 0.0
	gates.clear()
	ways.clear()
	var n: int = c.gates.size()
	for g in c.gates:
		gates.append(Vector3(g.x, 0, g.y))
	for i in n:
		ways.append((gates[(i + 1) % n] - gates[(i - 1 + n) % n]).normalized())
	# The line's square to the first leg, or everybody starts by turning.
	ways[0] = (gates[1] - gates[0]).normalized()
	for i in n:
		marks.append(_gate(gates[i], ways[i], i == 0))
	for g in c.gusts:
		var a: Vector3 = gates[g[0]]
		var b: Vector3 = gates[(int(g[0]) + 1) % n]
		var way := (b - a).normalized()
		gusts.append({"node": _gust(a.lerp(b, g[1]) + way.cross(Vector3.UP) * float(g[2]), way), "wait": 0.0})
	_blow(0)
	main.wind_angle = main.wind_target
	var back: Vector3 = -ways[0]
	var side: Vector3 = ways[0].cross(Vector3.UP)
	var yaw := atan2(-ways[0].x, -ways[0].z)
	var lanes := [-1.5, 0.5, 1.5]
	for i in RIVALS.size():
		var r := RacerScript.new()
		r.main = main
		r.fleet = self
		r.card = RIVALS[i]
		r.lane = lanes[i] * 1.6
		r.pace = float(c.pace) * float(RIVALS[i].edge)
		r.heading = yaw
		add_child(r)
		r.global_position = gates[0] + back * 13.0 + side * lanes[i] * 5.0
		racers.append(r)
	main.boat.global_position = gates[0] + back * 13.0 + side * -0.5 * 5.0
	main.boat.heading = yaw
	main.boat.speed = 0.0
	main.boat.anchored = true
	main.cam_rig.yaw = yaw
	main.cam_rig.snap()
	main.hud.flash(Color(0, 0, 0, 1), 0.8)
	main.hud.show_message("%s. %s\nGet your sail up, and wait for the gun." % [c.name, "One lap." if int(c.laps) == 1 else "Two laps."], 3.0)
	_light()
	log_now.clear()
	log_t = 0.0
	split_now.clear()
	gap_t = 0.0
	if haunted and tracks.has(c.id):
		echo = EchoScript.new()
		echo.main = main
		echo.fleet = self
		echo.path = EchoScript.unsquash(tracks[c.id])
		add_child(echo)


func _gate(at: Vector3, way: Vector3, line: bool) -> Node3D:
	var g := Node3D.new()
	add_child(g)
	g.global_position = at
	g.rotation.y = atan2(-way.x, -way.z)
	var cloth := [Color(0.12, 0.12, 0.15), Color(0.95, 0.94, 0.90)] if line else [Color(0.86, 0.26, 0.22), Color(0.96, 0.92, 0.82), Color(0.96, 0.74, 0.28)]
	for s in [-1.0, 1.0]:
		var x: float = WIDTH * s
		Toon.add(g, Toon.cyl(0.95, 0.62, 1.1, 14), Color(0.86, 0.26, 0.22) if s < 0.0 else Color(0.22, 0.54, 0.42), Vector3(x, 0.25, 0))
		Toon.add(g, Toon.cyl(0.97, 0.90, 0.22, 14), Color(0.95, 0.93, 0.88), Vector3(x, 0.55, 0))
		Toon.add(g, Toon.cyl(0.08, 0.11, 5.4, 7), Color(0.44, 0.31, 0.21), Vector3(x, 3.2, 0))
		var lamp := Toon.add(g, Toon.sphere(0.34, 12, 8), Color.WHITE, Vector3(x, 6.1, 0))
		lamp.name = "Lamp%d" % int(s + 1.0)
	Bunting.string(g, Vector3(-WIDTH, 5.7, 0), Vector3(WIDTH, 5.7, 0), 0.7, cloth, Vector2(0.62, 0.7), 0.10, 0.0, 3)
	return g


func _gust(at: Vector3, way: Vector3) -> Node3D:
	## A cat's-paw: a streak of quicker air you can see on the water.
	var g := Node3D.new()
	add_child(g)
	g.global_position = at
	g.rotation.y = atan2(-way.x, -way.z)
	for k in 4:
		var m: Material = Toon.unshaded(Color(0.62, 1.0, 0.72, 0.50 + 0.14 * k), true)
		for s in [-1.0, 1.0]:
			var bar := Toon.add(g, Toon.box(Vector3(4.0, 0.05, 1.0)), Color.WHITE, Vector3(1.5 * s, 0.45, 4.5 - k * 2.9), Vector3(0, -38.0 * s, 0))
			bar.material_override = m
			bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var air := CPUParticles3D.new()
	air.amount = 22
	air.lifetime = 0.9
	air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	air.emission_box_extents = Vector3(2.8, 0.7, 4.0)
	air.position = Vector3(0, 1.5, 3.0)
	air.direction = Vector3(0, 0.05, -1)
	air.spread = 3.0
	air.gravity = Vector3.ZERO
	air.initial_velocity_min = 9.0
	air.initial_velocity_max = 14.0
	var streak := BoxMesh.new()
	streak.size = Vector3(0.05, 0.05, 1.7)
	streak.material = Toon.unshaded(Color(0.90, 1.0, 0.97, 0.75), true)
	air.mesh = streak
	g.add_child(air)
	return g


func _blow(leg: int) -> void:
	## The Commodore's had a word with the wind. It comes over one shoulder or the other all
	## the way round, but for a leg here and there where he forgot, or says he did.
	var n := gates.size()
	leg = posmod(leg, n)
	var to: Vector3 = gates[(leg + 1) % n] - gates[leg]
	var yaw := atan2(to.x, to.z)
	var off: float = PI - 0.62 if leg in course.beats else 1.15
	var a := yaw + off
	var b := yaw - off
	var now: float = main.wind_angle
	main.set_wind(a if absf(wrapf(a - now, -PI, PI)) < absf(wrapf(b - now, -PI, PI)) else b, 900.0)
	if leg in course.beats and state == "race":
		main.hud.show_message("Wind's against you! Zigzag: about fifty degrees off it, one side and then the other.", 3.0)


func _light() -> void:
	## The next gate glows. The two after it can be seen. The rest stay out of the way.
	var n := gates.size()
	for i in n:
		var ahead := posmod(i - passed, n)
		if passed + ahead > last_gate():
			ahead = 99
		marks[i].visible = ahead <= 2
		for q in ["Lamp0", "Lamp2"]:
			marks[i].get_node(q).material_override = gold if ahead == 0 else pale


func last_gate() -> int:
	## Gates to go through before it's over, the line itself being the last.
	return gates.size() * int(course.laps)


# ---------------------------------------------------------------- racing

func _physics_process(delta: float) -> void:
	barge_t += delta
	if barge != null and barge.global_position.distance_squared_to(main.boat.global_position) < 60000.0:
		barge.position.y = main.wave_height(POS.x, POS.z) - 0.35
		barge.rotation.z = sin(barge_t * 0.9) * 0.03
		barge.rotation.x = sin(barge_t * 0.7) * 0.02
		glow.light_energy = 1.5 * main.night
		lantern.albedo_color = Color(0.62, 0.56, 0.46).lerp(Color(1.0, 0.86, 0.52), main.night)
		if not seen and main.player.in_boat and barge.global_position.distance_to(main.boat.global_position) < 48.0 and main.state == "play":
			seen = true
			main.hud.toast("A boat with a great many flags on. Pull up alongside and say hello.", "quest", 6.0)
	pushed = maxf(pushed - delta, 0.0)
	if state == "":
		return
	if main.race_state != "regatta" or (state != "after" and not main.player.in_boat):
		stop()
		if main.player.health > 0:
			main.hud.show_message("You've retired from the race. The Commodore writes it down, slowly.", 3.0)
		return
	if main.state != "play":
		return
	var boat: Node3D = main.boat
	match state:
		"line":
			boat.anchored = true
			boat.speed = 0.0
			count -= delta
			var left := ceili(count)
			if left < said and left <= 3 and left >= 1:
				said = left
				main.hud.show_message("%d" % left, 0.8)
				main.play_sfx("tick")
			if count <= 0.0:
				state = "race"
				boat.anchored = false
				main.play_sfx("boom")
				main.shake_camera(0.2)
				main.hud.show_message("GO!", 1.0)
		"race":
			clock += delta
			gap_t = maxf(gap_t - delta, 0.0)
			# The first note's at the gun, and then twice a second.
			if clock >= log_t:
				log_t += EchoScript.STEP
				EchoScript.note(log_now, boat.global_position, boat.heading)
			_your_gate(boat)
			if state != "race":
				return
			for g in gusts:
				g.wait = maxf(g.wait - delta, 0.0)
				g.node.visible = g.wait <= 0.0
				var d: Vector3 = boat.global_position - g.node.global_position
				if g.wait <= 0.0 and Vector2(d.x, d.z).length() < 5.2:
					g.wait = 12.0
					pushed = 2.6
					boat.speed = minf(boat.speed + 5.0, 34.0)
					main.play_sfx("wind")
					main.spawn_burst(boat.global_position + Vector3.UP * 1.2, Color(0.75, 1.0, 0.96), 18, 0.18)
			if home_in >= racers.size() and clock > slowest() + 45.0:
				main.hud.show_message("They've gone in for their tea. The race is over.", 3.0)
				stop()
				return
			var off: Vector3 = boat.global_position - next_gate()
			if Vector2(off.x, off.z).length() > 230.0:
				main.hud.show_message("You're a long way off the course. The Commodore's stopped looking for you.", 3.0)
				stop()
				return
		"after":
			count -= delta
			if count <= 0.0:
				stop()
				return
	spun += delta
	for i in marks.size():
		if marks[i].visible:
			marks[i].position.y = main.wave_height(gates[i].x, gates[i].z) - 0.1
			marks[i].rotation.z = 0.03 * sin(spun * 1.1 + i)
	for g in gusts:
		var at: Vector3 = g.node.global_position
		g.node.position.y = main.wave_height(at.x, at.z) + 0.15
		g.node.scale = Vector3.ONE * (1.0 + 0.06 * sin(spun * 5.0))


func slowest() -> float:
	var t := 0.0
	for r in racers:
		t = maxf(t, r.finished)
	return t


func next_gate() -> Vector3:
	return gates[passed % gates.size()] if not gates.is_empty() else POS


func _your_gate(boat: Node3D) -> void:
	var d: Vector3 = boat.global_position - next_gate()
	if Vector2(d.x, d.z).length() > REACH:
		return
	main.play_sfx("chime")
	main.spawn_burst(boat.global_position + Vector3.UP * 2.0, Color(1, 0.9, 0.4), 16, 0.14)
	passed += 1
	split_now.append(snappedf(clock, 0.01))
	var then: Array = splits.get(course.id, [])
	if haunted and passed <= then.size() and passed > 1:
		var gap: float = clock - float(then[passed - 1])
		gap_text = "%.1f s %s your best" % [absf(gap), "ahead of" if gap <= 0.0 else "behind"]
		gap_t = 3.0
	if passed > last_gate():
		_finish()
		return
	_blow(passed - 1)
	if passed > 1 and (passed - 1) % gates.size() == 0:
		main.hud.show_message("%s You're %s." % ["Last lap!" if passed > gates.size() * (int(course.laps) - 1) else "Round again!", PLACES[place() - 1]], 1.8)
	_light()


func along(done: int, at: Vector3) -> float:
	## How far round somebody is, in metres.
	if done == 0:
		return -at.distance_to(gates[0])
	var n := gates.size()
	var sum := 0.0
	for i in done:
		sum += gates[i % n].distance_to(gates[(i + 1) % n])
	return sum - Vector2(at.x - gates[done % n].x, at.z - gates[done % n].z).length()


func yours() -> float:
	return along(passed, main.boat.global_position)


func place() -> int:
	var mine := yours()
	var p := 1
	for r in racers:
		if r.finished > 0.0 or along(r.passed, r.global_position) > mine:
			p += 1
	return p


func on_home(r: Node3D) -> void:
	home_in += 1
	if state == "race":
		main.hud.toast("%s is home, %s." % [r.card.name, PLACES[home_in - 1]], "quest", 4.0)


func _finish() -> void:
	var p := home_in + 1
	state = "after"
	count = 7.0
	for m in marks:
		m.visible = false
	var had: int = int(best.get(course.id, 9))
	var quickest: float = float(times.get(course.id, 9999.0))
	best[course.id] = mini(p, had)
	times[course.id] = minf(clock, quickest)
	if clock < quickest or not tracks.has(course.id):
		EchoScript.note(log_now, main.boat.global_position, main.boat.heading)
		tracks[course.id] = EchoScript.squash(log_now)
		splits[course.id] = split_now.duplicate()
	var coin := 0
	var iron := 0
	if p <= 3:
		coin = int(float(course.coin) * [1.0, 0.5, 0.25][p - 1])
		if had <= p:
			coin = maxi(coin / 4, 5)
		elif p == 1:
			iron = int(course.iron)
	main.glass += coin
	var text := ""
	if p == 1:
		text = RIVALS.pick_random().beaten
		main.play_sfx("pearl")
	else:
		for r in racers:
			if r.rank == 1:
				text = r.card.first
		main.play_sfx("chime" if p == 2 else "hurt")
	second = second or p == 2
	main.hud.show_card("%s, %s" % [course.name, PLACES[p - 1]], text, "%.1f seconds%s%s" % [clock, "  New best!" if clock < quickest and quickest < 9000.0 else "", "   +%d doubloons" % coin if coin > 0 else ""])
	if iron > 0:
		main.might.earn(iron, course.name)
	if p == 1 and had > 1:
		_gift(str(course.get("gift", "")))
	var i := COURSES.find(course)
	if p <= 2 and had > 2 and i + 1 < COURSES.size():
		main.hud.toast("The Commodore's got another course for you: %s." % COURSES[i + 1].name, "quest", 6.0)
	if won_all() and had > 1 and p == 1:
		main.hud.toast("Every course won. There's a new sail dye with Pell: Chequers.", "quest", 7.0)
	main.save_game()


func _gift(what: String) -> void:
	match what:
		"keel":
			keel = true
			main.hud.toast("A racing keel! Your boat turns quicker from now on.", "quest", 7.0)
		"wax":
			wax = true
			main.hud.toast("A tin of racing wax! Your boat's a little quicker from now on.", "quest", 7.0)


func won_all() -> bool:
	return COURSES.all(func(c): return int(best.get(c.id, 9)) == 1)


func wins() -> int:
	return COURSES.filter(func(c): return int(best.get(c.id, 9)) == 1).size()


func push() -> float:
	## What the race, and what you've won in it, does for your speed.
	return (1.05 if wax else 1.0) * (1.22 if pushed > 0.0 else 1.0)


func stop() -> void:
	for list in [marks, racers]:
		for n in list:
			if is_instance_valid(n):
				n.queue_free()
		list.clear()
	for g in gusts:
		g.node.queue_free()
	gusts.clear()
	gates.clear()
	ways.clear()
	if is_instance_valid(echo):
		echo.queue_free()
	echo = null
	if state != "":
		state = ""
		course = {}
		pushed = 0.0
		main.wind_timer = minf(main.wind_timer, 40.0)
		if main.race_state == "regatta":
			main.race_state = ""


func hud_text() -> String:
	match state:
		"line":
			return "%s: get your sail up" % course.name
		"race":
			var n := gates.size()
			var lap := ""
			if int(course.laps) > 1:
				lap = "   Lap %d / %d" % [clampi((maxi(passed, 1) - 1) / n + 1, 1, int(course.laps)), int(course.laps)]
			return "%s of 4%s   Gate %d / %d   %s" % [PLACES[place() - 1], lap, mini(passed + 1, last_gate() + 1), last_gate() + 1, gap_text if gap_t > 0.0 else "%.1f s" % clock]
		"after":
			return "Finished!"
	return ""


func pack() -> Dictionary:
	return {"best": best, "times": times, "keel": keel, "wax": wax, "second": second, "seen": seen, "tracks": tracks, "splits": splits, "haunted": haunted, "chart": CHART}


func unpack(d: Dictionary) -> void:
	best = {}
	times = {}
	tracks = {}
	splits = {}
	haunted = bool(d.get("haunted", true))
	for c in COURSES:
		if Dictionary(d.get("best", {})).has(c.id):
			best[c.id] = int(d.best[c.id])
			times[c.id] = float(Dictionary(d.get("times", {})).get(c.id, 0.0))
		var run := str(Dictionary(d.get("tracks", {})).get(c.id, ""))
		if run != "" and int(d.get("chart", 1)) == CHART:     # a run round the old marks is no use on the new ones
			tracks[c.id] = run
			splits[c.id] = Array(Dictionary(d.get("splits", {})).get(c.id, []))
	keel = bool(d.get("keel", false))
	wax = bool(d.get("wax", false))
	second = bool(d.get("second", false))
	seen = bool(d.get("seen", false)) or not best.is_empty()
