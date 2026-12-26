extends Node3D
## Odd things that want moving, and the rent. The odd things float off whichever isle they're off until
## you've somebody's word for it that you'll take them, and a rope. The rent goes by every so often
## behind a tug, and nobody's word comes into it.

const Toon = preload("res://scripts/toon.gd")
const Land = preload("res://scripts/land.gd")
const Tows = preload("res://scripts/tows.gd")
const BargeScript = preload("res://scripts/barge.gd")
const RentScript = preload("res://scripts/rentboat.gd")
const SloopScript = preload("res://scripts/sloop.gd")
const CorksScript = preload("res://scripts/corks.gd")
const BuoyScript = preload("res://scripts/buoy.gd")
const RED := Color(0.72, 0.10, 0.12)
# from, to: isles. off, by: which way out from each it floats, in degrees. says: before; go: once you've said yes;
# done: well, all right, and barely.
const LIST := [
	{"id": "piano", "name": "A Grand Piano", "from": "Home Isle", "to": "Brawler's Ring", "off": 150.0, "by": 200.0, "who": "Mags", "pays": 90,
		"says": ["\"It's my aunt's. She's left it to Bettina, at the Ring. She never liked Bettina.\"", "\"It'll float. It's FLOATING. Only it doesn't like the wet, so nothing quick. If you're throwing up spray, that's my aunt's middle C.\""], "go": "Rope on, and gently",
		"done": ["There's a tune in it yet. Bettina's cried, and then charged people to watch.", "It plays. It plays something. Bettina says it's modern.", "It's more of an aquarium. Bettina's put a fish in it, and the fish is quite good."]},
	{"id": "berg", "name": "An Iceberg", "from": "Rimehold", "to": "Emberwick Isle", "off": 60.0, "by": -30.0, "who": "Ragna", "pays": 260,
		"says": ["\"Emberwick wants ice. For drinks. They've sent eleven letters, and the last one was on fire.\"", "\"Take this. It is a small one. It'll be smaller. Don't stop for anything, and don't hit anything. The penguins haven't been told.\""], "go": "Straight there, and quick",
		"done": ["That's drinks for a month. The penguins have been given a bucket each.", "It's enough for a jug. A big jug. The penguins are in it.", "It's a glass of water, with three penguins stood round it."]},
	{"id": "house", "name": "Somebody's House", "from": "Lanternmire", "to": "Breezy Isle", "off": 40.0, "by": 250.0, "who": "Auntie Pim", "pays": 220,
		"says": ["\"I'm moving. I've told everybody. Nobody's asked how.\"", "\"I'm stopping in it. I'm not leaving my plates with a stranger. There's twelve. Take the corners WIDE.\""], "go": "Mind the plates",
		"done": ["All stood where she wants it, facing the wrong way. She likes it facing the wrong way.", "She says some of those plates were only for best, and there isn't a best any more.", "She's eating off the floor. She says it's like being young."]},
	{"id": "head", "name": "A Very Large Head", "from": "Ruin Isle", "to": "Stone Isle", "off": 215.0, "by": 60.0, "who": "The Professor", "pays": 200,
		"says": ["\"The rest of him's on Stone Isle. They've had his feet for four hundred years and they've just worked out whose they are.\"", "\"He's nine tons. He takes a while to start, and then he takes a while to STOP. Think about stopping early. Think about it before you set off.\""], "go": "He's got a kind face",
		"done": ["Not a mark on him. They've stood him by his feet. He looks relieved.", "They've put him with his feet. He's got more character now.", "They've put him with his feet and stood back a bit. He looks as if he's going to say something about it."]},
	{"id": "rockets", "name": "Two Hundred Rockets", "from": "Clinker's Rock", "to": "Gull Rock", "off": -60.0, "by": 40.0, "who": "Young Ash", "pays": 180,
		"says": ["\"They're for Plover's birthday. He doesn't know. He'll know. Everybody'll know.\"", "\"Don't let anybody near them with a light. There's a man in a rowing boat who's been asking. He's very nice. He SMOKES.\""], "go": "Keep him off",
		"done": ["Every one of them went off at once, on purpose this time. Plover's hat's in Lenswick.", "There were enough left to spell PLOV.", "There was one. It went \"fft\". Plover said it was the thought."]},
	{"id": "whale", "name": "A Whale, Stuck", "from": "Gull Rock", "to": "", "off": 250.0, "by": 0.0, "who": "Mr Plover", "pays": 0,
		"says": ["\"He came in to look at the gulls and the tide went out. He's being very good about it.\"", "\"There's a rope round his tail already. Pull when he breathes OUT. When he breathes in he's twice the size, and you're just annoying him.\""], "go": "Poor lad",
		"done": ["He's gone. He looked back. You can't tell with whales, but he did."]},
	{"id": "pub", "name": "The Slipped Mooring", "from": "Windspire Islet", "to": "Wreckers' Reach", "off": 60.0, "by": 100.0, "who": "The Landlord", "pays": 340,
		"says": ["\"It's a pub. It's always been on this isle, and this isle's never had anybody ON it. That's been the main trouble, commercially.\"", "\"I'd like to go where the drinkers are. There's a slight matter of the licence. If anybody in a red boat asks, we're a barn.\""], "go": "Last orders",
		"done": ["Open for business. The first one's on the house, and so's the second, and then the house tips.", "Open, with a short menu. It says \"beer\", and then it says \"was\".", "Open. There's a stool. You can have a go on the stool."]},
	{"id": "isle", "name": "Half an Island", "from": "Hookspire", "to": "", "off": 60.0, "by": 0.0, "who": "A Hermit", "pays": 300,
		"says": ["\"I came out here to be alone. So did HE. We've been alone together for nine years.\"", "\"I've sawn it down the middle. I'd like my half to be somewhere I can't hear him hum. He doesn't know he hums.\""], "go": "Which way's nobody?",
		"done": ["Perfect peace. He's started humming. It's the same tune."]},
]

