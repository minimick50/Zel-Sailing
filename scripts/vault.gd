extends "res://scripts/dungeon.gd"
## The Records Office: every lease they've ever written, in the dry end of a drowned vault under Ruin
## Isle, and a very large beetle for the ones they'd sooner lost.
##
## Layout (local x/z, floor at y = 0):
##   A  the way in    (0, 0)      14 x 14
##   B  the desk      (0, -20)    18 x 16   a cracked wall north, and a grating up in the corner
##   C  the pit hall  (0, -44)    20 x 24   a pit, a ring in the ceiling, and the bridge winch on the far side
##   D  the wet files (-22, -52)  12 x 12   a drain from outside, and a paper chute
##   E  the shredder  (0, -74)    24 x 24   through a gate, down the chute, or in at the top

const CrackRockScript = preload("res://scripts/crackrock.gd")
const IronshellScript = preload("res://scripts/ironshell.gd")

const V_ORIGIN := Vector3(700, 300, 1000)

var bridge: Node3D
var boss: Node3D
var bomb_timer := 6.0
var adds_spawned := false


func _ready() -> void:
	position = V_ORIGIN
	den_at = Vector3(0, 0, -74)
	den_half = 13.0
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	kit = Kit.make(self, "vault")
	kit.build()
	_room(Vector2(0, 0), Vector2(14, 14), {"n": 4.0})
	_corridor(Vector2(0, -7), Vector2(0, -12), 4.0)
	_room(Vector2(0, -20), Vector2(18, 16), {"s": 4.0, "n": 4.0})
	_corridor(Vector2(0, -28), Vector2(0, -32), 4.0)
	_pit_hall()
	_corridor(Vector2(-10, -52), Vector2(-16, -52), 4.0)
	_room(Vector2(-22, -52), Vector2(12, 12), {"e": 4.0})
	_corridor(Vector2(0, -56), Vector2(0, -62), 4.0)
	_room(Vector2(0, -74), Vector2(24, 24), {"s": 4.0})

	for p in [Vector3(-6.4, 3, 4), Vector3(6.4, 3, 4), Vector3(-8.4, 3, -16), Vector3(8.4, 3, -24),
			Vector3(-9.4, 3, -36), Vector3(9.4, 3, -36), Vector3(9.4, 3, -52), Vector3(-27.4, 3, -52),
			Vector3(-11.4, 3, -66), Vector3(11.4, 3, -66), Vector3(-11.4, 3, -82), Vector3(11.4, 3, -82)]:
		_torch(p)
	_glyph(Vector3(0, 0.05, 4.5))
	main.add_interactable(to_global(Vector3(0, 0.5, 4.5)), 2.0, "E  Back outside", main.exit_vault)
	main._sign(body, Vector3(3.5, 0, 5.5), "\"The Records Office\"\nLeases A to M on your left. Leases N to Z are wet.\nDocuments for shredding go to the far end. Stand well back from the shredder.")
	for p in [Vector3(-4, 0.6, -3), Vector3(4, 0.6, -3)]:
		main.spawn_pickup("bomb", 3, to_global(p))

	if not main.vault_wall_open:
		var cr := CrackRockScript.new()
		cr.main = main
		cr.radius = 2.4
		cr.position = to_global(Vector3(0, 0, -28.6))
		cr.on_blast = func():
			main.vault_wall_open = true
			main.hud.show_message("The cracked wall crumbles!", 2.5)
			main.save_game()
		main.add_child.call_deferred(cr)
	main._chest(to_global(Vector3(-25, 0, -52)), "vault_key", "glass", 60)
	watch = StrongholdScript.new()
	watch.main = main
	watch.den = self
	watch.title = "The Records Office"
	watch.cleared = "vault_cleared"
	watch.danger = 3
	add_child(watch)
	watch.beat([Vector3(-5, 0, -16), Vector3(5, 0, -16), Vector3(5, 0, -24), Vector3(-5, 0, -24)])
	watch.beat([Vector3(1.4, 0, -25.4), Vector3(1.4, 0, -14.6)])
	watch.beat([Vector3(-6, 0, -34.4), Vector3(6, 0, -34.4)])
	watch.beat([Vector3(-6, 0, -53.4), Vector3(6, 0, -53.4)])
	watch.beat([Vector3(-19, 0, -50), Vector3(-19, 0, -55)])
	watch.bell(Vector3(-7.6, 0, -37.8), PI * 0.5)
	watch.gate(Vector3(0, 0, -59))
	watch.keg_spots = [Vector3(3.4, 0, -54.8), Vector3(-3.4, 0, -54.8), Vector3(-7, 0, -25), Vector3(-24, 0, -47.6)]
	watch.ledge(Vector3(5.4, 4.6, -27.3), Vector3(8.4, 4.6, -23.4))
	watch.ring(Vector3(4.6, 7.4, -23.4), Vector3(6.6, 4.8, -24.4))
	watch.ledge(Vector3(6.4, 4.6, -36.2), Vector3(9.4, 4.6, -32.7))
	watch.link(Vector3(7.6, 4.6, -26.4), Vector3(8.4, 4.6, -33.6), "E  Through the grating", "E  Back through the grating")
	watch.ring(Vector3(0, 7.2, -44), Vector3(0, 0.3, -49.4))
	watch.ledge(Vector3(-11.4, 4.6, -67.6), Vector3(-8.0, 4.6, -62.8))
	watch.link(Vector3(-26.4, 0, -56.6), Vector3(-9.6, 4.6, -64.0), "E  Up the paper chute", "E  Down the paper chute")
	# Leases, A to Z, in aisles. Good for reading in. Better for standing behind.
	watch.desk(Vector3(-4.6, 0, -1.4), PI * 0.5)
	watch.piece("ls_board", Vector3(4.6, 0, -6.2), PI, 1.0, Vector3(1.4, 2.0, 0.3), {7: Leases.RED})
	for x in [-2.7, 3.3]:
		for z in [-18.8, -21.2]:
			watch.files(Vector3(x, 0, z), PI * 0.5)
	for q in [["A - F", Vector3(-2.7, 2.65, -17.4)], ["G - M", Vector3(3.3, 2.65, -17.4)], ["N - Z  (WET)", Vector3(-5.4, 2.4, -46.4)]]:
		watch.ticket(q[1], q[0])
	watch.files(Vector3(-22.6, 0, -49.4), PI * 0.5)
	watch.files(Vector3(-22.6, 0, -54.6), PI * 0.5)
	for q in [Vector3(-11.3, 0, -72.0), Vector3(-11.3, 0, -77.0), Vector3(11.3, 0, -72.0), Vector3(11.3, 0, -77.0)]:
		watch.files(q, PI * 0.5 if q.x < 0.0 else -PI * 0.5)
	# What's left of last week's.
	for k in 26:
		var a := k * 2.4
		var bit := Toon.add(self, Toon.box(Vector3(0.34, 0.012, 0.10)), Color(0.93, 0.90, 0.80), Vector3(cos(a) * (1.2 + 0.32 * k), 0.03 + 0.004 * (k % 4), -76.0 + sin(a) * (1.0 + 0.28 * k)), Vector3(0, k * 47.0, 0))
		bit.visibility_range_end = 34.0
	for q in [[Vector3(-4.0, 3.7, -6.2), 0.0], [Vector3(5.6, 4.0, -55.0), 0.0], [Vector3(-5.6, 4.0, -55.0), 0.0], [Vector3(-4.4, 4.6, -84.9), 0.0], [Vector3(4.4, 4.6, -84.9), 0.0]]:
		watch.banner(q[0], q[1])
	_build_bridge()
	for p in [Vector3(-6, 0, -68), Vector3(6, 0, -68), Vector3(-6, 0, -80), Vector3(6, 0, -80)]:
		_box(Vector3(1.6, H, 1.6), Vector3(p.x, H * 0.5, p.z))
	if main.vault_cleared:
		_spawn_vault_prize()
	fight = "idle"


