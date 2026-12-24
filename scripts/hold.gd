extends "res://scripts/dungeon.gd"
## The Impound: what they took off people who couldn't pay, in a wreck under Hookspire.
##
## Layout (local x/z, floor at y = 0):
##   A  the way in    (0, 0)     14 x 14
##   B  the drop      (0, -26)   18 x 28   two rings, no bridge; and a way round it, from the crane well
##   C  the shelves   (0, -54)   20 x 20   a high ledge, a bell, and a chute that comes out over the den
##   D  the big shelf (0, -80)   24 x 24   through a gate, or down the chute: the Barnacle King

const BarnacleScript = preload("res://scripts/barnacle.gd")

const R_ORIGIN := Vector3(700, 300, 1300)
const BOSS_HP := 28

var boss: Node3D
var last_safe := Vector3(0, 0.3, -14)


func _ready() -> void:
	position = R_ORIGIN
	den_at = Vector3(0, 0, -80)
	den_half = 13.0
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	kit = Kit.make(self, "hold")
	kit.build()
	_room(Vector2(0, 0), Vector2(14, 14), {"n": 4.0})
	_corridor(Vector2(0, -7), Vector2(0, -12), 4.0)
	_chasm_hall()
	_corridor(Vector2(0, -40), Vector2(0, -44), 4.0)
	_room(Vector2(0, -54), Vector2(20, 20), {"s": 4.0, "n": 4.0})
	_corridor(Vector2(0, -64), Vector2(0, -68), 4.0)
	_room(Vector2(0, -80), Vector2(24, 24), {"s": 4.0})

	for p in [Vector3(-6.4, 3, 4), Vector3(6.4, 3, 4), Vector3(-8.4, 3, -16), Vector3(8.4, 3, -16),
			Vector3(-8.4, 3, -37), Vector3(8.4, 3, -37), Vector3(9.4, 3, -48), Vector3(9.4, 3, -60),
			Vector3(-11.4, 3, -72), Vector3(11.4, 3, -72), Vector3(-11.4, 3, -88), Vector3(11.4, 3, -88)]:
		_torch(p)
	_glyph(Vector3(0, 0.05, 4.5))
	main.add_interactable(to_global(Vector3(0, 0.5, 4.5)), 2.0, "E  Back up", main.exit_hold)
	main._sign(body, Vector3(3.5, 0, 5.5), "\"The Impound\"\nGoods held against rent: 1 anchor, 14 boats, a piano, somebody's gran's chair (with gran).\nCollection by appointment. There are no appointments.")

	watch = StrongholdScript.new()
	watch.main = main
	watch.den = self
	watch.title = "The Impound"
	watch.cleared = "hold_cleared"
	watch.danger = 3
	add_child(watch)
	watch.beat([Vector3(-6, 0, -36.4), Vector3(6, 0, -36.4)])
	watch.beat([Vector3(5, 0, -48), Vector3(5, 0, -60)])
	watch.beat([Vector3(-1.6, 0, -60.4), Vector3(-1.6, 0, -47.6), Vector3(6.4, 0, -54)])
	watch.beat([Vector3(2.6, 0, -62), Vector3(-2.6, 0, -62)])
	watch.bell(Vector3(8.2, 0, -51.0), -PI * 0.5)
	watch.gate(Vector3(0, 0, -65.6))
	watch.keg_spots = [Vector3(3.6, 0, -62.4), Vector3(-3.0, 0, -62.6), Vector3(7.6, 0, -58), Vector3(-6.5, 0, -14.4)]
	watch.ledge(Vector3(-11.4, 4.6, -73.6), Vector3(-8.0, 4.6, -69.0))
	watch.link(Vector3(-8.6, 4.0, -58.6), Vector3(-9.6, 4.6, -70.4), "E  Down the laundry chute", "E  Up the laundry chute")
	# Other people's things, with numbers on.
	watch.desk(Vector3(-4.8, 0, 0.4), PI * 0.5)
	watch.piece("pl_rowboat", Vector3(4.9, 0, -2.6), 0.2, 1.0, Vector3(1.4, 0.7, 3.4))
	watch.ticket(Vector3(4.9, 1.3, -2.6), "No. 9.  BOAT.  Owed: 4")
	watch.piece("rm_armchair", Vector3(-4.6, 0, -4.8), 0.8, 1.05, Vector3(0.9, 0.9, 0.8), {}, "room")
	watch.ticket(Vector3(-4.6, 1.5, -4.8), "No. 31.  CHAIR.\nGRAN COLLECTED.")
	watch.piece("pl_rowboat", Vector3(1.4, 0, -54.0), 0.0, 1.0, Vector3(1.4, 0.7, 3.4))
	watch.piece("pl_rowboat", Vector3(1.4, 0.62, -54.2), 0.35, 1.0)
	watch.ticket(Vector3(1.4, 2.0, -54.0), "No. 10 to 22.  BOATS")
	watch.piece("rm_dresser", Vector3(9.1, 0, -47.0), -PI * 0.5, 1.05, Vector3(1.5, 1.6, 0.6), {}, "room")
	watch.piece("rm_pendulum", Vector3(9.3, 0, -55.2), -PI * 0.5, 1.0, Vector3(0.7, 2.0, 0.5), {}, "room")
	watch.ticket(Vector3(8.8, 2.4, -55.2), "No. 40.  CLOCK.\nSTILL GOING.")
	watch.piece("anchor_iron", Vector3(8.8, 0.2, -60.8), 0.5, 1.1, Vector3(1.0, 1.2, 0.6))
	watch.ticket(Vector3(8.4, 1.9, -60.8), "No. 1.  ANCHOR.  (Whole boat attached.)")
	watch.piece("rm_wardrobe", Vector3(-4.2, 0, -63.4), 0.0, 1.0, Vector3(1.4, 2.0, 0.7), {}, "room")
	watch.files(Vector3(6.4, 0, -45.0))
	for q in [Vector3(-11.3, 0, -84.0), Vector3(11.3, 0, -76.0), Vector3(11.3, 0, -84.0)]:
		watch.files(q, PI * 0.5 if q.x < 0.0 else -PI * 0.5)
	for q in [[Vector3(-4.2, 3.7, -6.1), 0.0], [Vector3(4.6, 4.2, -63.0), 0.0], [Vector3(-4.4, 4.8, -90.9), 0.0], [Vector3(4.4, 4.8, -90.9), 0.0]]:
		watch.banner(q[0], q[1])

	_ledge_hall()
	if main.hold_cleared:
		_spawn_prize_r()
	fight = "idle"


