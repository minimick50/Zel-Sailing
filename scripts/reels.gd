extends RefCounted
## What happened next, what's going on while you're not there, and somebody at every landing.
## scenes.gd does the filming; this is who stands where and what they say about it.

const RigScript = preload("res://scripts/rig.gd")
const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Gear = preload("res://scripts/gear.gd")
const PuppetsScript = preload("res://scripts/puppets.gd")
const HousesScript = preload("res://scripts/houses.gd")
const LairdScript = preload("res://scripts/laird.gd")
const FolkScript = preload("res://scripts/folk.gd")

# What they're called on the picture box, in the order they'd come.
const TITLES := {
	"isle_home": "It Was Yours Anyway", "sail": "A Very Small Boat", "isle1": "Under New Management", "meanwhile1": "Somebody", "night": "The Lights Go On", "isle4": "Four", "pub1": "The Size of That Boat", "home": "A Door of Your Own",
	"fort": "The Hat Question", "meanwhile2": "It Isn't", "reach": "It Is Now", "brine": "Soup", "isle8": "Something on the Water", "lamps": "Four Lamps", "mire": "Bonny", "coil": "No", "jarl": "Is There Soup",
	"dark": "Just Sea", "mer6": "A Large Hand", "pub2": "How Jem Did It", "bell": "In Tune", "forge": "Clocking Off", "laird": "Apologies for Absence", "mine": "Notice", "storm": "A Door in the Weather",
	"meanwhile3": "He Slipped", "descent": "Four Rungs", "meanwhile4": "Is It a Code", "cellar": "Up", "moth": "Somebody's In", "crewnight": "Pudding's Soup", "ending": "Absolutely Nothing Going Wrong", "meanwhile5": "All of It, Pimm",
	"judged": "Having a Go", "isle_all": "Not a Table Left", "crake": "The Accounts", "cat": "A Safer Cushion", "party": "Not a Surprise", "golden": "Everybody", "puppets1": "Puppets: How the Wind Was Tidied Away", "puppets2": "Puppets: Where Did It Go, Though", "puppets3": "Puppets: Sorry About the Toad"}

const MA := {1: Color(0.95, 0.94, 0.92), 2: Color(0.24, 0.32, 0.46), 12: Color(0.60, 0.24, 0.26), 9: Color(0.90, 0.82, 0.62)}
const PIMM := {0: Color(0.95, 0.76, 0.64), 1: Color(0.80, 0.50, 0.22), 2: Color(0.20, 0.24, 0.36), 5: Color(0.86, 0.82, 0.72), 12: Color(0.76, 0.17, 0.15), 13: Color(0, 0, 0, 0), 14: Color(0, 0, 0, 0)}
const BLEWIT := {0: Color(0.80, 0.60, 0.50), 1: Color(0.62, 0.54, 0.72), 2: Color(0.42, 0.30, 0.46), 12: Color(0.50, 0.62, 0.44), 9: Color(0.90, 0.80, 0.56)}
const BODGE := {0: Color(0.56, 0.36, 0.26), 1: Color(0.13, 0.10, 0.10), 2: Color(0.86, 0.60, 0.22), 12: Color(0.13, 0.10, 0.10)}
const GRAN := {1: Color(0.93, 0.92, 0.90), 2: Color(0.36, 0.30, 0.44), 12: Color(0.58, 0.28, 0.30), 9: Color(0.86, 0.78, 0.60)}
const HAMISH := {0: Color(0.94, 0.74, 0.62), 1: Color(0.80, 0.42, 0.16), 12: Color(0.80, 0.42, 0.16), 2: Color(0.44, 0.60, 0.30)}
const DOUGAL := {0: Color(0.90, 0.66, 0.52), 1: Color(0.74, 0.40, 0.16), 2: Color(0.44, 0.40, 0.30)}

var main: Node
var s: CanvasLayer             # scenes.gd
var puss: Node3D               # the ship's cat, once she's signed on
var puss_r: Node3D


func seen() -> Array:
	return TITLES.keys().filter(func(id): return _seen(id))


func landings() -> Array:
	return main.islands.filter(func(i): return i.name != "" and i.name in main.visited and not i.name in s.NO_ARRIVAL)


func due() -> Dictionary:
	## What's happened, and so what's waiting to be shown. Asked about once a second.
	var m := main
	var p: Node3D = m.player
	var H: RefCounted = m.indoors.houses
	var far := Vector2(p.global_position.x, p.global_position.z).length()
	var all := {
		"sail": p.in_boat and far > 58.0, "night": m.night > 0.85 and m.visited.size() >= 2 and not m.in_cave, "home": m.homestead.has("cottage"),
		"fort": m.fort_freed, "reach": m.reach_cleared, "lamps": m.mire_lamps.size() >= 4 and not m.gulper_beaten, "mire": m.gulper_beaten, "jarl": m.jarl_beaten, "coil": m.tide_slain, "dark": m.many_beaten,
		"bell": m.quiet_beaten, "forge": m.forge_beaten, "laird": m.laird_beaten, "judged": m.judge_beaten, "mine": m.mine_beaten, "descent": m.loft_beaten, "moth": m.moth_beaten,
		"pub1": m.lease.count() >= 4, "brine": m.lease.count() >= 6, "pub2": m.tide_slain and m.many_beaten, "mer6": m.many_beaten and not m.lease.beaten, "cellar": m.loft_beaten and _seen("meanwhile4") and m.day_count > 4,
		"crewnight": m.crew.hired.size() >= 5 and m.night > 0.6, "crake": m.lease.beaten, "cat": m.lease.beaten and _seen("crake"), "golden": m.golden,
		"puppets1": m.pages.size() >= 4, "puppets2": m.pages.size() >= 8, "puppets3": m.pages.size() >= 12}
	if m.might.told("reels_begun"):
		# Somebody a long way on. They were there; they don't need telling.
		for id in all:
			if all[id] and not id in ["golden", "cat"]:
				m.might.told("scene_" + id)
		if m.visited.size() > 1:
			m.might.told("scene_sail")
		if m.visited.size() > 2:
			m.might.told("scene_night")
	if H.partied:
		m.might.told("scene_party")
	if m.credits_shown:
		m.might.told("scene_ending")
	return all


func _seen(id: String) -> bool:
	return main.might.lessons.has("scene_" + id)


# ---------------------------------------------------------------- shorthand

func isle(n: String) -> Dictionary:
	for i in main.islands:
		if i.name == n:
			return i
	return {}


func on(n: String, x: float, z: float, up := 0.0) -> Vector3:
	## A bit of ground on an isle.
	var c: Vector3 = isle(n).pos
	return s.ground(c + Vector3(x, 4.0, z)) + Vector3.UP * up


func long(words: String) -> float:
	return 2.0 + words.length() * 0.052


# How much of the angle you asked for, how much more on top, how far back, how much higher, and how sorry you'd be.
const ANGLES := [[1.0, 0.0, 1.0, 0.0, 0.0], [0.5, 0.0, 1.0, 0.0, 0.1], [-1.0, 0.0, 1.0, 0.0, 0.2], [1.0, 0.35, 1.0, 0.0, 0.25], [-1.0, -0.35, 1.0, 0.0, 0.3], [0.0, 0.0, 0.86, 0.0, 0.3], [1.0, 0.0, 0.84, 0.0, 0.3], [-1.0, 0.0, 0.84, 0.0, 0.35],
	[1.0, 0.0, 1.0, 0.45, 0.5], [-1.0, 0.0, 1.0, 0.45, 0.55], [1.0, 0.70, 0.95, 0.0, 0.6], [-1.0, -0.70, 0.95, 0.0, 0.6], [0.3, 0.0, 0.80, 0.5, 0.7], [1.0, 0.95, 0.90, 0.25, 0.8], [-1.0, -0.95, 0.90, 0.25, 0.8]]

func _in_the_way(eye: Vector3, at: Vector3, who := "") -> float:
	## How much there is between here and there: walls, signs, and everybody else.
	var bad := 0.0
	var got: Vector3 = s.clear(eye, at)
	if got.distance_to(eye) > 0.05:
		bad += 3.0 if got.distance_to(at) < 1.3 else 1.5
	var a := Vector2(eye.x, eye.z)
	var b := Vector2(at.x, at.z)
	var crowd: Array = []
	for other in s.cast:
		if other != who:
			crowd.append([s.cast[other].n, 0.44 if s.cast[other].has("rig") else 0.30])
	for n in main.get_children():
		if n is StaticBody3D and "who" in n:
			crowd.append([n, 0.40])
	if not s.no_hero and not main.player.in_boat:
		crowd.append([main.player.visual, 0.44])
	if main.indoors.inside != "":
		for one in main.indoors.folk:
			if is_instance_valid(one.f) and not s.cast.values().any(func(c): return c.n == one.f):
				crowd.append([one.f, 0.44])
	else:
		# Signposts and notice boards are mostly above what stops a ray.
		for it in main.interactables:
			if "Read" in str(it.prompt) or "board" in str(it.prompt):
				var post := Vector2(it.pos.x, it.pos.z)
				if absf(it.pos.y - at.y) < 4.0 and Geometry2D.get_closest_point_to_segment(post, a, b).distance_to(post) < 0.85:
					bad += 2.0
	for q in crowd:
		var n: Node3D = q[0]
		if not n.is_visible_in_tree():
			continue
		var k: float = n.global_basis.get_scale().y
		var p := n.global_position
		var wide_: float = q[1] * k
		var here := Vector2(p.x, p.z)
		var close := Geometry2D.get_closest_point_to_segment(here, a, b)
		var along := close.distance_to(a) / maxf(a.distance_to(b), 0.01)
		var y := lerpf(eye.y, at.y, along)
		if y > p.y + 2.0 * k or y < p.y - 0.2 or along > 0.93:
			continue
		var gap := close.distance_to(here)
		if gap < wide_:
			bad += 2.5
		elif gap < wide_ + 0.28 and along < 0.45:
			bad += 1.2       # half a shoulder, very large
	return bad


func near(who: String, words: String, round_ := 0.45, back := 2.3, more := {}) -> Dictionary:
	## In on somebody, from a bit to one side of straight ahead, while they say it.
	var c: Dictionary = s.cast[who]
	var n: Node3D = c.n
	var k: float = n.scale.y
	var at: Vector3 = more.get("at", (n.get_parent() as Node3D).global_transform * n.position)
	# "high" is for somebody sat down or bent over, and was worked out for somebody of middling height.
	var tall := 1.42
	if c.get("rig") is RigScript and c.rig.joints.has("head"):
		tall = c.rig.height_of("head") + 0.07
	var high: float = (float(more.high) + (tall - 1.42) * 0.5 if more.has("high") else tall) * k
	var look := at + Vector3.UP * high * 0.95
	# Wherever you can see them from without somebody's hat in the way.
	var best := 99.0
	var from := Vector3.ZERO
	var a := 0.0
	for q in ANGLES:
		var turn: float = float(more.get("yaw", c.yaw)) + round_ * q[0] + q[1] * signf(round_ + 0.001)
		var eye: Vector3 = at + Vector3(-sin(turn), 0, -cos(turn)) * back * k * q[2] + Vector3.UP * (high + 0.10 + q[3])
		var cost: float = _in_the_way(eye, look, who) + q[4]
		if cost < best:
			best = cost
			from = eye
			a = turn
	var out := {"t": long(words), "who": more.get("name", who), "say": words, "fov": 42.0, "from": from, "to": from.lerp(look, 0.07) + Vector3(cos(a), 0, -sin(a)) * 0.16 * signf(-round_), "look": look}
	for q in ["from", "to"]:
		out[q] = s.clear(out[q], out.look)
	for q in more:
		if not q in ["at", "yaw", "high", "name"]:
			out[q] = more[q]
	return out


