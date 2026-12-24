extends Node3D
## The Counting House: where the rent goes. It's under Stone Isle, in what used to be somebody's workshop.
## Built far outside the sea so nothing on the islands notices the player down here.
##
## Layout (local x/z, floor at y = 0):
##   A  the way in    (0, 0)     14 x 14
##   B  the hall      (0, -20)   16 x 16   a bell, a barred gate north, and boards up in the rafters
##   C  the store     (-20, -20) 12 x 12   and a drain, from outside
##   D  the strongroom (0, -42)  20 x 20   through the gate, along the rafters, or in at the roof

const Toon = preload("res://scripts/toon.gd")
const Leases = preload("res://scripts/leases.gd")
const StrongholdScript = preload("res://scripts/stronghold.gd")
const QueenScript = preload("res://scripts/queen.gd")
const Kit = preload("res://scripts/dungeonkit.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")

const ORIGIN := Vector3(700, 300, 700)
const H := 9.0

var main: Node
var body: StaticBody3D
var watch: Node3D              # who's on, and whether they've heard you
var shutter: Node3D
var queen: Node
var fight := "idle"   # idle, on, done
var den_at := Vector3(0, 0, -42)
var den_half := 11.0
var kit: Node3D   # everything you see; see dungeonkit.gd


func _ready() -> void:
	position = ORIGIN
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	kit = Kit.make(self, "cave")
	kit.build()
	_room(Vector2(0, 0), Vector2(14, 14), {"n": 4.0})
	_corridor(Vector2(0, -7), Vector2(0, -12), 4.0)
	_room(Vector2(0, -20), Vector2(16, 16), {"s": 4.0, "w": 4.0, "n": 4.0})
	_corridor(Vector2(-8, -20), Vector2(-14, -20), 4.0)
	_room(Vector2(-20, -20), Vector2(12, 12), {"e": 4.0})
	_corridor(Vector2(0, -28), Vector2(0, -32), 4.0)
	_room(Vector2(0, -42), Vector2(20, 20), {"s": 4.0})

	for p in [Vector3(-6.4, 3, 4), Vector3(6.4, 3, 4), Vector3(-7.4, 3, -16), Vector3(7.4, 3, -24), Vector3(-25.4, 3, -20),
			Vector3(-9.4, 3, -36), Vector3(9.4, 3, -36), Vector3(-9.4, 3, -48), Vector3(9.4, 3, -48)]:
		_torch(p)
	# Exit glyph in the entry hall.
	_glyph(Vector3(0, 0.05, 4.5))
	main.add_interactable(to_global(Vector3(0, 0.5, 4.5)), 2.0, "E  Back outside", main.exit_cave)
	main._sign(body, Vector3(3.5, 0, 5.5), "\"The Counting House\"\nAll rents to the far end, please. Do NOT feed the toad. She's been fed.\nIn the event of anybody you don't know: ring the bell.")

	watch = StrongholdScript.new()
	watch.main = main
	watch.den = self
	watch.title = "The Counting House"
	watch.cleared = "cave_cleared"
	watch.danger = 2
	add_child(watch)
	watch.beat([Vector3(-4, 0, -4.5), Vector3(4, 0, -4.5)])
	watch.beat([Vector3(-5, 0, -15), Vector3(5, 0, -15), Vector3(5, 0, -25), Vector3(-5, 0, -25)])
	watch.beat([Vector3(3.4, 0, -26), Vector3(-3.4, 0, -26)])
	watch.beat([Vector3(-17, 0, -17), Vector3(-23, 0, -22)])
	watch.bell(Vector3(6.8, 0, -18.4), -PI * 0.5)
	watch.gate(Vector3(0, 0, -28))
	watch.keg_spots = [Vector3(-6.4, 0, -26.4), Vector3(-6.6, 0, -25.2), Vector3(2.4, 0, -14.6), Vector3(-18, 0, -24)]
	watch.ledge(Vector3(4.8, 4.6, -27.3), Vector3(7.6, 4.6, -23.4))
	watch.ring(Vector3(4.2, 7.5, -23.6), Vector3(5.9, 4.8, -24.4))
	watch.ledge(Vector3(6.2, 4.6, -36.4), Vector3(9.6, 4.6, -32.6))
	watch.link(Vector3(6.8, 4.6, -26.4), Vector3(8.4, 4.6, -33.6), "E  Along the pipe, on your elbows", "E  Back along the pipe")
	# It's an office. It's got a queue in it, with nobody in the queue.
	watch.files(Vector3(-6.4, 0, 0.6), PI * 0.5)
	watch.files(Vector3(-6.4, 0, -2.0), PI * 0.5)
	watch.piece("ls_board", Vector3(4.6, 0, -6.2), PI, 1.0, Vector3(1.4, 2.0, 0.3), {7: Leases.RED})
	for k in 3:
		watch.piece("ls_shackle", Vector3(5.6, 0, 1.6 - k * 1.5), 0.4 * k, 0.8)
	watch.files(Vector3(-1.25, 0, -20.0))
	watch.files(Vector3(1.25, 0, -20.0))
	watch.desk(Vector3(0, 0, -17.9), PI)
	watch.desk(Vector3(-2.3, 0, -22.2), 0.0)
	watch.piece("dg_sacks", Vector3(2.2, 0, -21.6), 0.4, 0.9)
	watch.files(Vector3(-25.4, 0, -18.4), PI * 0.5)
	watch.piece("dg_sacks", Vector3(-24.6, 0, -15.4), 1.2, 1.0)
	watch.piece("dg_sacks", Vector3(-20.4, 0, -25.0), 2.2, 1.1)
	watch.files(Vector3(-9.3, 0, -43.0), PI * 0.5)
	watch.files(Vector3(9.3, 0, -43.0), -PI * 0.5)
	for q in [[Vector3(-4.0, 3.7, -6.0), 0.0], [Vector3(4.0, 3.9, -27.0), 0.0], [Vector3(-4.0, 3.9, -27.0), 0.0], [Vector3(-3.4, 4.4, -50.9), 0.0], [Vector3(3.4, 4.4, -50.9), 0.0]]:
		watch.banner(q[0], q[1])
	main._chest(to_global(Vector3(-22, 0, -20)), "cave_key", "glass", 50)
	_build_boss_room()


