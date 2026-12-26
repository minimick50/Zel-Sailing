extends RefCounted
## The four houses in the new bits of the isles, for people who've only just finished building them:
## a roof that leaks in tune, a bath-house, a jigsaw, and a loft with five ropes in it.
## houses.gd asks these when it hasn't got one by that name itself.

const Toon = preload("res://scripts/toon.gd")
const Places = preload("res://scripts/places.gd")
const BoatScript = preload("res://scripts/boat.gd")

# whose, which isle, what sort of building, about where it is, where you'd knock, and what it says
const DOORS := [
	["winnie", "Home Isle", "pl_croft", Vector2(15.8, 31.4), Vector3(0.55, 0.45, -3.75), "E  Knock at Winnie Thatch's"],
	["ragna", "Rimehold", "pl_hut", Vector2(-38.4, 15.6), Vector3(0, 0.45, -3.0), "E  Go into the bath-house"],
	["flo", "The Mainland", "pl_croft", Vector2(-42.6, 27.4), Vector3(0.55, 0.45, -3.75), "E  Knock at Auntie Flo's"],
	["joan", "Hookspire", "pl_shed", Vector2(-25.0, -28.0), Vector3(0, 0.45, -3.0), "E  Go up to the rigging loft"],
]
const DRIPS := 9
const LEAKS := [Vector3(-1.9, 0, 1.6), Vector3(0.2, 0, 1.9), Vector3(2.4, 0, 1.4), Vector3(-0.6, 0, 0.35), Vector3(1.1, 0, 0.1), Vector3(-2.5, 0, 0.2), Vector3(2.5, 0, -0.6)]
const TUNE := [0.75, 0.841, 0.944, 1.0, 1.122, 1.26, 1.335, 1.498, 1.0]
const BAND := Vector2(0.52, 0.82)     # warm enough to count, and not so warm you can't
const SOAK := 18.0
const PIECES := {
	"cushion": "Look under the cushion", "dresser": "Look in the dresser", "pot": "Look in the teapot", "clock": "Look behind the clock", "loaf": "Look in the bread"}

var h: RefCounted                     # houses.gd, which keeps the presents and what's been said
var r: Node3D
var main: Node


func hang_doors() -> void:
	if not main.places.done:
		await main.places.finished
	for q in DOORS:
		var best: Dictionary = {}
		var d := 14.0
		for b in main.places.built.get(q[1], []):
			if b.model == q[2] and b.off.distance_to(q[3]) < d:
				d = b.off.distance_to(q[3])
				best = b
		if best.is_empty():
			push_warning("nowhere for %s to live" % q[0])
			continue
		var turn := Basis(Vector3.UP, best.yaw)
		var step: Vector3 = best.at + turn * (q[4] as Vector3) * best.s
		var hit := r.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(step + Vector3.UP * 1.6, step + Vector3.DOWN * 2.5, 1))
		if not hit.is_empty():
			step.y = hit.position.y + 0.45
		# Whoever used to say "not today" through the door has moved out.
		for it in main.interactables.duplicate():
			if it.prompt == "E  Knock" and it.pos.distance_to(step) < 2.2:
				main.interactables.erase(it)
		r.door(q[0], step, turn * Vector3(0, 0, -1), q[5], 1.8)


func spec(id: String) -> Dictionary:
	match id:
		"winnie": return {"title": "Winnie Thatch's", "line": "The roof's all her own work. So's the puddle.", "w": 7.0, "d": 6.0, "h": 2.9, "wall": ["plaster", Color(0.86, 0.80, 0.66)], "wainscot": Color(0.44, 0.40, 0.52), "floor": ["boards", Color(0.58, 0.44, 0.30)], "windows": [[0, 1.9, 1.5], [1, 0.6, 1.5], [3, 1.2, 1.5]], "curtains": Color(0.50, 0.38, 0.56), "door_at": -1.0, "start": Vector3(1.0, 0.1, 1.8)}
		"ragna": return {"title": "The Bath-House", "line": "Take your boots off. Take most of it off.", "w": 6.6, "d": 5.8, "h": 2.9, "wall": ["log", Color(0.50, 0.36, 0.24)], "floor": ["boards", Color(0.46, 0.34, 0.24)], "windows": [[1, 0.8, 1.7]], "outlook": 1, "frame": Color(0.32, 0.22, 0.16), "beam": Color(0.28, 0.19, 0.14), "ceiling": ["upright", Color(0.42, 0.30, 0.22)], "air": Color(1.0, 0.76, 0.54), "dim": 0.85, "start": Vector3(0, 0.1, 1.9)}
		"flo": return {"title": "Auntie Flo's", "line": "Sit down. Not there, that's the sky.", "w": 7.0, "d": 6.0, "h": 2.7, "wall": ["plaster", Color(0.62, 0.72, 0.74)], "floor": ["flag", Color(0.54, 0.50, 0.46)], "windows": [[0, 2.0, 1.5], [1, -0.2, 1.5]], "curtains": Color(0.70, 0.30, 0.30), "door_at": -1.0, "start": Vector3(1.0, 0.1, 1.8)}
		"joan": return {"title": "The Rigging Loft", "line": "Don't pull anything.", "w": 7.6, "d": 6.0, "h": 3.6, "wall": ["upright", Color(0.46, 0.40, 0.32)], "floor": ["boards", Color(0.62, 0.48, 0.33)], "windows": [[1, 0.0, 1.8], [3, 0.0, 1.8]], "frame": Color(0.20, 0.42, 0.46), "trim": Color(0.20, 0.42, 0.46), "beam": Color(0.34, 0.24, 0.17), "beams": 1.3, "start": Vector3(0, 0.1, 1.9)}
	return {}


