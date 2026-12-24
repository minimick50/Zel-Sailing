extends Node3D
## Somewhere the Redsails keep something. There's a front way, and people walking up and down in it;
## there's a bell; and there's always another way in, if you've had a look round the outside. Get to
## the bottom without the bell going and whatever lives there is still asleep.

const Toon = preload("res://scripts/toon.gd")
const SentryScript = preload("res://scripts/sentry.gd")
const MusketeerScript = preload("res://scripts/musketeer.gd")
const PirateScript = preload("res://scripts/pirate.gd")
const HaulScript = preload("res://scripts/haul.gd")
const KegScript = preload("res://scripts/keg.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const Land = preload("res://scripts/land.gd")
const Leases = preload("res://scripts/leases.gd")
const Indoors = preload("res://scripts/indoors.gd")

var main: Node
var den: Node3D                # the place itself
var cleared := ""              # what main calls it when it's done with
var title := ""
var danger := 2
var beats: Array = []
var men: Array = []
var kegs: Array = []
var keg_spots: Array = []
var gates: Array = []          # {"at", "yaw", "node"}
var bell_spot := Vector3.ZERO
var bell_node: Node3D
var loud := false
var inside := false
var dozing: Node3D = null
var on_wake := Callable()
var zed: Label3D
var front := Vector3(0, 0.3, 2.5)
var t := 0.0
var clean := true
var whistling: Node3D = null
var whistle_t := 0.0


func done() -> bool:
	return bool(main.get(cleared))


func w(p: Vector3) -> Vector3:
	return den.to_global(p)


# ---------------------------------------------------------------- putting it together

func beat(pts: Array) -> void:
	beats.append(pts.map(w))


func bell(p: Vector3, yaw := 0.0) -> void:
	bell_spot = w(p)
	bell_node = Node3D.new()
	bell_node.position = p
	bell_node.rotation.y = yaw
	den.add_child(bell_node)
	Beasts._scenery(bell_node, "isle", DressScript.BASE, "ls_bell", Vector3.ZERO, 0.0, 0.92, {})
	den._box(Vector3(1.7, 2.6, 0.5), p + Vector3(0, 1.3, 0))
	main.add_interactable(bell_spot, 2.0, "E  Take the clapper out", func():
		bell_node.set_meta("dumb", true)
		main.play_sfx("tick")
		main.hud.show_message("It goes \"thup\" now.", 2.0), func(): return inside and not loud and not bell_node.get_meta("dumb", false))


func ledge(from: Vector3, to: Vector3) -> void:
	## Somebody's put some boards up there, for reasons of their own.
	var size := Vector3(absf(to.x - from.x), 0.3, absf(to.z - from.z))
	var mid := (from + to) * 0.5
	den._box(size, mid - Vector3(0, 0.15, 0))
	var wood := Color(0.48, 0.34, 0.22)
	var n := maxi(int(size.x / 0.42), 2)
	for i in n:
		var b := Toon.add(den, Toon.box(Vector3(size.x / n - 0.03, 0.12, size.z)), wood.lightened(0.04 * (i % 3)), mid + Vector3(-size.x * 0.5 + (i + 0.5) * size.x / n, -0.06, 0))
		b.material_override = Toon.mat_surface(wood.lightened(0.04 * (i % 3)), 4)
	for x in [-0.42, 0.42]:
		for z in [-0.42, 0.42]:
			var leg := mid + Vector3(size.x * x, -mid.y * 0.5 - 0.1, size.z * z)
			Toon.add(den, Toon.cyl(0.11, 0.14, mid.y, 7), wood.darkened(0.2), leg)
			den._box(Vector3(0.26, mid.y, 0.26), leg)
		Toon.add(den, Toon.cyl(0.05, 0.05, size.z * 1.05, 6), wood.darkened(0.15), mid + Vector3(size.x * x, -mid.y * 0.45, 0), Vector3(62, 0, 0))


func ring(p: Vector3, land: Vector3) -> void:
	## Something to throw a rope at.
	var brass := Color(0.95, 0.75, 0.3)
	Toon.add(den, Toon.cyl(0.05, 0.05, 1.4, 6), Color(0.28, 0.28, 0.32), p + Vector3(0, 0.95, 0))
	Toon.add(den, Toon.torus(0.24, 0.36), brass, p, Vector3(90, 0, 0)).material_override = Toon.mat(brass)
	main.rope.add_point(w(p), w(land))


func piece(model: String, p: Vector3, yaw := 0.0, s := 1.0, solid := Vector3.ZERO, over := {}, place := "isle") -> void:
	## Something of theirs, or something of somebody else's.
	var mi := Beasts._scenery(den, place, DressScript.BASE if place == "isle" else Indoors.PAINT, model, p, yaw, s, over)
	mi.visibility_range_end = 60.0
	if solid != Vector3.ZERO:
		var turned := Basis(Vector3.UP, yaw) * solid
		den._box(Vector3(absf(turned.x), solid.y, absf(turned.z)), p + Vector3(0, solid.y * 0.5, 0))


func files(p: Vector3, yaw := 0.0) -> void:
	## Every isle's papers. You can't see through them, and neither can he.
	piece("ls_shelf", p, yaw, 1.0, Vector3(2.35, 2.35, 0.55))


func desk(p: Vector3, yaw := 0.0) -> void:
	piece("captains_table", p, yaw, 1.0, Vector3(1.9, 0.95, 1.0))
	var turn := Basis(Vector3.UP, yaw)
	for i in 3:
		var sheet := Toon.add(den, Toon.box(Vector3(0.30, 0.02 + 0.05 * i, 0.40)), Color(0.94, 0.90, 0.78), p + turn * Vector3(-0.55 + i * 0.5, 1.0, 0.12 * (i % 2)), Vector3(0, rad_to_deg(yaw) + 9.0 * i, 0))
		sheet.visibility_range_end = 30.0


func banner(p: Vector3, yaw := 0.0, tall := 2.6) -> void:
	## So you know whose cellar it is.
	var n := Node3D.new()
	n.position = p
	n.rotation.y = yaw
	den.add_child(n)
	Toon.add(n, Toon.cyl(0.05, 0.05, 1.7, 7), Color(0.86, 0.66, 0.30), Vector3(0, tall * 0.5 + 0.04, 0), Vector3(0, 0, 90))
	var cloth := Toon.flag(n, Vector2(1.5, tall), Leases.RED.lightened(0.12), Vector3(-0.75, 0, 0.05), 0.0, Leases.CREAM, 1, Leases.RED)
	cloth.material_override.set_shader_parameter("flutter", 0.02)
	cloth.visibility_range_end = 70.0


func ticket(p: Vector3, words: String) -> void:
	## What they've written on it.
	var l := Label3D.new()
	l.text = words
	l.font_size = 40
	l.pixel_size = 0.0055
	l.outline_size = 10
	l.modulate = Color(0.96, 0.90, 0.74)
	l.outline_modulate = Color(0.16, 0.10, 0.08)
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	l.position = p
	l.visibility_range_end = 9.0
	den.add_child(l)


func link(a: Vector3, b: Vector3, words: String, back: String) -> void:
	## On your hands and knees, from one place to another.
	for q in [[a, b, words], [b, a, back]]:
		var to: Vector3 = q[1]
		var hole := Toon.add(den, Toon.cyl(0.62, 0.62, 0.06, 18), Color(0.05, 0.05, 0.08), (q[0] as Vector3) + Vector3(0, 0.05, 0))
		hole.material_override = Toon.unshaded(Color(0.04, 0.04, 0.07))
		Toon.add(den, Toon.torus(0.60, 0.78, 18, 6), Color(0.42, 0.40, 0.42), (q[0] as Vector3) + Vector3(0, 0.05, 0))
		main.add_interactable(w(q[0]) + Vector3.UP * 0.4, 1.5, q[2], func():
			_squeeze(w(to) + Vector3(0, 0.3, 0)), func(): return inside)


func _squeeze(to: Vector3) -> void:
	main.hud.flash(Color(0, 0, 0, 1), 0.7)
	main._teleport(to, main.cam_rig.yaw)
	main.play_sfx("tick")


func gate(p: Vector3, yaw := 0.0) -> void:
	gates.append({"at": p, "yaw": yaw, "node": null})


func _hang_gate(g: Dictionary) -> void:
	if is_instance_valid(g.node):
		return
	var h := HaulScript.new()
	h.main = main
	h.box = Vector3(4.2, 3.4, 0.5)
	h.ring = Vector3(0, 1.45, -0.3)
	h.by_hand = true
	h.splinter = true
	h.position = g.at
	h.rotation.y = g.yaw
	h.on_off = func():
		main.loud_bang(w(g.at))
		main.play_sfx("boom")
	den.add_child(h)
	var m := Beasts._scenery(h, "isle", DressScript.BASE, "ls_gate", Vector3.ZERO, 0.0, 1.0, {})
	m.scale = Vector3(1.42, 1.18, 1.0)
	g.node = h


func way_in(isl: Dictionary, a: float, words: String, back: String, inner: Vector3, how := "hole", far := 0.86) -> void:
	## A way in from outside. "hole" is just there; "slab" wants a boat; "crack" wants a bang.
	var dir := Vector3(cos(a), 0, sin(a))
	var reach: float = Land.reach(isl, isl.pos + dir * 20.0)
	var at: Vector3 = isl.pos
	for k in 40:
		var q: Vector3 = isl.pos + dir * reach * (far - k * 0.012)
		q.y = Land.ground(isl, q)
		at = q
		# Dry in front of it, and near enough level to stand on.
		var foot := Land.ground(isl, q + dir * 1.2)
		var side := dir.cross(Vector3.UP) * 0.7
		if foot > 0.85 and absf(foot - Land.ground(isl, q + dir * 2.0)) < 0.45 and absf(Land.ground(isl, q + dir * 1.2 + side) - Land.ground(isl, q + dir * 1.2 - side)) < 0.5 and absf(q.y - foot) < 0.6:
			break
	var n := Node3D.new()
	n.position = at
	n.rotation.y = atan2(-dir.x, -dir.z)
	main.add_child(n)
	var stone := Color(0.46, 0.45, 0.46)
	for q in [["rock_a", Vector3(0, 0.55, 0.9), Vector3(2.3, 1.7, 1.5), 20.0], ["rock_c", Vector3(-1.3, 0.25, 0.3), Vector3(1.1, 1.0, 1.0), 80.0], ["rock_b", Vector3(1.35, 0.3, 0.35), Vector3(1.0, 1.1, 1.0), 150.0]]:
		Toon.add(n, Toon.model(q[0]), stone.darkened(0.05), q[1], Vector3(0, q[3], 0), q[2])
	var pipe := Toon.add(n, Toon.cyl(0.72, 0.72, 0.1, 22), Color(0.04, 0.04, 0.07), Vector3(0, 0.95, -0.32), Vector3(90, 0, 0))
	pipe.material_override = Toon.unshaded(Color(0.04, 0.04, 0.07))
	Toon.add(n, Toon.torus(0.68, 0.90, 22, 7), Color(0.36, 0.30, 0.26), Vector3(0, 0.95, -0.34), Vector3(90, 0, 0))
	main._collider(isl.body, at - isl.pos + Vector3(0, 0.8, 0) - dir * 0.9, main._box_shape(Vector3(3.0, 2.2, 1.6)), Vector3(0, rad_to_deg(n.rotation.y), 0))
	var shut: Node3D = null
	var key := "way:" + title + ":" + how
	if how == "slab" and not main.landed.has(key):
		var h := HaulScript.new()
		h.main = main
		h.box = Vector3(2.0, 2.0, 0.4)
		h.mid = Vector3(0, 0.95, 0)
		h.ring = Vector3(0, 0.95, -0.35)
		h.holds = 1.4
		h.position = at + dir * 0.55
		h.rotation.y = n.rotation.y
		h.on_off = func():
			main.landed[key] = 1
			main.play_sfx("win")
			main.hud.show_message("There's a hole behind it. There generally is.", 3.0)
			main.save_game()
		main.add_child(h)
		var g := Beasts._scenery(h, "isle", DressScript.BASE, "ls_gate", Vector3(0, -0.05, 0), 0.0, 1.0, {})
		g.scale = Vector3(0.66, 0.70, 0.9)
		shut = h
	elif how == "crack" and not main.landed.has(key):
		var cr: Node3D = main.CrackRockScript.new()
		cr.main = main
		cr.radius = 1.3
		cr.position = at + dir * 0.7
		cr.on_blast = func():
			main.landed[key] = 1
			main.hud.show_message("That's not the front door. It is now.", 3.0)
			main.save_game()
		main.add_child.call_deferred(cr)
		shut = cr
	main.add_interactable(at + dir * 1.0 + Vector3.UP * 0.5, 2.2, words, func(): enter(inner, how == "crack"), func(): return not is_instance_valid(shut) or (shut.get("off") == true) or (shut.get("broken") == true))
	var step: Vector3 = at + dir * 1.0 + Vector3.UP * 0.7
	main.add_interactable(w(inner) + Vector3.UP * 0.4, 1.7, back, func(): leave(step), func(): return inside)
	var hole := Toon.add(den, Toon.cyl(0.62, 0.62, 0.06, 18), Color(0.05, 0.05, 0.08), inner + Vector3(0, 0.05, 0))
	hole.material_override = Toon.unshaded(Color(0.04, 0.04, 0.07))
	Toon.add(den, Toon.torus(0.60, 0.78, 18, 6), Color(0.36, 0.30, 0.26), inner + Vector3(0, 0.05, 0))


# ---------------------------------------------------------------- going in and out

func enter(at := Vector3.INF, noisy := false) -> void:
	main.in_cave = true
	var to := front if at == Vector3.INF else at + Vector3(0, 0.3, 0)
	main._teleport(w(to), 0.0)
	main.hud.flash(Color(0, 0, 0, 1), 1.0)
	if is_instance_valid(main.phantom):
		main.phantom.leaving = true
	inside = true
	_muster()
	main.shore.follow_to(w(to))
	main.shore.stay = true
	for a in main.shore.hands:
		if is_instance_valid(a):
			a.leash = a.global_position
	main.hud.show_card(title, "" if done() else "There's a bell. You'd sooner it didn't go.", "Danger %d" % main.might.danger_here())
	if noisy and not done():
		get_tree().create_timer(1.2).timeout.connect(func(): main.loud_bang(w(to)))


func leave(at: Vector3) -> void:
	main.in_cave = false
	inside = false
	_stand_down()
	main.rope.cancel()
	main._teleport(at, main.cam_rig.yaw)
	main.shore.follow_to(at)
	main.hud.flash(Color(0, 0, 0, 1), 1.0)


func _muster() -> void:
	_stand_down()
	loud = false
	clean = true
	dozing = null
	if is_instance_valid(bell_node):
		bell_node.set_meta("dumb", false)
	if done():
		return
	for g in gates:
		_hang_gate(g)
	for q in beats:
		var s := SentryScript.new()
		s.main = main
		s.post = self
		s.beat = q
		s.home = q[0]
		s.home_radius = 30.0
		s.position = q[0] + Vector3.UP * 0.3
		s.set_meta("danger", danger)
		main.add_child(s)
		men.append(s)
	for q in keg_spots:
		var k := KegScript.new()
		k.main = main
		k.position = w(q)
		main.add_child(k)
		kegs.append(k)


func _stand_down() -> void:
	for e in men + kegs:
		if is_instance_valid(e):
			if "dead" in e:
				e.dead = true
			e.queue_free()
	men.clear()
	kegs.clear()
	if is_instance_valid(zed):
		zed.queue_free()
	for g in gates:
		if is_instance_valid(g.node) and not g.node.off:
			g.node.queue_free()
			g.node = null


# ---------------------------------------------------------------- being heard

func spotted(who: Node3D) -> void:
	who.wake()
	clean = false
	if loud or bell_node == null:
		return
	var to: Vector3 = (bell_spot - who.global_position) * Vector3(1, 0, 1)
	if not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(who.global_position + Vector3.UP, who.global_position + Vector3.UP + to * maxf(1.0 - 1.4 / maxf(to.length(), 1.5), 0.0), 1)).is_empty():
		# No bell he can get to. They've thought of that. They've given him a whistle.
		whistling = who
		whistle_t = 2.8
		main.hitmarks.shout("WHERE'S MY WHISTLE", who.global_position + Vector3.UP * 3.0)
		return
	if bell_node.get_meta("dumb", false):
		main.hud.toast("He's going for the bell. He's going to be very disappointed.", "quest", 4.0)
	elif main.might.told("stronghold_bell"):
		main.hud.toast("He's seen you, and he's running for the BELL. Stop him, or everybody knows.", "c_foe", 6.0)
	who.errand = bell_spot + (who.global_position - bell_spot).normalized() * Vector3(1, 0, 1) * 1.3
	who.errand_done = _bong