func wide(words: String, from: Vector3, look: Vector3, more := {}) -> Dictionary:
	if not more.has("to") and from.distance_to(look) < 16.0:
		var them: Array = s.cast.keys().filter(func(id): return s.cast[id].has("rig") and s.cast[id].n.global_position.distance_to(look) < 4.5)
		var best := 99.0
		var off := from - look
		var pick := from
		for q in [[0.0, 0.0], [0.28, 0.0], [-0.28, 0.0], [0.55, 0.0], [-0.55, 0.0], [0.0, 1.2], [0.8, 0.0], [-0.8, 0.0], [0.3, 1.2], [-0.3, 1.2]]:
			var eye: Vector3 = look + off.rotated(Vector3.UP, q[0]) + Vector3.UP * q[1]
			var cost: float = absf(q[0]) * 0.4 + q[1] * 0.2 + _in_the_way(eye, look) * 0.6
			for id in them:
				cost += _in_the_way(eye, s.cast[id].n.global_position + Vector3.UP * 1.2, id)
			if cost < best - 0.01:
				best = cost
				pick = eye
		from = pick
	var out := {"t": long(words) if words != "" else 3.4, "from": from, "to": from.lerp(look, 0.10), "look": look, "fov": 52.0}
	if words != "":
		out["say"] = words
	out.merge(more, true)
	return out


func home_again() -> Dictionary:
	## Back to where you were, in the dark.
	var at: Vector3 = main.player.global_position
	return {"t": 0.5, "tod": -1.0, "dip": true, "from": at + Vector3(0, 6, 7), "look": at}


func hold(what: Node3D, model: String, at: Vector3, over := {}, size := 1.0, turn := Vector3.ZERO) -> Node3D:
	## In somebody's hand, near enough.
	var n := Node3D.new()
	n.position = at
	n.rotation = turn
	what.add_child(n)
	Beasts._scenery(n, "room", main.indoors.PAINT, model, Vector3.ZERO, 0.0, size, over)
	return n


func notice(at: Vector3, yaw: float, lines: String, size := Vector2(1.7, 0.8), wood := Color(0.62, 0.46, 0.30), ink := Color(0.16, 0.10, 0.08), type := 70) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	s.stage().add_child(n)
	for x in [-0.6, 0.6]:
		Toon.add(n, Toon.cyl(0.05, 0.06, 1.5, 7), wood.darkened(0.3), Vector3(x * size.x * 0.6, 0.7, 0.05))
	Toon.add(n, Toon.box(Vector3(size.x, size.y, 0.07)), wood, Vector3(0, 1.35, 0)).material_override = Toon.mat_surface(wood, 4)
	var l := Label3D.new()
	l.text = lines
	l.font = preload("res://fonts/PirataOne-Regular.ttf")
	l.font_size = type
	l.pixel_size = 0.0042
	l.outline_size = 0
	l.modulate = ink
	l.double_sided = false
	l.position = Vector3(0, 1.35, -0.045)
	l.rotation.y = PI
	l.name = "Words"
	n.add_child(l)
	return n


func boat(at: Vector3, yaw: float, hull: Color, sail: Color) -> Node3D:
	## Somebody else's.
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	s.stage().add_child(n)
	Toon.ship_parts(n, 1.5, 0.8, 4.2, Vector3(0, 0.15, 0), hull, hull.lightened(0.25), Color(0.62, 0.48, 0.32))
	Toon.add(n, Toon.cyl(0.05, 0.07, 3.6, 7), Color(0.40, 0.28, 0.18), Vector3(0, 2.2, -0.3))
	var cloth := Toon.add(n, Toon.box(Vector3(0.04, 2.3, 1.7)), sail, Vector3(0.10, 2.5, 0.62))
	cloth.material_override = Toon.mat_double(sail)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.76, 0.42)
	l.omni_range = 5.0
	l.light_energy = 0.9
	l.position = Vector3(0, 1.4, 1.6)
	n.add_child(l)
	Toon.add(n, Toon.sphere(0.09, 10, 6), Color.WHITE, Vector3(0, 1.4, 1.75)).material_override = Toon.unshaded(Color(1.0, 0.86, 0.55))
	return n


func bob(boats: Array, speed := 0.0) -> Callable:
	return func(u: float, d: float) -> void:
		for k in boats.size():
			var b: Node3D = boats[k]
			if not is_instance_valid(b):
				continue
			b.position += Vector3(-sin(b.rotation.y), 0, -cos(b.rotation.y)) * speed * d
			b.position.y = main.wave_height(b.position.x, b.position.z) + 0.05
			b.rotation.z = 0.05 * sin(u * 1.3 + k * 2.0)
			b.rotation.x = 0.03 * sin(u * 1.7 + k)


func indoors(id: String, tod: float) -> Vector3:
	## Puts the house up, at that time of day. Where nought is, in there.
	var was: float = main.tod
	main.tod = tod
	main.indoors.film(id)
	main.tod = was
	return main.indoors.ORIGIN


# ---------------------------------------------------------------- a landing, and who's on it

func gag(n: String) -> Array:
	## What comes after the fly-past.
	var id := "_at_" + n.to_lower().replace("'", "").replace(" ", "_")
	return call(id) if has_method(id) else []


func _at_breezy_isle() -> Array:
	var a := on("Breezy Isle", -1.0, 6.0)
	var b := on("Breezy Isle", -11.0, 3.5)
	s.actor("man", "ollie", a + (a - b).normalized() * 3.0, 1.3, "wave", {2: Color(0.62, 0.40, 0.24), 1: Color(0.30, 0.22, 0.18), 12: Color(0.30, 0.22, 0.18)})
	var hats: Array = []
	for k in 2:
		var h := Node3D.new()
		h.position = a + Vector3(3.0 + k * 3.4, 1.9, 0)
		s.stage().add_child(h)
		Gear.make(h, ["hat_straw", "hat_tricorn"][k]).position = Vector3(0, -0.5, 0)
		hats.append([h, h.position])
	var mid := (a + b) * 0.5
	var eye: Vector3 = s.clear(mid + Vector3(1.0, 2.2, 7.4), mid + Vector3.UP * 1.6)
	return [{"t": 5.0, "from": eye, "to": eye + Vector3(-1.4, 0.2, -0.4), "look": mid + Vector3(1.6, 1.5, 0), "look2": mid + Vector3(-1.8, 1.7, 0), "fov": 50.0, "say": "(That's the third one this morning.)", "sfx": [[0.2, "wind"], [1.4, "wind"]],
		"acts": {"man": {"to": b, "pace": 3.4, "mood": "shock"}},
		"each": func(u: float, d: float):
			for k in 2:
				var h: Node3D = hats[k][0]
				h.position = (hats[k][1] as Vector3) + (b - a).normalized() * u * (4.6 + k * 0.5) + Vector3.UP * (0.5 * absf(sin(u * 2.6 + k * 1.3)) + 0.3 * sin(u * 1.1))
				h.rotation += Vector3(3.1, 4.3, 1.7) * d}]


func _at_stone_isle() -> Array:
	var mouth: Vector3 = main.CAVE_MOUTH
	var toad: Dictionary = s.beast("toad", "toad", s.ground(mouth + Vector3(0, 2, 0.6)), 0.0, "stand", {}, 0.62)
	var hid: Vector3 = toad.n.position + Vector3(0, 0, 1.2)
	var out: Vector3 = s.ground(mouth + Vector3(0.2, 2, -2.6))
	var eye: Vector3 = s.clear(out + Vector3(-1.6, 1.3, -5.6), out + Vector3.UP * 0.7)
	return [{"t": 5.6, "from": eye, "to": eye + Vector3(-0.3, -0.1, 0.7), "look": out + Vector3(0, 0.75, 0.4), "fov": 42.0, "say": "(It thought you'd be somebody else.)", "sfx": [[0.7, "ribbit"], [3.1, "ribbit"]],
		"each": func(u: float, _d: float):
			var k := smoothstep(0.4, 1.3, u) - smoothstep(3.5, 4.3, u)
			toad.n.position = hid.lerp(out, k) + Vector3.UP * 0.7 * sin(k * PI)
			toad.n.scale = Vector3(0.62, 0.62 * (1.0 + 0.06 * sin(u * 5.0)), 0.62)}]


func _at_ruin_isle() -> Array:
	s.aside(["Professor Nib"])
	var at := on("Ruin Isle", 5.0, 10.0)
	var q: Dictionary = s.actor("Professor Nib", "quill", at, PI + 0.3, "idle")
	var map := Node3D.new()
	map.position = Vector3(0, 1.18, -0.42)
	map.rotation = Vector3(-0.5, 0, PI)
	q.n.add_child(map)
	Toon.add(map, Toon.box(Vector3(0.62, 0.44, 0.012)), Color(0.92, 0.84, 0.64))
	var l := Label3D.new()
	l.text = "THIS WAY UP\n^"
	l.font = preload("res://fonts/PirataOne-Regular.ttf")
	l.font_size = 60
	l.pixel_size = 0.0021
	l.outline_size = 0
	l.modulate = Color(0.40, 0.14, 0.10)
	l.position = Vector3(0, 0, -0.012)
	l.rotation.y = PI
	map.add_child(l)
	return [near("Professor Nib", "Thirty years I've been digging on this isle. I'm very nearly at the door.", 0.35, 2.7, {"acts": {"Professor Nib": {"act": "idle", "mood": "happy"}}}), near("Professor Nib", "It says so here.", -0.25, 2.5, {"t": 2.6})]


func _at_gull_rock() -> Array:
	var c := on("Gull Rock", 2.0, 5.0)
	var birds: Array = []
	for k in 3:
		birds.append(s.beast("bird%d" % k, "puffin", s.ground(c + Vector3(-0.8 + k * 0.8, 3, 0.25 * float(k % 2))), PI, "stand", {}, 1.5))
	var bun := Node3D.new()
	bun.position = Vector3(0.02, 0.16, -0.30)
	birds[1].n.add_child(bun)
	Beasts._scenery(bun, "room", main.indoors.PAINT, "rm_loaf", Vector3.ZERO, 0.0, 0.55, {})
	var eye: Vector3 = c + Vector3(0.2, 0.75, 3.2)
	return [{"t": 4.6, "from": eye, "to": eye + Vector3(0, -0.05, -0.5), "look": c + Vector3(0, 0.45, 0), "fov": 40.0, "say": "(One of them's got your lunch. It's not clear how.)", "sfx": [[0.6, "gull"], [2.6, "arf"]]}]


func _at_brawlers_ring() -> Array:
	s.aside(["Marlo"])
	var at: Vector3 = main.arena.CENTER + Vector3(0, 1.75, 5.0)
	s.actor("Marlo", "marlo", s.ground(at), PI, "roar")
	return [near("Marlo", "AND THE CROWD GOES WILD!", 0.35, 3.4, {"acts": {"Marlo": {"mood": "joy"}}, "sfx": [[0.3, "roar"]]}), wide("", s.clear(at + Vector3(7.5, 5.5, 10.5), at + Vector3.UP), at + Vector3.UP, {"t": 2.4, "acts": {"Marlo": {"act": "wave"}}}),
		near("Marlo", "...How long have you been there?", 0.15, 2.4, {"acts": {"Marlo": {"act": "idle", "mood": "shock"}}})]


func _at_windspire_islet() -> Array:
	var c: Vector3 = isle("Windspire Islet").pos
	var hawk: Node3D = null
	if not main.sky_cleared:
		hawk = Node3D.new()
		s.stage().add_child(hawk)
		Beasts.make(hawk, "thunderhawk").scale = Vector3.ONE * 3.2
	return [{"t": 5.0, "from": c + Vector3(8, 3.4, 13), "to": c + Vector3(8, 3.0, 12), "look": c + Vector3(0, 8, 0), "look2": c + Vector3(0, 46, 0), "fov": 56.0, "say": "(It goes up. So does something else.)" if hawk != null else "(It goes up. It's very quiet, up there, these days.)", "sfx": [[0.3, "wind"], [2.8, "squawk"]],
		"each": func(u: float, _d: float):
			if hawk != null:
				var a := u * 0.9 - 1.2
				hawk.position = c + Vector3(cos(a) * 15.0, 34.0 + u * 1.5, sin(a) * 15.0)
				hawk.rotation = Vector3(0, -a, 0.35)}]


func _at_redsail_fort() -> Array:
	var a := on("Redsail Fort", 2.0, 12.0)
	if main.fort_freed:
		return []
	s.actor("A guard", "redsail", a, PI + 0.4, "idle")
	s.actor("Another guard", "redsail", s.ground(a + Vector3(1.5, 2, 0.2)), PI - 0.5, "lookout", {1: Color(0.20, 0.16, 0.14), 2: Color(0.62, 0.20, 0.18)}, 1.02)
	return [near("A guard", "Halt! Who goes there?", 0.3, 2.6, {"acts": {"A guard": {"act": "roar", "mood": "cross"}}, "sfx": [[0.1, "fanfare"]]}), near("Another guard", "It's a boat, Gary.", -0.2, 2.4, {"acts": {"A guard": {"act": "idle"}}}),
		near("A guard", "...Halt! WHAT goes there?", 0.3, 2.3, {"acts": {"A guard": {"act": "roar"}}})]


