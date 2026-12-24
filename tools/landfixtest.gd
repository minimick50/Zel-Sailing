extends Node
## Fights you can walk back into, rooms that keep to themselves, and other ways the land game used to get stuck.
## args: a list of parts to run (cave vault hold reload raid arena gun small spots), default all.
const OUT := "/tmp/claude-0/s/611976034616/scratchpad/wt/_out/landfix/"
var main
var p
var bad := 0


func ok(what: String, good: bool) -> void:
	print("[landfix] ", "ok    " if good else "FAIL  ", what)
	if not good:
		bad += 1


func boot(fresh := true) -> void:
	if fresh:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	if main != null:
		main.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	p = main.player
	await wait(0.5)


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func shut_up() -> void:
	for i in 40:
		if main.state != "dialog":
			return
		main.hud.dialog_chars = 9999.0
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame


func tap(a: String) -> void:
	await get_tree().process_frame
	Input.action_press(a)
	await frames(2)
	Input.action_release(a)
	await frames(1)


func die() -> void:
	p.invuln = 0.0
	p.roll_timer = 0.0
	p.health = 1     # no single blow can finish you from full health any more
	p.take_damage(99, Vector3.FORWARD, true)
	var t := 0.0
	while main.died_timer >= 0.0 and t < 12.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	await frames(3)


func foes_in(room: Node3D) -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		var off: Vector3 = e.global_position - room.to_global(room.den_at)
		if absf(off.x) < 13.0 and absf(off.z) < 13.0 and absf(off.y) < 20.0 and not e.is_queued_for_deletion():
			# A toad from the next room may have followed you in. It doesn't live here.
			var lives: Variant = e.get("home")
			if lives is Vector3 and lives != Vector3.ZERO and (lives - room.to_global(room.den_at)).length() > 14.0:
				continue
			n += 1
	return n


func walk_in(room: Node3D, from_z: float, to_z: float) -> bool:
	## On foot through the doorway, not by teleport.
	p.global_position = room.to_global(Vector3(0, 0.3, from_z))
	p.velocity = Vector3.ZERO
	main.cam_rig.yaw = 0.0
	p.input_lock = 0.0
	Input.action_press("move_forward")
	var t := 0.0
	while t < 5.0 and room.to_local(p.global_position).z > to_z:
		main.cam_rig.yaw = 0.0
		p.invuln = 1.0
		await get_tree().process_frame
		t += get_process_delta_time()
	Input.action_release("move_forward")
	await frames(3)
	return room.to_local(p.global_position).z <= to_z


func boss_death(room: Node3D, enter: Callable, door: Node3D, z0: float, z1: float, boss_var: String, title: String) -> void:
	if is_instance_valid(door):
		door.queue_free()
	enter.call()
	await wait(0.6)
	ok(title + ": quiet at the entrance", room.fight == "idle" and main.hud.boss_name == "")
	ok(title + ": first walk in starts the fight", await walk_in(room, z0, z1) and room.fight == "on" and is_instance_valid(room.get(boss_var)))
	await wait(0.6)
	ok(title + ": shutter is down", is_instance_valid(room.shutter) and room.shutter.position.y < 0.5)
	ok(title + ": boss bar up", main.hud.boss_name != "")
	room.get(boss_var).health -= 3
	main.spawn_enemy(room.to_global(room.den_at + Vector3(3, 1, 3)), room.to_global(room.den_at), 8.0, Color.RED)
	await frames(2)
	await die()
	ok(title + ": woke at home", not main.in_cave and p.global_position.distance_to(main.HOME_SPAWN) < 6.0 and p.health == p.max_health)
	ok(title + ": boss bar and music let go", main.hud.boss_name == "")
	ok(title + ": den emptied, shutter gone", room.fight == "idle" and foes_in(room) == 0 and not is_instance_valid(room.shutter))
	enter.call()
	await wait(0.5)
	ok(title + ": can walk back in and fight again", await walk_in(room, z0, z1) and room.fight == "on")
	var b = room.get(boss_var)
	if foes_in(room) != 1: print("      in there: ", get_tree().get_nodes_in_group("enemies").filter(func(e): return e.global_position.distance_to(room.to_global(room.den_at)) < 25.0).map(func(e): return "%s %d" % [main.might._kind(e), e.health]))
	ok(title + ": one fresh boss", is_instance_valid(b) and foes_in(room) == 1 and b.health == (b.max_health if "max_health" in b else b.MAX_HP))
	for i in 60:
		if room.fight == "done":
			break
		for e in get_tree().get_nodes_in_group("enemies"):
			if absf(e.global_position.z - room.to_global(room.den_at).z) < 13.0 and e.global_position.y > 250.0:
				if "plates" in e: e.plates = 0
				if "hurt" in e: e.hurt = 0.0
				if "hurt_timer" in e: e.hurt_timer = 0.0
				if e.has_method("_stun"): e._stun(2.0)
				p.invuln = 1.0
				e.hit(Vector3.FORWARD, 6)
		await wait(0.12)
	ok(title + ": and the second try can be won", room.fight == "done" and main.hud.boss_name == "")