const NEAR := 12.5             # to the middle of the ring, and stopped, is there

var main: Node
var done := {}                 # id: how well, 1 to 3
var active := ""
var here: Node3D = null        # whichever one's about
var is_done_one := false       # and whether it's only there because it lives there now
var target := Vector3.INF
var mark: Node3D
var moving := false            # it's under way
var look_t := 0.0
var rent_t := 170.0
var tug: Node3D = null
var barges: Array = []
var met := false
var returned := 0
var from_isle := ""
var escort := false
var since := 0.0


static func info(id: String) -> Dictionary:
	for q in LIST:
		if q.id == id:
			return q
	return {}


func busy() -> bool:
	return active != ""


func roped(n: Node3D) -> bool:
	## Whether your boat's on the other end of it.
	for l in main.rope.lines:
		if (l.a.kind == "boat" and l.b.kind == "thing" and l.b.node == n) or (l.b.kind == "boat" and l.a.kind == "thing" and l.a.node == n):
			return true
	return false


func burden() -> float:
	## What's behind you, off your speed.
	var k := 1.0
	for l in main.rope.lines:
		for e in [l.a, l.b]:
			if e.kind == "thing" and is_instance_valid(e.node) and e.node.is_in_group("towables") and float(e.node.pulled) > 0.0 and not e.node.held:
				k += 0.20 * float(e.node.mass)
	return 1.0 / k


func taken(n: Node3D) -> bool:
	## Can you put a rope on it?
	return n is BargeScript or (n == here and active != "" and not is_done_one)


# ---------------------------------------------------------------- where they are

func _isle(n: String) -> Dictionary:
	return main.lease._isle(n)


func off_isle(n: String, deg: float, room := 7.0, out := 5.0) -> Vector3:
	## Open water, that side of it.
	var isl := _isle(n)
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = room
	q.shape = ball
	q.collision_mask = 3
	q.exclude = [main.boat.get_rid(), main.player.get_rid()]
	for k in 36:
		var a := deg_to_rad(deg) + (k + 1) / 2 * 0.17 * (1 if k % 2 == 0 else -1)
		var d := Vector3(cos(a), 0, sin(a))
		var at: Vector3 = isl.pos + d * (Land.reach(isl, isl.pos + d * 60.0) + room + out)
		at.y = 0.0
		if Land.afloat(at, room).distance_to(at) > 0.5 or at.distance_to(main.lease.berth(n)) < room + 8.0:
			continue
		if _swirls(at, room + out):
			continue
		q.transform.origin = at + Vector3.UP * 0.5
		if space.intersect_shape(q, 2).is_empty():
			return at
	return Land.afloat(isl.pos + Vector3(cos(deg_to_rad(deg)), 0, sin(deg_to_rad(deg))) * 60.0, room)