func _at_hookspire() -> Array:
	var c := on("Hookspire", 1.0, 6.5)
	var top := c + Vector3(0, 9.5, 0)
	var rig := Node3D.new()
	rig.position = top
	s.stage().add_child(rig)
	Toon.add(rig, Toon.cyl(0.03, 0.03, 7.0, 5), Color(0.80, 0.70, 0.48), Vector3(0, -3.5, 0))
	Toon.add(rig, Toon.torus(0.20, 0.27), Color(0.95, 0.75, 0.3), Vector3(0, -7.0, 0), Vector3(90, 0, 0))
	var f: Dictionary = s.actor("The rigger", "pell", Vector3.ZERO, 0.0, "wave", {0: Color(0.74, 0.52, 0.38), 2: Color(0.22, 0.44, 0.48), 1: Color(0.18, 0.14, 0.12)})
	(f.n as Node3D).get_parent().remove_child(f.n)
	rig.add_child(f.n)
	f.n.position = Vector3(0, -9.15, 0)
	hold(f.n, "rm_supper", Vector3(0.25, 1.25, -0.42))
	var eye: Vector3 = s.clear(c + Vector3(1.0, 1.6, 8.0), c + Vector3.UP * 2.0)
	return [{"t": 5.4, "from": eye, "look": c + Vector3(0, 2.6, 0), "fov": 56.0, "who": "The rigger", "say": "Morning! Can't stop! I'm on my way to breakfast! I can't STOP!", "acts": {"The rigger": {"mood": "shock"}},
		"each": func(u: float, _d: float): rig.rotation.z = 0.95 * sin(u * 1.35)}]


func _at_emberwick_isle() -> Array:
	var c := on("Emberwick Isle", 1.0, 16.0)
	s.beast("newt", "newt", c, -0.7, "lie", {}, 2.0)
	return [{"t": 4.8, "arc": {"mid": c, "r": 2.7, "r2": 2.0, "a": 0.2, "a2": 1.0, "y": 0.9, "y2": 0.7}, "look": c + Vector3.UP * 0.18, "fov": 40.0, "say": "(It's asleep. It's asleep on a beach at the temperature of soup.)", "sfx": [[0.8, "steam"], [3.0, "steam"]]}]


func _at_wreckers_reach() -> Array:
	var c := on("Wreckers' Reach", -3.0, 11.5)
	var sign_ := notice(c + Vector3(0, 0, -0.6), PI, "SAFE HARBOUR", Vector2(1.9, 0.6))
	if main.reach_cleared:
		return []
	s.actor("A wrecker", "wrecker", s.ground(c + Vector3(1.5, 2, 0.3)), PI + 0.6, "hammer")
	var eye := c + Vector3(-0.7, 1.7, 4.4)
	return [{"t": 4.2, "from": eye, "to": eye + Vector3(0.1, 0, -0.5), "look": c + Vector3(0.4, 1.1, -0.4), "fov": 48.0, "say": "(It says SAFE HARBOUR. The paint's still wet.)", "sfx": [[0.4, "clink"], [1.1, "clink"], [1.8, "clink"]]},
		near("A wrecker", "What? It is. It's just the bit BEFORE the harbour.", 0.1, 2.5, {"acts": {"A wrecker": {"act": "idle", "mood": "smug"}}, "do": func(): sign_.rotation.z = 0.12})]


func _at_rimehold() -> Array:
	var c := on("Rimehold", -6.5, 9.0)
	var men: Array = []
	for k in 3:
		var n := Node3D.new()
		n.position = s.ground(c + Vector3(-2.6 + k * 2.4, 3, -5.5 - 0.8 * float(k % 2)))
		n.rotation.y = PI
		s.stage().add_child(n)
		Beasts.make(n, "snowman")
		men.append(n)
	var eye := c + Vector3(0.2, 1.7, 3.6)
	var look := c + Vector3(-0.2, 1.1, -4.0)
	var step := func(by: float) -> void:
		for n in men:
			n.position = s.ground(n.position + Vector3(0, 3, by))
			n.rotation.y = PI + randf_range(-0.25, 0.25)
	return [{"t": 2.5, "from": eye, "look": look, "fov": 50.0, "say": "(Somebody's built some snowmen.)"}, {"t": 0.35, "from": eye + Vector3(0, 30, 0), "look": eye + Vector3(0, 60, 0.1), "dip": true, "do": step.bind(2.4)},
		{"t": 2.1, "dip": true, "from": eye, "look": look, "fov": 50.0, "say": "(There's nobody about.)"}, {"t": 0.35, "from": eye + Vector3(0, 30, 0), "look": eye + Vector3(0, 60, 0.1), "dip": true, "do": step.bind(3.1)},
		{"t": 2.4, "dip": true, "from": eye, "look": look + Vector3(0, 0.3, 2.0), "fov": 50.0, "say": "(You decide not to blink.)", "sfx": [[0.2, "icegroan"]]}]


func _at_lanternmire() -> Array:
	var H := HousesScript.SHROOM
	var yaw: float = HousesScript.SHROOM_YAW
	var door := on("Lanternmire", H.x, H.z)
	door.y = 1.82
	var fwd := Basis(Vector3.UP, yaw) * Vector3(0, 0, -1)
	var a: Vector3 = s.ground(door + fwd * 2.3 + Vector3.UP * 2.0)
	var c: Dictionary = s.actor("Auntie Blewit", "wren", a, yaw, "wave", BLEWIT, 0.94)
	var eye: Vector3 = s.clear(a + fwd.rotated(Vector3.UP, 0.50) * 3.7 + Vector3.UP * 1.5, a + Vector3.UP * 1.2)
	return [{"t": 4.2, "from": eye, "to": eye - fwd * 0.5, "look": a + Vector3.UP * 1.25, "fov": 50.0, "who": "Auntie Blewit", "say": "Are you the one about the lamps? Morel! There's one here about the LAMPS!", "acts": {"Auntie Blewit": {"act": "wave"}}},
		{"t": 3.2, "from": eye - fwd * 0.5, "look": a + Vector3.UP * 1.25, "fov": 50.0, "say": "(She goes back in. It's a mushroom.)", "acts": {"Auntie Blewit": {"act": "idle", "to": door + fwd * 1.0, "pace": 1.4}}, "sfx": [[1.5, "door_shut", a]],
			"each": func(u: float, _d: float): c.n.visible = u < 1.45}]


func _at_driftmarket() -> Array:
	var P: Vector3 = isle("Driftmarket").pos + Vector3(1.0, 1.40, 3.2)
	var c: Dictionary = s.actor("Somebody selling something", "pell", P, PI + 0.25, "idle", {0: Color(0.93, 0.74, 0.62), 1: Color(0.24, 0.17, 0.12), 12: Color(0.24, 0.17, 0.12), 2: Color(0.42, 0.26, 0.40)})
	var toy := Node3D.new()
	toy.position = Vector3(0.10, 1.12, -0.42)
	toy.rotation.y = 1.2
	c.n.add_child(toy)
	main.indoors.houses._toy(toy, Color(0.10, 0.45, 0.60), 0.34)
	return [near("Somebody selling something", "This one's very like yours. Look at that. Same colour and everything.", 0.35, 2.5, {"acts": {"Somebody selling something": {"mood": "smug"}}}),
		near("Somebody selling something", "I'd not leave yours there, by the way.", 0.1, 1.9, {"acts": {"Somebody selling something": {"mood": "happy"}}})]


func _at_lenswick() -> Array:
	var c := on("Lenswick", 3.0, 9.0)
	var n := Node3D.new()
	n.position = c
	s.stage().add_child(n)
	var tube := Beasts._scenery(n, "isle", preload("res://scripts/dress.gd").BASE, "lw_telescope", Vector3.ZERO, 0.0, 1.25, {})
	var eye: Vector3 = s.clear(c + Vector3(1.4, 1.5, 4.8), c + Vector3.UP)
	return [wide("(There's nobody at the telescope. It's nearly finished looking at you.)", eye, c + Vector3.UP * 1.2, {"t": 5.0, "fov": 44.0, "sfx": [[1.0, "creak1"], [2.4, "creak0"]],
		"each": func(u: float, _d: float): tube.rotation.y = lerpf(2.6, 0.35, smoothstep(0.8, 3.0, u)) + 0.02 * sin(u * 8.0)})]


func _at_the_mainland() -> Array:
	var R: Vector2 = main.mainland.ROOF
	var top: Vector3 = main.mainland.POS + Vector3(R.x, 0, R.y)
	top = s.ground(top + Vector3.UP * 6.0)
	for g in main.mainland.goats.values():
		if is_instance_valid(g) and g.global_position.distance_to(top) < 3.0:
			s.hidden.append([g, g.visible])
			g.visible = false
	s.beast("goat", "goat", top, -2.2, "stand", {}, 1.0)
	var eye: Vector3 = top + Vector3(4.6, 0.9, 4.2)
	return [{"t": 4.8, "from": eye, "to": eye + Vector3(-0.8, 0.3, -0.8), "look": top + Vector3.UP * 0.7, "fov": 42.0, "say": "(You've been noticed.)", "sfx": [[1.0, "baa"]]},
		{"t": 2.8, "from": top + Vector3(2.1, 0.9, 1.0), "to": top + Vector3(1.8, 0.88, 0.8), "look": top + Vector3.UP * 0.75, "fov": 34.0, "say": "(You've been thought about.)"}]


func _at_the_plot() -> Array:
	var c := on("The Plot", 0.0, 0.0)
	s.beast("heron", "heron", c, 0.6, "stand", {}, 1.2)
	return [{"t": 5.4, "from": c + Vector3(1.4, 1.2, 2.4), "to": c + Vector3(3.2, 2.6, 5.6), "look": c + Vector3.UP * 0.7, "fov": 44.0, "fov2": 56.0, "say": "(The present tenant's a heron. He's not on the lease.)" if not main.homestead.owned else "(The heron would like a word about the noise.)", "sfx": [[1.2, "kraak"]]}]


func _at_clinkers_rock() -> Array:
	s.aside(["Ma Clinker"])
	var at: Vector3 = main.smithy.POS + main.smithy._frame() * Vector3(-0.35, 0.05, -1.35) if main.get("smithy") != null else on("Clinker's Rock", 0, 0)
	for n in main.get_children():
		if "who" in n and str(n.who) == "Ma Clinker":
			at = n.global_position
	var yaw := atan2(-(main.player.global_position - at).x, -(main.player.global_position - at).z)
	s.actor("Ma Clinker", "clinker", at, yaw, "hammer")
	return [near("Ma Clinker", "", 0.1, 2.6, {"t": 2.4, "high": 1.25, "sfx": [[0.3, "clang"], [0.9, "clang"], [1.5, "clang"]], "acts": {"Ma Clinker": {"mood": "cross"}}}), near("Ma Clinker", "WHAT?", 0.1, 2.0, {"t": 2.0, "acts": {"Ma Clinker": {"act": "idle"}}}),
		near("Ma Clinker", "SPEAK UP. SOMEBODY'S HAMMERING.", 0.1, 2.0, {"acts": {"Ma Clinker": {"act": "hammer"}}, "sfx": [[0.8, "clang"], [1.6, "clang"]]})]


func _at_wolf_skerry() -> Array:
	var c := on("Wolf Skerry", 0.0, 1.0)
	s.beast("big", "rimewolf", c, PI, "stand", {}, 1.1)
	s.beast("small", "rimewolf", s.ground(c + Vector3(1.7, 3, 0.4)), PI + 0.4, "sit", {}, 0.5)
	for q in ["big", "small"]:
		s.cast[q].stand = 0.0
	var eye: Vector3 = s.clear(c + Vector3(1.6, 0.7, 5.4), c + Vector3.UP * 0.8)
	return [{"t": 5.2, "from": eye, "to": eye + Vector3(0, 0, -0.6), "look": c + Vector3(0.7, 0.8, 0), "fov": 46.0, "tod": 0.90, "say": "(That howling is not the wind. That second one's only joining in.)", "sfx": [[0.5, "howl"], [2.6, "yip"]]}]