func hear(at: Vector3) -> void:
	for s in men:
		if is_instance_valid(s) and s.has_method("hear"):
			s.hear(at)


func _bong(by_mouth := false) -> void:
	if loud or not inside:
		return
	if bell_node.get_meta("dumb", false) and not by_mouth:
		main.play_sfx("tick")
		main.hitmarks.shout("THUP", bell_spot + Vector3.UP * 2.6)
		return
	loud = true
	clean = false
	main.play_sfx("horn" if by_mouth else "toll")
	main.shake_camera(0.2)
	main.hud.toast("%s Everybody's up." % ("He's found his whistle!" if by_mouth else "The bell!"), "c_foe", 5.0)
	for s in men:
		if is_instance_valid(s) and not s.dead and s.has_method("wake"):
			s.wake()
	for i in 2 + danger / 3:
		var e: Node3D = PirateScript.new() if i % 3 != 2 else MusketeerScript.new()
		e.main = main
		e.home = main.player.global_position
		e.home_radius = 16.0
		e.position = w(front) + Vector3(cos(i * 2.1), 0.3, sin(i * 2.1)) * 1.6
		e.set_meta("danger", danger)
		e.add_to_group("boarders")
		main.add_child(e)
		men.append(e)
	main.shore.stay = false
	if is_instance_valid(dozing):
		_rouse(false)