func _swirls(at: Vector3, room: float) -> bool:
	for w in get_tree().get_nodes_in_group("whirlpools"):
		if Vector2(at.x - w.global_position.x, at.z - w.global_position.z).length() < w.radius + room:
			return true
	return false


func somewhere_deep(from: Vector3, far: float) -> Vector3:
	var best := from
	var most := -1.0
	for k in 24:
		var a := k * TAU / 24.0
		var at := from + Vector3(cos(a), 0, sin(a)) * far
		if absf(at.x) > 330.0 or absf(at.z) > 330.0:
			continue
		var near := 999.0
		for isl in main.islands:
			near = minf(near, Vector2(at.x - isl.pos.x, at.z - isl.pos.z).length() - Land.reach(isl, at))
		if near > most:
			most = near
			best = at
	best.y = 0.0
	return best


func _spot_of(q: Dictionary, landed: bool) -> Vector3:
	return off_isle(q.to, q.by, 6.0, 12.0) if landed and q.to != "" else off_isle(q.from, q.off, 6.0)


func _make(q: Dictionary, landed: bool) -> Node3D:
	var kind: Variant = {"piano": Tows.Piano, "berg": Tows.Berg, "house": Tows.House, "head": Tows.Head, "rockets": Tows.Rockets, "whale": Tows.Whale, "pub": Tows.Pub, "isle": Tows.Isle}[q.id]
	var n: Node3D = kind.new()
	n.main = main
	n.job = q
	n.shut = landed
	n.position = q.at
	main.add_child(n)
	if not landed:
		n.held = true
	else:
		n.rotation.y = randf() * TAU
	return n


func _look_about() -> void:
	## One at a time: whichever's nearest, if you're near enough to see it.
	if active != "" or not main.lease.built:
		return
	var at: Vector3 = main.boat.global_position
	var best := {}
	var low := 230.0
	for q in LIST:
		var landed: bool = done.has(q.id)
		if landed and (q.to == "" or q.id == "berg"):
			continue
		if not landed and not main.lease.ours(q.from):
			continue
		var isl := _isle(q.to if landed else q.from)
		var d := Vector2(at.x - isl.pos.x, at.z - isl.pos.z).length()
		if d < low:
			low = d
			best = q
	if best.is_empty() or (here != null and is_instance_valid(here) and here.job.id == best.id):
		if best.is_empty() and here != null:
			_away()
		return
	_away()
	var q := best.duplicate()
	is_done_one = done.has(q.id)
	q["at"] = _spot_of(best, is_done_one)
	here = _make(q, is_done_one)


func _away() -> void:
	if is_instance_valid(here):
		here.queue_free()
	here = null


# ---------------------------------------------------------------- asking, and taking

func near_by() -> bool:
	return is_instance_valid(here) and active == "" and not is_done_one and main.state == "play" and Vector2(here.global_position.x - main.boat.global_position.x, here.global_position.z - main.boat.global_position.z).length() < 15.0


func prompt() -> String:
	return "E  Ask about it"


func hail() -> void:
	var q: Dictionary = here.job
	main.boat.speed = minf(main.boat.speed, 2.0)
	if main.cargo.active() or main.castaways.active() or main.regatta.on():
		main.open_dialog(q.who, ["\"You've got your hands full. We're not going anywhere. That's the trouble.\""])
		return
	main.open_dialog(q.who, q.says, [q.go, "Not today"], func(c: int):
		if c == 0:
			take(q.id))


func take(id: String) -> void:
	active = id
	since = 0.0
	moving = false
	var q := info(id)
	here.held = id == "whale"
	target = off_isle(q.to, q.by, 6.0, 12.0) if q.to != "" else Vector3.INF
	if target != Vector3.INF:
		mark = CorksScript.lay(main, target, NEAR)
		for k in 4:
			var b := Node3D.new()
			BuoyScript.small(b, Color(0.92, 0.66, 0.20))
			Toon.flag(b, Vector2(1.5, 0.95), Color(0.95, 0.88, 0.70), Vector3(0, 2.3, 0), -60.0, Color(0.16, 0.42, 0.50))
			mark.tie(b, k * PI / 2.0)
	main.play_sfx("chime")
	main.hud.toast("Look at it and press X to throw a rope. Then sail.", "i_rope", 7.0)