func build(id: String) -> void:
	call("_" + id)


func live(id: String, lp: Vector3, delta: float) -> void:
	if has_method("_live_" + id):
		call("_live_" + id, lp, delta)


func _said(who: String, what: String, secs := 2.8) -> void:
	main.hud.show_message("\"%s\"" % what, secs)
	main.sounds.speak(who, what)


# ---------------------------------------------------------------- Winnie Thatch's

func _winnie() -> void:
	r.hearth(2, -1.0)
	r.stand("rm_armchair", Vector3(-2.3, 0, -1.5), PI * 1.42, Vector3(0.8, 0.9, 0.7), 1.0, {2: Color(0.50, 0.38, 0.56), 3: Color(0.84, 0.70, 0.36)})
	r.put("rm_rug2", Vector3(-0.9, 0, -0.9), 0.0, 0.8, {2: Color(0.44, 0.34, 0.50), 3: Color(0.86, 0.74, 0.46)})
	r.against(1, "rm_bunk", -1.9, Vector3(1.0, 1.6, 2.0), {2: Color(0.24, 0.46, 0.50)})
	r.against(2, "rm_dresser", 1.0, Vector3(1.46, 1.0, 0.55), {8: Color(0.36, 0.48, 0.58)})
	r.stand("rm_table", Vector3(1.5, 0, 1.0), 0.0, Vector3(1.6, 0.9, 0.85))
	r.put("rm_loaf", Vector3(1.25, 0.87, 1.0), 0.5, 1.0)
	r.put("rm_buns", Vector3(1.85, 0.87, 1.05), 0.0, 0.9)
	r.stand("rm_stool", Vector3(0.75, 0, 0.55), 0.3, Vector3(0.4, 0.5, 0.4))
	r.put("rm_basket", Vector3(-2.9, 0, 0.9), 0.4)
	h.isle("pl_haystack", Vector3(-2.75, 0, 2.2), 0.4, 0.42, {13: Color(0.90, 0.78, 0.46), 7: Color(0.84, 0.70, 0.40)})
	r.hang(3, "rm_pegs", -0.9, 1.75)
	r.hang(2, "rm_pans", 2.5, 1.9)
	r.put("rm_boots", Vector3(-1.9, 0, 2.75), 0.3)
	r.candle(Vector3(2.0, 0.87, 0.75))
	r.lantern(Vector3(0.6, 2.2, 0.2), 0.5)
	r.motes(Vector3(6.0, 2.2, 5.0))
	r.person({"person": "pell", "name": "Winnie Thatch", "at": Vector3(-0.9, 0, 0.9), "yaw": PI - 0.5, "act": "idle", "near": 1.7, "size": 0.95, "look": {0: Color(0.90, 0.68, 0.55), 1: Color(0.62, 0.60, 0.58), 2: Color(0.40, 0.30, 0.46), 12: Color(0.84, 0.70, 0.36)}, "talk": _talk_winnie})
	r.look("bunk", Vector3(1.9, 0.8, -0.45), 1.0, "Look at Tib's bunk", ["There's a boat drawn on the wall over it. There's a captain on the boat. The captain's very small, and shouting.", "A stick, a better stick, a dead crab, and a list. \"THINGS I'M NOT ALOUD.\" It goes on to the back.", "He's practised his signature. It's just the word CAPTAIN."])
	r.look("ceiling", Vector3(-0.2, 0.8, -0.2), 0.7, "Look up", ["Thatch. It's lovely work. You can see the sky through it in several places.", "There's a bird living up there. It's got a better bit than she has."])
	r.look("socks", Vector3(-2.6, 0.8, 0.7), 0.9, "Look in the basket", ["Nineteen socks. No two of them have ever met.", "It's all left ones. Somewhere there's another basket."])
	r.look("bread", Vector3(1.6, 0.8, 1.6), 0.8, "Look at the bread", ["Still warm. There's a corner gone, about the size of a small captain.", "\"FOR THE ROUND,\" says a note. \"NOT FOR TIB,\" says the rest of it."])
	h.bits["drip"] = r.ask(LEAKS[0], 1.25, "E  Put a pan under it", _pan, func(): return h.bits.get("leaks", []).any(func(d): return d.on))


func _talk_winnie() -> void:
	if h.gifts.has("winnie"):
		main.open_dialog("Winnie Thatch", [["It's stopped, on that side. It's started on the other. I've told it, it can't have both.", "Tib's out. I don't ask where. I just listen for the splash.", "How did I get in before you? I live here, love. I've had the practice."][h._next("winnie", 3)]], ["Is it raining?", "Mind how you go"], func(c: int):
			if c == 0:
				_rain.call_deferred())
		return
	main.open_dialog("Winnie Thatch", ["Three generations of us have thatched. My gran did the lighthouse. It didn't need it, but she was on a run.",
		"I did this one myself, last month, and it's perfect. It only leaks when it rains.\nAnd it's going to rain in about a minute. I can feel it in my elbow. You wouldn't hold a pan, would you?"], ["Hand me the pans", "I've just had a wash"], func(c: int):
			if c == 0:
				_rain.call_deferred())


