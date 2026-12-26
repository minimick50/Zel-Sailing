extends Node3D
## Who's got what. The Redsails say they own fifteen isles and a fort, and they've a table, a flag
## and some bored men on each to prove it. There are four ways to change that: knock the men down,
## see that their supper doesn't come, pay for it, or get the people who live there to ask as one.
## An isle that's yours sends you something every morning and a ship when it matters, and every so
## often they come and try to have it back.

const Toon = preload("res://scripts/toon.gd")
const BoatScript = preload("res://scripts/boat.gd")
const Land = preload("res://scripts/land.gd")
const Fighter = preload("res://scripts/fighter.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const Leases = preload("res://scripts/leases.gd")
const PirateScript = preload("res://scripts/pirate.gd")
const MusketeerScript = preload("res://scripts/musketeer.gd")
const AllyScript = preload("res://scripts/ally.gd")
const TraitsScript = preload("res://scripts/traits.gd")
const GuardScript = preload("res://scripts/guard.gd")
const PrizeScript = preload("res://scripts/prize.gd")
const SloopScript = preload("res://scripts/sloop.gd")
const KegScript = preload("res://scripts/keg.gd")
const SupplyScript = preload("res://scripts/supply.gd")
const TidebombScript = preload("res://scripts/tidebomb.gd")
const TrialsScript = preload("res://scripts/trials.gd")
const FX = preload("res://scripts/fx.gd")

const NEAR := 74.0
const FAR := 112.0
const DEPOT := Vector3(300, 0, 238)      # where everything of theirs sets out from
const CROSSING := 230.0                  # seconds a squadron's on its way
const SUPPER := 200.0                    # and a supply ship
const ENOUGH := 8                        # isles, before she'll come out herself
const READY := 5                         # and what you want to be fitted out for before you let her
const GUN := {"plank": 6, "iron": 2, "coin": 60}
const LETTERS := {
	2: ["A gull lands on your rail and drops a letter. It has a wax seal and smells of lavender.",
		"\"To the occupier. It has come to our notice that two of our isles are no longer flying our flag. We assume this is a matter of laundry.\"",
		"\"I remain, etc., I. CRAKE, Admiral, for and on behalf of Redsail Isles & Holdings.\"\n\nOn the back someone has written, in a different hand: RUN, YOU IDIOT."],
	5: ["Another gull. Another letter.", "\"Five. My clerk informs me that this is a third of the portfolio. He then laughed. He has been moved to bilges.\"",
		"\"Kindly return the isles in the condition in which you found them. They were in a dreadful condition, and it has taken years.\""],
	8: ["This gull looks tired.", "\"Eight. I see. One begins to suspect one is being made a fool of.\"",
		"\"I shall be off the south-east with everything that floats. You may bring whatever you have. I am told there is a boat with a windmill on it.\"",
		"\"Have your affairs in order. I always do.  I. CRAKE.\""],
}

var main: Node
var mine := {}                 # isle: how you came by it
var starved := {}              # isle: supply ships that never arrived
var tier := {}                 # isle: times it's been taken back, which is how much worse they've got about it
var guns := {}                 # isle: guns of your own, pointing out
var rung := {}                 # isle: the day its bell was last rung
var line := 0                  # how many of her lines have gone, in the last battle
var paid := 0                  # everything you've been charged for standing on things
var fee_day := {}
var letters: Array = []
var watching := ""             # the isle whose lease you last read
var beaten := false            # the Admiral, and with her the lot
var lost_ever := 0
var goodwill := 0              # what giving the rent back does for you, everywhere at once
var sites := {}                # isle: {at, yaw, pole, flags, bell, posts, clerk, guns, men, state, ...}
var squads: Array = []
var supper := {}               # the supply ship: to, t, ship
var timer := 150.0
var supper_t := 25.0
var letter_due := -1
var since := 0.0
var day_seen := -1
var tick := 0.0
var met := false               # somebody's explained it
var built := false


# ---------------------------------------------------------------- how it stands

func ours(n: String) -> bool:
	return mine.has(n) or beaten


func count() -> int:
	return Leases.ISLES.size() if beaten else mine.size()


func abroad() -> int:
	return count() - (1 if ours("Home Isle") else 0)


func stage() -> int:
	## How far along you are: nothing yet, a start, getting somewhere, and trouble.
	var n := abroad()
	return 0 if n < 1 else 1 if n < 3 else 2 if n < 6 else 3


func info(n: String) -> Dictionary:
	return Leases.ISLES.get(n, {})


func held() -> Array:
	return Leases.ISLES.keys().filter(func(n): return not ours(n))


func danger(n: String) -> int:
	return int(info(n).danger) + mini(int(tier.get(n, 0)), 2)


func price(n: String) -> int:
	var p: float = float(info(n).price) * (1.0 + 0.08 * count()) * (0.8 if ours("Ruin Isle") else 1.0) * (0.75 if main.cave_cleared else 1.0)
	return int(round(p / 10.0)) * 10


func ships(n: String) -> int:
	return maxi(int(info(n).ships) + int(tier.get(n, 0)) - (1 if main.vault_cleared else 0), 1)


func roster(n: String) -> Array:
	## [blades, guns, officer or not]
	var m: Array = info(n).men
	var fewer := 1 if sites.has(n) and camp_quiet(n) else 0
	return [maxi(int(m[0]) + int(tier.get(n, 0)) - fewer, 1), int(m[1]), Leases.OFFICERS.has(n)]


func camp_quiet(n: String) -> bool:
	## Whether there's a camp round the back, and it's yours.
	for id in main.camps.sites:
		if main.camps.sites[id].isl.name == n:
			return main.camps.mine.has(id)
	return false


func strength(n: String) -> int:
	return int(guns.get(n, 0)) + (1 if with_you(n) >= Leases.NEED else 0) + (1 if ours("Brawler's Ring") else 0)


func threat() -> int:
	return 1 + abroad() / 4 + main.managers.open_now()


# ---------------------------------------------------------------- bringing people round

func deed(d: Array, n: String) -> bool:
	match str(d[0]):
		"trial":
			var q: Dictionary = TrialsScript.at_isle(n)
			return not q.is_empty() and int(main.trials.best.get(q.id, 0)) > 0
		"favour": return main.favours.done.has(d[1])
		"gift": return main.indoors.houses.gifts.has(d[1])
		"top": return main.heights.done.has(d[1])
		"camp": return main.camps.mine.has(d[1]) or int(main.camps.tier.get(d[1], 0)) > 0
		"hunt": return main.hunts.done.has(d[1]) or main.hunts.ever.has(d[1])
		"hunts": return main.hunts.total >= 3
		"raid": return main.opened_chests.has(d[1]) or main.get(d[1]) == true
		"fish": return not main.fish_log.is_empty()
		"pages": return main.pages.size() >= 4
		"lens": return main.lens_lit.size() >= 3
		"lamps": return main.mire_lamps.size() >= 4 or main.gulper_beaten
		"goats": return main.mainland.home.size() >= 6
		"cargo": return int(main.landed.get("cargo:" + n, 0)) > 0
		"saved": return int(main.landed.get("saved:" + n, 0)) > 0
		"unpaid": return mine.size() >= 10
	return false


func with_you(n: String) -> int:
	var sum := 0
	for d in Leases.DEEDS.get(n, []):
		if deed(d, n):
			sum += int(d[2])
	return mini(sum + (15 if main.hold_cleared else 0) + mini(goodwill, 40), Leases.NEED)


func ways(n: String) -> Array:
	## The four of them, each with how it stands and whether it could be done this minute.
	var r := roster(n)
	var men: int = r[0] + r[1] + (1 if r[2] else 0)
	var out: Array = [["Knock down whoever's guarding it", "%d of them, danger %d" % [men, danger(n)], true],
		["Stop their supper", "%d of %d supply ships sunk" % [int(starved.get(n, 0)), ships(n)], true]]
	out.append(["Buy it", "%d doubloons" % price(n) if int(info(n).price) > 0 else "Not for sale", int(info(n).price) > 0 and main.glass >= price(n)])
	var b := with_you(n)
	out.append(["Get everybody to ask at once", "%d in %d of them are with you" % [int(round(b / 10.0)), 10] if b < Leases.NEED else "They're ready. Ring the bell", b >= Leases.NEED])
	return out


# ---------------------------------------------------------------- what's put up, and where

func furnish(places: Node, p: RefCounted) -> void:
	## Called for each isle as it's being laid out, so nobody puts a tree through the table.
	var n: String = p.isl.name
	if not Leases.ISLES.has(n):
		return
	var spec := info(n)
	var want := Vector2(spec.at[0], spec.at[1])
	var spot: Dictionary = places.clear_front(p, "ls_office", want)
	if spot.is_empty():
		spot = places.force_front(p, "ls_office", want)
	if spot.is_empty():
		places.dropped.append([n, "ls_office", want.x, want.y, places.why])
		return
	var s := {"at": spot.at, "yaw": spot.yaw, "state": "calm", "men": [], "up": false, "isl": p.isl, "clerk": null, "guns": [], "allies": [], "horn": null, "seen": 0.0}
	sites[n] = s
	var turn := Basis(Vector3.UP, s.yaw)
	s["office"] = [_put(p.root, "ls_office", spot.at - p.here, s.yaw, {7: Leases.RED}), _put(p.root, "ls_office", spot.at - p.here, s.yaw, {7: Leases.TEAL})]
	var near := func(model: String, off: Vector3, most: float, lean: float) -> Dictionary:
		var at: Vector3 = turn * off
		return places.find_for(p, model, Vector2(spot.at.x - p.here.x + at.x, spot.at.z - p.here.z + at.z), most, s.yaw + lean)
	var board: Dictionary = near.call("ls_board", Vector3(-3.0, 0, -0.6), 6.0, 0.25)
	if not board.is_empty():
		s["board"] = _put(p.root, "ls_board", board.at - p.here, s.yaw + 0.25, {7: Leases.RED})
	var pole: Dictionary = near.call("ls_pole", Vector3(3.1, 0, -0.2), 7.0, 0.0)
	s["pole"] = pole.at if not pole.is_empty() else spot.at + turn * Vector3(1.9, 0, 0.9)
	_flagpole(s)
	var bell: Dictionary = near.call("ls_bell", Vector3(-6.5, 0, 4.5), 12.0, 0.5)
	if not bell.is_empty():
		s["bell"] = bell.at
		_put(p.root, "ls_bell", bell.at - p.here, s.yaw + 0.5, {})
	var shore := _landing(p)
	var facing := atan2(-shore.x, -shore.y)
	var stop: Dictionary = places.find_for(p, "ls_stop", shore, 14.0, facing)
	if not stop.is_empty():
		s["stop"] = stop.at
		s["stop_yaw"] = facing
		_put(p.root, "ls_stop", stop.at - p.here, facing, {9: Leases.TEAL})
	for k in 2:
		var a := shore.angle() + (0.85 if k == 0 else -0.85)
		var far: float = Land.reach(p.isl, p.here + Vector3(cos(a), 0, sin(a)) * 10.0)
		var g: Dictionary = places.find_for(p, "ls_mount", Vector2.from_angle(a) * far * 0.80, 12.0)
		if not g.is_empty():
			var out: Vector3 = (g.at - p.here) * Vector3(1, 0, 1)
			s.guns.append(_gun(p.root, g.at - p.here, atan2(-out.x, -out.z)))
	_people(n, s)
	_asks(n, s)
	_dress(n)


func _put(root: Node3D, model: String, at: Vector3, yaw: float, over: Dictionary) -> MeshInstance3D:
	var mi := Beasts._scenery(root, "isle", DressScript.BASE, model, at, yaw, 1.0, over)
	mi.visibility_range_end = 190.0
	mi.set_meta("fixed", true)
	return mi


func _landing(p: RefCounted) -> Vector2:
	## Wherever people tend to walk up from the boat.
	var paths: Array = p.isl.get("land", {}).get("path", [])
	var out: Vector3 = (-p.isl.pos if p.isl.name != "Home Isle" else main.BOAT_DOCK) * Vector3(1, 0, 1)
	var way := Vector2(out.x, out.z).normalized()
	var best := way * float(p.isl.r) * 0.75
	var most := 0.0
	for line in paths:
		for i in line.size() / 3:
			var q := Vector2(line[i * 3], line[i * 3 + 1])
			if q.length() < float(p.isl.r) * 1.15 and q.dot(way) > most:
				most = q.dot(way)
				best = q
	return best


func _flagpole(s: Dictionary) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = s.pole
	var pole := MeshInstance3D.new()
	pole.mesh = Toon.model("flag_pole")
	pole.material_override = BoatScript.paint({10: Leases.RED}, false)
	pole.visibility_range_end = 340.0
	n.add_child(pole)
	var red := Toon.flag(n, Vector2(2.7, 1.6), Leases.RED, Vector3(0, 6.35, 0.06), -60.0, Leases.CREAM, 1, Color(0.12, 0.1, 0.12), 0.0, 0.25)
	var teal := Toon.flag(n, Vector2(2.7, 1.6), Color(0.20, 0.44, 0.52), Vector3(0, 6.35, 0.06), -60.0, Color(0.97, 0.84, 0.46))
	for f in [red, teal]:
		f.visibility_range_end = 340.0
	s["flags"] = [red, teal]
	s["stripes"] = pole
	s["mast"] = n


func _gun(root: Node3D, at: Vector3, yaw: float) -> Dictionary:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	root.add_child(n)
	n.set_meta("fixed", true)
	Beasts._scenery(n, "isle", DressScript.BASE, "ls_mount", Vector3.ZERO, 0.0, 1.0, {})
	var barrel := Node3D.new()
	barrel.position = Vector3(0, 0.98, 0.0)
	n.add_child(barrel)
	Beasts._scenery(n, "isle", DressScript.BASE, "gun_carriage", Vector3(0, 0.50, 0), 0.0, 1.0, {})
	Beasts._scenery(barrel, "isle", DressScript.BASE, "naval_gun", Vector3(0, 0.15, 0), 0.0, 1.0, {})
	var b := StaticBody3D.new()
	b.collision_mask = 0
	n.add_child(b)
	var c := CylinderShape3D.new()
	c.radius = 0.95
	c.height = 1.4
	var cs := CollisionShape3D.new()
	cs.shape = c
	cs.position.y = 0.7
	b.add_child(cs)
	return {"node": n, "barrel": barrel, "shape": cs, "wait": randf_range(1.0, 3.0)}


func _people(n: String, s: Dictionary) -> void:
	var c: Array = info(n).clerk
	var turn := Basis(Vector3.UP, s.yaw)
	var at: Vector3 = s.at + turn * Vector3(0.06, 0.0, 0.42)
	for k in 2:
		# The same clerk, twice: once in their coat, and once in yours.
		var look: Dictionary = c[2].duplicate()
		if not look.has(2):
			look[2] = Leases.RED if k == 0 else Color(0.18, 0.42, 0.50)
		elif k == 1:
			look[2] = Color(0.18, 0.42, 0.50)
		var f = Fighter.make(self, c[1], "", look)
		f.global_position = at
		f.rotation.y = s.yaw
		f.scale = Vector3.ONE * 0.94
		f.act = "idle"
		f.auto = false
		f.visible = false
		if k == 0:
			s["clerk"] = f
		else:
			s["convert"] = f


func _asks(n: String, s: Dictionary) -> void:
	var turn := Basis(Vector3.UP, s.yaw)
	var front: Vector3 = s.at + turn * Vector3(0, 0.3, -1.5)
	main.add_interactable(front, 1.9, "E  Talk to " + str(info(n).clerk[0]), _clerk.bind(n), func(): return s.state == "calm" and not main.player.in_boat)
	main.add_interactable(front, 1.9, "E  Look under the table", _under.bind(n), func(): return s.state != "calm" and not ours(n))
	main.add_interactable(s.pole, 2.0, "E  Take their flag down", _haul.bind(n), func(): return not ours(n) and s.state != "calm" and _standing(s) == 0)
	main.add_interactable(s.pole, 2.0, "E  Have a go at the flag", _flag_touched.bind(n), func(): return not ours(n) and s.state == "calm")
	if s.has("bell"):
		main.add_interactable(s.bell, 2.0, "E  Ring the bell", _ring.bind(n), func(): return not ours(n) and s.state == "calm")
	for i in 3:
		# Whoever's on that side of the table today.
		var k: int = i
		main.add_interactable(_posts(s)[i], 1.7, "E  Talk to the guard", _guard_says.bind(n, k), func(): return s.state == "calm" and not ours(n) and k < s.men.size() and is_instance_valid(s.men[k]) and not s.men[k].dead)


func _posts(s: Dictionary) -> Array:
	## Where they stand: either side of the table, by the flag, and then wherever there's room.
	if s.has("posts"):
		return s.posts
	var turn := Basis(Vector3.UP, s.yaw)
	var out: Array = []
	var pole: Vector3 = turn.inverse() * (s.pole - s.at)
	for off in [Vector3(-2.3, 0, -1.7), Vector3(2.2, 0, -2.1), pole + Vector3(0.3, 0, -1.3), Vector3(-4.6, 0, 1.2), Vector3(4.9, 0, 1.8), Vector3(0.4, 0, -5.4), Vector3(-5.2, 0, -4.0), Vector3(5.4, 0, -4.2), Vector3(0, 0, 5.2), Vector3(-3.4, 0, 4.4)]:
		var at := Vector3.INF
		for k in 24:
			var q: Vector3 = s.at + turn * (off * [1.0, 0.75, 0.5][k]) if k < 3 else s.at + turn * Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * (1.9 + 0.17 * k)
			var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 9.0, q + Vector3.DOWN * 4.0, 1))
			if not hit.is_empty() and absf(hit.position.y - s.at.y) < 1.3 and hit.normal.y > 0.7 and out.all(func(o): return o.distance_to(hit.position) > 0.9) and _roomy(hit.position):
				at = hit.position
				break
		if at == Vector3.INF:
			at = s.at + turn * Vector3(-2.7 + 1.35 * (out.size() % 5), 0, -2.5 - 0.5 * (out.size() % 2))
		out.append(at)
	s["posts"] = out
	return out


