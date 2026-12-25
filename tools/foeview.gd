extends Node
## Dev-only: a great foe in its own place, in the middle of a fight, through the game's camera.
## Args: ids off Might.GREAT. OUT= folder. EVERY= frames between pictures (30), SHOTS= how many (6).
var OUT := OS.get_environment("OUT") + "/"
var main: Node
var p: CharacterBody3D


func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + n + ".png")


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func talk_out() -> void:
	for i in 60:
		if main.state != "dialog":
			return
		main.hud.dialog_input(true, 0)
		await frames(2)


func put(at: Vector3) -> void:
	p.in_boat = false
	p.velocity = Vector3.ZERO
	p.global_position = at
	await frames(3)


func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	await frames(20)
	p = main.player
	p.max_health = 40
	p.health = 40
	for k in main.might.grades:
		main.might.grades[k] = 4
	main.might.dress()
	for id in OS.get_cmdline_user_args():
		await _fight(id)
	get_tree().quit()


func _foe(kind: String) -> Node3D:
	var best: Node3D = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if (kind == "" or main.might._kind(e) == kind) and (best == null or e.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position)):
			best = e
	return best


func _fight(id: String) -> void:
	var kind := ""
	match id:
		"mother":
			main.enter_cave()
			await put(main.dungeon.to_global(Vector3(0, 0.3, -36.5)))
			kind = "queen"
		"ironshell":
			main.enter_vault()
			await put(main.vault.to_global(Vector3(0, 0.3, -66)))
			kind = "ironshell"
		"barnacle":
			main.enter_hold()
			await put(main.hold.to_global(Vector3(0, 0.3, -73)))
			kind = "barnacle"
		"foreman":
			main.enter_forge()
			await put(main.underforge.to_global(Vector3(0, 0.3, -78.5)))
			kind = "foreman"
		"hawk":
			await put(main.sky.ISLES[2].c + Vector3(0, 1.0, 7.0))
			kind = "thunderhawk"
		"gulper":
			await put(main.lanternmire.POS + Vector3(0, 2.4, 6.6))
			main.mire_lamps = ["north", "east", "south", "west"]
			kind = "gulper"
		"jarl":
			main.rime_seals = [0, 1, 2]
			await put(main.rimehold.arena + Vector3(0, 0.4, 3.5))
			kind = "jarl"
		"laird":
			main.mainland.called = true
			await put(main.mainland.ring_middle() + Vector3(0, 1.0, 5.0))
			kind = "laird"
		"sexton":
			main.quiet.go_down()
			await put(main.quiet.at(main.quiet.YARD + Vector3(0, 0.4, 8.5)))
			kind = "sexton"
		"mothilda":
			await put(main.attic.to_global(main.attic.TOP + Vector3(0, 0.3, 4)))
			kind = "mothilda"
		"loft":
			main.might.lessons.append("loft")
			main.balloon.owned = true
			main.balloon.spoke = true
			main.flagship_beaten = true
			main.sky_cleared = true
			await frames(30)
			await put(main.airship.to_global(Vector3(0, 0.3, -3)))
			await frames(20)
			for e in main.airship.foes:
				if is_instance_valid(e): e.queue_free()
			await frames(60)
			kind = "loft"
		"king":
			pass
			await put(main.STORM_CENTER + Vector3(0, 2.5, 9))
			kind = "boss"
		"adjudicator":
			main.trials.court.begin("bread")
			for i in 900:
				if is_instance_valid(main.trials.court.judge): break
				await get_tree().physics_frame
			kind = "adjudicator"
	var many := int(OS.get_environment("SHOTS")) if OS.get_environment("SHOTS") != "" else 6
	var gap := int(OS.get_environment("EVERY")) if OS.get_environment("EVERY") != "" else 30
	for i in 40:
		if _foe(kind) != null: break
		await frames(3)
	await talk_out()
	var foe := _foe(kind)
	print("[foe] ", id, " ", foe, " bar: ", main.hud.boss_name)
	if foe == null:
		await snap("foe_%s_0" % id)
		return
	var n := 0
	for i in many * gap:
		await get_tree().physics_frame
		if main.state == "dialog": await talk_out()
		if not is_instance_valid(foe): break
		p.health = p.max_health
		var d: Vector3 = (foe.global_position - p.global_position) * Vector3(1, 0, 1)
		main.cam_rig.yaw = lerp_angle(main.cam_rig.yaw, atan2(-d.x, -d.z) + 0.25, 0.25)
		for a in ["move_forward", "attack", "move_back"]: Input.action_release(a)
		if d.length() > 4.5: Input.action_press("move_forward")
		elif d.length() < 2.0: Input.action_press("move_back")
		elif i % 10 < 3: Input.action_press("attack")
		if i % gap == gap - 1:
			print("[foe] ", id, " ", n, " ", foe.get("mode"), " %.1f m off" % d.length(), " health ", foe.get("health"))
			await snap("foe_%s_%d" % [id, n])
			n += 1
	for a in ["move_forward", "attack", "move_back"]: Input.action_release(a)