func _rain() -> void:
	## It comes through in a different place every time. It's got a sense of humour, that roof.
	h.bits["leaks"] = []
	h.bits["rain"] = {"n": 0, "next": 1.2, "got": 0, "lost": 0}
	r.busy = false
	main.hud.show_message("It's started. Get a pan under each drip before the floor goes.", 3.0)
	main.play_sfx("thunder")


func _live_winnie(lp: Vector3, delta: float) -> void:
	if not h.bits.has("rain") or main.state != "play":
		return
	var q: Dictionary = h.bits.rain
	q.next -= delta
	if q.n < DRIPS and q.next <= 0.0:
		var used: Array = h.bits.leaks.filter(func(d): return d.on).map(func(d): return d.k)
		var can: Array = range(LEAKS.size()).filter(func(k): return not used.has(k) and h.bits.leaks.all(func(d): return d.k != k or d.t > 7.0))
		if not can.is_empty():
			var k: int = can[randi() % can.size()]
			var n := Node3D.new()
			r.room.add_child(n)
			n.position = LEAKS[k]
			var drop := Toon.add(n, Toon.sphere(0.055, 10, 7), Color(0.55, 0.80, 0.95), Vector3(0, 2.4, 0), Vector3.ZERO, Vector3(1, 1.6, 1))
			drop.material_override = Toon.unshaded(Color(0.66, 0.88, 1.0))
			var pool := Toon.add(n, Toon.cyl(0.5, 0.5, 0.012, 22), Color(0.45, 0.68, 0.80), Vector3(0, 0.012, 0))
			pool.material_override = Toon.unshaded(Color(0.62, 0.84, 0.96, 0.75), true)
			pool.scale = Vector3(0.1, 1, 0.1)
			h.bits.leaks.append({"k": k, "n": n, "drop": drop, "pool": pool, "t": 0.0, "on": true, "fall": 0.0, "note": TUNE[q.n % TUNE.size()]})
			q.n += 1
			q.next = maxf(2.5 - q.n * 0.16, 1.15)
	var near := 99.0
	var at: Vector3 = LEAKS[0]
	for d in h.bits.leaks:
		d.t += delta
		d.fall += delta * 2.1
		if d.fall >= 1.0:
			d.fall = 0.0
			if d.on:
				main.sounds.at("drip%d" % (randi() % 2), d.n.global_position, 4.0)
			else:
				main.sounds.note("jar", d.n.global_position + Vector3.UP * 0.4, d.note, 0.0)
		d.drop.position.y = lerpf(2.6, 0.1 if d.on else 0.3, d.fall * d.fall)
		if d.on:
			var s := clampf(d.t / 5.2, 0.1, 1.0)
			d.pool.scale = Vector3(s, 1, s)
			var off: float = (lp - d.n.position).length()
			if off < near:
				near = off
				at = d.n.position
			if d.t > 5.2:
				d.on = false
				q.lost += 1
				d.t = 6.0
				d.drop.visible = false
				main.play_sfx("splash")
				_said("Winnie", ["That's the floor.", "That's all right. It wanted a wash.", "That'll come through to the cellar. We haven't got a cellar. We will have."][mini(q.lost - 1, 2)], 2.0)
	h.bits.drip.pos = r.ORIGIN + at
	if q.n >= DRIPS and h.bits.leaks.all(func(d): return not d.on):
		var good: int = q.got
		h.bits.erase("rain")
		h.bits.drip.pos = r.ORIGIN + LEAKS[0]
		if good >= DRIPS - 2:
			main.open_dialog.call_deferred("Winnie Thatch", ["%d out of %d. LISTEN to it." % [good, DRIPS], "You listen to it. It's a tune. It's nearly a good one.\n\"My gran used to say you've not finished a roof till it'll play you something. Here, have the set. I've got buckets.\""] if not h.gifts.has("winnie") else ["%d out of %d. It's in a different key today. That'll be the damp." % [good, DRIPS]], [], func(_c: int): h.give("winnie"))
		else:
			main.open_dialog.call_deferred("Winnie Thatch", ["%d out of %d. Well. The floor's clean." % [good, DRIPS], "Have another go when you've dried off. It'll rain again. It always does, when I'm in."])


func _pan() -> void:
	var best: Dictionary = {}
	var d0 := 99.0
	for d in h.bits.leaks:
		var off: float = (main.player.global_position - d.n.global_position).length()
		if d.on and off < d0:
			d0 = off
			best = d
	if best.is_empty():
		return
	best.on = false
	best.t = 0.0
	h.bits.rain.got += 1
	best.pool.visible = false
	var c: Color = [Color(0.72, 0.42, 0.26), Color(0.52, 0.55, 0.60), Color(0.36, 0.48, 0.58)][int(best.k) % 3]
	Toon.add(best.n, Toon.cyl(0.24, 0.20, 0.20, 18), c, Vector3(0, 0.10, 0))
	Toon.add(best.n, Toon.cyl(0.205, 0.205, 0.01, 18), Color(0.55, 0.78, 0.90), Vector3(0, 0.205, 0))
	Toon.add(best.n, Toon.box(Vector3(0.05, 0.03, 0.34)), c.darkened(0.2), Vector3(0, 0.17, 0.38))
	main.sounds.note("jar", best.n.global_position, best.note, 4.0)
	main.hitmarks.shout(["PLINK", "PLONK", "PLINK", "PLUNK"][int(h.bits.rain.got) % 4], best.n.global_position + Vector3.UP * 1.1)