func _roomy(at: Vector3) -> bool:
	## Is there anything there already?
	var q := PhysicsShapeQueryParameters3D.new()
	var man := CapsuleShape3D.new()
	man.radius = 0.40
	man.height = 1.6
	q.shape = man
	q.transform.origin = at + Vector3.UP * 0.95
	q.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _dress(n: String) -> void:
	## Whose table it is, whose flag, and whose clerk.
	if not sites.has(n):
		return
	var s: Dictionary = sites[n]
	var y := ours(n)
	s.office[0].visible = not y
	s.office[1].visible = y
	s.flags[0].visible = not y
	s.flags[1].visible = y
	# Somebody's round with a brush before the paint on yours is dry.
	s.stripes.material_override = BoatScript.paint({10: Leases.TEAL if y else Leases.RED}, false)
	if s.has("board"):
		s.board.visible = not y
	for i in s.guns.size():
		s.guns[i].node.visible = y and i < int(guns.get(n, 0))
		s.guns[i].shape.set_deferred("disabled", not s.guns[i].node.visible)


func build() -> void:
	built = true
	for n in sites:
		_dress(n)
	day_seen = main.day_count


# ---------------------------------------------------------------- the men

func _standing(s: Dictionary) -> int:
	return s.men.filter(func(e): return is_instance_valid(e) and not e.dead).size()


