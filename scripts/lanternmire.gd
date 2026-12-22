extends Node3D
## Lanternmire: a drowned forest of giant mushrooms in the far west. Four great
## lanterns went out when their wisps ran off. Bring them home, and the thing in
## the pool comes up to complain about the light.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const WispScript = preload("res://scripts/wisp.gd")
const SporeScript = preload("res://scripts/sporeling.gd")
const GulperScript = preload("res://scripts/gulper.gd")

const POS := Vector3(-244, 0, -78)
const POOL_R := 5.2
const PAY := 220
const LOOK := {"sand": Color(0.40, 0.40, 0.34), "earth": Color(0.28, 0.24, 0.24), "grass": Color(0.25, 0.37, 0.27), "rock": Color(0.36, 0.38, 0.40)}
const LAMPS := {"north": Vector3(1.0, 1.82, -11.4), "east": Vector3(11.6, 1.82, 0.6), "south": Vector3(-1.4, 1.82, 11.6), "west": Vector3(-11.4, 1.82, -1.6)}
const HAUNTS := {"north": Vector3(7.6, 2.9, -8.4), "east": Vector3(8.4, 2.9, 7.8), "south": Vector3(-8.2, 2.9, 8.0), "west": Vector3(-8.0, 2.9, -8.4)}

var main: Node
var isl: StaticBody3D
var near := 0.0
var carried: Node3D
var lamps := {}
var pads: Array = []
var gulper: Node3D
var pal: Node3D
var greeted := false
var pool_mat: ShaderMaterial
var bubbles: CPUParticles3D


func build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	isl = main._island(POS, 19.0, false, "Lanternmire", LOOK)
	_pool()
	for q in [[Vector3(8.4, 1.6, -10.6), 2.5], [Vector3(-9.8, 1.6, -9.4), 2.8], [Vector3(-10.6, 1.6, 7.2), 2.4], [Vector3(10.0, 1.6, 9.0), 2.7], [Vector3(-14.8, 0.4, -4.6), 2.5], [Vector3(15.2, 0.4, -4.4), 2.6], [Vector3(4.6, 0.6, 15.2), 2.4]]:
		_mangrove(q[0], q[1], rng.randf() * TAU)
	for q in [[Vector3(6.6, 1.8, -6.8), 3.4], [Vector3(-6.4, 1.8, 6.6), 3.9], [Vector3(12.4, 1.8, 4.8), 2.8], [Vector3(-12.6, 1.8, 3.4), 3.1], [Vector3(5.2, 1.8, 10.4), 3.0], [Vector3(-4.6, 1.8, -11.4), 3.3]]:
		Beasts.mire(isl, "shroom_tall", q[0], rng.randf() * TAU, q[1])
		_solid(q[0] + Vector3(0, q[1] * 0.8, 0), main._cyl_shape(0.13 * q[1], q[1] * 1.6))
		_glow(q[0] + Vector3(0, q[1] * 1.15, 0), 5.0)
	for i in 26:
		var a := rng.randf() * TAU
		var d := rng.randf_range(6.4, 13.2)
		var at := Vector3(cos(a) * d, 1.8, sin(a) * d)
		var clear := true
		for l in LAMPS.values():
			if l.distance_to(at) < 2.0:
				clear = false
		if clear:
			Beasts.mire(isl, "shroom_cluster", at, rng.randf() * TAU, rng.randf_range(0.7, 1.6), {2: Color(0.26, 0.42, 0.62), 4: Color(0.45, 0.75, 1.0, 1.7)} if i % 3 == 0 else {})
	# Springy caps: a stair of bounces up to the old lamplighter's stash.
	_pad(Vector3(3.6, 1.8, 7.0), 1.15, 13.2)
	_pad(Vector3(0.6, 1.8, 9.2), 2.5, 17.8)
	var shelf := Vector3(-3.6, 1.8, 8.6)
	_shelf(shelf, 7.4)
	main._chest(POS + shelf + Vector3(0.3, 7.45, -0.2), "mire_top", "glass", 140)
	main._chest(POS + Vector3(-13.6, 1.0, -8.6), "mire_roots", "glass", 80)
	for id in LAMPS:
		_lantern(id)
	for q in [Vector3(4.8, 1.85, -9.6), Vector3(9.6, 1.85, -3.4), Vector3(9.2, 1.85, 4.0), Vector3(1.8, 1.85, 13.0), Vector3(-7.0, 1.85, 10.6), Vector3(-10.0, 1.85, 1.0), Vector3(-6.6, 1.85, -5.8)]:
		if main.gulper_beaten and rng.randf() < 0.5:
			continue
		var s := SporeScript.new()
		s.main = main
		s.home = POS + q
		s.position = POS + q
		main.add_child(s)
	main._npc("lamplighter", POS + Vector3(12.0, 1.85, -6.2), "Morel the Lamplighter", talk)
	main._sign(isl, Vector3(13.4, 1.6, -2.6), "\"Lanternmire\"\nMind the mushrooms. Some of them mind you.\n(Lamps out until further notice.)")
	main._trade_board(isl, Vector3(12.4, 1.85, -9.0), "Lanternmire", func(): return main.gulper_beaten)
	if main.gulper_beaten:
		tame()


