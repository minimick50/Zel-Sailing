extends Node3D
## Redsail camps, out on the ends of things. There's somebody on the crates with a horn, somebody
## with a name in the tent, and a fire. Get rid of them and it's your fire: you can cook at it and
## sleep by it. Leave it a few mornings and they'll want it back, and they'll have thought about it.

const Toon = preload("res://scripts/toon.gd")
const BoatScript = preload("res://scripts/boat.gd")
const Land = preload("res://scripts/land.gd")
const PirateScript = preload("res://scripts/pirate.gd")
const LookoutScript = preload("res://scripts/lookout.gd")
const MusketeerScript = preload("res://scripts/musketeer.gd")
const TraitsScript = preload("res://scripts/traits.gd")
const GuardScript = preload("res://scripts/guard.gd")

# id (and isle), where, which way it faces, danger, what it's called, who runs it, his trick, how many blades, guns and monkeys
const LIST := [
	{"id": "stone", "at": Vector2(-10.5, 10.5), "yaw": 240.0, "danger": 2, "name": "The Quarry", "who": "Lance Corporal Peck", "trait": "swift", "crew": [2, 0, 0], "say": "He's asked for a transfer. Four times."},
	{"id": "gull", "at": Vector2(31.5, 4.5), "yaw": 210.0, "danger": 3, "name": "Egg Watch", "who": "Corporal Yolk", "trait": "volatile", "crew": [2, 0, 1], "say": "He's been guarding the eggs. The gulls have been guarding him."},
	{"id": "hookspire", "at": Vector2(9.0, -15.5), "yaw": 180.0, "danger": 3, "name": "The Drop", "who": "Bosun Tangle", "trait": "iron", "crew": [2, 1, 0], "say": "Afraid of heights. Nobody asked."},
	{"id": "ember", "at": Vector2(-17.5, 13.5), "yaw": 315.0, "danger": 4, "name": "Warm Beds", "who": "Sergeant Scorch", "trait": "burning", "crew": [3, 1, 0], "say": "Sleeps in his boots. Sleeps in everybody's boots."},
	{"id": "fort", "at": Vector2(22.5, -15.5), "yaw": 45.0, "danger": 4, "name": "The Overflow", "who": "Quartermaster's Mate Blott", "trait": "warded", "crew": [2, 2, 1], "say": "The fort was full. He's not over it."},
	{"id": "lenswick", "at": Vector2(18.0, 41.0), "yaw": 0.0, "danger": 5, "name": "Lights Out", "who": "Sergeant Squint", "trait": "storm", "crew": [3, 2, 0], "say": "He thought it was a lighthouse. He's been waiting for a ship."},
	{"id": "reach", "at": Vector2(-18.0, -6.0), "yaw": 240.0, "danger": 5, "name": "Finders Keepers", "who": "Ragpicker Moll", "trait": "leech", "crew": [3, 1, 2], "say": "It was hers before it was sunk, she says. All of it."},
	{"id": "mainland", "at": Vector2(-77.5, 58.9), "yaw": 210.0, "danger": 5, "name": "The Toll", "who": "Colour Sergeant Pike", "trait": "giant", "crew": [4, 1, 0], "say": "There's one road out to that tower, and he's sitting on it."},
	{"id": "rimehold", "at": Vector2(20.0, -3.0), "yaw": 90.0, "danger": 6, "name": "Cold Storage", "who": "Major Frostbite", "trait": "frost", "crew": [4, 2, 0], "say": "It's not his real name. It's not even his real nose."},
]
const NEAR := 62.0
const FAR := 105.0
const CAN_RETURN := 3          # yours, before they start wanting them back

var main: Node
var mine := {}                 # id: true
var tier := {}                 # id: times it's been taken back, which is how much worse it's got
var taken := 0                 # camps cleared, counting the ones you've done twice
var day_seen := -1
var sites := {}                # id: {camp, isl, at, foes, up, flags, chest, called, crates}
var t := 0.0


func build() -> void:
	var dice: int = main.rng.state
	for c in LIST:
		for isl in main.islands:
			if isl.get("land", {}).get("key", "") == c.id:
				_pitch(c, isl)
	main.rng.state = dice
	day_seen = main.day_count