func line() -> String:
	var q := info(active)
	if not is_instance_valid(here):
		return ""
	if not roped(here) and not (active == "whale" and here.loose):
		return "Put a rope on it  (X)"
	return ("To %s      " % q.to if q.to != "" else "") + here.how()


func spot() -> Array:
	if not is_instance_valid(here):
		return []
	if active == "whale" or active == "isle" and roped(here):
		return []
	if not roped(here):
		return [here.global_position, here.job.name.to_lower(), false]
	return [target, info(active).to, false]


func give_up(words: String) -> void:
	active = ""
	target = Vector3.INF
	main.boat.tow = Vector3.ZERO
	if is_instance_valid(mark):
		mark.queue_free()
	_away()
	look_t = 6.0
	if words != "":
		main.hud.toast(words, "quest", 5.0)


func whale_done(w: Node3D, arrived: bool) -> void:
	var at := w.global_position
	main.boat.tow = Vector3.ZERO
	if not arrived:
		_finish(2, "He's away. He'd have shown you something, if you'd held on.", 60)
		return
	for i in 6:
		var a := i * TAU / 6.0
		main.spawn_pickup("glass", 20, at + Vector3(cos(a) * 5.0, 0.5, sin(a) * 5.0), false, true)
	main.might.earn(3, "a whale's thanks")
	_finish(3, info("whale").done[0], 80)


func _finish(m: int, words: String, pay: int) -> void:
	var q := info(active)
	if q.is_empty() or not is_instance_valid(here):
		return
	var thing := here
	var first: bool = not done.has(active)
	done[active] = maxi(int(done.get(active, 0)), m)
	main.glass += pay
	main.play_sfx("win")
	main.renown.count("tows")
	if q.to != "":
		main.landed["cargo:" + q.to] = int(main.landed.get("cargo:" + q.to, 0)) + 1
	main.hud.show_card("%s, Moved" % q.name if q.id != "whale" else "Off You Go", words, "+%d doubloons      %d of %d" % [pay, done.size(), LIST.size()])
	if first and done.size() == LIST.size():
		main.might.earn(8, "moving everything there is to move")
		get_tree().create_timer(6.0).timeout.connect(func(): main.hud.toast("That's everything. There's nothing left anywhere that's in the wrong place.", "quest", 7.0))
	for l in main.rope.lines.duplicate():
		for e in [l.a, l.b]:
			if e.kind == "thing" and e.get("node") == thing:
				main.rope._drop(l)
				break
	active = ""
	target = Vector3.INF
	if is_instance_valid(mark):
		mark.queue_free()
	if q.id in ["whale", "berg", "isle"]:
		thing.shut = true
		thing.remove_from_group("towables")
		var tw := thing.create_tween()
		tw.tween_interval(3.0 if q.id == "whale" else 9.0)
		tw.tween_property(thing, "position:y", -9.0, 5.0)
		tw.tween_callback(thing.queue_free)
		here = null
	else:
		thing.shut = true
		is_done_one = true
	look_t = 10.0
	main.save_game()


func _arrived() -> void:
	var q := info(active)
	var k: float = here.left()
	var m := 3 if k >= 0.72 else 2 if k >= 0.38 else 1
	if q.id == "berg":
		m = 3 if k >= 0.55 else 2 if k >= 0.30 else 1
	_finish(m, q.done[clampi(3 - m, 0, q.done.size() - 1)], int(q.pays * [0.0, 0.35, 0.65, 1.0][m]))


func send_ships(n: Node3D, how_many: int) -> Array:
	var out: Array = []
	for i in how_many:
		var a := randf() * TAU
		var at := Land.afloat(n.global_position + Vector3(cos(a), 0, sin(a)) * 62.0, 6.0)
		var s := SloopScript.new()
		s.main = main
		s.tide_ship = true
		s.sight = 80.0
		s.hail_text = ""
		s.announced = true
		s.position = Vector3(at.x, 0, at.z)
		main.add_child(s)
		out.append(s)
	return out