func _ring(post_base: Vector3, land: Vector3, face_toward: Vector3) -> void:
	kit.ring_post(post_base, face_toward)
	var cs := CollisionShape3D.new()
	cs.shape = main._cyl_shape(0.18, 2.4)
	cs.position = post_base + Vector3(0, 1.2, 0)
	body.add_child(cs)
	main.rope.add_point(to_global(post_base + Vector3(0, 3.15, 0)), to_global(land))


func _chasm_hall() -> void:
	# Room B: walls like a 18 x 28 room, but the floor only covers the two ends.
	var x0 := -9.0
	var x1 := 9.0
	var z0 := -40.0
	var z1 := -12.0
	_box(Vector3(19, 1, 6.5), Vector3(0, -0.5, -15.25))
	_box(Vector3(19, 1, 6.5), Vector3(0, -0.5, -36.75))
	_box(Vector3(19, 1, 29), Vector3(0, H + 0.5, -26))
	_wall_x(z0, x0, x1, 4.0)
	_wall_x(z1, x0, x1, 4.0)
	_wall_z(x0, z0, z1, 0.0)
	_wall_z(x1, z0, z1, 0.0)
	_box(Vector3(19, 1, 17), Vector3(0, -14.5, -26))
	for x in [x0, x1]:
		_box(Vector3(1, 14, 17), Vector3(x, -7.0, -26))
	for z in [-18.3, -33.7]:
		_box(Vector3(18, 14, 0.6), Vector3(0, -7.5, z))
	# A drowned mast in the middle of the drop: its fighting top has a ring on it.
	var pillar := Vector3(-2.5, 0, -26)
	_box(Vector3(3.2, 15, 3.2), Vector3(pillar.x, -7.5, pillar.z))
	_ring(pillar + Vector3(-0.9, 0, -0.9), pillar + Vector3(0.2, 0.25, 0.6), Vector3(0, 0, -14))
	# The far ring hangs from a beam above the far ledge.
	_box(Vector3(18, 0.6, 0.6), Vector3(0, 7.0, -37.5))
	_ring(Vector3(2.5, 0, -38.6), Vector3(2.5, 0.25, -36.2), pillar)
	main._sign(body, Vector3(4.5, 0, -14.5), "No bridge. There was a bridge. It's been impounded.\nThrow a rope to the ring (X), jump, and climb (E).")