func _at_the_calving() -> Array:
	# Along whichever bit of the shore you can see all of.
	var a := on("The Calving", -4.0, 4.0)
	var b := on("The Calving", 4.5, 4.5)
	for k in 12:
		var turn := k * TAU / 12.0
		var p := on("The Calving", sin(turn - 0.42) * 9.0, cos(turn - 0.42) * 9.0)
		var q := on("The Calving", sin(turn + 0.42) * 9.0, cos(turn + 0.42) * 9.0)
		var from := (p + q) * 0.5 + Vector3(sin(turn), 0, cos(turn)) * 5.2 + Vector3.UP * 1.0
		if p.y < 0.4 or q.y < 0.4 or p.y > 3.0 or absf(p.y - q.y) > 0.7:
			continue
		if [0.0, 0.25, 0.5, 0.75, 1.0].all(func(u): return s.clear(from, p.lerp(q, u) + Vector3.UP * 0.5) == from):
			a = p
			b = q
			break
	for k in 4:
		var on_: Vector3 = (b - a).normalized()
		s.beast("bird%d" % k, "penguin", s.ground(a + on_ * (1.6 - k * 0.8) + Vector3.UP * 3.0), atan2(-on_.x, -on_.z), "stand", {}, 1.35)
	var mid := (a + b) * 0.5
	var out: Vector3 = (mid - isle("The Calving").pos) * Vector3(1, 0, 1)
	var eye: Vector3 = s.clear(mid + out.normalized() * 5.2 + Vector3.UP, mid + Vector3.UP * 0.5)
	var way := (b - a).normalized()
	var go := {}
	var stop := {}
	for k in 4:
		go["bird%d" % k] = {"to": b, "pace": 1.0}
		stop["bird%d" % k] = {"pace": 0.0}
	return [{"t": 3.0, "from": eye, "look": mid - way * 0.8 + Vector3.UP * 0.4, "look2": mid + Vector3.UP * 0.4, "fov": 46.0, "acts": go}, {"t": 3.4, "from": eye, "look": mid + Vector3(0, 0.4, 0), "fov": 46.0, "acts": stop, "say": "(Everybody's trying to look light.)", "sfx": [[0.05, "icegroan"]]},
		{"t": 2.6, "from": eye, "look": mid + Vector3.UP * 0.4, "look2": mid + way + Vector3.UP * 0.4, "fov": 46.0, "acts": go}]


# ---------------------------------------------------------------- firsts

func sail() -> void:
	var b: Node3D = main.boat
	if not main.player.in_boat:
		# Somebody has to be steering.
		var you: Dictionary = s.hero(Vector3.ZERO, 0.0, "tiller")
		(you.n as Node3D).get_parent().remove_child(you.n)
		b.visual.add_child(you.n)
		you.n.position = Vector3(0, 0.98, 2.2)
		you.own = false
		s.props.append(you.n)
	var was: Vector3 = b.global_position
	var fwd: Vector3 = -b.global_transform.basis.z * Vector3(1, 0, 1)
	fwd = fwd.normalized()
	var side := fwd.cross(Vector3.UP)
	var mid := was + Vector3.UP * 1.6
	# From wherever there's room, and no rocks.
	var way := fwd.rotated(Vector3.UP, 0.33)
	for q in [0.33, -0.33, 0.8, -0.8, 1.4, -1.4, 2.1, -2.1, 2.8]:
		var to: Vector3 = mid + fwd.rotated(Vector3.UP, q) * 10.5
		if s.clear(to, mid) == to:
			way = fwd.rotated(Vector3.UP, q)
			break
	var on_we_go := func(_u: float, d: float): b.global_position += fwd * 2.6 * d
	var list := [{"t": 4.6, "from": s.clear(mid + way * 7.9 - Vector3.UP * 0.5, mid), "to": s.clear(mid + way * 9.4 - Vector3.UP * 0.3, mid), "look": mid + Vector3.UP * 0.4, "fov": 44.0, "cue": "after", "say": "It's a very big sea.", "each": on_we_go, "sfx": [[0.5, "gull"], [2.0, "flap0"]]},
		{"t": 5.0, "from": mid - fwd * 16.0 + side * 9.0 + Vector3.UP * 11.0, "to": mid - fwd * 30.0 + side * 17.0 + Vector3.UP * 34.0, "look": mid, "fov": 50.0, "say": "It's a very small boat.", "each": on_we_go},
		{"t": 5.0, "from": mid - fwd * 6.0 + side * 1.8 + Vector3.UP * 1.6, "to": mid - fwd * 6.8 + side * 1.2 + Vector3.UP * 2.2, "look": mid + fwd * 20.0 + Vector3.UP * 1.0, "fov": 58.0, "say": "One of them's going to have to get used to the other.", "each": on_we_go, "sfx": [[1.4, "gull"]]}]
	s.aboard([], list, false)
	s.play(list, func(): b.global_position = was)


func night() -> void:
	s.play([wide("At night the Isles put their lights on, one at a time.", Vector3(30, 7, 34), Vector3(-6, 9, -6), {"tod": 0.90, "rain": 0.0, "cue": "night", "t": 5.4, "to": Vector3(24, 6, 30)}),
		wide("Nobody's ever said why. It's only polite. There might be somebody out there.", isle("Driftmarket").pos + Vector3(34, 9, 30), isle("Driftmarket").pos + Vector3(0, 4, 0), {"dip": true, "t": 6.0}),
		{"t": 6.0, "dip": true, "from": Vector3(60, 1.7, 90), "to": Vector3(57, 2.0, 87), "look": Vector3(0, 8, -10), "look2": Vector3(0, 40, -30), "fov": 52.0, "say": "And there is. It's you."}, home_again()])


func home() -> void:
	## The first night in a place with your name on. It hasn't got your name on. It will have.
	var P: Vector3 = main.homestead.POS
	var n: Node3D = main.homestead.sites["cottage"].node
	var b := n.global_transform.basis.orthonormalized()
	var step := n.global_position + b * Vector3(0, 0.42, 2.72)
	var yaw := atan2(-(b * Vector3(0, 0, 1)).x, -(b * Vector3(0, 0, 1)).z)
	s.hero(step, yaw, "sit")
	if main.crumb.with:
		s.beast("crumb", "goat", s.ground(step + b * Vector3(1.3, 2, 0.4)), yaw - 0.5, "lie", {}, 0.72)
	var front := b * Vector3(0, 0, 1)
	var dusk := func(u: float, _d: float): main.tod = lerpf(0.72, 0.80, clampf(u / 9.0, 0.0, 1.0))
	s.play([wide("It isn't much. It's got a roof, and a floor, and it's got them the right way round.", step + front * 9.0 + b * Vector3(5.0, 0, 0) + Vector3.UP * 3.4, step + Vector3.UP * 1.4, {"tod": 0.72, "rain": 0.0, "cue": "after", "each": dusk}),
		near("you", "You decide who comes in. That's what the door's for.", 0.5, 2.6, {"name": "", "high": 1.05}),
		wide("You decide everybody does.", step + front * 1.6 - b * Vector3(2.4, 0, 0) + Vector3.UP * 1.7, step + front * 14.0 + Vector3.UP * 0.8, {"t": 4.8, "tod": 0.79, "to": step + front * 2.0 - b * Vector3(2.0, 0, 0) + Vector3.UP * 1.8}), home_again()])


# ---------------------------------------------------------------- what happened next

func fort() -> void:
	var c := on("Redsail Fort", 2.0, 11.0)
	s.aside(["Skipper Tess"])
	var g: Dictionary = s.actor("Gary", "redsail", c, PI - 0.35, "idle")
	s.actor("The other one", "redsail", s.ground(c + Vector3(1.4, 2, 0.3)), PI + 0.4, "idle", {1: Color(0.20, 0.16, 0.14), 2: Color(0.62, 0.20, 0.18)}, 1.02)
	hold(g.n, "rm_basket", Vector3(0.0, 0.85, -0.42), {}, 1.0)
	s.actor("Skipper Tess", "tess", s.ground(c + Vector3(-5.5, 2, -1.0)), PI + 0.7, "wave")
	s.play([wide("Redsail Fort has changed hands. It's the same fort. It's a lot less Red.", s.clear(c + Vector3(-11, 6, 13), c + Vector3.UP * 3.0), c + Vector3(0, 3.0, -4), {"cue": "after", "t": 5.4}),
		near("Gary", "Do we have to hand the hats back?", 0.35, 2.4, {"acts": {"Gary": {"mood": "sad"}}}), near("The other one", "I'm keeping the hat.", -0.35, 2.3, {"acts": {"The other one": {"mood": "smug"}}}),
		near("Gary", "I was born in this hat, Keith.", 0.35, 2.2), near("Skipper Tess", "OFF you go! That's it! Mind the step! It's LOOSE! You never FIXED it!", 0.4, 2.8, {"acts": {"Skipper Tess": {"mood": "joy"}, "Gary": {"to": c + Vector3(6, 0, 7)}, "The other one": {"to": c + Vector3(7, 0, 6)}}}), home_again()])


func reach() -> void:
	var c := on("Wreckers' Reach", -3.0, 11.5)
	notice(c + Vector3(0, 0, -0.7), PI, "SAFE HARBOUR\n(it is now)", Vector2(2.0, 0.9))
	s.actor("Bodge", "ollie", s.ground(c + Vector3(1.4, 2, 0.2)), PI + 0.4, "idle", BODGE, 0.78)
	s.aside(["Tamsin the Shipwright"])
	s.actor("Tamsin", "tamsin", s.ground(c + Vector3(-1.7, 2, 0.4)), PI - 0.4, "idle")
	s.play([wide("", c + Vector3(-0.4, 1.9, 5.2), c + Vector3(0, 1.1, -0.4), {"cue": "after", "t": 3.6}), near("Bodge", "I did the bottom bit. I did the brackets and EVERYTHING.", 0.2, 2.5, {"acts": {"Bodge": {"mood": "joy"}}}),
		near("Tamsin", "First honest sign this isle's ever had. We've a ship due in Thursday. On purpose.", -0.25, 2.4, {"acts": {"Tamsin": {"mood": "happy"}}}), home_again()])


func lamps() -> void:
	var c: Vector3 = isle("Lanternmire").pos
	s.aside(["Morel the Lamplighter"])
	var at := on("Lanternmire", 8.6, -4.6)
	s.actor("Morel", "morel", at, 1.1, "idle")
	s.play([wide("Four lanterns. You can see right across the mire.", c + Vector3(19, 17.0, 23), c + Vector3(0, 1.6, 0), {"to": c + Vector3(16, 14.0, 20), "tod": 0.86, "rain": 0.0, "cue": "after", "t": 5.0}), near("Morel", "Four! That's all of them! That's the first time since my... why's it gone quiet?", 0.3, 2.4, {"acts": {"Morel": {"mood": "joy"}}}),
		{"t": 4.2, "from": c + Vector3(5.0, 3.6, 4.6), "to": c + Vector3(3.6, 3.0, 3.4), "look": c + Vector3(0, 1.8, 0), "fov": 46.0, "lamp": 9.0, "say": "(One bubble.)", "cue": "", "sfx": [[1.2, "gurgle"]], "each": func(u: float, d: float):
			if u > 1.2 and u - d <= 1.2: main.spawn_burst(c + Vector3(0, 1.2, 0), Color(0.5, 0.8, 0.6), 14, 0.2)},
		near("Morel", "Oh, I don't like ONE.", 0.1, 1.9, {"acts": {"Morel": {"mood": "shock"}}}), home_again()])


func mire() -> void:
	var c: Vector3 = isle("Lanternmire").pos
	s.aside(["Morel the Lamplighter"])
	var a := on("Lanternmire", 7.2, 1.0)
	s.actor("Morel", "morel", a, PI * 0.5, "idle")
	s.actor("Auntie Blewit", "wren", s.ground(a + Vector3(0.1, 2, 1.3)), PI * 0.5 - 0.1, "idle", BLEWIT, 0.94)
	s.play([wide("The pool at Lanternmire's gone still. There are lilies on it. There've always been lilies. They were being sat on.", c + Vector3(4.2, 3.0, 5.4), c + Vector3(-1.5, 1.5, -1.0), {"to": c + Vector3(2.4, 2.6, 5.8), "lamp": 11.0, "tod": 0.88, "rain": 0.0, "cue": "after"}),
		near("Morel", "It's bonny. I'd forgotten it was bonny.", 0.35, 2.4, {"acts": {"Morel": {"mood": "happy"}}}), near("Auntie Blewit", "You'd forgotten it was WET. You're standing in it.", -0.3, 2.3, {"acts": {"Auntie Blewit": {"mood": "smug"}}}),
		near("Morel", "...Aye. It's lovely.", 0.35, 2.2), home_again()])