func _muster(n: String, s: Dictionary) -> void:
	s.up = true
	s.state = "calm"
	s.men = []
	_kegs(n, s)
	s.horn = null
	s["horn_done"] = false
	var r := roster(n)
	var posts := _posts(s)
	var k := 0
	for i in r[0]:
		_enlist(n, s, PirateScript.new(), posts[k % posts.size()])
		k += 1
	for i in r[1]:
		_enlist(n, s, MusketeerScript.new(), posts[k % posts.size()])
		k += 1
	if r[2]:
		var o: Array = Leases.OFFICERS[n]
		var b := PirateScript.new()
		_enlist(n, s, b, posts[k % posts.size()])
		s["boss"] = b
		b.health = 8 + 4 * danger(n)
		b.scale = Vector3.ONE * 1.16
		b.set_meta("looked", true)
		b.set_meta("hunt", "officer")
		b.ready.connect(func(): TraitsScript.put(main, b, [o[1]]))


func _kegs(n: String, s: Dictionary) -> void:
	## Somebody's delivered them, and nobody's wondered what they are.
	for k in s.get("kegs", []):
		if is_instance_valid(k):
			k.queue_free()
	s["kegs"] = []
	var posts := _posts(s)
	for i in (1 if danger(n) < 2 else 2 if danger(n) < 4 else 3):
		var k := KegScript.new()
		k.main = main
		k.position = posts[(3 + i * 2) % posts.size()] + Basis(Vector3.UP, s.yaw) * Vector3(0.9, 0.0, 0.8)
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(k.position + Vector3.UP * 4.0, k.position + Vector3.DOWN * 4.0, 1))
		if hit.is_empty() or hit.normal.y < 0.8 or absf(hit.position.y - s.at.y) > 1.6:
			continue
		k.position = hit.position
		main.add_child(k)
		s.kegs.append(k)


func _enlist(n: String, s: Dictionary, e: Node3D, at: Vector3) -> void:
	e.main = main
	e.home = at
	e.home_radius = 13.0
	e.position = at + Vector3.UP * 0.4
	e.truce = s.state == "calm"
	e.set_meta("danger", danger(n))
	e.set_meta("isle", n)
	var out: Vector3 = (at - s.at) * Vector3(1, 0, 1)
	e.face = out.normalized() if out.length() > 0.5 else Basis(Vector3.UP, s.yaw) * Vector3(0, 0, -1)
	main.add_child.call_deferred(e)
	s.men.append(e)


func provoke(who: Node3D) -> void:
	## Somebody's hit one of them, so now it's all of them.
	if who.has_meta("isle") and sites.has(who.get_meta("isle")):
		trouble(who.get_meta("isle"))
	else:
		who.truce = false


func trouble(n: String, quiet_horn := false) -> void:
	var s: Dictionary = sites[n]
	if s.state != "calm" or ours(n):
		return
	s.state = "fight"
	s.seen = 0.0
	main.play_sfx("squawk")
	var men: Array = s.men.filter(func(e): return is_instance_valid(e) and not e.dead)
	for e in men:
		e.truce = false
		e.home = s.at
		e.home_radius = 17.0
		e.add_to_group("enemies")
		e.add_to_group("boarders")
	if s.has("boss") and is_instance_valid(s.boss) and not s.boss.has_node("Guard"):
		GuardScript.put(main, s.boss, Leases.OFFICERS[n][0], 5.0 + danger(n) * 0.6, 3.6)
	if quiet_horn or men.size() < 2:
		s.horn_done = true
		return
	# Whoever's furthest off thinks of the horn.
	var you: Vector3 = main.player.global_position
	men = men.filter(func(e): return e is PirateScript and not e.has_meta("hunt"))
	men.sort_custom(func(a, b): return a.global_position.distance_to(you) > b.global_position.distance_to(you))
	if men.is_empty():
		s.horn_done = true
		return
	# There's one either side, for people who've got themselves stuck behind the furniture.
	s.horn = men[0]
	s.horn.errand = s.at + Basis(Vector3.UP, s.yaw) * Vector3(-2.3, 0, -1.2)
	var found := false
	for e in men:
		for off in [Vector3(-2.3, 0, -1.2), Vector3(2.5, 0, -1.2), Vector3(0, 0, -2.6), Vector3(-2.7, 0, 1.2), Vector3(2.7, 0, 1.2), Vector3(0, 0, 3.0)]:
			var to: Vector3 = s.at + Basis(Vector3.UP, s.yaw) * off
			if not found and to.distance_to(e.global_position) > 2.4 and _clear_run(e.global_position, to):
				s.horn = e
				s.horn.errand = to
				found = true
	s.horn.errand_done = func(): _horn(n)
	# He's got to think of it, and then he's got to get his breath. The better ones are quicker at both.
	var told: bool = main.might.lessons.has("lease_horn")
	var sharp := clampf((danger(n) - 1) / 6.0, 0.0, 1.0)
	s.horn.errand_wait = lerpf(1.5, 0.4, sharp) + (0.0 if told else 1.0)
	s.horn.errand_hold = lerpf(2.2, 1.0, sharp)
	s.horn.errand_puff = s.horn.errand_hold
	main.hitmarks.shout("THE HORN!", s.horn.global_position + Vector3.UP * 2.6)
	if main.might.told("lease_horn"):
		main.hud.toast("One of them's running for the horn. Stop him, or there'll be more.", "c_foe", 6.0)


func _clear_run(a: Vector3, b: Vector3) -> bool:
	## Could a man in a hurry do that in a straight line?
	var side := ((b - a) * Vector3(1, 0, 1)).normalized().cross(Vector3.UP) * 0.42
	var space := get_world_3d().direct_space_state
	for up in [0.2, 0.6, 1.2]:
		for w in [Vector3.ZERO, side, -side]:
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(a + w + Vector3.UP * up, b + w + Vector3.UP * up, 1)).is_empty():
				return false
	return true