# ---------------------------------------------------------------- the rent

func rent_on() -> bool:
	return is_instance_valid(tug) and not tug.dead


func send_rent(from := "") -> void:
	var theirs: Array = main.lease.held().filter(func(n): return main.lease.sites.has(n) and n != "Redsail Fort")
	if from == "":
		if theirs.is_empty():
			return
		theirs.sort_custom(func(a, b): return _isle(a).pos.distance_to(main.boat.global_position) < _isle(b).pos.distance_to(main.boat.global_position))
		from = theirs[randi() % mini(theirs.size(), 3)]
	_clear_rent()
	from_isle = from
	escort = false
	var at: Vector3 = main.lease.berth(from)
	var to: Vector3 = main.lease.DEPOT
	var out := ((to - at) * Vector3(1, 0, 1)).normalized()
	at = Land.afloat(at + out * 10.0, 8.0)
	tug = RentScript.new()
	tug.main = main
	tug.to = to
	tug.heading = atan2(-out.x, -out.z)
	tug.position = Vector3(at.x, 0, at.z)
	main.add_child(tug)
	var last: Node3D = tug
	for i in 3:
		var b := BargeScript.new()
		b.main = main
		b.follow = last
		b.worth = 45 + 12 * main.lease.danger(from)
		b.position = tug.position - out * (9.0 + i * 11.5)
		b.rotation.y = tug.heading
		main.add_child(b)
		last.behind = b
		barges.append(b)
		last = b
	main.play_sfx("bell_small")
	main.hud.toast("The rent's been collected. There's a tug and three barges leaving %s for the south-east.%s" % [from, "" if met else "  A rope on the last one would do it."], "c_foe", 9.0)
	met = true


func rent_home() -> void:
	var n := barges.filter(func(b): return is_instance_valid(b) and b.follow != null).size()
	if n > 0:
		main.hud.toast("The rent's in. %s of it, anyway." % ["", "A third", "Two thirds", "All"][n], "c_foe", 5.0)
	_clear_rent()


func _clear_rent() -> void:
	if is_instance_valid(tug):
		tug.queue_free()
	tug = null
	for b in barges:
		if is_instance_valid(b) and b.follow != null:
			b.queue_free()
	barges = barges.filter(func(b): return is_instance_valid(b) and b.follow == null)
	rent_t = randf_range(260.0, 380.0)


func _rent(delta: float) -> void:
	barges = barges.filter(func(b): return is_instance_valid(b))
	if tug != null and (not is_instance_valid(tug) or tug.dead):
		tug = null
		rent_t = randf_range(260.0, 380.0)
	if tug != null:
		if not escort and tug.global_position.distance_to(main.boat.global_position) < 95.0 and main.player.in_boat:
			escort = true
			for i in clampi(main.lease.threat(), 1, 3):
				for s in send_ships(tug, 1):
					s.position = Land.afloat(tug.position + Vector3(18.0 * (1 if i % 2 else -1), 0, 10.0 * i), 5.0)
	elif main.player.in_boat and main.lease.count() >= 3 and not main.lease.beaten and active == "" and not main.battle.on() and not main.regatta.on():
		rent_t -= delta
		if rent_t <= 0.0:
			send_rent()
	for b in barges:
		if b.follow != null or b.shut:
			continue
		var n := _ashore(b)
		if n != "":
			_got_rent(b, n)
		elif b.global_position.distance_to(main.boat.global_position) > 300.0:
			b.queue_free()


func _ashore(b: Node3D) -> String:
	if not main.lease.built:
		return ""
	for n in main.lease.sites:
		if main.lease.ours(n) and Vector2(b.global_position.x - main.lease.berth(n).x, b.global_position.z - main.lease.berth(n).z).length() < 20.0:
			return n
	return ""