func _box(size: Vector3, pos: Vector3) -> void:
	## Something solid. What it looks like is the kit's business.
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = pos
	body.add_child(cs)


func _wall_x(z: float, x0: float, x1: float, gap: float) -> void:
	# A wall running along x at depth z, with an optional centred doorway.
	var cx := (x0 + x1) * 0.5
	if gap <= 0.0:
		_box(Vector3(x1 - x0 + 1, H, 1), Vector3(cx, H * 0.5, z))
		return
	var lw := (x1 - x0 - gap) * 0.5
	_box(Vector3(lw + 0.5, H, 1), Vector3(x0 + lw * 0.5 - 0.25, H * 0.5, z))
	_box(Vector3(lw + 0.5, H, 1), Vector3(x1 - lw * 0.5 + 0.25, H * 0.5, z))
	_box(Vector3(gap, H - 4.0, 1), Vector3(cx, 4.0 + (H - 4.0) * 0.5, z))
	_box(Vector3(gap + 0.6, 0.4, 1.2), Vector3(cx, 4.0, z))


func _wall_z(x: float, z0: float, z1: float, gap: float) -> void:
	var cz := (z0 + z1) * 0.5
	if gap <= 0.0:
		_box(Vector3(1, H, z1 - z0 + 1), Vector3(x, H * 0.5, cz))
		return
	var lw := (z1 - z0 - gap) * 0.5
	_box(Vector3(1, H, lw + 0.5), Vector3(x, H * 0.5, z0 + lw * 0.5 - 0.25))
	_box(Vector3(1, H, lw + 0.5), Vector3(x, H * 0.5, z1 - lw * 0.5 + 0.25))
	_box(Vector3(1, H - 4.0, gap), Vector3(x, 4.0 + (H - 4.0) * 0.5, cz))
	_box(Vector3(1.2, 0.4, gap + 0.6), Vector3(x, 4.0, cz))


