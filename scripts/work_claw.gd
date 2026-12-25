extends "res://scripts/work.gd"
## The Grabber. A crane, a claw, and a pen full of what used to be on ships. Three goes. The claw
## swings, so let it settle, and it lets go of things, because it's that sort of claw.

const PRICE := 15
const GOES := 3
const POST := Vector3(0, 0, -3.4)
const TIP := 5.0               # the end of the jib's this high
const PEN := Vector3(0, 0, -8.4)
const HALF := Vector2(2.3, 1.5)
# what: model, whose colours, how big, how easily it slips, how many, what you say, what you get
const THINGS := {
	"boot": ["rm_boots", "room", 1.3, 0.05, 2, "A boot. There's a foot-shaped hole in it, which is how you know.", {}],
	"crate": ["dg_crates", "isle", 0.42, 0.25, 2, "A crate of planks. Dry in the middle.", {"plank": 5}],
	"iron": ["anvil", "isle", 0.8, 0.45, 1, "Storm iron, and a crab who'd been using it.", {"iron": 3}],
	"safe": ["ls_safe", "isle", 0.62, 0.62, 1, "The SAFE! It's got ninety doubloons in it and a strong smell of herring.", {"coin": 90}],
	"clock": ["rm_clock", "room", 0.42, 0.35, 1, "A clock. It's right! No. Now it isn't.", {"coin": 25}],
	"chair": ["rm_chair", "room", 0.95, 0.20, 1, "A chair, with a clerk in it. \"I've been down there since TUESDAY,\" he says. He's had a whip-round for whoever got him out. It was just him.", {"coin": 35}],
	"toad": ["toad", "beast", 0.55, 0.10, 1, "", {}],
	"keg": ["dg_keg", "isle", 0.85, 0.30, 1, "A powder keg. Damp, but five bombs' worth of it isn't.", {"bomb": 5}],
	"squeeze": ["rm_squeeze", "room", 1.5, 0.15, 1, "A squeezebox. It plays one note, underwater. It's the right one.", {"coin": 40}],
}
const Indoors := preload("res://scripts/indoors.gd")

var crane: Node3D
var claw: Node3D
var cable: MeshInstance3D
var items: Array = []          # {id, n, at}
var phase := ""
var at := Vector2.ZERO         # over the pen
var swing := Vector2.ZERO
var swing_v := Vector2.ZERO
var low := 3.0                 # how far down the claw is, from the tip
var goes := 0
var t := 0.0
var held := {}
var slips := false
var got: Array = []


func build() -> void:
	deck(3.8, 5.2)
	crane = Node3D.new()
	crane.position = POST
	add_child(crane)
	piece("wk_crane", Vector3.ZERO, 0.0, 1.0, {}, crane)
	round_(0.34, 2.6, POST + Vector3(0, 1.3, 0.3))
	claw = Node3D.new()
	add_child(claw)
	piece("wk_claw", Vector3.ZERO, 0.0, 0.85, {}, claw)
	cable = Toon.add(self, Toon.cyl(0.022, 0.022, 1.0, 6), Color(0.86, 0.78, 0.56))
	_pen()
	who("tamsin", "arm", Vector3(-1.5, 0, -0.6), 0.5)
	Toon.add(self, Toon.cyl(0.05, 0.06, 2.0, 6), DARK, Vector3(1.6, 0.9, 0.3))
	Toon.add(self, Toon.box(Vector3(1.4, 0.72, 0.06)), DARK, Vector3(1.6, 1.8, 0.26))
	label("THE GRABBER\n3 goes, 15", Vector3(1.6, 1.8, 0.31), 0.0050, PARCH, 0.0)
	spot(POST + Vector3(0.95, 0.6, 1.4), 1.8, "E  Have a go", ask)
	_restock()
	_hang(0.0)