# ---------------------------------------------------------------- whatever's at the bottom

func meet(boss: Node3D, wake: Callable) -> void:
	## If nobody's rung the bell, it's asleep.
	on_wake = wake
	if loud:
		wake.call()
		return
	dozing = boss
	_still.call_deferred(boss)
	zed = Label3D.new()
	zed.text = "z Z z"
	zed.font_size = 130
	zed.outline_size = 34
	zed.pixel_size = 0.007
	zed.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	zed.modulate = Color(0.86, 0.92, 1.0)
	zed.outline_modulate = Color(0.12, 0.14, 0.24)
	main.add_child(zed)
	main.last_struck = null
	main.hud.show_message("It's asleep. Nobody's rung the bell.", 3.0)


func _still(boss: Node3D) -> void:
	if is_instance_valid(boss) and boss == dozing:
		boss.set_physics_process(false)
		boss.set_process(false)


func _rouse(by_you: bool) -> void:
	var b := dozing
	dozing = null
	if is_instance_valid(zed):
		zed.queue_free()
	if not is_instance_valid(b):
		return
	b.set_physics_process(true)
	b.set_process(true)
	if by_you:
		b.health = maxi(int(b.health * 0.72), 1)
		main.hitmarks.shout("WAKEY WAKEY", b.global_position + Vector3.UP * 3.4)
		main.play_sfx("boom")
		main.shake_camera(0.5)
		var g: Node = b.get_node_or_null("Guard")
		if g != null:
			g._break()
		main.renown.count("wakey")
	if on_wake.is_valid():
		on_wake.call()


func _physics_process(delta: float) -> void:
	if not inside:
		return
	t += delta
	if not main.in_cave:
		inside = false
		_stand_down()
		return
	if is_instance_valid(whistling) and not loud:
		if whistling.dead or whistling.mode == "staggered":
			whistling = null
		else:
			whistle_t -= delta
			if whistle_t <= 0.0:
				whistling = null
				main.play_sfx("squawk")
				_bong(true)
	if is_instance_valid(dozing):
		if is_instance_valid(zed):
			zed.global_position = dozing.global_position + Vector3(0.6 * sin(t), 3.6 + 0.4 * fmod(t, 1.6), 0)
			zed.modulate.a = 1.0 - fmod(t, 1.6) / 2.2
		if main.last_struck == dozing and main.struck_t > 0.0:
			_rouse(true)
		elif dozing.global_position.distance_to(main.player.global_position) < 2.3 and main.player.roll_timer > 0.0:
			_rouse(false)