# ---------------------------------------------------------------- the bath-house

func _ragna() -> void:
	r.stand("rm_firepit", Vector3(0, 0, -0.5), 0.0, Vector3(1.5, 0.6, 1.0))
	r.fire(Vector3(0, 0.35, -0.5), 0.8, 1.0, 6.5)
	for k in 9:
		var a := k * 2.4
		Toon.add(r.room, Toon.sphere(0.15 + 0.05 * (k % 3), 10, 7), Color(0.42, 0.41, 0.44).lightened(0.04 * (k % 4)), Vector3(cos(a) * 0.30, 0.50 + 0.05 * (k % 2), -0.5 + sin(a) * 0.22), Vector3.ZERO, Vector3(1.2, 0.8, 1.0))
	r.against(2, "rm_form", 0.0, Vector3(2.0, 0.5, 0.4), {}, 1.15)
	r.against(3, "rm_form", 0.2, Vector3(2.0, 0.5, 0.4), {}, 1.15)
	r.against(1, "rm_form", -0.9, Vector3(2.0, 0.5, 0.4), {}, 1.0)
	r.put("rm_basket", Vector3(2.5, 0, 1.9), 0.2)
	r.stand("rm_kegs", Vector3(-2.4, 0, 2.0), 0.4, Vector3(1.1, 1.0, 0.8), 0.8)
	r.hang(2, "rm_herbs", -1.7, 2.35, {}, 1.2)
	r.hang(2, "rm_herbs", 1.7, 2.35, {}, 1.2)
	r.hang(3, "rm_pegs", -1.5, 1.8)
	r.put("rm_boots", Vector3(-1.2, 0, 2.6), 0.1)
	r.put("rm_boots", Vector3(-0.8, 0, 2.62), -0.2)
	r.lantern(Vector3(-1.6, 2.2, 0.9), 0.4, 0.5, 0.9)
	r.lantern(Vector3(1.6, 2.2, 0.9), 0.4, 0.5, 0.9)
	# How warm it is, on the wall, in red.
	var wall: Node3D = r.walls[1].n
	var glass := Node3D.new()
	glass.position = Vector3(1.75, 1.10, -0.06)
	wall.add_child(glass)
	Toon.add(glass, Toon.box(Vector3(0.30, 1.34, 0.04)), Color(0.44, 0.31, 0.21), Vector3(0, 0.62, 0.01))
	Toon.add(glass, Toon.box(Vector3(0.20, 1.12 * (BAND.y - BAND.x), 0.02)), Color(0.46, 0.66, 0.34), Vector3(0, 0.08 + 1.12 * (BAND.x + BAND.y) * 0.5, -0.02))
	Toon.add(glass, Toon.cyl(0.05, 0.05, 1.14, 10), Color(0.90, 0.92, 0.94), Vector3(0, 0.62, -0.04))
	var bulb := Toon.add(glass, Toon.sphere(0.085, 12, 8), Color(0.86, 0.14, 0.12), Vector3(0, 0.05, -0.05))
	bulb.material_override = Toon.unshaded(Color(0.90, 0.16, 0.13))
	var red := Toon.add(glass, Toon.cyl(0.042, 0.042, 1.0, 10), Color(0.86, 0.14, 0.12), Vector3(0, 0.08, -0.062))
	red.material_override = Toon.unshaded(Color(0.90, 0.16, 0.13))
	h.bits["red"] = red
	h.bits["heat"] = 0.30
	var fog := CPUParticles3D.new()
	fog.amount = 46
	fog.lifetime = 3.6
	fog.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fog.emission_sphere_radius = 0.35
	fog.position = Vector3(0, 0.8, -0.5)
	fog.direction = Vector3.UP
	fog.spread = 40.0
	fog.gravity = Vector3(0, 0.05, 0)
	fog.initial_velocity_min = 0.3
	fog.initial_velocity_max = 0.9
	fog.scale_amount_min = 1.0
	fog.scale_amount_max = 2.6
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.9, 0.9)
	sheet.material = Toon.soft(Color(0.95, 0.95, 0.96, 0.13))
	fog.mesh = sheet
	r.room.add_child(fog)
	h.bits["fog"] = fog
	r.ask(Vector3(0, 0.6, 0.35), 1.15, "E  Ladle some on", _ladle)
	r.person({"person": "halla", "name": "Ragna", "at": Vector3(-2.72, 0.08, -0.25), "yaw": -PI * 0.5, "act": "sit", "near": 1.7, "look": {0: Color(0.96, 0.66, 0.58), 1: Color(0.86, 0.66, 0.38), 2: Color(0.88, 0.84, 0.74), 12: Color(0.88, 0.84, 0.74)}, "talk": _talk_ragna})
	r.look("twigs", r.on(2, 1.7, 1.0, 0.9), 0.9, "Look at the birch twigs", ["For hitting yourself with. It's very good for you. Everybody who does it says so, through their teeth.", "There's one with a name on it. It says GUESTS. It's had a lot of use."])
	r.look("door", Vector3(2.4, 0.8, 1.6), 0.9, "Read the notice", ["\"AFTERWARDS: THE SNOW.\"\n\"NO EXCUSES.\"\n\"NO, NOT EVEN HIM.\"", "\"IF YOU CAN READ THIS IT ISN'T HOT ENOUGH.\""])
	r.look("kegs", Vector3(-1.9, 0.8, 1.6), 0.8, "Look in the barrel", ["Snow. It's for if you've overdone it. There's a face-shaped hole in it already."])