func coil() -> void:
	var L := Vector3(-150, 0, -165)
	var buoy := Node3D.new()
	buoy.position = L + Vector3(0, 0, 14)
	s.stage().add_child(buoy)
	Toon.add(buoy, Toon.cyl(0.75, 0.95, 0.7, 14), Color(0.72, 0.20, 0.17), Vector3(0, 0.1, 0))
	Toon.add(buoy, Toon.cyl(0.05, 0.06, 1.8, 7), Color(0.36, 0.26, 0.18), Vector3(0, 1.1, 0))
	Toon.add(buoy, Toon.box(Vector3(2.0, 0.62, 0.06)), Color(0.92, 0.86, 0.70), Vector3(0.25, 1.9, 0))
	var words: Array = []
	for q in [["SWIMMING", Vector3(0.52, 1.9, 0.045)], ["NO", Vector3(-0.52, 1.9, 0.045)]]:
		var l := Label3D.new()
		l.text = q[0]
		l.font = preload("res://fonts/PirataOne-Regular.ttf")
		l.font_size = 96
		l.pixel_size = 0.0040
		l.outline_size = 0
		l.modulate = Color(0.55, 0.10, 0.10)
		l.position = q[1]
		buoy.add_child(l)
		words.append(l)
	var plate := Toon.add(buoy, Toon.box(Vector3(0.52, 0.50, 0.03)), Color(0.96, 0.92, 0.80), Vector3(-0.52, 1.9, 0.026))
	s.play([wide("The Coilwater used to go round. Now it only goes up and down, like anybody's.", L + Vector3(22, 13, 40), L + Vector3(0, 0, 0), {"tod": 0.40, "rain": 0.0, "cue": "after"}),
		{"t": 6.0, "from": buoy.position + Vector3(0.9, 2.0, 5.2), "to": buoy.position + Vector3(0.6, 1.9, 4.4), "look": buoy.position + Vector3(0.1, 1.5, 0), "fov": 46.0, "say": "The Harbourmaster's been meaning to see to the sign.", "sfx": [[2.6, "creak1"], [3.6, "splash"], [4.6, "buoy"]],
			"each": func(u: float, _d: float):
				buoy.position.y = main.wave_height(buoy.position.x, buoy.position.z)
				buoy.rotation.z = 0.06 * sin(u * 1.4)
				var fall := maxf(u - 2.7, 0.0)
				for q in [words[1], plate]:
					q.position.y = 1.9 - 4.5 * fall * fall
					q.rotation.z = fall * 2.6},
		home_again()])


func dark() -> void:
	var L := Vector3(-60, 0, 236)
	var fleet := [boat(L + Vector3(4, 0, 12), 2.6, Color(0.24, 0.42, 0.50), Color(0.92, 0.86, 0.70)), boat(L + Vector3(-5, 0, 17), 2.9, Color(0.62, 0.28, 0.22), Color(0.86, 0.66, 0.36)), boat(L + Vector3(11, 0, 20), 2.4, Color(0.36, 0.44, 0.30), Color(0.94, 0.92, 0.86))]
	var man: Dictionary = s.actor("An old fisherman", "brine", Vector3.ZERO, 0.0, "lookout", {2: Color(0.30, 0.34, 0.30), 3: Color(0.24, 0.26, 0.24), 12: Color(0.62, 0.52, 0.34), 0: Color(0.82, 0.58, 0.44)})
	(man.n as Node3D).get_parent().remove_child(man.n)
	fleet[0].add_child(man.n)
	man.n.position = Vector3(0, 0.45, -0.9)
	man.own = false
	man.n.auto = true
	man.n.set_process(true)
	var sway := bob(fleet, 0.55)
	var P := L + Vector3(4, 0, 12)
	var ahead := Vector3(-sin(2.6), 0, -cos(2.6))
	var left := ahead.rotated(Vector3.UP, PI * 0.5)
	s.play([wide("Nobody's fished the Long Dark in living memory. That was rather the trouble with it.", L + Vector3(24, 7, 40), L + Vector3(0, 1, 10), {"tod": 0.255, "rain": 0.0, "cue": "after", "each": sway}),
		{"t": 5.6, "from": P + ahead * 4.3 + left * 1.3 + Vector3.UP * 2.5, "to": P + ahead * 4.0 + left * 0.9 + Vector3.UP * 2.45, "look": P + ahead * 0.9 + Vector3.UP * 2.12, "fov": 40.0, "who": "An old fisherman", "say": "My grandad wouldn't have his soup facing this way. It's just SEA. Look at it. It's just sea.",
			"do": func(): fleet[0].position = P, "acts": {"An old fisherman": {"act": "idle", "mood": "happy"}}, "each": bob(fleet, 0.0)},
		{"t": 4.6, "from": P + ahead * 7.5 + left * 5.5 + Vector3.UP * 2.4, "to": P + ahead * 9.5 + left * 8.0 + Vector3.UP * 3.4, "look": P + Vector3.UP * 1.4, "fov": 48.0, "say": "(He has his soup, facing that way. Nothing takes it.)", "acts": {"An old fisherman": {"act": "drink"}}, "each": bob(fleet, 0.0), "sfx": [[1.0, "gull"]]}, home_again()])


func bell() -> void:
	var K: Vector3 = main.quiet.KETTLE
	s.aside(["Captain Brine", "Pell the Trader"])
	s.actor("Captain Brine", "brine", Vector3(11.2, 1.85, -2.2), PI, "idle")
	s.actor("Pell", "pell", Vector3(8.6, 1.85, -2.0), PI, "idle")
	s.actor("Old Mrs Brine", "wren", s.ground(Vector3(7.2, 4, -1.2)), PI, "idle", MA)
	var up := {"Captain Brine": {"act": "lookout", "yaw": PI * 0.5 + 0.4}, "Pell": {"yaw": PI * 0.5 + 0.2, "mood": "shock"}, "Old Mrs Brine": {"yaw": PI * 0.5 + 0.3}}
	s.play([{"t": 5.4, "from": K + Vector3(26, 5, 22), "to": K + Vector3(21, 3.6, 18), "look": K + Vector3(0, 2.5, 0), "tod": 0.30, "rain": 0.0, "fov": 50.0, "say": "A long way down, something that's been waiting a hundred years clears its throat.", "sfx": [[2.4, "toll"], [3.7, "toll"], [5.0, "toll"]]},
		wide("On Home Isle everybody stopped, and nobody could have told you what for.", Vector3(4.7, 3.2, 1.3), Vector3(9.3, 2.75, -1.8), {"to": Vector3(5.0, 3.1, 0.9), "dip": true, "cue": "after", "acts": up, "sfx": [[0.5, "toll"], [2.0, "toll"]]}),
		near("Old Mrs Brine", "That's the Quiet. My gran used to hum that.", 0.35, 2.3, {"yaw": PI * 0.5 + 0.3, "at": s.cast["Old Mrs Brine"].n.position, "acts": {"Old Mrs Brine": {"mood": "sad"}}}),
		near("Old Mrs Brine", "She was always flat.", 0.35, 2.0, {"yaw": PI * 0.5 + 0.3, "at": s.cast["Old Mrs Brine"].n.position, "acts": {"Old Mrs Brine": {"mood": "happy"}}, "t": 3.2}), home_again()])


func jarl() -> void:
	var o := indoors("hall", 0.88)
	for w in ["Ulf Longwind", "Big Inga", "Somebody's uncle", "Sigrun"]:
		s.borrow(w)
	var j: Dictionary = s.actor("The Jarl", "jarl", o + Vector3(1.9, 0.06, 1.55), 0.55, "sit", {0: Color(0.92, 0.70, 0.60), 1: Color(0.70, 0.42, 0.22), 2: Color(0.46, 0.34, 0.26), 12: Color(0.70, 0.42, 0.22)}, 0.92)
	var stool: Node3D = main.indoors.put("rm_stool", Vector3(1.9, 0, 1.55), 0.0, 1.0)
	stool.name = "Stool"
	var drip := func(u: float, d: float):
		if fmod(u, 0.5) < d: main.spawn_burst(j.n.position + Vector3(randf_range(-0.4, 0.4), 1.0, randf_range(-0.3, 0.3)), Color(0.75, 0.92, 1.0), 2, 0.02)
	s.play([wide("The longhouse, that evening. Nobody's saying anything.", o + Vector3(-3.2, 2.6, 3.4), o + Vector3(1.2, 1.1, 0.0), {"tod": 0.88, "each": drip, "sfx": [[1.4, "drip0"], [2.6, "drip1"], [3.6, "drip0"]], "t": 5.4}),
		near("The Jarl", "How long was I...", 0.35, 2.3, {"each": drip, "high": 1.20, "acts": {"The Jarl": {"mood": "sad"}}, "sfx": [[0.8, "drip1"]]}), near("Sigrun", "A hundred and thirty years.", 0.4, 2.2, {"high": 1.2}),
		near("The Jarl", "...Is there any soup?", 0.2, 2.0, {"each": drip, "high": 1.20, "acts": {"The Jarl": {"mood": ""}}}),
		wide("", o + Vector3(-4.4, 3.4, 3.6), o + Vector3(0.6, 1.0, -0.6), {"t": 3.6, "sfx": [[0.1, "cheer"]], "acts": {"Big Inga": {"act": "roar"}, "Ulf Longwind": {"act": "roar"}, "Somebody's uncle": {"act": "wave"}, "Sigrun": {"act": "wave"}, "The Jarl": {"mood": "happy"}}}), home_again()])


func forge() -> void:
	var c := on("Emberwick Isle", 11.5, 11.5)
	var out: Vector3 = (c - isle("Emberwick Isle").pos) * Vector3(1, 0, 1)
	out = out.normalized()
	var yaw := atan2(-out.x, -out.z)
	var n := Node3D.new()
	n.position = c
	n.rotation.y = yaw
	s.stage().add_child(n)
	Beasts.make(n, "foreman").scale = Vector3.ONE * 0.72
	var bird: Dictionary = s.beast("bird", "puffin", s.ground(c + out.rotated(Vector3.UP, 1.4) * 1.9 + Vector3.UP * 3.0), yaw - 0.8, "stand", {}, 1.4)
	var side := out.rotated(Vector3.UP, 0.9)
	s.play([wide("Somebody finally told him.", c - out * 5.5 - side * 1.0 + Vector3.UP * 3.6, c + out * 6.0 + Vector3.UP * 1.4, {"tod": 0.745, "rain": 0.0, "cue": "after", "t": 4.8}),
		{"t": 6.2, "from": c + out * 4.6 + side * 2.6 + Vector3.UP * 1.5, "to": c + out * 4.0 + side * 2.4 + Vector3.UP * 1.6, "look": c + Vector3.UP * 1.4, "fov": 42.0, "who": "The Foreman", "say": "THIS IS... THE SEA. IT IS... UNATTENDED. WHO IS... ON SHIFT.", "sfx": [[0.6, "steam"]], "each": func(u: float, _d: float): n.rotation.y = yaw + 0.10 * sin(u * 1.2)},
		{"t": 4.6, "from": c - out * 3.4 + side * 1.0 + Vector3.UP * 2.2, "to": c - out * 4.2 + side * 1.2 + Vector3.UP * 2.6, "look": c + out * 12.0 + Vector3.UP * 0.6, "fov": 50.0, "say": "(Nobody is. He thinks about this until it gets dark.)", "each": func(u: float, _d: float): bird.turn = 0.8 * sin(u)}, home_again()])