func _horn(n: String) -> void:
	var s: Dictionary = sites[n]
	if s.horn_done or s.state != "fight":
		return
	s.horn_done = true
	main.play_sfx("horn")
	main.shake_camera(0.15)
	s["coming"] = true
	main.hud.toast("The horn! There's a boat coming in. Have the flag down before it lands, if you can.", "c_foe", 5.0)
	var more := 2 + danger(n) / 3
	get_tree().create_timer(5.0).timeout.connect(func():
		s["coming"] = false
		if s.state != "fight" or not s.up:
			return
		var posts := _posts(s)
		for i in more:
			var e: Node3D = PirateScript.new() if i % 3 != 2 else MusketeerScript.new()
			var at: Vector3 = posts[(5 + i) % posts.size()]
			_enlist(n, s, e, at)
			e.home = s.at
			e.home_radius = 17.0
			e.add_to_group("boarders")
			main.spawn_burst(at + Vector3.UP, Color(0.90, 0.94, 0.98), 14, 0.2))


func _stand_down(n: String, s: Dictionary) -> void:
	for e in s.men + s.allies:
		if is_instance_valid(e) and not e.get("dead") == true:
			if "dead" in e:
				e.dead = true
			e.queue_free()
	s.men = []
	s.allies = []
	for k in s.get("kegs", []):
		if is_instance_valid(k):
			k.queue_free()
	s["kegs"] = []
	s.erase("boss")
	s.up = false
	if not ours(n):
		s.state = "calm"


func _guard_says(n: String, k: int) -> void:
	var s: Dictionary = sites[n]
	var i: int = (int(s.get("said", randi())) + 1) % Leases.GUARDS.size()
	s["said"] = i
	var e: Node3D = s.men[k]
	var to: Vector3 = (main.player.global_position - e.global_position) * Vector3(1, 0, 1)
	if to.length() > 0.2:
		e.face = to.normalized()
	main.open_dialog("A Redsail", [Leases.GUARDS[i]])


# ---------------------------------------------------------------- the table

func _clerk(n: String) -> void:
	if ours(n):
		_table(n)
		return
	var c: Array = info(n).clerk
	var s: Dictionary = sites[n]
	var pages: Array = []
	if not met:
		met = true
		pages.append("\"%s. We own the isle, the beach, and what it's stood on. How may I not help?\"" % Leases.COMPANY)
	if not s.get("greeted", false):
		s["greeted"] = true
		for q in info(n).hello:
			pages.append("\"%s\"" % q)
	if pages.is_empty():
		pages.append(["\"Back again. That's a doubloon. No? Worth a try.\"", "\"Next! ...That's you. It's only ever you.\"", "\"I'm on my lunch. This is what it looks like.\"", "\"Do you have an appointment? You do now. You're late.\""][randi() % 4])
	var opts := ["Read the lease"]
	var p := price(n)
	var able: bool = int(info(n).price) > 0
	opts.append("Buy the isle  (%d doubloons)" % p if able else "Buy the isle  (not for sale)")
	opts.append("Make a complaint")
	opts.append("Good day")
	var acts: Array = [func(): _read(n), func(): _buy(n, p, able), func(): _complain(n)]
	main.open_dialog(c[0], pages, opts, func(q: int):
		if q >= 0 and q < acts.size():
			acts[q].call())


func _read(n: String) -> void:
	watching = n
	met = true
	var w := ways(n)
	var first := "THE LEASE OF %s\nHeld by %s, for good, or until any of the following." % [n.to_upper(), Leases.COMPANY]
	var list := ""
	for i in w.size():
		list += "%d.  %s.  (%s)\n" % [i + 1, w[i][0], w[i][1]]
	var left: Array = Leases.DEEDS[n].filter(func(d): return not deed(d, n))
	var last := "Everybody here's with you. The bell's over there." if with_you(n) >= Leases.NEED else "You could bring people round. For a start: %s." % ", or ".join(left.slice(0, 3).map(func(d): return str(d[3]).left(1).to_lower() + str(d[3]).substr(1)))
	main.save_game()
	main.open_dialog("The Lease", [first, list.strip_edges(), last, "If it were free: \"%s\"" % info(n).gives], [], func(_c):
		if main.might.told("lease_page"):
			main.hud.toast("Every isle's lease is on the Isles page of the pause menu.", "quest", 7.0))


func _buy(n: String, p: int, able: bool) -> void:
	var who: String = info(n).clerk[0]
	if not able:
		main.open_dialog(who, ["\"You can't buy head office. Where would we send the letter?\""])
		return
	if main.glass < p:
		main.open_dialog(who, ["\"You're %d short. I'll put you down as interested.\"" % (p - main.glass)])
		return
	main.open_dialog(who, ["\"You want to... buy it. With money. Nobody's ever... let me find the form.\"", "\"Sign there. And there. And that one's for me, I collect them.\""], ["Sign  (%d doubloons)" % p, "Think about it"], func(q: int):
		if q == 0 and main.glass >= p:
			main.glass -= p
			win(n, "bought"))


func _complain(n: String) -> void:
	var s: Dictionary = sites[n]
	var i: int = (int(s.get("moan", randi())) + 1) % Leases.COMPLAINTS.size()
	s["moan"] = i
	main.renown.count("complaints")
	main.open_dialog(info(n).clerk[0], [Leases.COMPLAINTS[i]])


func _under(n: String) -> void:
	main.open_dialog(info(n).clerk[0], [["\"There's nobody under here.\"", "\"I'm just looking for a pen.\"", "\"I've resigned. As of just now. I'm a member of the public.\"", "\"Is it over? Tell me when it's over.\""][randi() % 4]])


func _table(n: String) -> void:
	## Yours now. The clerk's stayed on. Nobody asked them to.
	var who: String = info(n).clerk[0]
	var s: Dictionary = sites[n]
	var pages: Array = []
	if not s.get("stayed", false):
		s["stayed"] = true
		pages.append("\"I've been asked to stay on. Nobody's asked me. I'm staying on.\"")
	pages.append("\"%s\"" % info(n).gives)
	var g := int(guns.get(n, 0))
	var opts: Array = []
	var acts: Array = []
	if g < s.guns.size():
		opts.append("Put up a gun  (%d planks, %d storm iron, %d doubloons)" % [GUN.plank, GUN.iron, GUN.coin])
		acts.append(func(): _put_up_gun(n))
	opts.append("Could we see them off?")
	acts.append(func(): _how_fixed(n))
	if main.company.with(n):
		opts.append("%s can go home" % info(n).ship[0])
		acts.append(func(): main.company.send_home(n))
	else:
		opts.append("Would %s come along?" % info(n).ship[0])
		acts.append(func(): main.company.ask(n))
	if count() >= ENOUGH and not beaten:
		opts.append("Call the fleet out")
		acts.append(func(): main.battle.muster(who))
	opts.append("Carry on")
	main.open_dialog(who, pages, opts, func(q: int):
		if q >= 0 and q < acts.size():
			acts[q].call())


func _put_up_gun(n: String) -> void:
	var who: String = info(n).clerk[0]
	if main.planks < GUN.plank or main.might.iron < GUN.iron or main.glass < GUN.coin:
		main.open_dialog(who, ["\"We're short. It's %d planks, %d storm iron and %d doubloons, and I've checked behind the cushion.\"" % [GUN.plank, GUN.iron, GUN.coin]])
		return
	main.planks -= GUN.plank
	main.might.iron -= GUN.iron
	main.glass -= GUN.coin
	guns[n] = int(guns.get(n, 0)) + 1
	_dress(n)
	main.play_sfx("clang")
	var g: Dictionary = sites[n].guns[guns[n] - 1]
	main.spawn_burst(g.node.global_position + Vector3.UP, Color(0.9, 0.85, 0.7), 22, 0.2)
	main.save_game()
	main.open_dialog(who, ["\"That's pointing the right way, is it? ...Good. That's most of it.\"" if guns[n] == 1 else "\"Two! Now they can disagree with each other.\""])


func _how_fixed(n: String) -> void:
	var d := strength(n) - threat()
	var say := "\"We'd see off a boatload by ourselves, as we stand. Two, if they came one at a time.\"" if d >= 0 else "\"One more gun and I'd sleep.\"" if d == -1 else "\"If they came tonight I'd have the red coat back on by breakfast.\""
	main.open_dialog(info(n).clerk[0], [say, "(%s: strength %d. A squadron's strength is %d at the moment, and goes up with every few isles. Guns, a village that's behind you, and Marlo's people all count. So do you, if you're here.)" % [n, strength(n), threat()]])