func _talk_ragna() -> void:
	if h.gifts.has("ragna"):
		main.open_dialog("Ragna", [["Sit. Don't talk. That's how it works.", "You went a good colour. You've gone back to the other one. Come more often.", "My brother holds the record. We don't use that bench."][h._next("ragna", 3)]])
		return
	main.open_dialog("Ragna", ["Shut the DOOR. ...There. Now you can't see me, and I can't see you, and we can be friends.", "This is the only warm place on Rimehold. My grandfather built it round the stove, because he wouldn't get out.",
		"You put water on the stones. Not too much. Keep it on the green for as long as it takes to say all your sins, and you'll never be cold again.\n(The gauge is on the wall. Ladle some on when it drops.)"])


func _ladle() -> void:
	h.bits.heat = minf(float(h.bits.heat) + 0.25, 1.15)
	h.bits.fog.initial_velocity_max = 2.4
	main.sounds.at("steam", main.player.global_position, 3.0)
	main.spawn_burst(r.ORIGIN + Vector3(0, 0.8, -0.5), Color(0.96, 0.97, 1.0), 16, 0.2)


func _live_ragna(_lp: Vector3, delta: float) -> void:
	if main.state != "play":
		return
	var t: float = maxf(float(h.bits.heat) - delta * (0.050 + 0.035 * float(h.bits.heat)), 0.12)
	h.bits.heat = t
	h.bits.fog.initial_velocity_max = move_toward(h.bits.fog.initial_velocity_max, 0.6 + t, delta)
	var red: MeshInstance3D = h.bits.red
	var shown := clampf(t, 0.05, 1.0) * 1.12
	red.scale.y = shown
	red.position.y = 0.08 + shown * 0.5
	if h.gifts.has("ragna") or h.bits.get("over", false):
		return
	var soak: float = h.bits.get("soak", 0.0)
	if t >= BAND.x and t <= BAND.y:
		soak += delta
	elif t > 1.0:
		h.bits.heat = 0.62
		soak = maxf(soak - 6.0, 0.0)
		main.hud.flash(Color(1.0, 0.90, 0.86, 0.75), 1.2)
		_said("Ragna", "TOO much. Head between your knees. No, YOUR knees.")
	var was := int(float(h.bits.get("soak", 0.0)) / 6.0)
	h.bits["soak"] = soak
	if int(soak / 6.0) > was and soak < SOAK:
		_said("Ragna", ["Good. That's the first layer off.", "Now you're a proper colour."][mini(was, 1)], 2.2)
	if soak >= SOAK:
		h.bits["over"] = true
		main.player.heal(99)
		main.open_dialog.call_deferred("Ragna", ["There. Now you're cooked.", "And now the snow. ...I'm not going to push you. I'm just going to stand here, near the door, and near you.",
			"(It's the coldest thing that's ever happened to you, and you come up laughing. She gives you a bunch of birch twigs of your own. You feel about nineteen.)"], [], func(_c: int): h.give("ragna"))


# ---------------------------------------------------------------- Auntie Flo's