func _pit_hall() -> void:
	# Like _room, but the floor has a wide pit across the middle (z -40 .. -48).
	var x0 := -10.0
	var x1 := 10.0
	var z0 := -56.0
	var z1 := -32.0
	_box(Vector3(21, 1, 9), Vector3(0, -0.5, -36))
	_box(Vector3(21, 1, 9), Vector3(0, -0.5, -52))
	_box(Vector3(21, 1, 25), Vector3(0, H + 0.5, -44))
	_wall_x(z0, x0, x1, 4.0)
	_wall_x(z1, x0, x1, 4.0)
	_wall_z(x1, z0, z1, 0.0)
	# West wall of the pit hall has a doorway to the key room at z = -52.
	_wall_z(x0, -56.0, -48.0, 4.0)
	_box(Vector3(1, H, 16), Vector3(x0, H * 0.5, -40))
	# The pit: deep walls, and water at y = -9 that the kit draws.
	_box(Vector3(21, 1, 9), Vector3(0, -12.5, -44))
	for x in [x0, x1]:
		_box(Vector3(1, 12, 9), Vector3(x, -6.0, -44))
	for z in [-40.2, -47.8]:
		_box(Vector3(20, 12, 0.6), Vector3(0, -6.5, z))
	main._sign(body, Vector3(4.5, 0, -34.5), "BRIDGE DOWN FOR CLEANING. Wind it up yourself. The winch is on the other side.\n(There's a ring in the ceiling. Somebody's written MIND THE GAP under it.)")