# ---------------------------------------------------------------- the flag, and the bell

func _flag_touched(n: String) -> void:
	main.hud.show_message("\"OI.\"", 1.6)
	trouble(n)


func _haul(n: String) -> void:
	var s: Dictionary = sites[n]
	win(n, "locals" if s.get("rising", false) else "fought")


func _ring(n: String) -> void:
	var s: Dictionary = sites[n]
	var b := with_you(n)
	main.play_sfx("toll")
	if b < Leases.NEED:
		var left: Array = Leases.DEEDS[n].filter(func(d): return not deed(d, n))
		watching = n
		main.open_dialog("", ["You give it one good ring.\n%s" % ("Nobody comes out. A curtain moves." if b < 35 else "Two people come out, look at how many other people have come out, and go back in." if b < 70 else "Nearly everybody comes out. They all look at each other. Nobody wants to be first."),
			"(%d in 10 of %s are with you. %s would help.)" % [int(b / 10), n, ", or ".join(left.slice(0, 3).map(func(d): return str(d[3]).left(1).to_lower() + str(d[3]).substr(1) if d != left[0] else str(d[3])))]])
		return
	if int(rung.get(n, -9)) == main.day_count and int(tier.get(n, 0)) > 0:
		main.open_dialog("", ["They came out this morning. They're still sweeping up. Tomorrow, they say."])
		return
	var who: String = info(n).bell
	main.open_dialog("", ["You ring it, and you keep ringing it.\nDoors open. All of them.", "%s has got a saucepan.\n\"About time,\" says %s. \"We've been stood behind that door since Tuesday.\"" % ["Somebody" if who.begins_with("whoever") else who, "somebody" if who.begins_with("whoever") else "somebody else"]], ["Lead on"], func(_c): rise(n))


func rise(n: String) -> void:
	var s: Dictionary = sites[n]
	rung[n] = main.day_count
	s["rising"] = true
	if not s.up:
		_muster(n, s)
	trouble(n, true)
	main.play_sfx("toll")
	var from: Vector3 = s.get("bell", s.at)
	var names: Array = info(n).locals
	for i in 5:
		var a := AllyScript.new()
		a.main = main
		a.who = names[i % names.size()]
		a.look = {2: Color.from_hsv(fmod(0.08 + i * 0.21, 1.0), 0.45, 0.62)} if i >= names.size() else {}
		a.gear = ["pan", "broom", "pan", "oar", "broom"][i]
		a.leash = s.at
		var out := Vector3(cos(i * 1.26), 0, sin(i * 1.26)) * 1.4
		a.position = from + out + Vector3.UP * 0.6
		main.add_child(a)
		s.allies.append(a)
	main.hud.show_card("%s Has Had Enough" % n, "Saucepans. A broom. An oar with nobody attached to the other end.", "Knock them down and take the flag")


# ---------------------------------------------------------------- winning one, and losing one

func leaves(n: String) -> int:
	## Storm iron, the first time an isle's won. You'll want it for the next one.
	return 1 + int(info(n).danger) / 2


func win(n: String, how: String) -> void:
	if ours(n):
		return
	var first: bool = mine.is_empty()
	mine[n] = how
	starved.erase(n)
	if supper.get("to", "") == n and not is_instance_valid(supper.get("ship")):
		supper = {}
	if watching == n:
		watching = ""
	# Somebody puts a kettle on.
	main.player.health = main.player.max_health
	var pays := 30 + 25 * danger(n)
	if sites.has(n):
		var s: Dictionary = sites[n]
		s.state = "calm"
		s["rising"] = false
		var allies: Array = s.allies
		for e in s.men:
			if is_instance_valid(e) and not e.dead:
				main.spawn_burst(e.global_position + Vector3.UP, Color(0.9, 0.94, 1.0), 12, 0.16)
				e.dead = true
				e.queue_free()
		s.men = []
		s.erase("boss")
		s.up = false
		get_tree().create_timer(14.0).timeout.connect(func():
			for a in allies:
				if is_instance_valid(a):
					a.queue_free()
			s.allies = [])
		_raise(s)
		_dress(n)
	if how != "bought":
		main.glass += pays
	if int(tier.get(n, 0)) == 0:
		# They're heavy, desks, and they went in a hurry.
		main.might.earn(leaves(n), "what they'd left in the desk")
	main.play_sfx("win")
	main.renown.count("isles_won")
	var say: String = {"fought": "You took it off them.", "starved": "They've run out of biscuits, and gone home.", "bought": "Signed for. You've got the receipt.", "locals": "Everybody asked at once."}.get(how, "")
	main.hud.show_card("%s Is Its Own Again" % n, info(n).won, "%s%s      Isles  %d of %d" % [say, "" if how == "bought" else "  +%d doubloons" % pays, count(), Leases.ISLES.size()])
	_boon(n)
	timer = minf(timer, 200.0) if count() == 3 else timer
	if LETTERS.has(count()) and not letters.has(count()):
		letter_due = count()
		since = 0.0
	if n == "Redsail Fort" and not main.fort_freed:
		main.tess_joins()
	main.scenes.isle_won(n, how, first)
	main.save_game()


func _boon(n: String) -> void:
	get_tree().create_timer(5.0).timeout.connect(func():
		if ours(n):
			main.hud.toast(info(n).gives, "quest", 8.0))
	var w: Dictionary = main.works.of_isle(n)
	if not w.is_empty() and not main.works.has(w.id):
		get_tree().create_timer(13.0).timeout.connect(func():
			if ours(n) and not main.works.has(w.id):
				main.hud.toast("There's a board gone up on %s. They'd like %s." % [n, w.short], "quest", 8.0))
	main.crew.refresh()


func _raise(s: Dictionary) -> void:
	## One down, one up.
	var red: Node3D = s.flags[0]
	var teal: Node3D = s.flags[1]
	var top: float = teal.position.y
	teal.position.y = 1.2
	teal.visible = true
	red.visible = false
	create_tween().tween_property(teal, "position:y", top, 2.2).set_trans(Tween.TRANS_SINE)
	for i in 3:
		get_tree().create_timer(0.3 + 0.35 * i).timeout.connect(func(): main.spawn_burst(s.pole + Vector3(randf_range(-2, 2), 4.0, randf_range(-2, 2)), Color.from_hsv(randf(), 0.55, 1.0), 26, 0.16))


func lose(n: String) -> void:
	mine.erase(n)
	tier[n] = int(tier.get(n, 0)) + 1
	guns[n] = maxi(int(guns.get(n, 0)) - 1, 0)
	lost_ever += 1
	_dress(n)
	main.play_sfx("bellow")
	main.hud.toast("The Redsails have %s back. There's a new table, and more of them round it." % n, "c_foe", 9.0)
	main.crew.refresh()
	main.save_game()


func call_it_all() -> void:
	## The Admiral's struck her colours. Everybody still sat at a table can go home.
	beaten = true
	for q in squads:
		for sh in q.ships:
			if is_instance_valid(sh.get("node")):
				sh.node.leaving = true
	squads.clear()
	supper = {}
	for n in sites:
		if not mine.has(n):
			_stand_down(n, sites[n])
			mine[n] = "all"
		_dress(n)


# ---------------------------------------------------------------- all the time

func _process(delta: float) -> void:
	if not built or main.state == "title" or main.player == null:
		return
	tick += delta
	if tick > 0.2:
		_look_round(tick)
		tick = 0.0
	if day_seen != main.day_count:
		day_seen = main.day_count
		_morning()
	if main.state != "play":
		return
	since += delta
	_post()
	_guns(delta)
	if beaten or main.in_cave or main.race_state != "" or main.trials.on != "" or main.mainland.rent.on or main.battle.on() or main.arena.active or main.regatta.on() or (main.gallery and main.gallery.state != ""):
		return
	_supper(delta)
	_squads(delta)