func _flo() -> void:
	r.hearth(3, -0.6)
	r.stand("rm_armchair", Vector3(-1.7, 0, 1.3), PI * 0.22, Vector3(0.8, 0.9, 0.7), 1.0, {2: Color(0.62, 0.30, 0.32), 3: Color(0.36, 0.46, 0.60)})
	r.put("rm_cushion", Vector3(-1.72, 0.52, 1.28), 0.5, 0.9, {2: Color(0.36, 0.46, 0.60)})
	r.put("rm_rug", Vector3(-1.3, 0, 0.1), PI * 0.5, 0.9, {2: Color(0.60, 0.30, 0.32), 3: Color(0.86, 0.80, 0.66), 9: Color(0.30, 0.38, 0.50)})
	r.against(2, "rm_dresser", -1.4, Vector3(1.46, 1.0, 0.55), {8: Color(0.60, 0.30, 0.32)})
	r.against(2, "rm_range", 1.9, Vector3(1.16, 0.95, 0.66))
	h.bits["ticker"] = r.clock(1, 1.7)
	r.stand("rm_table", Vector3(1.1, 0, 0.35), 0.0, Vector3(1.6, 0.9, 0.85), 1.1)
	r.stand("rm_chair", Vector3(1.0, 0, 1.15), 0.0, Vector3(0.42, 0.9, 0.42))
	r.put("rm_teaset", Vector3(2.35, 0.96, -2.55), 0.3, 0.9, {8: Color(0.60, 0.30, 0.32)})
	r.hang(2, "rm_shelf", 0.35, 1.75)
	r.cling(r.put("rm_loaf", r.on(2, 0.35, 1.83, 0.2), 0.5, 0.9), 2)
	r.picture(3, 1.9, 1.6, "KEVIN\nAS A LAMB", Color(0.80, 0.86, 0.74), Color(0.24, 0.24, 0.22), 60)
	r.candle(Vector3(1.75, 0.96, 0.15))
	r.lantern(Vector3(1.0, 2.1, 0.4), 0.45)
	r.motes(Vector3(6.0, 2.2, 5.0))
	h.pet("cat", Vector3(0.25, 0.99, 0.30), 0.6, true, {0: Color(0.62, 0.62, 0.66), 2: Color(0.96, 0.78, 0.34)}, 1.05)
	r.person({"person": "wren", "name": "Auntie Flo", "at": Vector3(2.35, 0, -1.35), "yaw": PI * 0.75, "act": "stir", "near": 1.8, "look": {0: Color(0.92, 0.72, 0.62), 1: Color(0.92, 0.90, 0.88), 2: Color(0.60, 0.28, 0.30), 12: Color(0.36, 0.46, 0.60)}, "talk": _talk_flo})
	# Nine by six, with some of the sea missing.
	var top := Node3D.new()
	top.position = Vector3(1.25, 0.975, 0.38)
	r.room.add_child(top)
	h.bits["jig"] = {}
	Toon.add(top, Toon.box(Vector3(1.00, 0.008, 0.62)), Color(0.36, 0.25, 0.17))
	var holes := {Vector2i(2, 1): "cushion", Vector2i(5, 2): "dresser", Vector2i(3, 4): "pot", Vector2i(6, 4): "clock", Vector2i(1, 3): "loaf", Vector2i(4, 3): "cat"}
	for i in 9:
		for k in 6:
			var sea := k > 2
			var c := Color(0.62, 0.82, 0.94).darkened(0.05 * ((i + k) % 3)) if not sea else Color(0.18, 0.44, 0.58).lightened(0.06 * ((i * 2 + k) % 3))
			if k in [1, 2] and i in [6, 7]:
				c = Color(0.95, 0.92, 0.84) if k == 1 else Color(0.62, 0.30, 0.22)
			if k == 3 and i in [6, 7]:
				c = Color(0.50, 0.34, 0.22)
			var bit := Toon.add(top, Toon.box(Vector3(0.103, 0.012, 0.096)), c, Vector3((i - 4) * 0.108, 0.010, (k - 2.5) * 0.100), Vector3(0, 0.0, 0))
			bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var at := Vector2i(i, k)
			if holes.has(at):
				bit.visible = h.gifts.has("flo") and holes[at] != "cat"
				h.bits.jig[holes[at]] = bit
	r.look("jig", Vector3(1.4, 0.8, 1.0), 0.95, "Look at the jigsaw", ["It's a picture of the sea, with a boat on it. It's mostly sea. She did the boat on Monday.", "\"900 PIECES\" on the box. Somebody's crossed it out and put 894."])
	r.look("cat", Vector3(0.1, 0.9, 0.9), 0.85, "Look at the cat", ["It's sat on the jigsaw. There's a corner of something blue sticking out from under it.\nYou reach for it. The cat opens one eye. You put your hand away again.", "It hasn't moved. It's not going to move. It's part of the picture now."])
	if not h.gifts.has("flo"):
		var where := {"cushion": Vector3(-1.5, 0.6, 0.7), "dresser": r.on(2, -1.4, 0.8, 1.0), "pot": Vector3(2.2, 0.9, -1.9), "clock": r.on(1, 1.7, 0.8, 0.9), "loaf": r.on(2, 0.35, 0.8, 0.9)}
		for id in PIECES:
			var key: String = id
			r.ask(where[id], 0.85, "E  " + PIECES[id], _find.bind(key), func(): return h.bits.get("seeking", false) and not h.bits.jig[key].visible)


func _talk_flo() -> void:
	if h.gifts.has("flo"):
		main.open_dialog("Auntie Flo", [["I've started another. It's nine hundred pieces of fog.", "Kevin's in the garden. He's looking at the wall. He'll have an idea in a minute.", "The cat's still sat there. I've stopped looking. One of us has to give in, and it's not going to be the cat."][h._next("flo", 3)]])
		return
	if h.bits.get("seeking", false):
		var n: int = PIECES.keys().filter(func(id): return h.bits.jig[id].visible).size()
		main.open_dialog("Auntie Flo", ["%s You've had a look %s?" % ["None yet? Oh, they'll be about." if n == 0 else "That's %d." % n, ["under things", "IN things", "behind things"][n % 3]]])
		return
	main.open_dialog("Auntie Flo", ["You'll be the one who does things for people. I've heard about you. Can you do jigsaws?", "Nine hundred pieces, and I'm six short. Three months I've been at it. I've had the floor up.\nThey'll be in the house. Everything's in the house. Would you have a look about? You've got the knees."], ["I'll find them", "I've only got the two knees"], func(c: int):
		if c == 0:
			h.bits["seeking"] = true
			main.hud.show_message("Six pieces of sea, somewhere in here.", 2.6))