static func info(id: String) -> Dictionary:
	for c in LIST:
		if c.id == id:
			return c
	return {}


func danger(c: Dictionary) -> int:
	return int(c.danger) + int(tier.get(c.id, 0))


func pays(c: Dictionary) -> Dictionary:
	var d := danger(c)
	return {"coin": 30 + 22 * d, "iron": 1 + d / 2}


func _on(isl: Dictionary, at: Vector2, up := 0.0) -> Vector3:
	return isl.pos + Vector3(at.x, maxf(Land.y_at(isl.land, at.x, at.y), 1.0) + up, at.y)


# ---------------------------------------------------------------- what's there

func _pitch(c: Dictionary, isl: Dictionary) -> void:
	var b: StaticBody3D = isl.body
	var turn := deg_to_rad(float(c.yaw))
	var put := func(x: float, z: float) -> Vector2: return c.at + Vector2(x, z).rotated(-turn)
	var mid := _on(isl, c.at)
	var s := {"camp": c, "isl": isl, "at": mid, "foes": [], "up": false, "called": false, "flags": []}
	sites[c.id] = s
	var red := Color(0.72, 0.18, 0.16)
	var cream := Color(0.92, 0.84, 0.66)
	for q in [["bell", -3.0, -2.6, 25.0, cream, red], ["tent", 3.1, -2.7, -30.0, red, cream]]:
		var at: Vector2 = put.call(q[1], q[2])
		var p: Vector3 = _on(isl, at) - isl.pos
		main._tent(b, q[0], p - Vector3(0, 0.05, 0), float(c.yaw) + q[3], q[4], q[5])
		main._collider(b, p + Vector3(0, 0.8, 0), main._cyl_shape(1.15, 1.6))
	# The fire. It's only yours to cook at once it's yours.
	var f: Vector2 = put.call(0.0, 0.4)
	var fire_at: Vector3 = _on(isl, f) - isl.pos
	main.dressing._fire(b, fire_at, func(): return mine.has(c.id))
	# Somewhere to stand and be bored.
	var wood := Color(0.56, 0.42, 0.27)
	var stack: Vector2 = put.call(4.4, 1.9)
	var foot: Vector3 = _on(isl, stack) - isl.pos
	for q in [[Vector3(0, 0.58, 0), 8.0, 1.05], [Vector3(-1.12, 0.55, 0.35), -12.0, 0.98], [Vector3(-0.05, 1.74, 0.02), 24.0, 1.0]]:
		Toon.add(b, Toon.model("crate_frame"), wood, foot + q[0], Vector3(0, q[1] + float(c.yaw), 0), Vector3.ONE * q[2])
		main._collider(b, foot + q[0], main._box_shape(Vector3.ONE * 1.16 * q[2]), Vector3(0, q[1] + float(c.yaw), 0))
	s["perch"] = isl.pos + foot + Vector3(-0.05, 2.36, 0.02)
	var keg: Vector3 = _on(isl, put.call(-4.2, 1.2)) - isl.pos
	Toon.add(b, Toon.model("barrel_body"), Color(0.55, 0.38, 0.24), keg, Vector3(0, 40, 0)).material_override = Toon.mat_surface(Color(0.55, 0.38, 0.24), 4)
	Toon.add(b, Toon.model("barrel_hoops"), Color(0.30, 0.30, 0.34), keg, Vector3(0, 40, 0))
	# Whose it is.
	var pole: Vector2 = put.call(0.2, -4.4)
	var n := Node3D.new()
	n.position = _on(isl, pole)
	add_child(n)
	var spar := MeshInstance3D.new()
	spar.mesh = Toon.model("camp_pole")
	spar.material_override = BoatScript.paint({}, false)
	spar.visibility_range_end = 260.0
	n.add_child(spar)
	s.flags.append(Toon.flag(n, Vector2(1.9, 1.15), Color(0.80, 0.16, 0.14), Vector3(0, 4.9, 0.06), 0.0, Color(0.95, 0.9, 0.78), 1, Color(0.12, 0.1, 0.12), 0.0, 0.25))
	s.flags.append(Toon.flag(n, Vector2(1.9, 1.15), Color(0.20, 0.44, 0.52), Vector3(0, 4.9, 0.06), 0.0, Color(0.97, 0.84, 0.46)))
	s["chest"] = main._chest(_on(isl, put.call(-0.4, -2.9)), "camp_" + c.id, "glass", 30 + 15 * int(c.danger), func(): return not mine.has(c.id))
	main.add_interactable(_on(isl, put.call(-2.4, -1.0), 0.4), 1.9, "E  Rest by the fire", _rest, func(): return mine.has(c.id) and not main.player.in_boat)
	_flags(s)