func _look_round(dt: float) -> void:
	var p: Vector3 = main.player.global_position
	var cam: Vector3 = main.cam_rig.global_position
	var on_foot: bool = not main.player.in_boat
	for n in sites:
		var s: Dictionary = sites[n]
		var d := Vector2(p.x - s.at.x, p.z - s.at.z).length()
		var gone: bool = absf(p.y - s.at.y) > 60.0 or main.in_cave
		var see: bool = cam.distance_to(s.at) < 46.0
		var y := ours(n)
		for f in [[s.clerk, not y and s.state == "calm"], [s.convert, y]]:
			var on: bool = see and f[1] and main.night < 0.75
			if f[0].visible != on:
				f[0].visible = on
			if on and f[0].is_processing() == false:
				f[0].auto = true
				f[0].set_process(true)
			elif not on and f[0].is_processing():
				f[0].set_process(false)
		if y:
			if s.up:
				_stand_down(n, s)
			continue
		if s.up:
			if d > FAR or gone or main.player.health <= 0:
				if s.state == "fight" and main.player.health > 0 and not gone:
					main.hud.toast("They've gone back to their posts, and agreed it was somebody else.", "quest", 5.0)
				s["rising"] = false
				_stand_down(n, s)
				continue
			_watch_men(n, s, dt)
		elif d < NEAR and not gone and main.player.health > 0:
			_muster(n, s)
		if on_foot and s.state == "calm" and d < 22.0 and not gone and main.state == "play" and int(fee_day.get(n, -1)) != main.day_count and main.player.is_on_floor() and s.up and main.brine_heard >= 0:
			_landing_fee(n)


func _watch_men(n: String, s: Dictionary, dt: float) -> void:
	for e in s.men:
		if is_instance_valid(e) and not e.dead and (e.global_position.y < -0.6 or e.global_position.y < s.at.y - 7.0):
			main.hitmarks.shout(["AND STAY DOWN", "MIND THE STEP", "OVER YOU GO", "SPLASH"][randi() % 4], e.global_position + Vector3.UP * 3.0)
			main.play_sfx("splash")
			main.renown.count("overboard")
			e._die(false)
	if s.state != "fight":
		return
	s.men = s.men.filter(func(e): return is_instance_valid(e) and not e.dead)
	if s.horn != null and (not is_instance_valid(s.horn) or s.horn.dead):
		s.horn = null
		if not s.horn_done:
			s.horn_done = true
			main.hud.toast("He never got to the horn.", "quest", 3.0)
	if s.men.is_empty() and s.get("cleared", 0) == 0:
		s["cleared"] = 1
		if s.get("rising", false):
			_haul.call_deferred(n)
		else:
			main.hud.show_message("That flag, quick! There's a boat coming." if s.get("coming", false) else "That's all of them. Now, that flag.", 3.0)
	elif not s.men.is_empty():
		s["cleared"] = 0


func by_the_post(at: Vector3) -> bool:
	## Where the ferry stops, where you'd have tied up, and the table: you can't be bitten while you're being served.
	for n in sites:
		var s: Dictionary = sites[n]
		if s.has("stop") and (Vector2(at.x - s.stop.x, at.z - s.stop.z).length() < 11.0 or Vector2(at.x - berth(n).x, at.z - berth(n).z).length() < 13.0 or s.has("pole") and Vector2(at.x - s.pole.x, at.z - s.pole.z).length() < 9.0):
			return true
	return false


func _landing_fee(n: String) -> void:
	fee_day[n] = main.day_count
	var fee: int = mini(1 + danger(n), main.glass)
	paid += fee
	main.glass -= fee
	var say: String = ["Landing fee: %d doubloons. They give you a receipt.", "That's %d doubloons for the use of the beach.", "%d doubloons. It's a \"foot tax\". You used both.", "They've charged you %d doubloons for the view."][(main.day_count + n.length()) % 4] % fee if fee > 0 else "You haven't any money, so they've written you down."
	main.hud.toast(say, "coin", 6.0)
	if main.might.told("fee"):
		main.hud.toast("Keep the receipts.", "quest", 6.0)
	elif danger(n) >= 1 and n != "Home Isle" and main.might.told("post"):
		main.hud.toast("For that, nothing's allowed to bite you by the landing post, or at the table. They've had a word.", "quest", 8.0)


func _morning() -> void:
	if count() <= 0:
		return
	var coin := int(6 * count() * (1.5 if main.managers.has("twins") else 1.0))
	main.glass += coin
	var also: Array = []
	if ours("Wreckers' Reach") and main.planks < main.plank_cap():
		main.planks = mini(main.planks + 4, main.plank_cap())
		also.append("4 planks")
	if ours("Emberwick Isle") and main.fire_shot < main.AMMO_CAP:
		main.fire_shot = mini(main.fire_shot + 4, main.AMMO_CAP)
		also.append("4 fire shot")
	if ours("Stone Isle") and main.has_bombs and main.bombs < main.bomb_cap():
		main.bombs = main.bomb_cap()
		also.append("a full satchel")
	main.hud.toast("The isles have sent their share: %d doubloons%s." % [coin, "" if also.is_empty() else ", " + " and ".join(also)], "coin", 7.0)


func _post() -> void:
	if letter_due < 0 or since < 7.0 or main.hud.boss_name != "" or main.sea_fight() or not (main.player.in_boat or main.player.is_on_floor()) or main.in_cave:
		return
	var l := letter_due
	letter_due = -1
	letters.append(l)
	main.play_sfx("squawk")
	main.open_dialog("", LETTERS[l], [], func(_c):
		if l == ENOUGH:
			main.hud.show_card("The Admiral's Waiting", "Every isle you win from here on is one more ship on your side.", "Call the fleet out from any table of yours, or ask Captain Brine")
		main.save_game())


# ---------------------------------------------------------------- their supper

func _supper(delta: float) -> void:
	if not supper.is_empty() and is_instance_valid(supper.get("ship")):
		return
	if supper.is_empty():
		supper_t -= delta
		if supper_t > 0.0:
			return
		supper_t = 18.0
		var to := _hungriest()
		if to != "":
			supper = {"to": to, "t": 0.0, "ship": null}
		return
	supper.t = float(supper.t) + delta
	var at := supper_at()
	var b: Vector3 = main.boat.global_position
	if main.player.in_boat and Vector2(at.x - b.x, at.z - b.z).length() < 100.0 and main.hud.boss_name == "" and get_tree().get_nodes_in_group("sloops").is_empty() and not _too_near(at, supper.to):
		_sail_supper(at)
	elif float(supper.t) >= SUPPER:
		supper = {}


func _too_near(at: Vector3, n: String) -> bool:
	var isl: Dictionary = _isle(n)
	return Vector2(at.x - isl.pos.x, at.z - isl.pos.z).length() < Land.reach(isl, at) + 30.0


func landfall(n: String) -> float:
	## How close is close enough to throw the biscuits.
	return Land.reach(_isle(n), supper_at() if not supper.is_empty() else _isle(n).pos + Vector3.RIGHT) + 16.0


func _hungriest() -> String:
	## Whichever lease you've been reading; otherwise one that isn't far from you.
	if watching != "" and not ours(watching):
		return watching
	var p: Vector3 = main.boat.global_position
	var list: Array = held().filter(func(n): return sites.has(n) and (n != "Home Isle"))
	list.sort_custom(func(a, b): return _isle(a).pos.distance_to(p) < _isle(b).pos.distance_to(p))
	return list[randi() % mini(3, list.size())] if not list.is_empty() else ""


func supper_at() -> Vector3:
	if is_instance_valid(supper.get("ship")):
		return supper.ship.global_position
	return _on_the_way(supper.to, float(supper.t) / SUPPER)


func _on_the_way(n: String, k: float) -> Vector3:
	## Straight there from the depot, except where that would be across somebody's garden.
	var to: Vector3 = _isle(n).pos
	return Land.afloat(DEPOT + (to - DEPOT) * clampf(k, 0.0, 0.94), 12.0) * Vector3(1, 0, 1)


func _sail_supper(at: Vector3) -> void:
	var s := SupplyScript.new()
	s.main = main
	s.lease = self
	s.bound = supper.to
	s.to = _isle(supper.to).pos
	s.position = at
	main.add_child(s)
	supper.ship = s
	var with := clampi(danger(supper.to) / 2, 0, 2)
	for k in with:
		var e := SloopScript.new()
		e.main = main
		e.tide_ship = true
		e.position = at + Vector3(12.0 * (1 if k == 0 else -1), 0, 8.0)
		main.add_child(e)
	main.hud.show_message("Supper for %s! Sink it, and somebody goes hungry." % supper.to, 3.5)