func part_cave() -> void:
	main.enter_cave()
	await wait(0.8)
	ok("Gale Cave: Ironshell stays asleep in its vault", main.vault.fight == "idle" and not is_instance_valid(main.vault.boss) and main.hud.boss_name == "")
	var birds := 0
	var high := 0.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get_script() == main.DivebirdScript and e.global_position.y > 200.0:
			birds += 1
			high = maxf(high, e.global_position.y)
	ok("Gale Cave: dive birds are under the ceiling (%d, highest %.1f)" % [birds, high], birds == 2 and high < 309.0)
	await boss_death(main.dungeon, main.enter_cave, main.dungeon.door, -26.0, -36.0, "queen", "Bogtoad Mother")


func part_vault() -> void:
	await boss_death(main.vault, main.enter_vault, main.vault.vdoor, -57.0, -66.0, "boss", "Ironshell")


func part_hold() -> void:
	await boss_death(main.hold, main.enter_hold, main.hold.rdoor, -64.0, -72.0, "boss", "Barnacle King")
	# No ring on the way back: the drop from the column to the near bank has to be jumpable.
	var h: Node3D = main.hold
	p.global_position = h.to_global(Vector3(-2.5, 0.2, -27.2))
	p.velocity = Vector3.ZERO
	main.cam_rig.yaw = PI
	await wait(0.4)
	Input.action_press("move_forward")
	var t := 0.0
	while t < 3.0 and h.to_local(p.global_position).z < -17.5 and h.to_local(p.global_position).y > -4.0:
		main.cam_rig.yaw = PI
		await get_tree().physics_frame
		if h.to_local(p.global_position).z > -24.7:
			Input.action_press("jump")
		t += 1.0 / 60.0
	Input.action_release("jump")
	Input.action_release("move_forward")
	var lp := h.to_local(p.global_position)
	ok("Rigger's Hold: a jump gets you back from the column (%.1f, %.1f)" % [lp.y, lp.z], lp.y > -1.0 and lp.z > -19.0)


func part_reload() -> void:
	main.cave_cleared = true
	main.opened_chests.append("cave_prize")
	main.heart_upgrades = 1
	main.save_game()
	await boot(false)
	ok("reload: cave remembered as cleared", main.cave_cleared)
	main.enter_cave()
	await wait(0.3)
	p.global_position = main.dungeon.to_global(Vector3(0, 0.3, -38))
	await wait(1.0)
	ok("reload: a cleared cave stays cleared", not is_instance_valid(main.dungeon.queen) and main.dungeon.fight != "on" and foes_in(main.dungeon) == 0)
	var prizes := 0
	for c in main.get_children():
		if c.get_script() == main.ChestScript and c.chest_id == "cave_prize":
			prizes += 1
			main.on_chest_opened(c)
	ok("reload: one prize chest, counted once", prizes == 1 and main.opened_chests.count("cave_prize") == 1)