func _find(id: String) -> void:
	h.bits.jig[id].visible = true
	h.nosed("flo:" + id)
	main.sounds.note("chime", main.player.global_position, 0.9 + 0.08 * PIECES.keys().filter(func(q): return h.bits.jig[q].visible).size())
	var left: int = PIECES.keys().filter(func(q): return not h.bits.jig[q].visible).size()
	main.hud.show_message({"cushion": "A piece of sea, a button, and a shilling. You leave the shilling.", "dresser": "It's in with the forks. It's been washed up with the forks. It's a bit faded.", "pot": "It's IN the teapot. She's been drinking round it.",
		"clock": "Behind the clock. That's why it's been losing.", "loaf": "It's been baked in. You eat round it."}[id], 2.8)
	if left == 0:
		h.bits["seeking"] = false
		main.open_dialog.call_deferred("Auntie Flo", ["That's five! And there's the... oh.", "You both look at the cat. The cat's looking at the wall, very hard, like somebody who's never heard of jigsaws.\n\"Well,\" says Auntie Flo. \"It's an island, now. We'll say it's an island.\"",
			"\"You have it. Go on. I've seen it. I've seen nothing ELSE since April.\""], [], func(_c: int): h.give("flo"))


# ---------------------------------------------------------------- the rigging loft

const ROPE := [Color(0.76, 0.24, 0.20), Color(0.90, 0.72, 0.32), Color(0.24, 0.48, 0.62), Color(0.86, 0.82, 0.70), Color(0.40, 0.58, 0.34)]
const NAMES := ["red", "yellow", "blue", "white", "green"]
const CEILING := 3.56
const PLAIN := Color(0.76, 0.64, 0.44)      # what's on the far ends is all the same rope, or anybody could do it

func _joan() -> void:
	r.against(2, "rm_workbench", -2.1, Vector3(1.9, 0.95, 0.75))
	r.against(2, "rm_shelves", 2.4, Vector3(1.4, 1.9, 0.45))
	r.against(3, "rm_kegs", 1.6, Vector3(1.4, 1.1, 0.8))
	r.stand("rm_stool", Vector3(-2.0, 0, -1.3), 0.4, Vector3(0.4, 0.5, 0.4))
	for q in [[Vector3(2.9, 0, 1.9), 1.0], [Vector3(2.3, 0, 2.35), 0.8], [Vector3(-3.0, 0, 2.2), 1.1], [Vector3(3.05, 0, -0.9), 0.9]]:
		h.isle("rope_coil", q[0], randf() * 6.0, q[1], {13: Color(0.76, 0.62, 0.42), 3: Color(0.76, 0.62, 0.42), 0: Color(0.76, 0.62, 0.42)})
	r.hang(1, "rm_pegs", 1.7, 1.8)
	r.hang(3, "rm_shelf", -1.5, 1.7)
	r.lantern(Vector3(-1.8, 2.7, 0.9), 0.5)
	h.bits["lamp"] = r.light(Vector3(1.6, 2.6, 0.6), Color(1.0, 0.82, 0.54), 0.7, 1.2, 7.0)
	r.motes(Vector3(6.6, 3.0, 5.0))
	# Five ropes through five blocks, and what's on the other end of them is Joan's business.
	var order: Array = [["hamper", "bell", "bucket", "lamp", "bed"], ["bed", "lamp", "bucket", "bell", "hamper"]][int(h.st.get("ropes", randi())) % 2]
	h.bits["ropes"] = []
	h.bits["lines"] = []
	for i in 5:
		var x := -1.7 + i * 0.85
		var n := Node3D.new()
		n.position = Vector3(x, 0, -0.75)
		r.room.add_child(n)
		var line := Node3D.new()
		n.add_child(line)
		_hung(line, "lf_line", Vector3(0, 1.10, 0), {10: ROPE[i]}).scale.y = 2.7
		_hung(line, "lf_pull", Vector3(0, 1.12, 0), {10: ROPE[i]})
		_hung(n, "lf_block", Vector3(0, 3.35, 0))
		h.bits.ropes.append({"n": n, "line": line, "does": order[i], "t": 0.0})
		r.ask(Vector3(x, 0.7, -0.35), 0.44, "E  Pull the %s one" % NAMES[i], _pull.bind(i))
	# The other ends.
	var ham := Node3D.new()
	ham.position = Vector3(0.9, 2.95, 0.9)
	r.room.add_child(ham)
	_hung(ham, "lf_hamper", Vector3.ZERO, {12: Color(0.72, 0.54, 0.32)})
	_line(ham, Vector3(0, 0.62, 0), PLAIN)
	h.bits["hamper"] = ham
	ham.visible = not h.gifts.has("joan")
	var bed := Node3D.new()
	bed.position = Vector3(2.35, 2.75, 1.1)
	r.room.add_child(bed)
	_hung(bed, "lf_hammock", Vector3.ZERO, {1: Color(0.42, 0.30, 0.44), 12: Color(0.66, 0.50, 0.30), 4: Color(0.84, 0.62, 0.50)})
	for e in [-1.0, 1.0]: _line(bed, Vector3(0, 0.49, 1.22 * e), PLAIN)
	h.bits["bed"] = bed
	var pail := Node3D.new()
	pail.position = Vector3(-0.6, 2.9, 0.7)
	r.room.add_child(pail)
	_hung(pail, "lf_pail", Vector3.ZERO)
	_line(pail, Vector3(0, 0.40, 0), PLAIN)
	h.bits["bucket"] = pail
	r.person({"person": "tamsin", "name": "Joan Halyard", "at": Vector3(-2.45, 0, 0.2), "yaw": -PI * 0.5 - 0.4, "act": "idle", "near": 1.6, "look": {0: Color(0.44, 0.29, 0.21), 1: Color(0.12, 0.09, 0.09), 2: Color(0.72, 0.42, 0.20), 12: Color(0.86, 0.82, 0.70)}, "talk": _talk_joan})
	r.look("bench", r.on(2, -2.1, 0.9, 1.1), 0.9, "Look at the bench", ["Eleven knots on a board, with labels. The last one's label says \"HOW\".", "A splice, half done. It's so neat you can't see which half."])
	r.look("shelves", r.on(2, 2.4, 0.9, 1.0), 0.9, "Look along the shelves", ["Rope, sorted by length. Then by width. Then by how much she likes it.", "A jar marked ENDS. It's full. It's full of ends."])