func _ledge_hall() -> void:
	# Room C: a tall ledge along the west wall holds the key chest.
	var top := 4.0
	_box(Vector3(6, top, 12), Vector3(-7, top * 0.5, -54))
	for k in 3:
		_box(Vector3(6.1, 0.15, 0.2), Vector3(-7, 1.2 + k * 1.6, -48.1))
	_ring(Vector3(-4.6, top, -51.5), Vector3(-5.7, top + 0.25, -53.2), Vector3(5, 0, -50))
	main._chest(to_global(Vector3(-8, top, -55)), "hold_key", "glass", 60)
	main._sign(body, Vector3(6.5, 0, -46), "Shelf 4 is for UNCLAIMED. Shelf 4 is all of them.\nLaundry goes down the chute at the back. Not people. We've been asked to say.")


func _process(_delta: float) -> void:
	if not main.in_cave:
		abandon_fight()
		return
	if main.state != "play":
		return
	var p: CharacterBody3D = main.player
	var lp := to_local(p.global_position)
	if absf(lp.x) > 30.0 or lp.z > 10.0 or lp.z < -100.0:
		return
	if p.is_on_floor() and lp.y > -0.5 and lp.y < 1.0 and (lp.z > -18.0 or lp.z < -34.0):
		last_safe = lp + Vector3(0, 0.3, 0)
		if lp.z > -18.0:
			last_safe.z = minf(last_safe.z, -14.0)
		elif lp.z > -40.0:
			last_safe.z = maxf(last_safe.z, -37.5)
	if lp.y < -5.0 and lp.z < -17.0 and lp.z > -35.0:
		main._teleport(to_global(last_safe), main.cam_rig.yaw)
		p.take_damage(1, Vector3.ZERO, true)
		main.hud.show_message("Splash! Back up you go.", 1.5)
		return
	if fight == "idle" and not main.hold_cleared and lp.z < -70.0 and lp.y > -2.0 and absf(lp.x) < 13.0:
		_start_boss_r()
	elif fight == "on":
		if is_instance_valid(boss) and not boss.dead:
			main.hud.set_boss("The Barnacle King", float(boss.health) / BOSS_HP)
		else:
			_win_r()


func _clear_den() -> void:
	super._clear_den()
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null


func _start_boss_r() -> void:
	fight = "on"
	var centre := to_global(Vector3(0, 0, -82))
	var b := BarnacleScript.new()
	b.main = main
	b.home = centre
	b.home_radius = 9.0
	b.health = BOSS_HP
	b.max_health = BOSS_HP
	b.position = centre + Vector3(0, 0.5, 0)
	main.add_child(b)
	boss = b
	watch.meet(b, func():
		_shut_in(-67.5)
		main.hud.show_message("The Barnacle King!\nBlades bounce off. Block its claw (F) or shove it (Q), and while it reels get a rope on a plate (X) and PULL.", 4.5))


func _win_r() -> void:
	fight = "done"
	main.hold_cleared = true
	main.glass += 150
	main.hud.set_boss("", 0.0)
	main.play_sfx("win")
	main.hud.show_message("Everybody's boats are going back to them, and so's the piano. +150 doubloons\nThey won't forget it: every isle's that bit more on your side.", 5.0)
	if is_instance_valid(shutter):
		var tw := shutter.create_tween()
		tw.tween_property(shutter, "position:y", 4.5, 0.8)
		tw.tween_callback(shutter.queue_free)
	_spawn_prize_r()
	main.save_game()


func _spawn_prize_r() -> void:
	main._chest(to_global(Vector3(0, 0, -88)), "hold_prize", "heart_container", 0)
	_safe(Vector3(4.2, 0, -90.0), "hold", 260, "Storage fees. They've been charging people to keep the things they took off them.")
	_glyph(Vector3(0, 0.05, -76))
	main.add_interactable(to_global(Vector3(0, 0.5, -76)), 2.0, "E  Back up", main.exit_hold)


func ways_in() -> void:
	var isl: Dictionary = main.lease._isle("Hookspire")
	watch.way_in(isl, 1.95, "E  Down the old crane well", "E  Up the crane well", Vector3(-7.2, 0, -38.4), "hole")
	watch.way_in(isl, 0.35, "E  In by the water gate", "E  Out by the water gate", Vector3(8.6, 0, -61.0), "slab")