func _room(c: Vector2, size: Vector2, gaps: Dictionary) -> void:
	var x0 := c.x - size.x * 0.5
	var x1 := c.x + size.x * 0.5
	var z0 := c.y - size.y * 0.5
	var z1 := c.y + size.y * 0.5
	_box(Vector3(size.x + 1, 1, size.y + 1), Vector3(c.x, -0.5, c.y))
	_box(Vector3(size.x + 1, 1, size.y + 1), Vector3(c.x, H + 0.5, c.y))
	_wall_x(z0, x0, x1, gaps.get("n", 0.0))
	_wall_x(z1, x0, x1, gaps.get("s", 0.0))
	_wall_z(x0, z0, z1, gaps.get("w", 0.0))
	_wall_z(x1, z0, z1, gaps.get("e", 0.0))


func _corridor(a: Vector2, b: Vector2, w: float) -> void:
	var c := (a + b) * 0.5
	if absf(a.x - b.x) < 0.01:
		var len := absf(a.y - b.y)
		_box(Vector3(w + 1, 1, len), Vector3(c.x, -0.5, c.y))
		_box(Vector3(w + 2, 1, len), Vector3(c.x, 4.5, c.y))
		_box(Vector3(1, 4.0, len), Vector3(c.x - w * 0.5 - 0.5, 2.0, c.y))
		_box(Vector3(1, 4.0, len), Vector3(c.x + w * 0.5 + 0.5, 2.0, c.y))
	else:
		var len := absf(a.x - b.x)
		_box(Vector3(len, 1, w + 1), Vector3(c.x, -0.5, c.y))
		_box(Vector3(len, 1, w + 2), Vector3(c.x, 4.5, c.y))
		_box(Vector3(len, 4.0, 1), Vector3(c.x, 2.0, c.y - w * 0.5 - 0.5))
		_box(Vector3(len, 4.0, 1), Vector3(c.x, 2.0, c.y + w * 0.5 + 0.5))


func _torch(p: Vector3) -> void:
	kit.torch(p)


func _glyph(p: Vector3) -> void:
	kit.way_out(p)


func _build_boss_room() -> void:
	# Pillars for a bit of cover.
	for p in [Vector3(-5, 0, -38), Vector3(5, 0, -38), Vector3(-5, 0, -46), Vector3(5, 0, -46)]:
		_box(Vector3(1.4, H, 1.4), Vector3(p.x, H * 0.5, p.z))
	if main.cave_cleared:
		_spawn_prize()
		return
	fight = "idle"


func _process(_delta: float) -> void:
	if not main.in_cave:
		abandon_fight()
	elif fight == "idle" and not main.cave_cleared and main.state == "play":
		var lp := to_local(main.player.global_position)
		if lp.z < -34.0 and lp.y > -2.0:
			_start_fight()
	elif fight == "on":
		var d := to_global(Vector3(0, 0, -42))
		var alive := false
		for e in get_tree().get_nodes_in_group("enemies"):
			var off: Vector3 = e.global_position - d
			if absf(off.x) < 11.0 and absf(off.z) < 11.0 and absf(off.y) < 6.0:
				alive = true
				break
		if not alive and not is_instance_valid(queen):
			_win()


func abandon_fight() -> void:
	## Knocked out mid-fight: open the shutter and clear the den, so you can walk back in and start again.
	if fight != "on":
		return
	fight = "idle"
	if is_instance_valid(shutter):
		shutter.queue_free()
	_clear_den()
	main.hud.set_boss("", 0.0)