func laird() -> void:
	var c: Vector3 = main.mainland.ring_middle()
	var kinds := [{}, {0: Color(0.94, 0.92, 0.86), 2: Color(0.86, 0.80, 0.70)}, {0: Color(0.24, 0.22, 0.24), 1: Color(0.60, 0.56, 0.54), 2: Color(0.16, 0.14, 0.16)}, {0: Color(0.80, 0.62, 0.40), 2: Color(0.62, 0.44, 0.27)}, {0: Color(0.62, 0.62, 0.66), 2: Color(0.44, 0.44, 0.50)}]
	for k in 5:
		var a := 0.6 + k * 0.62
		var at: Vector3 = s.ground(c + Vector3(sin(a), 0, cos(a)) * 4.6 + Vector3.UP * 3.0)
		s.beast("goat%d" % k, "goat", at, atan2(-(c - at).x, -(c - at).z), "stand" if k % 2 == 0 else "lie", kinds[k])
	# He's the big one.
	if main.mainland.sitting != null:
		s.hidden.append([main.mainland.sitting, main.mainland.sitting.visible])
		main.mainland.sitting.visible = false
	s.beast("laird", "laird", c - Vector3.UP * 0.42, 0.75, "lie", {}, LairdScript.SCALE)
	var eye: Vector3 = s.clear(c + Vector3(-7.5, 3.4, 8.5), c + Vector3.UP * 1.4)
	s.play([wide("A meeting was held on the moor. It was well attended.", eye, c + Vector3(1.0, 1.0, 1.4), {"tod": 0.38, "rain": 0.0, "cue": "land", "t": 5.0, "sfx": [[1.0, "baa"], [3.0, "baa"]]}),
		wide("Item one: the Laird. He's sat down. It was agreed that this was better.", s.clear(c + Vector3(3.6, 1.7, 5.2), c + Vector3.UP * 1.3), c + Vector3.UP * 1.2, {"sfx": [[2.6, "snuffle"]]}),
		{"t": 5.0, "from": s.cast["goat2"].n.position + Vector3(-1.4, 1.0, 1.8), "look": s.cast["goat2"].n.position + Vector3.UP * 0.7, "fov": 38.0, "say": "Item two: lunch. Apologies were received from Wilf, who'd already had it.", "sfx": [[3.4, "baa"]]}, home_again()])


func mine() -> void:
	var o: Vector3 = main.mainland.POS
	var c := on("The Mainland", 9.0, 2.0)
	s.actor("Dougal Muckle", "ollie", c, 0.3, "idle", DOUGAL)
	s.actor("Granny Muckle", "wren", s.ground(c + Vector3(-1.4, 2, 0.2)), 0.1, "idle", GRAN)
	var mole: Dictionary = s.beast("mole", "undermanager", s.ground(c + Vector3(0.6, 2, -3.0)), PI, "stand", {}, 0.62)
	mole.stand = 0.0
	var case_ := Toon.add(mole.n, Toon.box(Vector3(0.7, 0.5, 0.3)), Color(0.52, 0.32, 0.20), Vector3(1.2, 0.35, -0.2))
	case_.material_override = Toon.mat_surface(Color(0.52, 0.32, 0.20), 4)
	var m: Vector3 = mole.n.position
	s.play([wide("The Undermanager's come up. He's got a suitcase.", s.clear(m + Vector3(3.4, 1.9, 4.6), m + Vector3(0, 1.0, 0.6)), m + Vector3(-0.3, 0.9, 0.6), {"tod": 0.40, "rain": 0.0, "cue": "land", "t": 4.6}),
		{"t": 5.6, "from": m + Vector3(1.6, 1.3, 3.4), "to": m + Vector3(1.4, 1.25, 3.0), "look": m + Vector3.UP * 0.9, "fov": 42.0, "who": "The Undermanager", "say": "I have given notice. I gave it to myself. I've read it, and I'm very disappointed.", "sfx": [[0.2, "snuffle"]]},
		near("Granny Muckle", "You'll be wanting your tea.", -0.3, 2.3, {"acts": {"Granny Muckle": {"mood": "happy"}}}),
		{"t": 4.8, "from": m + Vector3(1.0, 1.3, 2.8), "look": m + Vector3.UP * 0.95, "fov": 40.0, "who": "The Undermanager", "say": "...Nobody has ever minuted that before."}, home_again()])


func descent() -> void:
	## Four rungs. He counted them.
	var g := on("The Mainland", 13.6, 5.6)
	g.y = maxf(g.y, 1.8)
	var b := Basis(Vector3.UP, -0.7)
	var brink := g + b * Vector3(0, 0.05, 1.35)
	var c: Dictionary = s.actor("Mr Loft", "loft", brink, -0.7, "idle", {}, 1.04)
	s.actor("Granny Muckle", "wren", s.ground(g + b * Vector3(-2.6, 3, 0.8)), -0.7 - 1.0, "idle", GRAN)
	var eye: Vector3 = s.clear(g + b * Vector3(3.4, 1.9, 4.2), g + Vector3.UP)
	s.play([wide("Air Commodore Loft has bought a hole.", eye + b * Vector3(1.5, 1.4, 2.0), g + Vector3.UP * 0.8, {"tod": 0.42, "rain": 0.0, "cue": "after", "t": 4.2}),
		near("Mr Loft", "\"Four rungs. I had them put in specially. I'm going to go down them, and I'm going to count.\"", 0.6, 2.6, {"yaw": -0.7 + PI, "acts": {"Mr Loft": {"yaw": -0.7 + PI, "mood": "shock"}}}),
		{"t": 6.4, "from": eye, "to": eye + b * Vector3(-0.6, -0.2, -0.8), "look": g + Vector3.UP * 0.9, "fov": 46.0, "who": "Mr Loft", "say": "\"One. ...Two. ...Three.\"", "acts": {"Mr Loft": {"yaw": -0.7}}, "sfx": [[1.0, "wood0"], [2.6, "wood1"], [4.2, "wood2"], [5.6, "wood0"]],
			"each": func(u: float, _d: float):
				var k := smoothstep(0.7, 1.0, u) + smoothstep(2.3, 2.6, u) + smoothstep(3.9, 4.2, u) + smoothstep(5.3, 5.6, u)
				c.n.position = brink + b * Vector3(0, -0.58 * k, -0.30 * minf(k * 2.0, 4.0))
				c.n.visible = k < 3.9},
		{"t": 3.8, "from": eye + b * Vector3(-0.6, -0.2, -0.8), "look": g + Vector3.UP * 0.7, "fov": 46.0, "who": "Mr Loft, from inside", "say": "\"FOUR! Oh, it's MARVELLOUS! There's nothing under it! It just STOPS!\""},
		near("Granny Muckle", "He seems nice.", 0.5, 2.2, {"acts": {"Granny Muckle": {"mood": "happy"}}}), home_again()])


func moth() -> void:
	s.aside(["Captain Brine"])
	s.actor("Captain Brine", "brine", Vector3(11.2, 1.85, -2.2), 0.75, "idle")
	s.actor("Old Mrs Brine", "wren", s.ground(Vector3(9.5, 4, -0.9)), 0.62, "idle", MA)
	var up: Vector3 = main.attic.POS
	s.play([wide("", Vector3(17, 2.6, 5.5), Vector3(9.8, 3.0, -2.2), {"tod": 0.90, "rain": 0.0, "cue": "after", "t": 3.4}), near("Captain Brine", "Mam. There's a light on. Up THERE.", 0.5, 2.6, {"acts": {"Captain Brine": {"act": "lookout", "mood": "shock"}}}),
		{"t": 5.0, "from": Vector3(14, 3.0, 3.0), "look": up * 0.5 + Vector3(0, 30, 0), "look2": up + Vector3(0, 6, 0), "fov": 46.0, "fov2": 24.0, "say": "(It's very small, and very warm, and it's a long way up.)"},
		near("Old Mrs Brine", "That's just the Attic, love. Somebody's in.", 0.5, 2.3, {"acts": {"Old Mrs Brine": {"mood": "happy"}}}), home_again()])


func judged() -> void:
	## It's never been on this side of it before.
	var c := on("Breezy Isle", 28.4, 7.4)
	var out := Vector3(-0.35, 0, 0.94)
	for town in main.get_children():
		if town.get_script() == FolkScript:
			for one in town.folk:
				if one.get("name", "") == "Farmer Oatley" and is_instance_valid(one.get("f")):
					s.hidden.append([one.f, one.f.visible])
					one.f.visible = false
	var side := out.cross(Vector3.UP)
	var o: Vector3 = s.ground(c + side * 2.6 + out * 0.6 + Vector3.UP * 3.0)
	s.actor("Farmer Oatley", "mags", o, atan2(side.x, side.z), "idle", {0: Color(0.86, 0.62, 0.48), 1: Color(0.70, 0.52, 0.30), 2: Color(0.34, 0.46, 0.30), 12: Color(0.88, 0.74, 0.44)}, 1.05)
	var j: Dictionary = s.beast("judge", "adjudicator", c, atan2(-out.x, -out.z), "stand", {}, 0.80)
	for k in 6:
		var a := k * 1.05 + 0.3
		s.beast("hen%d" % k, "hen", s.ground(c + (out * cos(a) + side * sin(a)) * (2.1 + 0.4 * (k % 3)) + Vector3.UP * 3.0), k * 2.1, "stand", [{}, {0: Color(0.95, 0.93, 0.88), 2: Color(0.86, 0.84, 0.80)}, {0: Color(0.28, 0.22, 0.24), 2: Color(0.16, 0.24, 0.22)}][k % 3], 1.15)
	# And one that's found somewhere to sit.
	var up: Dictionary = s.beast("top", "hen", c + Vector3.UP * 3.42, atan2(-out.x, -out.z) + 0.4, "lie", {0: Color(0.95, 0.93, 0.88), 2: Color(0.86, 0.84, 0.80)}, 1.15)
	up.stand = 0.0
	var mid := c + Vector3.UP * 1.7
	var eye := func(f: float, r: float, h: float) -> Vector3: return s.clear(c + out * f + side * r + Vector3.UP * h, mid)
	s.play([wide("Nobody on Breezy Isle saw it arrive. It's quite hard to miss.", eye.call(8.6, -3.4, 2.6), mid + side * 0.8, {"tod": 0.40, "rain": 0.0, "cue": "after", "t": 4.8, "sfx": [[1.2, "cluck"], [3.0, "cluck"]]}),
		near("Farmer Oatley", "It's hens. You put them in the pen.", 0.5, 2.4, {"yaw": atan2(side.x, side.z) - 0.5}),
		{"t": 5.0, "from": eye.call(4.6, 1.2, 2.5), "to": eye.call(4.0, 1.0, 2.6), "look": c + Vector3.UP * 2.75, "fov": 40.0, "who": "The Adjudicator", "say": "WHAT IS IT OUT OF.", "sfx": [[0.2, "groan"]]},
		near("Farmer Oatley", "...It's hens.", 0.5, 2.1, {"yaw": atan2(side.x, side.z) - 0.5}),
		{"t": 5.6, "from": eye.call(3.6, -1.6, 3.3), "to": eye.call(3.3, -1.4, 3.4), "look": c + Vector3.UP * 3.1, "fov": 38.0, "say": "(It got three in. It doesn't know about the other one.)", "sfx": [[2.0, "cluck"]]},
		{"t": 5.2, "from": eye.call(4.4, 0.6, 2.4), "to": eye.call(5.4, 0.8, 2.2), "look": c + Vector3.UP * 2.6, "fov": 40.0, "who": "The Adjudicator", "say": "I WOULD GIVE THAT... A GO.", "sfx": [[0.2, "groan"], [3.4, "cheer"]]}, home_again()])