func part_raid() -> void:
	main.pearls = 2
	p.global_position = Vector3(0, 2.5, 6)
	await wait(1.0)
	ok("raid: starts on landing", main.raid_state == "on")
	await shut_up()
	main.pearls = 3
	main.boss_defeated = true
	for n in main.raid_nodes:
		n.queue_free()
	await wait(1.2)
	ok("raid: ends though the Squall King is dead", main.raid_state == "" and main.raid_done)
	print("[landfix]       Brine says: ", main.hud.dialog_pages)
	ok("raid: Brine doesn't send you after a lodestone you have", not str(main.hud.dialog_pages).contains("last Lodestone"))
	await shut_up()
	main.raid_done = false
	await wait(1.0)
	ok("raid: none starts after the Squall King", main.raid_state == "")
	main.credits_shown = true
	main.open_dialog("Pell", ["Mid-sentence..."])
	main._show_credits()
	ok("credits: wait for the talking to stop", main.hud.dialog_speaker == "Pell")
	await shut_up()
	await wait(1.6)
	ok("credits: then roll, charms out of 23", main.hud.dialog_speaker.contains("Seaward Trials") and str(main.hud.dialog_pages).contains("/ 23"))
	await shut_up()


func part_arena() -> void:
	var a = main.arena
	var marlo: Node3D = null
	for n in main.get_children():
		if n.get_script() == main.NpcScript and n.style == "brawler":
			marlo = n
	p.global_position = marlo.global_position + Vector3(0, 0.4, 2.3)
	main.cam_rig.yaw = 0.0
	await wait(0.6)
	print("[landfix]       standing %.1f m out, prompt '%s'" % [Vector2(p.global_position.x - a.CENTER.x, p.global_position.z - a.CENTER.z).length(), main.hud.prompt_label.text])
	await tap("interact")
	ok("arena: Marlo answers from the shore side", main.state == "dialog")
	await shut_up()
	await wait(1.0)
	ok("arena: his fight holds", a.active)
	await wait(1.5)
	ok("arena: first wave comes", a.active and a.wave == 1 and a.foes.size() > 0)
	await die()
	ok("arena: being knocked out ends it", not a.active and a.foes.is_empty())
	await shut_up()
	a.start()
	await wait(0.6)
	ok("arena: and it can be started again", a.active)
	a._fail()


func part_gun() -> void:
	var w = main.weapons
	p.global_position = Vector3(-4, 40, 0)
	p.set_physics_process(false)
	var kinds := {"barrel": main.BarrelScript, "dummy": main.DummyScript, "rune stone": load("res://scripts/frostseal.gd"), "wind crystal": load("res://scripts/crystal.gd")}
	for k in kinds:
		var spot := Vector3(0, 40, 0)
		var b = kinds[k].new()
		b.main = main
		b.position = spot
		if "puzzle" in b:
			b.puzzle = self
		main.add_child(b)
		for i in 5: await get_tree().physics_frame
		var c: Vector3 = spot + Vector3.UP * float(b.get_meta("hit_offset", 0.6 * b.size))
		var from := c + Vector3(0, 0, 4)
		var before := _state(b)
		w._blast(from, Vector3(0, 0, -1))
		await frames(1)
		ok("blunderbuss hits a " + k, not is_instance_valid(b) or b.is_queued_for_deletion() or not b.is_in_group("hittable") or _state(b) != before)
		if is_instance_valid(b):
			b.queue_free()
		await frames(2)
	var wall := StaticBody3D.new()
	wall.position = Vector3(0, 40.5, 2)
	main.add_child(wall)
	main._collider(wall, Vector3.ZERO, main._box_shape(Vector3(4, 4, 0.4)))
	var bb = main.BarrelScript.new()
	bb.main = main
	bb.position = Vector3(0, 40, 0)
	main.add_child(bb)
	for i in 5: await get_tree().physics_frame
	w._blast(Vector3(0, 40.5, 4), Vector3(0, 0, -1))
	ok("blunderbuss still can't shoot through a wall", bb.is_in_group("hittable"))
	wall.queue_free()
	bb.queue_free()
	p.set_physics_process(true)


