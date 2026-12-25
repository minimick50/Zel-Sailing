extends Node
## Dev-only: the great foes you fight from a boat (and Crake, and the one down the mine), in the middle of it, through the
## game's camera. Args: phantom coil shipback many redmane crake duel undermanager. OUT= folder, EVERY= frames (40), SHOTS= (6).
var OUT := OS.get_environment("OUT") + "/"
var main: Node
var p: CharacterBody3D
var foe: Node3D


func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + n + ".png")


func frames(n: int) -> void:
	for i in n: await get_tree().physics_frame


func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	await frames(10)
	p = main.player
	p.max_health = 40
	for k in ["blade", "coat", "powder", "cannon"]: main.might.grades[k] = 4
	main.might.dress()
	main.has_harpoon = true
	main.sloop_timer = 9999.0
	main.tod = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.42
	for id in OS.get_cmdline_user_args(): await _fight(id)
	get_tree().quit()


func sail(at: Vector3) -> void:
	if not p.in_boat: main._board_boat()
	main.boat.global_position = at
	main.boat.anchored = false


func _fight(id: String) -> void:
	var range_ := 17.0
	match id:
		"phantom", "coil", "shipback", "many":
			var f: Dictionary = main.bell.FOES.filter(func(q): return q.id == id)[0]
			sail(main.bell.POS + Vector3(0, 0, 40))
			main.bell.call_up(f)
			foe = main.bell.foe
			if "LAIR" in foe: sail(foe.LAIR + Vector3(4, 0, 20))
		"redmane":
			main.bounty_claimed = true
			for n in ["Home Isle", "Breezy Isle", "Stone Isle", "Gull Rock", "Ruin Isle", "Hookspire", "Emberwick Isle"]: main.lease.mine[n] = "fought"
			main._maybe_spawn_flagship()
			foe = main.flagship
			sail(main.FLAGSHIP_POS + Vector3(24, 0, 10))
			range_ = 20.0
		"crake", "duel":
			for n in main.lease.sites: main.lease.mine[n] = "fought"
			main.lease.letter_due = -1
			main.battle.begin()
			await frames(6)
			main.battle.line = 3
			for x in main.battle.foes():
				if is_instance_valid(x) and x != main.battle.meridian: x.queue_free()
			await frames(20)
			foe = main.battle.meridian
			foe.held = false
			main.battle.phase = "flag"
			sail(foe.global_position + Vector3(-22, 0, 4))
			range_ = 24.0
			if id == "duel":
				foe.phase = "masts"
				for m in foe.masts: m.fall()
				sail(foe.global_position + Vector3(-9.4, 0, 0))
				foe.phase = "board"
				foe.board()
		"undermanager":
			for g in ["Flintlock", "Crossbow", "Blunderbuss"]: main.weapons.give(g)
			main.enter_mine()
			p.global_position = main.mine.to_global(Vector3(0, 0.5, -218))
			await frames(30)
			main.mine._ride_round()
			await frames(8)
			foe = main.mine.boss
	await frames(4)
	var many := int(OS.get_environment("SHOTS")) if OS.get_environment("SHOTS") != "" else 6
	var gap := int(OS.get_environment("EVERY")) if OS.get_environment("EVERY") != "" else 40
	var n := 0
	for i in many * gap:
		await get_tree().physics_frame
		p.health = p.max_health
		p.invuln = 1.0
		main.boat.clear_damage()
		if main.state == "dialog":
			main.hud.dialog_chars = 9999.0
			main.hud.dialog_input(true, 0)
		if not is_instance_valid(foe): break
		if p.in_boat:
			# Round it, side on, at about the distance you would.
			var d: Vector3 = (foe.global_position - main.boat.global_position) * Vector3(1, 0, 1)
			var round_ := d.normalized().rotated(Vector3.UP, 1.45 if d.length() < range_ else 0.9)
			main.boat.heading = lerp_angle(main.boat.heading, atan2(-round_.x, -round_.z), 0.05)
			main.boat.sail_level = 1
			main.cam_rig.yaw = lerp_angle(main.cam_rig.yaw, atan2(-d.x, -d.z), 0.2)
			if main.cannon_cooldown <= 0.0 and i % 30 == 0: main._fire_cannon()
		elif id == "undermanager":
			var d: Vector3 = foe.global_position + Vector3.UP * 3.6 - main.cam_rig.cam.global_position
			main.cam_rig.yaw = lerp_angle(main.cam_rig.yaw, atan2(-d.x, -d.z), 0.3)
			main.cam_rig.pitch = lerpf(main.cam_rig.pitch, atan2(d.y, Vector2(d.x, d.z).length()), 0.3)
			for a in ["aim", "attack"]: Input.action_release(a)
			if i % 200 > 100:
				Input.action_press("aim")
				if i % 20 < 3: Input.action_press("attack")
		else:
			var near: Node3D = null
			for e in get_tree().get_nodes_in_group("enemies"):
				if near == null or e.global_position.distance_to(p.global_position) < near.global_position.distance_to(p.global_position): near = e
			if near:
				var d: Vector3 = (near.global_position - p.global_position) * Vector3(1, 0, 1)
				main.cam_rig.yaw = lerp_angle(main.cam_rig.yaw, atan2(-d.x, -d.z) + 0.25, 0.25)
				for a in ["move_forward", "attack"]: Input.action_release(a)
				if d.length() > 2.6: Input.action_press("move_forward")
				elif i % 10 < 3: Input.action_press("attack")
				if id == "duel" and foe.phase == "deck" and i % 20 == 0 and d.length() < 6.0:
					near.hurt = 0.0
					main.might.strike(near, Vector3.FORWARD, 9.0, "charged")
		if i % gap == gap - 1:
			print("[seafoe] ", id, " ", n, " ", foe.get("mode"), " ", foe.get("phase"), " health ", foe.get("health"))
			await snap("sea_%s_%d" % [id, n])
			n += 1
	for a in ["move_forward", "attack", "aim"]: Input.action_release(a)
	if id in ["phantom", "coil", "shipback", "many"]: main.bell.send_home()
	await frames(10)