func _clear_den() -> void:
	if is_instance_valid(queen):
		queen.queue_free()
	queen = null
	var c := to_global(den_at)
	for e in get_tree().get_nodes_in_group("enemies"):
		var off: Vector3 = e.global_position - c
		if absf(off.x) < den_half and absf(off.z) < den_half and absf(off.y) < 20.0:
			e.queue_free()


func _shut_in(z: float) -> void:
	## Bars, across the way you came in.
	shutter = StaticBody3D.new()
	shutter.collision_layer = 1
	shutter.position = Vector3(0, 4.5, z)
	add_child(shutter)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(4.2, 4.0, 0.6)
	cs.shape = sh
	cs.position.y = 2.0
	shutter.add_child(cs)
	kit.bars(shutter)
	var tw := shutter.create_tween()
	tw.tween_property(shutter, "position:y", 0.0, 0.4)
	main.play_sfx("boom")
	main.shake_camera(0.4)


func _start_fight() -> void:
	fight = "on"
	var centre := to_global(Vector3(0, 0, -44))
	var q := QueenScript.new()
	q.main = main
	q.player = main.player
	q.home = centre
	q.home_radius = 8.5
	q.size = 2.6
	q.color = Color(0.95, 0.4, 0.7)
	q.damage = 2
	q.position = centre + Vector3(0, 6 if watch.loud else 1.6, 0)
	main.add_child(q)
	queen = q
	watch.meet(q, func():
		_shut_in(-32.0)
		main.hud.show_boss_card("The Bogtoad Mother", "She's on the payroll. She doesn't know.", "Danger 2"))


func _win() -> void:
	fight = "done"
	main.cave_cleared = true
	main.play_sfx("win")
	main.hud.show_message("That's the night watchman. Now, about that safe.\nEvery lease costs a quarter less, with nobody to do the sums.", 5.0)
	if is_instance_valid(shutter):
		var tw := shutter.create_tween()
		tw.tween_property(shutter, "position:y", 4.5, 0.8)
		tw.tween_callback(shutter.queue_free)
	_spawn_prize()
	main.save_game()


func _spawn_prize() -> void:
	main._chest(to_global(Vector3(0, 0, -47)), "cave_prize", "heart_container", 0)
	_safe(Vector3(3.6, 0, -49.6), "cave", 220, "Everybody's rent, in little bags with their names on. You'll see they get it. Most of it.")
	_glyph(Vector3(0, 0.05, -40))
	main.add_interactable(to_global(Vector3(0, 0.5, -40)), 2.0, "E  Back outside", main.exit_cave)


func _safe(p: Vector3, id: String, coin: int, words: String) -> void:
	## What they were all guarding.
	var n := Node3D.new()
	n.position = p
	add_child(n)
	Beasts._scenery(n, "isle", DressScript.BASE, "ls_safe", Vector3.ZERO, 0.0, 1.15, {})
	_box(Vector3(1.3, 1.6, 1.1), p + Vector3(0, 0.8, 0))
	main.add_interactable(to_global(p + Vector3(0, 0.6, -0.2)), 2.4, "E  Open the safe", func():
		main.landed["safe:" + id] = 1
		main.glass += coin
		main.play_sfx("win")
		main.spawn_burst(to_global(p + Vector3.UP * 1.4), Color(1, 0.86, 0.4), 40, 0.16)
		main.save_game()
		main.open_dialog("", [words, "(+%d doubloons)" % coin]), func(): return not main.landed.has("safe:" + id))


func ways_in() -> void:
	## Once there's an isle to have holes in it.
	var isl: Dictionary = main.lease._isle("Stone Isle")
	watch.way_in(isl, 2.75, "E  Into the drain", "E  Out through the drain", Vector3(-24.4, 0, -24.4), "hole")
	watch.way_in(isl, -1.15, "E  Down the hole you made", "E  Up and out", Vector3(-7.6, 0, -34.0), "crack")