func crewnight() -> void:
	var b: Node3D = main.boat.visual
	var T: Transform3D = b.global_transform
	for id in main.crew.deck:
		var d: Node3D = main.crew.deck[id]
		if is_instance_valid(d):
			s.hidden.append([d, d.visible])
			d.visible = false
	var turn: float = T.basis.get_euler().y
	# All along one side, so you can get them all in. They think it's for the breeze.
	for q in [["Pike", "pike", Vector3(-0.24, 0.62, -2.62), -PI * 0.5 - 0.35, "idle"], ["Mags", "mags", Vector3(-0.56, 0.62, -1.84), -PI * 0.5 - 0.20, "idle"], ["Pudding", "pudding", Vector3(-0.32, 0.62, -1.02), -PI * 0.5, "stir"], ["Bex", "bex", Vector3(-0.20, 0.62, 0.42), -PI * 0.5 + 0.25, "idle"], ["Ines", "ines", Vector3(0.02, 0.62, 1.00), -PI * 0.5 + 0.35, "idle"]]:
		s.actor(q[0], q[1], T * (q[2] as Vector3), turn + q[3], q[4], {}, 0.92)
	var pot := Node3D.new()
	pot.position = Vector3(0.36, 0.62, -1.02)
	b.add_child(pot)
	s.props.append(pot)
	Beasts._scenery(pot, "isle", preload("res://scripts/dress.gd").BASE, "cook_pot", Vector3.ZERO, 0.0, 0.62, {})
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.66, 0.32)
	l.omni_range = 4.5
	l.light_energy = 0.7
	l.position = Vector3(0, 0.7, 0)
	pot.add_child(l)
	var glow := func(u: float, _d: float): l.light_energy = 0.66 + 0.09 * sin(u * 9.0) + 0.06 * sin(u * 15.0)
	var mid := T * Vector3(0, 1.4, -0.5)
	var list := [wide("All five of them, for once, and nobody's shooting at anybody.", T * Vector3(6.4, 3.0, -4.0), mid, {"tod": 0.90, "rain": 0.0, "cue": "after", "each": glow, "t": 5.0}),
		near("Pudding", "It's my mam's. I've got it right this time. It's got a boot in it.", -0.35, 2.2, {"each": glow, "acts": {"Pudding": {"mood": "happy"}}}), near("Pike", "Mine's moving.", 0.3, 2.1, {"each": glow, "acts": {"Pike": {"mood": "shock"}}}),
		near("Mags", "Then it's fresh.", 0.4, 2.2, {"each": glow, "acts": {"Mags": {"mood": "smug"}}}), near("Ines", "I've counted us. We're all here. I just like counting.", 0.3, 2.2, {"each": glow, "acts": {"Ines": {"mood": "happy"}}}),
		near("Bex", "...It's good, this. Don't tell him.", 0.4, 2.1, {"each": glow, "acts": {"Bex": {"mood": "happy"}, "Pudding": {"mood": "joy"}}}),
		{"t": 5.6, "from": mid + Vector3(5, 3, 5), "to": mid + Vector3(9, 12, 10), "look": mid, "look2": mid + Vector3(0, 6, 0), "fov": 50.0, "say": "(He can hear you, Bex. He's washing the same bowl for the third time.)", "each": glow}]
	s.aboard(["Pike", "Mags", "Pudding", "Bex", "Ines"], list)
	s.play(list + [home_again()])


func crake() -> void:
	## There's a bakery on Breezy that wanted somebody to do the accounts.
	var o := indoors("mill", 0.34)
	var bex: bool = main.crew.hired.has("bex")
	s.borrow("Hobb the Baker", "Hobb")
	s.cast["Hobb"].lent.erase("path")
	var at := o + Vector3(-0.4, 0, 1.4)
	s.actor("Mrs Crake", "crake", at, PI + 0.35, "idle", {2: Color(0.90, 0.87, 0.80), 3: Color(0.80, 0.74, 0.60)})
	hold(s.cast["Mrs Crake"].n, "rm_book", Vector3(0.0, 0.06, -0.62), {})
	var p: Dictionary = s.actor("Pimm", "redsail", o + Vector3(1.7, 0, 1.9), PI - 0.5, "idle", PIMM)
	hold(p.n, "rm_buns", Vector3(0, 1.02, -0.42), {0: Color(0.80, 0.50, 0.22)}, 0.8)
	if bex:
		s.actor("Bex", "bex", o + Vector3(0.7, 0, 3.4), 0.15, "idle", {}, 0.94)
	# A heap of flour, and something white next to it.
	var heap := Node3D.new()
	heap.position = o + Vector3(0.95, 0, 0.20)
	s.stage().add_child(heap)
	var flour := Color(0.86, 0.83, 0.76)
	for q in [[0.50, 0.30, Vector3(0, 0.02, 0)], [0.34, 0.20, Vector3(0.38, 0.0, 0.16)], [0.30, 0.16, Vector3(-0.36, 0.0, -0.10)]]:
		Toon.add(heap, Toon.sphere(q[0], 16, 9), flour, q[2], Vector3.ZERO, Vector3(1.0, q[1] / q[0], 0.9))
	var eyes: Array = []
	for x in [-0.085, 0.085]:
		var e := Toon.add(heap, Toon.sphere(0.040, 10, 6), Color.WHITE, Vector3(x, 0.235, 0.255))
		e.material_override = Toon.unshaded(Color(0.40, 0.70, 0.95))
		Toon.add(e, Toon.sphere(0.020, 8, 5), Color(0.04, 0.04, 0.06), Vector3(0, 0, 0.030)).material_override = Toon.unshaded(Color(0.04, 0.04, 0.06))
		e.visible = false
		eyes.append(e)
	s.beast("cat", "cat", heap.position + Vector3(-0.55, 0, 0.30), PI - 0.5, "sit", {0: Color(0.95, 0.93, 0.88), 2: Color(0.45, 0.72, 0.95)}, 1.25)
	var list := [wide("Breezy Isle. A Tuesday.", o + Vector3(2.4, 2.2, 4.0), o + Vector3(-0.8, 1.1, 0.2), {"tod": 0.34, "rain": 0.0, "cue": "after", "t": 4.4}),
		near("Mrs Crake", "Forty-one buns out. Forty buns paid for. Explain, Hobb.", 0.35, 2.5, {"acts": {"Mrs Crake": {"mood": "cross"}}}), near("Hobb", "I gave one to a lad. He looked hungry.", 0.5, 2.3, {"acts": {"Hobb": {"act": "idle", "mood": "sad"}}}),
		near("Mrs Crake", "I see. ...I'll put it under Defence.", 0.35, 2.5, {"acts": {"Mrs Crake": {"mood": "smug"}}}), near("Pimm", "Permission to say it smells nice in here, ma'am?", 0.3, 2.3, {"acts": {"Pimm": {"mood": "happy"}}}),
		near("Mrs Crake", "Granted, Pimm.", 0.35, 2.5, {"t": 2.6, "acts": {"Mrs Crake": {"mood": "happy"}}})]
	if bex:
		list.append(near("Bex", "Morning, Mum. ...Is it Thursday? Is it currant?", 0.3, 2.3, {"acts": {"Bex": {"mood": "happy"}, "Mrs Crake": {"yaw": PI - 0.2, "mood": "joy"}}}))
	list.append_array([{"t": 5.6, "from": heap.position + Vector3(0.3, 0.75, 2.3), "to": heap.position + Vector3(0.1, 0.62, 1.8), "look": heap.position + Vector3(-0.05, 0.22, 0), "fov": 40.0, "say": "(The cat's found the flour. The cat's gone.)", "sfx": [[1.9, "thump"]], "each": func(u: float, d: float):
			s.cast["cat"].n.visible = u < 1.95
			if u >= 1.95 and u - d < 1.95:
				main.spawn_burst(heap.position + Vector3(-0.2, 0.4, 0.2), Color(1, 0.99, 0.95), 40, 0.18)
			for e in eyes:
				e.visible = u > 3.0 and not (u > 4.1 and u < 4.25)}, home_again()])
	s.play(list)


func cat() -> void:
	## She's thought about it.
	var b: Node3D = main.boat.visual
	var T: Transform3D = b.global_transform
	var turn: float = T.basis.get_euler().y
	var at: Vector3 = T * CUSHION
	var from: Vector3 = T * Vector3(2.6, 1.5, 0.4)
	var c: Dictionary = s.beast("cat", "cat", from, turn - 0.35, "stand", {0: Color(0.95, 0.93, 0.88), 2: Color(0.45, 0.72, 0.95)}, 1.25)
	c["air"] = true
	c.act = "sit"
	var leap := Vector3(2.6, 1.5, 0.4)
	var list := [wide("", T * Vector3(-1.2, 2.5, -3.6), T * Vector3(0.0, 1.5, 0.8), {"to": T * Vector3(-1.3, 2.4, -3.3), "cue": "after", "t": 4.4, "sfx": [[2.0, "thump"], [3.2, "miaow"]], "each": func(u: float, _d: float):
			var k := smoothstep(1.2, 2.0, u)
			c.n.position = leap.lerp(CUSHION, k) + Vector3.UP * 0.9 * sin(k * PI)}),
		{"t": 4.8, "from": at + T.basis * Vector3(-0.34, 0.62, -1.95), "to": at + T.basis * Vector3(-0.16, 0.56, -1.82), "look": at + Vector3.UP * 0.44, "fov": 43.0, "say": "(She's been in the navy nineteen years. She's looking for something with better cushions.)", "each": func(_u: float, _d: float): c.n.position = CUSHION},
		{"t": 4.4, "from": at + T.basis * Vector3(0.45, 0.55, -1.75), "look": at + Vector3.UP * 0.50, "fov": 37.0, "say": "(You haven't GOT any cushions. She's decided to overlook it.)", "sfx": [[1.4, "purr"]], "each": func(_u: float, _d: float): c.n.position = CUSHION}]
	s.aboard(["cat"], list)
	s.play(list, func():
			if main.might.lessons.has("ships_cat"):
				return
			sign_on()
			main.hud.toast("The Admiral's cat has joined your crew. Nobody's told the crew.", "quest", 6.0)
			main.save_game())


# On top of the crates. You can see everything from there, and it isn't a cushion.
const CUSHION := Vector3(-0.62, 0.62 + 0.83, 0.78)

func sign_on() -> void:
	main.might.told("ships_cat")


func puss_about(delta: float) -> void:
	## Where she sits, when it's not raining.
	if not main.might.lessons.has("ships_cat") or main.boat == null:
		return
	if not is_instance_valid(puss):
		puss = Node3D.new()
		puss.position = CUSHION
		puss.rotation.y = -0.35
		puss.scale = Vector3.ONE * 1.15
		main.boat.visual.add_child(puss)
		puss_r = Beasts.make(puss, "cat", {0: Color(0.95, 0.93, 0.88), 2: Color(0.45, 0.72, 0.95)})
		for q in ["l", "r"]:
			puss_r.joint("hind_" + q).rotation.x = -1.2
			puss_r.joint("hock_" + q).rotation.x = 1.6
			puss_r.joint("fore_" + q).rotation.x = -0.45
		puss_r.joint("body").rotation.x = 0.55
	puss.visible = main.rain < 0.35 and not s.cast.has("cat")
	if puss.visible and main.cam_rig != null and main.cam_rig.global_position.distance_to(puss.global_position) < 40.0:
		puss_r.joint("tail").rotation = Vector3(-0.9, 0.6 * sin(main.time * 1.4), 0)
		puss_r.joint("head").rotation = Vector3(-0.50, 0.7 * sin(main.time * 0.31), 0.05 * sin(main.time * 0.9))
		puss_r.pose()


# ---------------------------------------------------------------- meanwhile

func pub1() -> void:
	var o := indoors("pub", 0.90)
	for w in ["Nan Tucket", "One-Eyed Jem", "Port", "Starboard", "Fingers"]:
		s.borrow(w)
	s.cast["Nan Tucket"].lent.erase("path")
	s.play([wide("", o + Vector3(1.6, 2.5, 3.6), o + Vector3(-2.6, 1.0, 0.4), {"tod": 0.90, "rain": 0.0, "cue": "pub", "top": "Meanwhile, in the Dry Dock", "t": 3.8}),
		near("Port", "I SAW it. It was about THAT big. It was more of a hat with a sail on.", 0.35, 2.3, {"high": 1.15, "acts": {"Port": {"act": "wave"}}}), near("Starboard", "It was smaller than that. I thought it was a duck.", -0.4, 2.3, {"high": 1.15, "acts": {"Port": {"act": "drink"}}}),
		near("One-Eyed Jem", "And they've took FOUR isles off the Redsails?", 0.4, 2.4, {"acts": {"One-Eyed Jem": {"mood": "shock"}}}), near("Port", "Four. In a HAT.", 0.35, 2.1, {"high": 1.15}),
		near("Nan Tucket", "Well, when they come in, nobody laughs at the boat.", 0.3, 2.6, {"acts": {"Nan Tucket": {"act": "idle", "mood": "cross"}}}), near("Starboard", "What if it's funny?", -0.4, 2.1, {"high": 1.15}),
		near("Nan Tucket", "Then you laugh at Port. Same as always.", 0.3, 2.4, {"acts": {"Nan Tucket": {"mood": "smug"}}}), home_again()])