func _solid(pos: Vector3, shape: Shape3D) -> void:
	main._collider(isl, pos, shape)


func _glow(pos: Vector3, reach: float, col := Color(0.4, 1.0, 0.82)) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.omni_range = reach
	l.light_energy = 0.55
	l.position = pos
	l.distance_fade_enabled = true
	l.distance_fade_begin = 50.0
	l.distance_fade_length = 15.0
	isl.add_child(l)
	return l


func _pool() -> void:
	Toon.add(isl, Toon.cyl(POOL_R + 0.5, POOL_R + 0.9, 0.12, 40), Color(0.20, 0.19, 0.18), Vector3(0, 1.84, 0), Vector3.ZERO, Vector3.ONE, false)
	var water := Toon.add(isl, Toon.cyl(POOL_R, POOL_R, 0.06, 44), Color(0.05, 0.20, 0.22), Vector3(0, 1.89, 0), Vector3.ZERO, Vector3.ONE, false)
	pool_mat = Toon.mat_unique(Color(0.05, 0.22, 0.24), false)
	pool_mat.set_shader_parameter("emission_color", Color(0.10, 0.55, 0.50, 0.35))
	water.material_override = pool_mat
	for q in [[Vector3(2.9, 1.95, 1.8), 0.9, 0.4], [Vector3(-2.6, 1.95, 2.6), 1.1, 2.1], [Vector3(-3.0, 1.95, -1.9), 0.8, 4.0], [Vector3(1.6, 1.95, -3.2), 1.0, 5.2], [Vector3(3.7, 1.95, -0.7), 0.6, 1.1]]:
		Beasts.mire(isl, "lily", q[0], q[2], q[1])
	bubbles = CPUParticles3D.new()
	bubbles.amount = 10
	bubbles.lifetime = 1.6
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bubbles.emission_box_extents = Vector3(3.0, 0.0, 3.0)
	bubbles.gravity = Vector3(0, 0.4, 0)
	bubbles.scale_amount_min = 0.4
	bubbles.scale_amount_max = 1.2
	var m := SphereMesh.new()
	m.radius = 0.12
	m.height = 0.24
	m.radial_segments = 10
	m.rings = 5
	m.material = Toon.unshaded(Color(0.5, 0.95, 0.85, 0.55), true)
	bubbles.mesh = m
	bubbles.position = Vector3(0, 1.95, 0)
	isl.add_child(bubbles)
	_glow(Vector3(0, 2.8, 0), 9.0, Color(0.3, 0.9, 0.85))