func _pen() -> void:
	## Barrels round the edge and a net across, just under.
	for i in 16:
		var a := i * TAU / 16.0
		var p := PEN + Vector3(cos(a) * (HALF.x + 0.75), -position.y + 0.06, sin(a) * (HALF.y + 0.75))
		var b := Toon.add(self, Toon.cyl(0.30, 0.30, 1.15, 12), Color(0.52, 0.36, 0.22) if i % 2 else Color(0.78, 0.24, 0.18), p)
		b.rotation = Vector3(PI * 0.5, 0, 0)
		b.basis = Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI * 0.5)
		b.visibility_range_end = 160.0
	var net := Toon.add(self, Toon.cyl(1.0, 1.0, 0.05, 28), Color(0.40, 0.34, 0.24), PEN + Vector3(0, -position.y - 0.14, 0), Vector3.ZERO, Vector3(HALF.x + 0.7, 1, HALF.y + 0.7))
	net.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _restock() -> void:
	for q in items:
		q.n.queue_free()
	items = []
	var g := RandomNumberGenerator.new()
	g.seed = 31 + main.day_count * 7717
	var spots: Array = []
	for i in 4:
		for k in 3:
			spots.append(Vector2(-HALF.x + 0.35 + i * (HALF.x * 2.0 - 0.7) / 3.0, -HALF.y + 0.3 + k * (HALF.y * 2.0 - 0.6) / 2.0))
	for k in THINGS:
		for i in int(THINGS[k][4]):
			var p: Vector2 = spots.pop_at(g.randi() % spots.size()) + Vector2(g.randf_range(-0.18, 0.18), g.randf_range(-0.18, 0.18))
			var n := Node3D.new()
			add_child(n)
			var q: Array = THINGS[k]
			var mi: MeshInstance3D
			if q[0] == "toad":
				mi = Beasts.piece(n, "toad")
			elif q[0] == "anvil":
				mi = Toon.add(n, Toon.sphere(0.34, 9, 6), Color(0.34, 0.40, 0.52))
			else:
				mi = Beasts._scenery(n, "room" if q[1] == "room" else "isle", Indoors.PAINT if q[1] == "room" else DressScript.BASE, q[0], Vector3.ZERO, 0.0, 1.0, {})
			mi.scale = Vector3.ONE * float(q[2])
			mi.visibility_range_end = 90.0
			n.rotation = Vector3(g.randf_range(-0.25, 0.25), g.randf() * TAU, g.randf_range(-0.25, 0.25))
			n.position = PEN + Vector3(p.x, -position.y - 0.16, p.y)
			items.append({"id": k, "n": n, "at": p})


func morning() -> void:
	if works.game != self:
		_restock()


func ask() -> void:
	main.open_dialog("Tamsin", ["\"Fifteen for three goes. Move it over what you fancy, let it stop swinging, drop it. Things in the middle of the claw stay in the claw. That's the whole of the science.\""], [{"text": "Three goes", "price": PRICE, "note": "%d things in there." % items.size(), "can": main.glass >= PRICE and not items.is_empty()}, "Not today"], func(c: int):
		if c == 0:
			main.glass -= PRICE
			begin())


func begin() -> void:
	works.begin(self, "stand")
	phase = "aim"
	goes = GOES
	at = Vector2(0, 0.6)
	swing = Vector2.ZERO
	swing_v = Vector2.ZERO
	low = 2.4
	t = 0.0
	got = []
	held = {}
	main.player.global_position = to_global(POST + Vector3(0.95, 0.05, 1.45))
	main.player.facing = global_transform.basis * Vector3(0, 0, -1)


func _hang(_delta: float) -> void:
	## The jib turns to where the claw is, and the cable runs along it.
	var over := PEN + Vector3(at.x, 0, at.y)
	var out := over - (POST + Vector3(0, 0, 0.3))
	crane.rotation.y = atan2(-out.x, -out.z)
	var far := Vector2(out.x, out.z).length()
	var top := POST + Vector3(0, 0, 0.3) + out.normalized() * far + Vector3(0, TIP - 0.3 + 0.12 * (far - 5.0) - 0.0, 0)
	var c := top + Vector3(swing.x * low * 0.4, -low, swing.y * low * 0.4)
	claw.position = c
	claw.rotation = Vector3(swing.y * 0.4, 0, -swing.x * 0.4)
	var d := top - c
	cable.position = (top + c) * 0.5
	cable.basis = Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, d.length(), 1))


func _floor() -> float:
	## How far down the cable goes to put the claw round something.
	return TIP - 0.3 + position.y - 0.95