func _build_bridge() -> void:
	bridge = StaticBody3D.new()
	bridge.collision_layer = 1
	bridge.position = Vector3(0, 0, -44)
	add_child(bridge)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(3.6, 1.0, 8.4)
	cs.shape = sh
	cs.position.y = -0.5
	bridge.add_child(cs)
	kit.piece_on(bridge, "dg_bridge")
	if main.vault_bridge:
		return
	bridge.position.y = -11.0
	# The winch is on the far side, which is just like them.
	var at := Vector3(3.6, 0, -49.8)
	var wood := Color(0.42, 0.30, 0.21)
	for x in [-0.42, 0.42]:
		Toon.add(self, Toon.box(Vector3(0.14, 1.1, 0.5)), wood, at + Vector3(x, 0.55, 0))
	Toon.add(self, Toon.cyl(0.20, 0.20, 0.8, 12), Color(0.80, 0.68, 0.45), at + Vector3(0, 0.85, 0), Vector3(0, 0, 90))
	Toon.add(self, Toon.cyl(0.03, 0.03, 0.6, 6), Color(0.3, 0.3, 0.34), at + Vector3(0.62, 0.85, 0.2), Vector3(90, 0, 0))
	_box(Vector3(1.0, 1.1, 0.6), at + Vector3(0, 0.55, 0))
	main.add_interactable(to_global(at), 2.0, "E  Wind the bridge up", func():
		main.vault_bridge = true
		main.play_sfx("win")
		main.hud.show_message("Up it comes, complaining.", 2.5)
		var tw := bridge.create_tween()
		tw.tween_property(bridge, "position:y", 0.0, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		main.save_game(), func(): return not main.vault_bridge)


func _process(delta: float) -> void:
	if not main.in_cave:
		abandon_fight()
		return
	if main.state != "play":
		return
	var lp := to_local(main.player.global_position)
	# in_cave is true in the other dungeons too.
	if absf(lp.x) > 32.0 or lp.z > 10.0 or lp.z < -90.0:
		return
	# Fell into the pit: back to the near edge, minus a heart-half.
	if lp.y < -5.0 and absf(lp.x) < 12.0 and lp.z < -38.0 and lp.z > -50.0:
		var back := Vector3(0, 0.3, -35.0) if lp.z > -44.0 or not main.vault_bridge else Vector3(0, 0.3, -53.0)
		main._teleport(to_global(back), main.cam_rig.yaw)
		main.player.take_damage(1, Vector3.ZERO, true)
		main.hud.show_message("Splash! Back up you go.", 1.5)
		return
	if fight == "idle" and not main.vault_cleared and lp.z < -64.0 and lp.y > -2.0 and absf(lp.x) < 13.0:
		_start_boss()
	elif fight == "on":
		if is_instance_valid(boss) and not boss.dead:
			if boss.health <= IronshellScript.MAX_HP / 2 and not adds_spawned:
				adds_spawned = true
				var c := to_global(Vector3(0, 0, -74))
				for k in 2:
					main.spawn_enemy(c + Vector3(-6 + k * 12, 1, 4), c, 9.0, Color(0.95, 0.5, 0.4))
				main.hud.show_message("The Ironshell calls for help!", 2.0)
		bomb_timer -= delta
		if bomb_timer <= 0.0:
			bomb_timer = 9.0
			if main.bombs < 3:
				var c2 := to_global(Vector3(randf_range(-8, 8), 0.6, -74 + randf_range(-6, 6)))
				main.spawn_pickup("bomb", 2, c2, true)
		var alive: bool = is_instance_valid(boss) and not boss.dead
		if not alive:
			var centre := to_global(Vector3(0, 0, -74))
			for e in get_tree().get_nodes_in_group("enemies"):
				var off: Vector3 = e.global_position - centre
				if absf(off.x) < 13.0 and absf(off.z) < 13.0 and absf(off.y) < 6.0:
					alive = true
					break
		if not alive:
			_vault_win()


func _clear_den() -> void:
	super._clear_den()
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	adds_spawned = false
	bomb_timer = 6.0


func _start_boss() -> void:
	fight = "on"
	var centre := to_global(Vector3(0, 0, -76))
	var b := IronshellScript.new()
	b.main = main
	b.home = centre
	b.home_radius = 10.0
	b.position = centre + Vector3(0, 1, 0)
	main.add_child(b)
	boss = b
	watch.meet(b, func():
		_shut_in(-62.0)
		main.hud.show_boss_card("The Ironshell", "They call it the shredder. Block it, trip it, or let it ram a pillar.", "Danger 3"))


func _vault_win() -> void:
	fight = "done"
	main.vault_cleared = true
	main.hud.set_boss("", 0.0)
	main.play_sfx("win")
	main.hud.show_message("Nothing's getting shredded today. You've got the delivery rota:\nevery isle's one supper easier to starve.", 5.0)
	if is_instance_valid(shutter):
		var tw := shutter.create_tween()
		tw.tween_property(shutter, "position:y", 4.5, 0.8)
		tw.tween_callback(shutter.queue_free)
	_spawn_vault_prize()
	main.save_game()


func _spawn_vault_prize() -> void:
	main._chest(to_global(Vector3(0, 0, -82)), "vault_prize", "big_bomb_bag", 0)
	_safe(Vector3(4.0, 0, -84.2), "vault", 260, "Leases. Hundreds of them, going back years. Under those, the petty cash. It isn't that petty.")
	_glyph(Vector3(0, 0.05, -70))
	main.add_interactable(to_global(Vector3(0, 0.5, -70)), 2.0, "E  Back outside", main.exit_vault)


func ways_in() -> void:
	var isl: Dictionary = main.lease._isle("Ruin Isle")
	watch.way_in(isl, 2.45, "E  Into the drain", "E  Out through the drain", Vector3(-26.2, 0, -48.0), "hole")
	watch.way_in(isl, -0.35, "E  In where the cover was", "E  Up and out", Vector3(9.6, 0, -64.0), "slab")