func _flags(s: Dictionary) -> void:
	var ours: bool = mine.has(s.camp.id)
	s.flags[0].visible = not ours
	s.flags[1].visible = ours


func _rest() -> void:
	main.open_dialog("", ["It's a good fire. Somebody else built it, which is the best kind."], ["Rest until nightfall", "Rest until morning", "Stay up"], func(c: int):
		if c == 2:
			return
		main.hud.flash(Color(0, 0, 0, 1), 1.6)
		main.sleep_until(0.845 if c == 0 else main.DAWN)
		main.player.health = main.player.max_health
		main.play_sfx("chime")
		main.hud.show_message("You wake rested as the stars come out." if c == 0 else "You wake rested as the sun comes up.", 3.0)
		main.save_game())


# ---------------------------------------------------------------- who's there

func _off(s: Dictionary, from: Vector3) -> float:
	## How far it is from there to the nearest of the table and the landing post. Those aren't this lot's department.
	var site: Dictionary = main.lease.sites.get(s.isl.name, {})
	var far := 99.0
	for k in ["pole", "stop"]:
		if site.has(k):
			far = minf(far, Vector2(site[k].x - from.x, site[k].z - from.z).length())
	return far


func _muster(s: Dictionary) -> void:
	var c: Dictionary = s.camp
	s.up = true
	s.called = false
	s.foes = []
	var up := LookoutScript.new()
	up.camp = self
	up.where = s
	up.eyes = clampf(_off(s, s.perch) * 0.65, 8.0, up.SEES)
	_enlist(s, up, s.perch, 9.0)
	var k := 0
	for kind in 3:
		for i in int(c.crew[kind]) + (int(tier.get(c.id, 0)) if kind == 0 else 0):
			var a := 1.1 + k * 2.4
			var e: Node3D = PirateScript.new() if kind == 0 else MusketeerScript.new() if kind == 1 else main.STRAY_SCRIPTS.monkey.new()
			var at: Vector2 = c.at + Vector2(cos(a), sin(a)) * (2.3 + 0.5 * (k % 2))
			_enlist(s, e, _on(s.isl, at, 0.9), 10.0)
			k += 1
	var boss := PirateScript.new()
	_enlist(s, boss, _on(s.isl, c.at + Vector2(0.0, 1.0), 0.9), 11.0)
	s["boss"] = boss
	boss.health = 9 + 4 * danger(c)
	boss.set_meta("looked", true)
	boss.set_meta("hunt", "camp")
	boss.scale = Vector3.ONE * 1.18
	boss.ready.connect(func():
		TraitsScript.put(main, boss, [c.trait])
		GuardScript.put(main, boss, c.who, 6.0 + danger(c) * 0.5, 3.6))


func _enlist(s: Dictionary, e: Node3D, at: Vector3, room: float) -> void:
	e.main = main
	e.home = s.at
	e.home_radius = clampf(_off(s, s.at) - 4.0, 6.5, room)
	e.position = at
	e.set_meta("danger", danger(s.camp))
	main.add_child.call_deferred(e)
	s.foes.append(e)


func alarm(s: Dictionary) -> void:
	## Everybody who was asleep, isn't.
	if s.called:
		return
	s.called = true
	main.play_sfx("horn")
	main.shake_camera(0.15)
	main.hud.toast("The horn! There's more of them coming.", "c_foe", 4.0)
	var n := 2 + danger(s.camp) / 3
	get_tree().create_timer(2.2).timeout.connect(func():
		if not s.up:
			return
		for i in n:
			var a := i * TAU / n + 0.4
			var at: Vector2 = s.camp.at + Vector2(cos(a), sin(a)) * 6.5
			if Land.y_at(s.isl.land, at.x, at.y) < 0.8 or absf(Land.y_at(s.isl.land, at.x, at.y) - (s.at.y - s.isl.pos.y)) > 3.0:
				at = s.camp.at + Vector2(cos(a), sin(a)) * 2.6
			var e: Node3D = PirateScript.new() if i % 3 != 2 else MusketeerScript.new()
			_enlist(s, e, _on(s.isl, at, 0.9), 12.0)
			main.spawn_burst(_on(s.isl, at, 0.9), Color(0.86, 0.80, 0.66), 14, 0.2))