func _got_rent(b: Node3D, n: String) -> void:
	b.shut = true
	b.remove_from_group("towables")
	for l in main.rope.lines.duplicate():
		if l.a.get("node") == b or l.b.get("node") == b:
			main.rope._drop(l)
	main.boat.speed = minf(main.boat.speed, 3.0)
	var worth: int = b.worth
	var go := func(c: int):
		returned += 1
		if c == 0:
			main.glass += worth
			main.play_sfx("win")
			main.hud.show_card("The Rent", "You've kept it. They were going to spend it on tables.", "+%d doubloons" % worth)
		else:
			main.lease.goodwill += 6
			main.renown.count("rent_back")
			main.play_sfx("win")
			main.sounds.at("cheer", b.global_position, 5.0, 100.0)
			main.hud.show_card("The Rent, Returned", "Everybody's had an envelope. Word gets about. The isles that aren't their own yet have all heard.", "Everyone's a little more with you")
		var tw := b.create_tween()
		tw.tween_interval(5.0)
		tw.tween_property(b, "position:y", -4.0, 3.0)
		tw.tween_callback(b.queue_free)
		main.save_game()
	if main.state == "play":
		main.open_dialog("", ["Three chests, four sacks, and a list of names. It's come alongside at %s." % n], [{"text": "Keep it", "price": 0, "note": "%d doubloons." % worth, "can": true}, {"text": "Give it back", "price": 0, "note": "Every isle they've still got will be that bit more ready to stand up.", "can": true}], func(c: int): go.call(mini(c, 1)))
	else:
		go.call(0)


# ---------------------------------------------------------------- keeping an eye on it

func _physics_process(delta: float) -> void:
	if main.state == "title" or main.boat == null or main.lease == null or not main.lease.built:
		return
	if main.state != "play" or main.in_cave:
		return
	_rent(delta)
	look_t -= delta
	if look_t <= 0.0:
		look_t = 1.2
		_look_about()
	if active == "" or not is_instance_valid(here):
		return
	since += delta
	if here.global_position.distance_to(main.boat.global_position) > 210.0:
		give_up("%s has drifted home without you." % here.job.name)
		return
	if here.vel.length() > 1.0:
		moving = true
	if active == "isle":
		if here.apart() >= 160.0 and Land.afloat(here.global_position, 30.0).distance_to(here.global_position) < 1.0:
			_arrived()
	elif active != "whale" and target != Vector3.INF:
		var d := Vector2(here.global_position.x - target.x, here.global_position.z - target.z).length()
		if d < NEAR and here.vel.length() < 2.6:
			_arrived()


func draw_on_chart(l: Control, to_map: Callable, font: Font) -> void:
	if active != "" and is_instance_valid(here):
		var c: Vector2 = to_map.call(here.global_position)
		l.draw_circle(c, 5.0, Color(0.16, 0.40, 0.48))
		l._note(here.job.name, c + Vector2(0, 20), Color(0.12, 0.32, 0.38), 12, font)
	if main.lease.built and active == "":
		for q in LIST:
			# A question mark, off any isle you know that's got something floating off it.
			if not done.has(q.id) and main.lease.ours(q.from) and main.visited.has(q.from):
				var isl := _isle(q.from)
				var a := deg_to_rad(q.off)
				var c: Vector2 = to_map.call(isl.pos + Vector3(cos(a), 0, sin(a)) * 46.0)
				l.draw_circle(c, 7.0, Color(0.93, 0.87, 0.72))
				l.draw_arc(c, 7.0, 0.0, TAU, 20, Color(0.16, 0.40, 0.48), 1.6)
				l.draw_string(font, c + Vector2(-8, 5), "?", HORIZONTAL_ALIGNMENT_CENTER, 16, 14, Color(0.16, 0.40, 0.48))
	if rent_on():
		var c: Vector2 = to_map.call(tug.global_position)
		main.lease._route(l, c, to_map.call(main.lease.DEPOT), RED)
		l.draw_rect(Rect2(c - Vector2(7, 3), Vector2(14, 6)), RED)
		l.draw_rect(Rect2(c + Vector2(0, -11), Vector2(4, 9)), RED)
		l._note("The rent", c + Vector2(0, 18), RED, 12, font)


func pack() -> Dictionary:
	return {"done": done, "returned": returned, "met": met}


func unpack(d: Dictionary) -> void:
	done = {}
	var v: Variant = d.get("done", {})
	if typeof(v) == TYPE_DICTIONARY:
		for id in v:
			if not info(str(id)).is_empty():
				done[str(id)] = clampi(int(v[id]), 1, 3)
	returned = int(d.get("returned", 0))
	met = bool(d.get("met", false))