func play(delta: float) -> void:
	t += delta
	var p: CharacterBody3D = main.player
	p.facing = (global_transform.basis * Vector3(0, 0, -1)).normalized()
	var was := at
	match phase:
		"aim":
			var push := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
			at += push * 1.7 * delta
			at = at.clamp(-HALF, HALF)
			low = move_toward(low, 2.4, 2.4 * delta)
			if t > 0.4 and Input.is_action_just_pressed("jump"):
				phase = "down"
				main.play_sfx("whirr")
			elif t > 0.4 and Input.is_action_just_pressed("interact"):
				_enough()
				return
		"down":
			low = move_toward(low, _floor(), 3.0 * delta)
			if low >= _floor() - 0.01:
				_grab()
		"shut":
			if t > 0.45:
				phase = "up"
				t = 0.0
				main.play_sfx("whirr")
		"up":
			low = move_toward(low, 2.2, 2.2 * delta)
			if not held.is_empty() and slips and low < lerpf(_floor(), 2.2, 0.55):
				_drop_it()
			if low <= 2.21:
				phase = "home" if not held.is_empty() else "aim"
				t = 0.0
				if held.is_empty():
					_next()
		"home":
			at = at.move_toward(Vector2(1.2, HALF.y + 1.9), 3.2 * delta)
			if at.distance_to(Vector2(1.2, HALF.y + 1.9)) < 0.05:
				_have_it()
	var a := (at - was) / maxf(delta, 0.001)
	swing_v += (-swing * 13.0 - swing_v * 1.5 - (a - Vector2(get_meta("last", Vector2.ZERO))) * 1.0) * delta
	set_meta("last", a)
	swing_v -= a * delta * 1.2
	swing = (swing + swing_v * delta).limit_length(0.9)
	_hang(delta)
	if not held.is_empty():
		held.n.position = claw.position + Vector3(0, -1.05, 0)
	works.view(to_global(Vector3(2.6, 4.9, -2.4)), to_global(PEN + Vector3(0, 0.0, 0.0)), delta, 58.0, 4.0)


func _grab() -> void:
	phase = "shut"
	t = 0.0
	main.play_sfx("clang")
	main.spawn_burst(claw.global_position - Vector3.UP, Color(0.9, 0.97, 1.0), 14, 0.16)
	var tip := Vector2(claw.position.x - PEN.x, claw.position.z - PEN.z)
	var best := {}
	var near_ := 0.62
	for q in items:
		var d: float = q.at.distance_to(tip)
		if d < near_:
			near_ = d
			best = q
	if best.is_empty():
		main.hitmarks.shout("WATER", claw.global_position)
		return
	held = best
	# Dead centre's safest. Nothing's safe.
	slips = randf() < float(THINGS[best.id][3]) * (0.4 if near_ < 0.24 else 1.0) + maxf(near_ - 0.24, 0.0) * 1.4
	items.erase(best)


func _drop_it() -> void:
	main.hitmarks.shout(["NO", "OH, COME ON", "IT WAS RIGHT THERE"][randi() % 3], claw.global_position)
	main.play_sfx("splash")
	var tip := Vector2(claw.position.x - PEN.x, claw.position.z - PEN.z).clamp(-HALF, HALF)
	held.at = tip
	held.n.position = PEN + Vector3(tip.x, -position.y - 0.16, tip.y)
	items.append(held)
	held = {}


func _have_it() -> void:
	var k: String = held.id
	var q: Array = THINGS[k]
	held.n.queue_free()
	held = {}
	got.append(k)
	var has: Dictionary = q[6]
	main.glass += int(has.get("coin", 0))
	main.planks = mini(main.planks + int(has.get("plank", 0)), main.plank_cap())
	main.might.iron += int(has.get("iron", 0))
	if has.has("bomb") and main.has_bombs:
		main.bombs = mini(main.bombs + int(has.bomb), main.bomb_cap())
	if k == "toad":
		main.play_sfx("blub")
		main.hud.show_message("A toad. It looks at the claw, looks at you, and gets back in.", 3.6)
	else:
		main.play_sfx("win" if int(has.get("coin", 0)) >= 90 else "chime")
		main.hud.show_message(q[5], 3.8)
	works.record(id, float(works.marks.get(id, 0.0)) + 1.0)
	if k == "safe":
		works.best[id] = 3
	_next()


func _next() -> void:
	goes -= 1
	t = 0.0
	if goes <= 0 or items.is_empty():
		_enough()
		return
	phase = "aim"
	at = at.clamp(-HALF, HALF)


func _enough() -> void:
	phase = ""
	at = Vector2(0, 0.6)
	works.finish(to_global(POST + Vector3(0.95, 0.1, 1.9)), rotation.y)
	main.save_game()


func stop() -> void:
	phase = ""
	if not held.is_empty():
		held.n.queue_free()
		held = {}


func idle(delta: float) -> void:
	if works.game != self:
		swing = Vector2(0.10 * sin(main.time * 0.9), 0.06 * sin(main.time * 1.3))
		low = lerpf(low, 2.4, clampf(delta * 2.0, 0.0, 1.0))
		_hang(delta)


func paint(ci: Control) -> void:
	if phase == "aim":
		says(ci, "WASD  Move it      Space  Drop it      E  Stop")


func line() -> String:
	return "The Grabber      %d %s left" % [goes, "go" if goes == 1 else "goes"]