func pub2() -> void:
	var o := indoors("pub", 0.88)
	for w in ["Nan Tucket", "One-Eyed Jem", "Port", "Starboard", "Fingers"]:
		s.borrow(w)
	s.cast["Nan Tucket"].lent.erase("path")
	s.play([wide("", o + Vector3(-1.2, 2.3, 3.4), o + Vector3(2.4, 1.1, -0.8), {"tod": 0.88, "rain": 0.0, "cue": "pub", "top": "Meanwhile, in the Dry Dock", "t": 3.6}),
		near("One-Eyed Jem", "So I said to it, I said, Old Many, I said, I've one eye and you've a hundred arms, and that's me STILL ahead.", 0.4, 2.5, {"acts": {"One-Eyed Jem": {"act": "roar", "mood": "smug"}}}),
		near("Port", "That was somebody else, Jem. That was the one with the hat.", 0.35, 2.3, {"high": 1.15, "acts": {"One-Eyed Jem": {"act": "idle"}}}), near("One-Eyed Jem", "I was THERE.", 0.4, 2.2, {"acts": {"One-Eyed Jem": {"mood": "cross"}}}),
		near("Nan Tucket", "You were under that table, Jem. You were under it till the Friday.", 0.3, 2.5, {"acts": {"Nan Tucket": {"act": "idle"}}}), near("One-Eyed Jem", "...I was there in SPIRIT.", 0.4, 2.0, {"acts": {"One-Eyed Jem": {"mood": "sad"}}}), home_again()])


func brine() -> void:
	var o := indoors("brine", 0.87)
	s.borrow("Old Mrs Brine")
	s.actor("Captain Brine", "brine", o + Vector3(0.88, 0.06, 1.10), -PI * 0.56, "sit")
	main.indoors.put("rm_supper", Vector3(1.48, 0.87, 0.95), 0.4, 1.0)
	s.play([wide("", o + Vector3(2.2, 2.2, 2.7), o + Vector3(-0.4, 1.0, 0.8), {"tod": 0.87, "rain": 0.0, "cue": "hearth", "top": "Meanwhile, at Captain Brine's", "t": 3.6}),
		near("Old Mrs Brine", "Six isles, that sailor's had back. And you said it couldn't be done.", 0.4, 2.3, {"high": 1.1}), near("Captain Brine", "I said I couldn't do it, Mam. That's different. I'm very specific.", 0.5, 2.3, {"high": 1.2, "acts": {"Captain Brine": {"mood": "sad"}}}),
		near("Old Mrs Brine", "Eat your soup.", 0.4, 2.1, {"high": 1.1}), near("Captain Brine", "It's got a TIDE in it.", 0.5, 2.0, {"high": 1.2, "acts": {"Captain Brine": {"mood": "shock"}}}),
		near("Old Mrs Brine", "Then hold the BOWL still, love.", 0.4, 2.1, {"high": 1.1, "acts": {"Old Mrs Brine": {"mood": "happy"}}}), home_again()])


func cellar() -> void:
	var o := indoors("cellar", 0.90)
	s.borrow("Mr Loft, retired", "Mr Loft")
	var c: Dictionary = s.cast.get("Mr Loft", {})
	if c.is_empty():
		c = s.actor("Mr Loft", "loft", o + Vector3(-0.35, 0, -1.5), PI, "idle", {}, 1.04)
	else:
		main.indoors.folk.erase(c.lent)
		c.erase("lent")
		c["own"] = true
		c.n.reparent(s.stage())
	c.n.position = o + Vector3(0, 0, 1.3)
	c.yaw = PI
	var foot: Vector3 = c.n.position
	s.play([wide("", o + Vector3(1.9, 1.7, -1.4), o + Vector3(-0.1, 0.9, 1.6), {"tod": 0.90, "cue": "hearth", "top": "Meanwhile, in a cellar", "t": 3.6}),
		near("Mr Loft", "\"One rung. That's all. Just to see. Everybody else does it.\"", 0.3, 2.2, {"at": o + Vector3(0, 0, 1.0), "yaw": 0.15, "acts": {"Mr Loft": {"yaw": 0.15, "at": o + Vector3(0, 0, 1.0), "mood": "shock"}}}),
		{"t": 5.0, "from": o + Vector3(1.6, 1.3, -0.4), "look": o + Vector3(0, 1.1, 1.6), "fov": 48.0, "say": "(He goes up one rung.)", "acts": {"Mr Loft": {"yaw": PI}}, "sfx": [[1.2, "wood1"], [3.4, "creak1"]], "each": func(u: float, _d: float): c.n.position = foot + Vector3(0, 0.30 * smoothstep(1.0, 1.6, u), 0.12 * smoothstep(1.0, 1.6, u))},
		{"t": 3.6, "who": "Mr Loft", "say": "\"I can see grass.\"", "from": o + Vector3(0.52, 2.12, 2.28), "to": o + Vector3(0.44, 2.14, 2.30), "look": o + Vector3(0.0, 1.74, 1.42), "fov": 64.0, "acts": {"Mr Loft": {"mood": "happy"}}},
		{"t": 4.2, "from": o + Vector3(1.6, 1.3, -0.4), "look": o + Vector3(0, 1.0, 1.6), "fov": 48.0, "say": "(He comes down again. He puts a tick on the wall. There are eleven ticks.)", "sfx": [[0.8, "wood0"]], "each": func(u: float, _d: float): c.n.position = foot + Vector3(0, 0.30 * (1.0 - smoothstep(0.5, 1.0, u)), 0)}, home_again()])


func mer6() -> void:
	var words := [["Pimm", "The Long Dark's gone light, ma'am.", "door"], ["Admiral Crake", "Something lived in that.", ""], ["Pimm", "It's moved out, ma'am. There was a disagreement about the arms.", ""],
		["Admiral Crake", "How many arms does this sailor have, Pimm?", ""], ["Pimm", "Two, ma'am. We checked.", ""], ["Admiral Crake", "...Double the guard.", ""], ["Pimm", "On what, ma'am?", ""], ["Admiral Crake", "On EVERYTHING, Pimm.", ""]]
	var bits: Array = words.map(func(q): return s._says(q[0], q[1], q[2]))
	bits.append(s._cat("under", "The cat's under the desk. It's not hiding. It's just under the desk.", 3.8))
	s._meanwhile(bits, [])


# ---------------------------------------------------------------- the house-warming, and everybody

func party() -> void:
	## They're all here already. So are you.
	if main.indoors.inside == "":
		# The second time round, they have to be asked back.
		var H: RefCounted = main.indoors.houses
		var was: bool = H.partied
		H.partied = false
		indoors("own", 0.88)
		H.partied = was
		s.hero(main.indoors.ORIGIN + Vector3(0.9, 0, 2.6), 0.2, "idle")
	var o: Vector3 = main.indoors.ORIGIN
	for w in ["Old Mrs Brine", "Hobb the Baker", "Nan Tucket", "Fingers", "Mr Loft, retired", "Big Inga", "Auntie Blewit", "Wee Hamish"]:
		s.borrow(w)
	var pop := func(u: float, d: float):
		if fmod(u, 0.7) < d: main.spawn_burst(o + Vector3(randf_range(-3, 3), 2.3, randf_range(-2, 2.5)), Color.from_hsv(randf(), 0.55, 1.0), 22, 0.10)
	s.play([wide("", o + Vector3(0.4, 1.9, 3.2), o + Vector3(0.2, 1.2, 0.0), {"t": 3.6, "who": "Everybody", "say": "SURPRISE!", "each": pop, "sfx": [[0.1, "cheer"], [0.4, "pop"]], "cue": "pub"}),
		near("Auntie Blewit", "It's not a surprise, it's a housewarming.", 0.4, 2.4), near("Big Inga", "It's THEIR house, and WE'RE in it, and they WEREN'T. That is a surprise.", 0.4, 2.6),
		near("Mr Loft, retired", "\"I came up a STEP.\"", 0.3, 2.4, {"acts": {"Mr Loft, retired": {"mood": "joy"}}}), near("Wee Hamish", "They've put my PICTURE up!", 0.3, 2.4, {"high": 1.35}),
		near("Old Mrs Brine", "Every one of us you did a kindness for, love. We talked about it. We thought you should have some of it back.", -0.5, 2.1, {"high": 1.1}),
		{"t": 5.4, "arc": {"mid": o + Vector3(0, 1.0, 0.2), "r": 4.6, "r2": 5.4, "a": 0.9, "a2": -0.5, "y": 2.4, "y2": 3.4}, "look": o + Vector3(0, 1.1, 0.2), "fov": 56.0, "say": "(They've brought a hat. It's paper. You find you don't mind.)", "each": pop, "sfx": [[0.6, "cheer"], [2.6, "pop"], [3.8, "pop"]]}], func(): main.indoors.houses.hat_on())


func golden() -> void:
	## Everything there is, done. So everybody there is, on the dock.
	var who := [["brine", {}, 1.0], ["pell", {}, 1.0], ["wren", MA, 0.96], ["tamsin", {}, 1.0], ["halla", {}, 1.0], ["morel", {}, 1.0], ["quill", {}, 1.0], ["tess", {}, 1.0], ["marlo", {}, 1.05], ["clinker", {}, 1.0], ["fitch", {}, 1.0], ["zuzu", {}, 1.0], ["ollie", BODGE, 0.78], ["ollie", HAMISH, 0.56], ["loft", {}, 1.04]]
	s.aside(["Captain Brine", "Pell the Trader"])
	var c := Vector3(11.5, 4.0, 0.6)
	for k in who.size():
		var row := k % 3
		var at: Vector3 = s.ground(c + Vector3(-row * 1.25, 0, -4.2 + (k / 3) * 1.75 + 0.5 * row))
		s.actor("p%d" % k, who[k][0], at, -PI * 0.5 + randf_range(-0.2, 0.2), ["wave", "dance", "roar"][k % 3] if k % 4 else "wave", who[k][1], who[k][2])
		s._face(s.cast["p%d" % k], "joy")
	s.hero(Vector3(15.6, 0.78, 0.0), PI * 0.5, "idle")
	for q in [Vector3(12.6, 4.2, 3.2), Vector3(12.8, 4.2, -3.6), Vector3(9.4, 4.8, 0.0)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.78, 0.50)
		l.omni_range = 7.0
		l.light_energy = 1.3
		l.position = q
		s.stage().add_child(l)
	var bang := func(u: float, d: float):
		if fmod(u, 0.42) < d:
			var at := Vector3(randf_range(-4, 40), randf_range(16, 30), randf_range(-26, 22))
			main.spawn_burst(at, Color.from_hsv(randf(), 0.6, 1.0), 46, 0.5)
			main.sounds.at("boom", at, -6.0, 200.0)
	s.play([wide("They'd all come down to the dock. Nobody had organised it.", Vector3(27, 4.4, 8.5), Vector3(11, 2.8, 0), {"tod": 0.87, "rain": 0.0, "cue": "after", "each": bang, "t": 5.4, "lamp": 14.0, "sfx": [[0.4, "cheer"]]}),
		{"t": 5.6, "from": Vector3(18.6, 2.5, -1.5), "to": Vector3(18.0, 2.4, -1.0), "look": Vector3(12.0, 2.4, 0.4), "fov": 48.0, "say": "Every isle, and every letter, and every goat. There wasn't a thing on the Isles you hadn't picked up and asked about.", "each": bang, "lamp": 14.0},
		{"t": 6.4, "from": Vector3(24, 3.0, 1.0), "to": Vector3(52, 24, 26), "look": Vector3(12, 3, 0), "look2": Vector3(4, 8, -2), "fov": 50.0, "say": "And somebody at the back, very quietly, said: \"So what'll they do TOMORROW?\"", "each": bang, "sfx": [[4.8, "cheer"]]}, home_again()])


# ---------------------------------------------------------------- the puppets

func puppets1() -> void:
	_show("part1")


func puppets2() -> void:
	_show("part2")


func puppets3() -> void:
	_show("part3")


func _show(part: String) -> void:
	var P := PuppetsScript.new()
	P.main = main
	P.s = s
	var list: Array = P.call(part)
	list.append(home_again())
	s.play(list)