func _hung(to: Node3D, model: String, at: Vector3, over := {}) -> MeshInstance3D:
	## Off tools/make_tub.py.
	var mi := MeshInstance3D.new()
	mi.mesh = Toon.model(model)
	mi.material_override = BoatScript.paint(over)
	mi.position = at
	to.add_child(mi)
	return mi


func _line(to: Node3D, at: Vector3, tint: Color) -> void:
	## From there to the ceiling, however far that is just now.
	h.bits.lines.append([to, at, _hung(to, "lf_line", at, {10: tint})])


func _talk_joan() -> void:
	if h.gifts.has("joan"):
		main.open_dialog("Joan Halyard", [["That's Reg, in the hammock. He came to buy some string.", "You can pull them if you want. I'll only have to do it again after, but I like doing it again after.", "Sound rope, that I gave you. It'll hold anything. It's holding nothing at the moment, and look how well it's doing."][h._next("joan", 3)]])
		return
	main.open_dialog("Joan Halyard", ["DON'T pull- ...right. Good. You weren't going to. People do.", "There's five of them, and they're all holding something up. One's got my dinner on it, and I've gone and forgotten which. I had it wrote down. It was wrote down on the hamper.",
		"I'll tell you what I do know. It's NEXT to the bell. And it's not next to the one that goes to the bucket, because I'd have soup in it by now."])


func _pull(i: int) -> void:
	var q: Dictionary = h.bits.ropes[i]
	if q.t > 0.0:
		return
	q.t = 1.0
	h.nosed("joan:" + q.does)
	main.sounds.at("creak%d" % (randi() % 3), q.n.global_position + Vector3.UP * 2.0, 4.0)
	match q.does:
		"bell":
			main.sounds.at("clockbell", q.n.global_position, 5.0)
			_said("Joan", "That's the bell.")
		"lamp":
			h.bits["dark"] = 2.6
			main.play_sfx("tick")
			_said("Joan", "That's the light. ...That WAS the light.")
		"bucket":
			main.play_sfx("clang")
			_said("Joan", "Bucket. It's always the bucket.")
		"bed":
			main.play_sfx("boom")
			_said("Joan", "Oh, you've woken Reg.")
			main.sounds.at("groan", h.bits.bed.global_position, 2.0)
		"hamper":
			if h.gifts.has("joan"):
				_said("Joan", "That's an empty hook. I've not had a dinner on it since.")
				return
			main.sounds.at("wood1", q.n.global_position, 5.0)
			main.open_dialog.call_deferred("Joan Halyard", ["DINNER!", "She opens it. It's three pies and a length of rope. She has a pie. She gives you a pie. Neither of you mentions the third pie until it's gone.", "\"And you can have the rope. It's a good one. It's never been used for anything. I couldn't bring myself.\""], [], func(_c: int):
				main.player.heal(8)
				h.give("joan"))


func _live_joan(_lp: Vector3, delta: float) -> void:
	for q in h.bits.lines:
		q[2].scale.y = maxf(CEILING - q[0].position.y - q[1].y, 0.05)
		q[2].rotation.z = -q[0].rotation.z
	for q in h.bits.ropes:
		q.t = maxf(q.t - delta * (0.45 if q.does != "hamper" else 0.25), 0.0)
		var pull := sin(minf(1.0 - q.t, 1.0) * PI) if q.t > 0.0 else 0.0
		q.line.position.y = -0.36 * pull
		q.line.rotation.z = 0.02 * sin(r.t * 1.3 + q.n.position.x * 2.0)
		match q.does:
			"bed":
				h.bits.bed.position.y = 2.75 - 1.75 * smoothstep(0.0, 0.5, pull)
				h.bits.bed.rotation.z = 0.12 * sin(r.t * 2.1)
			"bucket":
				h.bits.bucket.position.y = 2.9 - 1.9 * smoothstep(0.0, 0.5, pull)
				h.bits.bucket.rotation.z = 0.2 * sin(r.t * 3.0) * pull
			"hamper":
				h.bits.hamper.position.y = 2.95 - 1.9 * smoothstep(0.0, 0.5, pull)
	if h.bits.get("dark", 0.0) > 0.0:
		h.bits.dark -= delta
		if is_instance_valid(h.bits.get("lamp")):
			h.bits.lamp.light_energy = 0.0