func check() -> void:
	pass  # stands in for the crystal's puzzle


func _state(n: Node) -> String:
	var s := ""
	for q in n.get_property_list():
		if q.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and typeof(n.get(q.name)) in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT]:
			s += str(n.get(q.name)) + " "
	return s


func part_small() -> void:
	# Doors while the hook is out.
	main.has_grapple = true
	p.global_position = main.HOOK_C + Vector3(3, 2.4, 8.5)
	main.cam_rig.yaw = atan2(-17.0, 14.0)
	await wait(0.6)
	var ring = main.grapple.target
	ok("hook: a ring is in view by the trapdoor", ring != null)
	if ring == null:
		main.grapple.target = {"pos": main.grapple.points[0].pos, "land": main.grapple.points[0].land}
	main.grapple.fire()
	main.grapple.tip = p.global_position
	Input.action_press("interact")
	main._update_interaction()
	Input.action_release("interact")
	ok("hook: no door opens mid-throw", not main.in_cave)
	main.enter_hold()
	ok("hook: going through a door lets go", not main.grapple.busy() and not p.grappling)
	await wait(0.5)
	main.exit_hold()
	# Boomerang left behind by a door.
	await wait(0.4)
	main.has_boomerang = true
	main._throw_boomerang()
	await frames(2)
	main.enter_cave()
	await frames(4)
	ok("boomerang: back in hand after a door", main.boomerang_node == null)
	main.exit_cave()
	await wait(0.4)
	main._throw_boomerang()
	await wait(0.2)
	ok("boomerang: still flies as usual", main.boomerang_node != null)
	await wait(2.5)
	ok("boomerang: and still comes back", main.boomerang_node == null)
	# Sky isle bird.
	var low := 999.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get_script() == main.DivebirdScript and e.ground_y > 40.0 and e.ground_y < 100.0:
			low = e.global_position.y - e.ground_y
	ok("sky isle: its bird circles overhead (%.1f m up)" % low, low < 9.0)
	# Knocked out while someone is talking.
	main.open_dialog("Pell", ["Mid-sentence..."])
	main._respawn()
	ok("respawn: no walking about in a dialog", not p.controls_enabled)
	await shut_up()
	ok("respawn: free to go afterwards", p.controls_enabled)
	# A race nobody sails any more.
	main._arm_race()
	main._respawn()
	ok("race: called off when you're knocked out", main.race_state == "" and main.race_rings.is_empty())
	main._arm_race()
	main.boat.global_position = Vector3(120, 0, 140)
	await frames(3)
	ok("race: called off when you sail away", main.race_state == "")
	main.boat.global_position = main.BOAT_DOCK
	# The Squall King's last ring.
	main.pearls = 3
	main._spawn_storm_isle()
	await frames(3)
	var king: Node3D = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get_script() == main.BossScript:
			king = e
	king._land()
	await frames(2)
	var shock: Node3D = king.shock
	king.die(true)
	await wait(0.6)
	ok("Squall King: his shockwave goes with him", not is_instance_valid(shock))
	var ids := {}
	for c in main.get_children() + main.lodger.get_children():
		if c.get_script() == main.ChestScript:
			ids[c.chest_id] = true
	for spot in main.ROCK_SPOTS:
		ids["rock_" + spot.id] = true
	for id in ["cave_prize", "vault_prize", "hold_prize", "forge_prize", "mine_prize", "sky_prize", "flagship", "quiet"]:
		ids[id] = true
	ids.erase("storm")
	ok("chests: %d in the world, %d in the log" % [ids.size(), main.CHEST_TOTAL], ids.size() == main.CHEST_TOTAL)