func _mangrove(pos: Vector3, s: float, yaw: float) -> void:
	Beasts.mire(isl, "mangrove", pos, yaw, s)
	_solid(pos + Vector3(0, s * 0.9, 0), main._cyl_shape(0.42 * s, s * 1.8))
	var cam_block := StaticBody3D.new()
	cam_block.collision_layer = 32
	cam_block.collision_mask = 0
	cam_block.position = pos + Vector3(0, 2.5 * s, 0)
	var cs := CollisionShape3D.new()
	cs.shape = main._cyl_shape(1.2 * s, 0.7 * s)
	cam_block.add_child(cs)
	isl.add_child(cam_block)


func _pad(pos: Vector3, s: float, kick: float) -> void:
	var n := Node3D.new()
	n.position = pos
	isl.add_child(n)
	Beasts.mire(n, "shroom_wide", Vector3.ZERO, randf() * TAU, s, {2: Color(0.20, 0.52, 0.56), 3: Color(0.75, 1.0, 0.92, 1.25)})
	_solid(pos + Vector3(0, s * 0.42, 0), main._cyl_shape(0.95 * s, s * 0.98))
	pads.append({"node": n, "at": POS + pos + Vector3(0, s * 0.92, 0), "r": s * 0.98, "kick": kick, "sq": 0.0})


func _shelf(pos: Vector3, h: float) -> void:
	## One huge toadstool, too tall to climb.
	Beasts.mire(isl, "shroom_wide", pos, 0.4, 1.0).scale = Vector3(2.4, h / 0.93, 2.4)
	_solid(pos + Vector3(0, h * 0.45, 0), main._cyl_shape(0.55, h * 0.9))
	_solid(pos + Vector3(0, h - 0.30, 0), main._cyl_shape(2.2, 0.62))
	_glow(pos + Vector3(0, h - 1.2, 0), 7.0)


func _lantern(id: String) -> void:
	var at: Vector3 = LAMPS[id]
	Beasts.mire(isl, "great_lantern", at, 0.0, 1.45)
	_solid(at + Vector3(0, 1.8, 0), main._cyl_shape(0.55, 3.6))
	var w := WispScript.new()
	w.main = main
	w.mire = self
	var inside := POS + at + Vector3(0, 2.72, 0)
	lamps[id] = {"at": inside, "lit": main.mire_lamps.has(id), "wisp": w}
	if lamps[id].lit:
		w.mode = "lamp"
		w.lamp_at = inside
		w.position = inside
		main.add_child(w)
		w.into_lamp(inside)
	else:
		w.home = POS + HAUNTS[id]
		w.position = w.home
		main.add_child(w)


# ------------------------------------------------------------------ quest

func talk() -> void:
	var who := "Morel the Lamplighter"
	if main.gulper_beaten:
		main.open_dialog(who, ["Look at it! Every lamp burning and not a ripple on the pool. I'd forgotten the mire was beautiful.",
			"That little wisp's still following you, is it? Keep it. They've a nose for lost things: when it darts off ahead, go and see what it's found."])
		return
	var n: int = main.mire_lamps.size()
	var pages: Array
	if n >= 4:
		pages = ["Four lamps lit! But... do you hear that? The pool's stopped bubbling.",
			"Old Gulper hates the light. If you go near that water it'll come up. When it breathes in, RUN. And if it swallows one of its own sporelings, get stuck in while it chokes."]
	elif n > 0:
		pages = ["%d of four burning. The mire breathes easier already." % n, "The rest are still flitting about in the trees. Corner them, or knock them silly first and scoop them up."]
	else:
		pages = ["Careful where you tread, half those mushrooms have feet. I'm Morel. I keep the lamps. Kept.",
			"A lantern's no good without its wisp, and mine have bolted. All four. Something in the pool gave them a fright.",
			"Would you fetch them back? They're quick, but a knock from a sword or a boomerang leaves them dizzy. Then carry each one to a dark lantern.",
			"Don't get hurt on the way or they'll be off again. Nervous things, wisps."]
	main.open_dialog(who, pages)