func _stand_down(s: Dictionary) -> void:
	for e in s.foes:
		if is_instance_valid(e) and not e.dead:
			e.dead = true
			e.queue_free()
	s.foes = []
	s.up = false


func _won(s: Dictionary) -> void:
	var c: Dictionary = s.camp
	var q := pays(c)
	mine[c.id] = true
	taken += 1
	s.up = false
	s.foes = []
	_flags(s)
	main.glass += q.coin
	main.might.earn(q.iron, c.name)
	main.play_sfx("win")
	main.spawn_burst(s.at + Vector3.UP * 3.0, Color(0.40, 0.80, 0.90), 30, 0.25)
	main.hud.show_card("%s's Yours" % c.name, c.say, "+%d doubloons      Camps  %d of %d%s" % [q.coin, mine.size(), LIST.size(), "      Not a peep out of them" if not s.called else ""])
	if main.might.told("camp"):
		get_tree().create_timer(4.5).timeout.connect(func(): main.hud.toast("It's your fire now. You can cook at it, and rest by it.", "quest", 6.0))
	main.save_game()


# ---------------------------------------------------------------- all the time

func _process(delta: float) -> void:
	t += delta
	if fmod(t, 0.25) > delta or main.state == "title":
		return
	var p: Vector3 = main.player.global_position
	for id in sites:
		var s: Dictionary = sites[id]
		var d := Vector2(p.x - s.at.x, p.z - s.at.z).length()
		var away: bool = absf(p.y - s.at.y) > 60.0 or main.in_cave
		if s.up:
			if d > FAR or away or main.player.health <= 0:
				_stand_down(s)
				continue
			var left: Array = s.foes.filter(func(e): return is_instance_valid(e) and not e.dead)
			for e in left:
				# Over the edge, or in the sea. Either way, he's not coming back up.
				if e.global_position.y < -0.6 or e.global_position.y < s.at.y - 4.6:
					main.hitmarks.shout("AND STAY DOWN", s.at + Vector3.UP * 3.0)
					e._die(false)
			if left.is_empty() and main.state == "play":
				_won(s)
			else:
				s.foes = left
		elif d < NEAR and not away and not mine.has(id) and main.state == "play" and main.player.health > 0 and not main.mainland.rent.on:
			_muster(s)
	if day_seen != main.day_count:
		day_seen = main.day_count
		_morning()


func _morning() -> void:
	## They've been talking about it.
	if mine.size() < CAN_RETURN or randf() > 0.45:
		return
	var p: Vector3 = main.player.global_position
	var back: Array = mine.keys().filter(func(id): return sites.has(id) and Vector2(p.x - sites[id].at.x, p.z - sites[id].at.z).length() > 130.0)
	if back.is_empty():
		return
	take_back(back[randi() % back.size()])


func take_back(id: String) -> void:
	mine.erase(id)
	tier[id] = int(tier.get(id, 0)) + 1
	_flags(sites[id])
	main.hud.toast("Smoke over %s. The Redsails have taken %s back, and there's more of them this time." % [sites[id].isl.name, info(id).name], "c_foe", 8.0)
	main.save_game()


func pack() -> Dictionary:
	return {"mine": mine.keys(), "tier": tier, "taken": taken}


func unpack(d: Dictionary) -> void:
	mine = {}
	tier = {}
	for id in Array(d.get("mine", [])):
		if not info(str(id)).is_empty():
			mine[str(id)] = true
	var q: Variant = d.get("tier", {})
	if typeof(q) == TYPE_DICTIONARY:
		for id in q:
			if not info(str(id)).is_empty():
				tier[str(id)] = maxi(int(q[id]), 0)
	taken = maxi(int(d.get("taken", 0)), mine.size())
	for id in sites:
		_flags(sites[id])