func part_spots() -> void:
	## Anything you talk to, read or open stands on something, can be walked up to, and no door drops you inside a stone.
	await get_tree().physics_frame
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.5
	var fits := func(at: Vector3) -> bool:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cap
		q.transform.origin = at + Vector3.UP * 1.05
		q.collision_mask = 1
		return space.intersect_shape(q, 1).is_empty()
	var ground := func(at: Vector3, skip: Array[RID]) -> float:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 6.0, 1, skip))
		return hit.position.y if not hit.is_empty() else -99.0
	var bad_spots := []
	# Behind a puzzle, or reached by swimming.
	var shut: Array[Vector3] = [main.VAULT_HATCH]
	for n in main.get_children():
		var is_npc: bool = n.get_script() == main.NpcScript
		if not is_npc and n.get_script() != main.ChestScript:
			continue
		if not is_npc and n.chest_id in ["gull_cage", "thorn_e", "thorn_w", "ember_vault"]:
			shut.append(n.global_position)
		var skip: Array[RID] = []
		if n is CollisionObject3D:
			skip.append(n.get_rid())
		var gap: float = n.global_position.y - ground.call(n.global_position, skip)
		if absf(gap) > 0.35:
			bad_spots.append("%s is %.2f off the ground at %s" % [n.style if is_npc else n.chest_id, gap, n.global_position])
	for it in main.interactables:
		if it.prompt.contains("Read") and not it.prompt.contains("board"):
			# A signpost has a post in the way, so look beside it. A trial stone's read from in front, sometimes with a drop beside.
			var aside := Vector3.ZERO if it.prompt == "E  Read the stone" else Vector3(0.5, 0, 0.5)
			var gap: float = it.pos.y - ground.call(it.pos + aside, [] as Array[RID])
			if absf(gap) > 0.7:
				bad_spots.append("sign is %.2f off the ground at %s" % [gap, it.pos])
		if it.prompt in ["E  Climb out", "E  Bucket on, and down", "E  Pat"]: continue     # you swim to these, or it walks to you
		if it.prompt in ["E  Climb up", "Light all 4 wind crystals with your sword!"] or shut.any(func(v): return v.distance_to(it.pos) < 0.5):
			continue
		var open := 0
		for k in 12:
			var at: Vector3 = it.pos + Vector3.RIGHT.rotated(Vector3.UP, k * TAU / 12.0) * minf(it.r - 0.9, 1.5)
			var y: float = ground.call(at + Vector3.UP * 0.4, [] as Array[RID])
			if absf(y - it.pos.y) < 1.5 and fits.call(Vector3(at.x, y, at.z)):
				open += 1
		if open < 2:
			bad_spots.append("'%s' has %d of 12 ways up to it at %s" % [it.prompt, open, it.pos])
	for q in [["cave", main.exit_cave], ["vault", main.exit_vault], ["hold", main.exit_hold], ["cave in", main.enter_cave], ["vault in", main.enter_vault], ["hold in", main.enter_hold]]:
		q[1].call()
		if not fits.call(p.global_position):
			bad_spots.append("door '%s' drops you inside something" % q[0])
	main.exit_cave()
	for pt in main.grapple.points:
		if not fits.call(pt.land):
			bad_spots.append("hook landing blocked at %s" % pt.land)
	for b in bad_spots:
		print("[landfix]       ", b)
	ok("spots: nothing floats, nothing is walled off", bad_spots.is_empty())


func _ready() -> void:
	get_viewport().scaling_3d_scale = 0.3
	var parts := Array(OS.get_cmdline_user_args())
	if parts.is_empty():
		parts = ["cave", "vault", "hold", "reload", "raid", "arena", "gun", "small", "spots"]
	for part in parts:
		await boot()
		await call("part_" + part)
	print("[landfix] ", "ALL GOOD" if bad == 0 else "%d FAILED" % bad)
	get_tree().quit(mini(bad, 1))