func light_lamp(id: String) -> void:
	var l: Dictionary = lamps[id]
	l.lit = true
	# Whichever wisp was carried moves in here; wisps don't mind whose lamp it is.
	var w: Node3D = carried
	carried = null
	for k in lamps:
		if lamps[k].wisp == w and k != id:
			lamps[k].wisp = l.wisp
			l.wisp = w
	w.into_lamp(l.at)
	main.mire_lamps.append(id)
	main.play_sfx("pearl")
	main.spawn_burst(l.at, Color(1.0, 0.85, 0.45), 30, 0.18)
	var n: int = main.mire_lamps.size()
	if n < 4:
		main.hud.show_message("The lantern flares up! %d of 4 lit." % n, 3.0)
	else:
		main.hud.show_message("All four lanterns burn!\nThe bubbling in the pool has stopped...", 4.5)
		main.shake_camera(0.3)
	main.save_game()


func gulper_rest() -> void:
	gulper = null


func on_gulper_beaten(at: Vector3) -> void:
	gulper = null
	main.gulper_beaten = true
	main.glass += PAY
	main.play_sfx("pearl")
	for i in 8:
		main.spawn_pickup("glass", 5, at + Vector3(randf_range(-2.5, 2.5), 1.0, randf_range(-2.5, 2.5)), true)
	tame()
	main.open_dialog("", ["Old Gulper pops like a wet drum. %d doubloons it had swallowed over the years come raining down!" % PAY,
		"Its lure rolls to your feet and cracks open. A tiny wisp tumbles out, blinks at you, and settles by your shoulder.",
		"You have a WISP COMPANION! Every few moments it will dart toward the nearest chest, feather, bottle or sunken treasure you haven't found."])
	main.save_game()


func tame() -> void:
	pal = WispScript.new()
	pal.main = main
	pal.mire = self
	pal.mode = "tame"
	pal.position = POS + Vector3(0, 3, 0)
	main.add_child(pal)


# ------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if main.player == null or main.cam_rig == null:
		return
	var at: Vector3 = main.cam_rig.global_position
	var d := Vector2(at.x - POS.x, at.z - POS.z).length()
	near = clampf(1.0 - (d - 24.0) / 42.0, 0.0, 1.0) if not main.in_cave and at.y < 80.0 else 0.0
	if near <= 0.0:
		return
	bubbles.emitting = main.mire_lamps.size() < 4 and gulper == null
	var p: Node3D = main.player
	if p.in_boat:
		return
	for pad in pads:
		pad.sq = lerpf(pad.sq, 0.0, clampf(9.0 * delta, 0.0, 1.0))
		(pad.node as Node3D).scale = Vector3(1.0 + pad.sq * 0.35, 1.0 - pad.sq, 1.0 + pad.sq * 0.35)
		var o: Vector3 = p.global_position - pad.at
		if Vector2(o.x, o.z).length() < pad.r and absf(o.y) < 0.35 and p.is_on_floor():
			pad.sq = 0.45
			p.velocity.y = pad.kick
			main.play_sfx("pop")
			main.spawn_burst(p.global_position, Color(0.7, 1.0, 0.92), 8, 0.08)
	if main.state != "play":
		return
	if not greeted and d < 26.0:
		greeted = true
		if not main.gulper_beaten and main.mire_lamps.is_empty():
			main.hud.show_message("Lanternmire. Everything glows except the lanterns.", 3.0)
	if carried != null:
		for id in lamps:
			if not lamps[id].lit and Vector2(p.global_position.x - lamps[id].at.x, p.global_position.z - lamps[id].at.z).length() < 2.7:
				light_lamp(id)
				break
	if main.mire_lamps.size() >= 4 and not main.gulper_beaten and gulper == null and p.health > 0:
		if Vector2(p.global_position.x - POS.x, p.global_position.z - POS.z).length() < POOL_R + 2.6 and p.global_position.y < 4.0:
			gulper = GulperScript.new()
			gulper.main = main
			gulper.home = POS + Vector3(0, 1.86, 0)
			gulper.position = gulper.home
			main.add_child(gulper)
			main.hud.show_message("OLD GULPER", 2.4)