func supper_sunk(n: String) -> void:
	supper = {}
	supper_t = 30.0
	if ours(n):
		return
	starved[n] = int(starved.get(n, 0)) + 1
	main.renown.count("suppers")
	if int(starved[n]) >= ships(n):
		get_tree().create_timer(3.0).timeout.connect(func(): win(n, "starved"))
	else:
		main.hud.toast("%s goes without its supper.  (%d of %d)" % [n, starved[n], ships(n)], "quest", 6.0)
	main.save_game()


func supper_in(n: String) -> void:
	supper = {}
	supper_t = 40.0
	main.hud.toast("Supper's arrived at %s. It smells of biscuit." % n, "c_foe", 4.0)


# ---------------------------------------------------------------- when they want one back

func _squads(delta: float) -> void:
	for q in squads.duplicate():
		_run_squad(q, delta)
	if abroad() < 2 or squads.size() >= (2 if count() >= 7 else 1):
		return
	if main.works.law() == "quiet" or main.works.on():
		return
	timer -= delta * (1.0 if main.player.in_boat else 0.45) * (0.5 if ours("Redsail Fort") else 1.0)
	if timer > 0.0:
		return
	timer = randf_range(190.0, 260.0)
	send_squad()
	if count() >= 7 and randf() < 0.4:
		get_tree().create_timer(9.0).timeout.connect(func():
			if not beaten and squads.size() == 1:
				send_squad())


func send_squad(to := "") -> void:
	var busy: Array = squads.map(func(q): return q.to)
	var picks: Array = mine.keys().filter(func(n): return sites.has(n) and not busy.has(n) and (n != "Home Isle" or count() >= 6))
	if to != "":
		picks = [to]
	if picks.is_empty():
		return
	picks.sort_custom(func(a, b): return strength(a) < strength(b))
	var n: String = picks[0] if randf() < 0.5 else picks[randi() % picks.size()]
	squads.append({"to": n, "t": 0.0 if ours("Gull Rock") else 45.0, "ships": []})
	main.play_sfx("squawk")
	var fixed := strength(n) >= threat()
	main.hud.show_message("Red pennant to the south-east: they're coming for %s.\n%s" % [n, "It ought to hold by itself. You could make sure." if fixed else "It won't hold by itself. Cut them off, or be there."], 6.0)


func squad_at(q: Dictionary) -> Vector3:
	return _on_the_way(q.to, float(q.t) / CROSSING)


func _run_squad(q: Dictionary, delta: float) -> void:
	if q.has("landed"):
		_run_landing(q)
		return
	if q.ships.is_empty():
		q.t = float(q.t) + delta
		var at := squad_at(q)
		var b: Vector3 = main.boat.global_position
		if main.player.in_boat and Vector2(at.x - b.x, at.z - b.z).length() < 95.0 and main.hud.boss_name == "" and get_tree().get_nodes_in_group("sloops").is_empty():
			_deploy(q, at)
		elif float(q.t) >= CROSSING:
			_arrive(q)
		return
	var live := 0
	for s in q.ships:
		var ship: Variant = s.node
		if not is_instance_valid(ship):
			s.fate = s.get("fate", "fled")
		elif ship.dead or ("phase" in ship and ship.phase == "done"):
			s.fate = "beaten"
		if not s.has("fate"):
			live += 1
	if live > 0:
		return
	var won: int = q.ships.filter(func(s): return s.fate == "beaten").size()
	if won >= int(ceil(q.ships.size() * 0.5)):
		squads.erase(q)
		seen_off(q.to, "%s never knew." % q.to)
	else:
		q.ships = []
		q.t = minf(float(q.t) + 20.0, CROSSING)


func _deploy(q: Dictionary, at: Vector3) -> void:
	main.hud.show_message("There they are, bound for %s." % q.to, 3.5)
	main.play_sfx("roar")
	var list: Array = []
	var cut := PrizeScript.new()
	cut.main = main
	cut.tide_ship = true
	cut.position = at
	main.add_child(cut)
	list.append({"node": cut})
	for k in clampi(threat() - 1, 1, 3):
		var s := SloopScript.new()
		s.main = main
		s.tide_ship = true
		s.position = at + Vector3(14.0 * (1 if k % 2 == 0 else -1), 0, 10.0 + 6.0 * (k / 2))
		main.add_child(s)
		list.append({"node": s})
	q.ships = list


func seen_off(n: String, line: String) -> void:
	main.glass += 60
	main.play_sfx("win")
	main.renown.count("seen_off")
	main.hud.show_message("They've turned back. %s\n+60 doubloons" % line, 4.5)
	main.save_game()


func _arrive(q: Dictionary) -> void:
	var n: String = q.to
	if not ours(n) or not sites.has(n):
		squads.erase(q)
		return
	var s: Dictionary = sites[n]
	var p: Vector3 = main.player.global_position
	if not main.player.in_boat and Vector2(p.x - s.at.x, p.z - s.at.z).length() < NEAR and absf(p.y - s.at.y) < 40.0:
		_come_ashore(q, s)
		return
	squads.erase(q)
	if strength(n) >= threat():
		main.hud.toast("%s saw them off by itself. %s" % [n, ["It's being insufferable about it.", "Somebody threw a chair.", "They say it was nothing. They keep saying it."][randi() % 3]], "quest", 8.0)
		main.renown.count("seen_off")
	else:
		lose(n)


func _come_ashore(q: Dictionary, s: Dictionary) -> void:
	## You're in. Good. So are they.
	q["landed"] = []
	main.play_sfx("horn")
	main.hud.show_boss_card("They're Here", "They want %s back." % q.to, "Danger %d" % danger(q.to))
	var posts := _posts(s)
	var men := 3 + threat() - mini(int(guns.get(q.to, 0)), 2)
	for i in men:
		var e: Node3D = PirateScript.new() if i % 3 != 2 else MusketeerScript.new()
		e.main = main
		e.home = s.at
		e.home_radius = 17.0
		e.position = posts[(5 + i) % posts.size()] + Vector3.UP * 0.6
		e.set_meta("danger", danger(q.to))
		e.set_meta("lands", q.to)
		e.add_to_group("boarders")
		main.add_child(e)
		q.landed.append(e)
		main.spawn_burst(e.position, Color(0.9, 0.96, 1.0), 14, 0.2)


func _run_landing(q: Dictionary) -> void:
	var s: Dictionary = sites[q.to]
	for e in q.landed:
		if is_instance_valid(e) and not e.dead and e.global_position.y < -0.6:
			main.hitmarks.shout("AND STAY OUT", e.global_position + Vector3.UP * 3.0)
			main.renown.count("overboard")
			e._die(false)
	q.landed = q.landed.filter(func(e): return is_instance_valid(e) and not e.dead)
	var p: Vector3 = main.player.global_position
	var left: bool = Vector2(p.x - s.at.x, p.z - s.at.z).length() > FAR or main.player.health <= 0
	if q.landed.is_empty():
		squads.erase(q)
		seen_off(q.to, "%s is still yours." % q.to)
	elif left:
		for e in q.landed:
			e.dead = true
			e.queue_free()
		squads.erase(q)
		lose(q.to)


func _guns(delta: float) -> void:
	## Yours, on the shore. They're not particular, as long as it's red.
	var foes: Array = get_tree().get_nodes_in_group("sloops")
	if foes.is_empty():
		return
	for n in guns:
		if int(guns[n]) <= 0 or not ours(n) or not sites.has(n):
			continue
		for i in mini(int(guns[n]), sites[n].guns.size()):
			var g: Dictionary = sites[n].guns[i]
			g.wait = float(g.wait) - delta
			if g.wait > 0.0:
				continue
			var from: Vector3 = g.node.global_position + Vector3.UP * 1.2
			for f in foes:
				if is_instance_valid(f) and not f.dead and from.distance_to(f.global_position) < 62.0:
					g.wait = randf_range(3.6, 5.0)
					_shoot(from, f, g)
					break


func _shoot(from: Vector3, f: Node3D, g: Dictionary) -> void:
	var d: Vector3 = f.global_position - from
	g.node.rotation.y = atan2(-d.x, -d.z) - (g.node.get_parent() as Node3D).global_rotation.y
	main.play_sfx("boom")
	FX.muzzle(main, from + d.normalized() * 1.6, (d.normalized() + Vector3.UP * 0.2).normalized(), Color(1.0, 0.68, 0.28), 1.4, 9)
	get_tree().create_timer(clampf(d.length() / 34.0, 0.4, 1.8)).timeout.connect(func():
		if is_instance_valid(f) and not f.dead:
			main.spawn_burst(f.global_position + Vector3.UP, Color(0.95, 0.75, 0.5), 14, 0.2)
			f.hit(d.normalized(), 3))


# ---------------------------------------------------------------- where to next

func berth(n: String) -> Vector3:
	## Where a boat lies when it calls there: the nearest water with a bit of depth to it.
	var s: Dictionary = sites[n]
	if s.has("berth"):
		return s.berth
	var isl := _isle(n)
	var at: Vector3 = s.get("stop", s.at)
	var best := at
	var near := 999.0
	for a in 64:
		var d := Vector3(cos(a * TAU / 64.0), 0, sin(a * TAU / 64.0))
		for k in 60:
			if k >= near:
				break
			if Land.ground(isl, at + d * k) < -1.2 and Land.ground(isl, at + d * (k + 5.0)) < -1.2:
				near = k
				best = at + d * (k + 4.0)
				break
	if n == "Home Isle":
		best = main.BOAT_DOCK
	s["berth"] = Vector3(best.x, 0, best.z)
	return s.berth


func trouble_here() -> bool:
	for n in sites:
		if sites[n].get("state", "calm") != "calm" and main.player.global_position.distance_to(sites[n].at) < 45.0:
			return true
	return false


func _isle(n: String) -> Dictionary:
	for isl in main.islands:
		if isl.name == n:
			return isl
	return {}


func here() -> String:
	## The isle there's trouble on, if you're in the middle of it.
	for n in sites:
		if sites[n].up and sites[n].state == "fight" and not ours(n):
			return n
	return ""


func objective() -> String:
	if beaten:
		return "The isles are their own again. Go and see how they're getting on"
	var n := here()
	if n != "":
		var left := _standing(sites[n])
		return "Knock down the garrison  (%d left)" % left if left > 0 else "Take their flag down" + ("  (before that boat lands)" if sites[n].get("coming", false) else "")
	for q in squads:
		if q.has("landed"):
			return "Throw them off %s  (%d left)" % [q.to, q.landed.size()]
	if not squads.is_empty():
		var q: Dictionary = squads[0]
		var left := int(maxf(CROSSING - float(q.t), 0.0))
		return ("They're coming for %s   %d:%02d" % [q.to, left / 60, left % 60] if q.ships.is_empty() else "Break the squadron!") + ("      and for %s" % squads[1].to if squads.size() > 1 else "")
	if is_instance_valid(supper.get("ship")):
		return "Sink %s's supper  (%d of %d gone)" % [supper.to, int(starved.get(supper.to, 0)), ships(supper.to)]
	if watching != "":
		return "Get %s back" % watching + ("  (they're ready, ring the bell)" if with_you(watching) >= Leases.NEED else "")
	if count() >= ENOUGH and main.might.ready_for() >= READY:
		return "The Admiral's waiting. Call the fleet out when you're ready  (%d of %d isles)" % [count(), Leases.ISLES.size()]
	var up := tougher()
	if not up.is_empty():
		return up.say
	# So many metres to WHERE, is what you want to know.
	var next := next_isle()
	return "Get the isles back%s  (%d of %d)" % ["" if next == "" else ": %s next" % next, count(), Leases.ISLES.size()]


func tougher() -> Dictionary:
	## The easiest one left's still more than you're fitted out for. Here's what'd help. (The first few let you off.)
	var n := next_isle() if watching == "" and count() > 0 and not (count() >= ENOUGH and main.might.ready_for() >= READY) else ""
	return {} if n == "" or danger(n) < 3 or danger(n) <= main.might.ready_for() else main.might.next_rung()


var aim := ""         # the one it said last


func next_isle() -> String:
	## The easiest one still flying the wrong flag; of those, the nearest. Having said one, it sticks to it,
	## unless you've gone and got off at another that's no harder.
	var p: Vector3 = main.player.global_position
	var easy := 99
	for n in held():
		if sites.has(n):
			easy = mini(easy, danger(n))
	var best := ""
	var low := 1e9
	for n in held():
		if not sites.has(n) or danger(n) > easy:
			continue
		var far: float = _isle(n).pos.distance_to(p)
		if n == "Clinker's Rock" and main.might.grade("blade") == 0:
			far = -1.0          # that's where the smith is
		if far < low:
			low = far
			best = n
	if aim != "" and aim != best and low > 55.0 and not ours(aim) and sites.has(aim) and danger(aim) <= easy:
		return aim
	aim = best
	return best


func target() -> Array:
	if beaten:
		return []
	var n := here()
	if n != "":
		return [sites[n].pole, "their flag", false]
	if not squads.is_empty() and not squads[0].has("landed"):
		return [squad_at(squads[0]) if squads[0].ships.is_empty() else squads[0].ships[0].node.global_position if is_instance_valid(squads[0].ships[0].node) else _isle(squads[0].to).pos, "the squadron", false]
	if is_instance_valid(supper.get("ship")):
		return [supper.ship.global_position, "their supper", false]
	var up := tougher()
	if not up.is_empty():
		return [up.at, up.to, false]
	n = watching if watching != "" else next_isle() if count() < ENOUGH or main.might.ready_for() < READY else ""
	return [sites[n].at if sites.has(n) else _isle(n).pos, n, false] if n != "" else []


# ---------------------------------------------------------------- on the chart

func draw_on_chart(l: Control, to_map: Callable, font: Font) -> void:
	var red := Color(0.72, 0.10, 0.12)
	for n in sites:
		if main.visited.has(n):
			_pennant(l, to_map.call(sites[n].at) + Vector2(0, -7), Color(0.16, 0.44, 0.52) if ours(n) else red, 1.15)
	for q in squads:
		if q.ships.is_empty() and not q.has("landed"):
			_route(l, to_map.call(squad_at(q)), to_map.call(_isle(q.to).pos), red)
			_pennant(l, to_map.call(squad_at(q)), red, 1.5)
			l.draw_string(font, to_map.call(squad_at(q)) + Vector2(-60, 24), "Squadron", HORIZONTAL_ALIGNMENT_CENTER, 120, 14, red)
	if not supper.is_empty() and met:
		var c: Vector2 = to_map.call(supper_at())
		_route(l, c, to_map.call(_isle(supper.to).pos), Color(0.45, 0.30, 0.14))
		l.draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 1), c + Vector2(8, 1), c + Vector2(5, 6), c + Vector2(-5, 6)]), Color(0.45, 0.30, 0.14))
		l.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(6, -1), c + Vector2(0, -1)]), red)
		l.draw_string(font, c + Vector2(-60, 20), "Supper for %s" % supper.to, HORIZONTAL_ALIGNMENT_CENTER, 120, 12, Color(0.35, 0.22, 0.10))


func _route(l: Control, a: Vector2, b: Vector2, col: Color) -> void:
	var n := int(a.distance_to(b) / 9.0)
	for i in range(1, n):
		if i % 2 == 0:
			l.draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), Color(col, 0.7), 2.2)


func _pennant(l: Control, c: Vector2, col: Color, k: float) -> void:
	l.draw_line(c + Vector2(0, 7) * k, c + Vector2(0, -11) * k, Color(0.2, 0.12, 0.08), 1.7 * k)
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -11) * k, c + Vector2(13, -7) * k, c + Vector2(0, -3) * k]), col)


# ---------------------------------------------------------------- keeping it

func pack() -> Dictionary:
	return {"mine": mine, "starved": starved, "tier": tier, "guns": guns, "rung": rung, "paid": paid, "letters": letters, "watching": watching, "aim": aim, "beaten": beaten, "lost": lost_ever, "met": met, "fee_day": fee_day, "line": line, "goodwill": goodwill}


func unpack(d: Dictionary) -> void:
	for k in ["mine", "starved", "tier", "guns", "rung", "fee_day"]:
		var q: Variant = d.get(k, {})
		var out := {}
		if typeof(q) == TYPE_DICTIONARY:
			for n in q:
				if Leases.ISLES.has(str(n)):
					out[str(n)] = str(q[n]) if k == "mine" else int(q[n])
		set(k, out)
	paid = int(d.get("paid", 0))
	line = int(d.get("line", 0))
	goodwill = int(d.get("goodwill", 0))
	letters = Array(d.get("letters", [])).map(func(v): return int(v))
	watching = str(d.get("watching", ""))
	aim = str(d.get("aim", ""))
	if not Leases.ISLES.has(aim):
		aim = ""
	if not Leases.ISLES.has(watching) or mine.has(watching):
		watching = ""
	beaten = bool(d.get("beaten", false))
	lost_ever = int(d.get("lost", 0))
	met = bool(d.get("met", false))
