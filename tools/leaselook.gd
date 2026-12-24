extends Node
## Dev-only: pictures of the newer places and screens. Args: any of cave vault hold ferry tickets pages book opening puppets sky wire doors swing.
var OUT := OS.get_environment("OUT") + "/"
var main: Node
var cam: Camera3D


func snap(n: String) -> void:
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + n + ".png")


func wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func look(from: Vector3, at: Vector3, fov := 62.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(from, at)
	cam.current = true


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	cam = Camera3D.new()
	add_child(cam)
	cam.far = 1500.0
	main.start_game()
	while not main.lease.built:
		await get_tree().process_frame
	main.lease.letter_due = -1
	for a in OS.get_cmdline_user_args():
		await call("_" + a)
	get_tree().quit()


func _den(den: Node3D, id: String, shots: Array) -> void:
	main.hud.visible = false
	den.watch.enter()
	main.player.global_position = den.to_global(Vector3(0, 0.3, 5.0))
	await wait(14)
	for i in shots.size():
		# The rooms light up round wherever you are.
		var by: Vector3 = (shots[i][0] as Vector3).lerp(shots[i][1], -0.08)
		main.player.global_position = den.to_global(Vector3(by.x, 0.3, by.z))
		await wait(5)
		look(den.to_global(shots[i][0]), den.to_global(shots[i][1]), 70.0)
		await snap("den_%s_%d" % [id, i])
	den.watch.leave(Vector3(0, 3, 6))


func _cave() -> void:
	await _den(main.dungeon, "cave", [[Vector3(-1.0, 3.4, -13.4), Vector3(0.6, 2.8, -28)], [Vector3(-3.6, 3.4, -20.0), Vector3(7, 3.4, -25)], [Vector3(-16.4, 3.8, -15.6), Vector3(-24, 0.6, -24)], [Vector3(-6, 5.0, -33.6), Vector3(5, 1.4, -47)]])


func _vault() -> void:
	await _den(main.vault, "vault", [[Vector3(5.6, 3.6, 4.8), Vector3(-4, 2.4, -7)], [Vector3(6.0, 4.6, -33.6), Vector3(-4, 1.0, -46)], [Vector3(-7.6, 4.4, -49.6), Vector3(4, 1.2, -58)], [Vector3(8.6, 5.4, -63.4), Vector3(-9, 2.6, -70)]])


func _hold() -> void:
	await _den(main.hold, "hold", [[Vector3(-5.0, 3.2, 4.8), Vector3(3.4, 1.8, -5)], [Vector3(-4.0, 3.4, -46.4), Vector3(6, 1.0, -57)], [Vector3(7.4, 4.0, -61.0), Vector3(-1, 1.6, -66)], [Vector3(6.6, 5.4, -69.6), Vector3(-9, 2.6, -74)]])


func _ferry() -> void:
	for n in main.lease.sites:
		main.lease.mine[n] = "fought"
	main.crew.hired = ["bex", "pudding"]
	main.crew.aboard = ["bex", "pudding"]
	main.crew.refresh()
	var f: Node3D = main.ferry
	main.tod = 0.40
	f.since = -99
	f.set_off("Home Isle", "Breezy Isle")
	main.shore.land()
	main.shore.follow_to(f.to_global(Vector3(0, 1.1, -1.6)))
	await wait(60)
	main.hud.visible = false
	look(f.to_global(Vector3(9.5, 4.6, -7.0)), f.to_global(Vector3(0, 1.2, 0.4)), 54.0)
	await snap("ferry_side")
	look(f.to_global(Vector3(0.6, 3.1, 5.4)), f.to_global(Vector3(-0.2, 1.4, -2.0)), 66.0)
	await snap("ferry_deck")
	f.hold_up = f.gone + 1.0
	await wait(150)
	look(f.to_global(Vector3(-8.0, 5.6, -7.6)), f.to_global(Vector3(0.4, 1.2, 0.0)), 60.0)
	await snap("ferry_tickets")
	f._give_up()


func _tickets() -> void:
	for n in main.lease.sites:
		main.lease.mine[n] = "fought"
	var f: Node3D = main.ferry
	main.tod = 0.40
	f.since = -99
	f.set_off("Home Isle", "Breezy Isle")
	f.gone = 60.0
	f.hold_up = 61.0
	main.hud.visible = false
	main.player.invuln = 999.0
	await wait(66)
	look(f.to_global(Vector3(-8.0, 5.6, -7.6)), f.to_global(Vector3(0.4, 1.2, 0.0)), 60.0)
	await snap("ferry_tickets")
	f._give_up()


func _pages() -> void:
	cam.current = false
	main.cam_rig.cam.current = true
	main.lease.mine = {"Home Isle": "fought", "Breezy Isle": "bought", "Stone Isle": "starved", "Gull Rock": "locals"}
	main.lease.guns = {"Stone Isle": 1}
	main.lease.paid = 34
	main.hud.visible = true
	main.set_paused(true, "isles")
	main.hud.menu.process_mode = Node.PROCESS_MODE_ALWAYS
	await wait(20)
	await snap("page_isles")
	main.hud.menu.show_page("controls")
	await wait(6)
	await snap("page_controls")
	main.set_paused(false)
	main._talk_captain()
	main.hud.dialog_chars = 9999.0
	await wait(6)
	await snap("page_brine")


func _book() -> void:
	for n in main.lease.sites:
		main.lease.mine[n] = "fought"
	main.battle.begin()
	main.battle.wait = 0.2
	cam.current = false
	main.cam_rig.cam.current = true
	await wait(50)
	await snap("book_play")
	main.battle._book()
	main.hud.dialog_chars = 9999.0
	main.hud.dialog_choice = 6
	await wait(8)
	await snap("book_open")


func _opening() -> void:
	var o = load("res://scripts/opening.gd").new()
	o.main = main
	main.add_child(o)
	o.begin()
	for i in 20:
		await get_tree().process_frame
		if o.shot == 0:
			break
	o.t = 6.9
	for i in 30:
		await get_tree().process_frame
		if o.shot == 1 and o.t > 2.0:
			break
	await snap("open_table")
	o._end()


func _puppets() -> void:
	main.scenes.enabled = true
	var p = main.scenes.reels.get("puppets")
	print("puppets ", p)
	main.scenes.show_("puppets3")
	for i in 900:
		await get_tree().process_frame
		if main.scenes.shot == 1 and main.scenes.t > 4.2:
			break
	await snap("puppet_door")


func _sky() -> void:
	main.hud.visible = false
	var c: Array = main.sky.ISLES
	look(c[0].c + Vector3(-9, 7, 9), c[1].c + Vector3(0, 1, 0), 70.0)
	await snap("sky_ring")


func _wire() -> void:
	main.hud.visible = false
	var f: Node3D = main.falls
	f.wheel = true
	f.begin("breezy")
	await wait(26)
	var p: Vector3 = main.player.global_position
	look(p + Vector3(5, 1.6, 5), p + Vector3(0, 0.6, 0), 60.0)
	await snap("wire_ride")


func _doors() -> void:
	main.hud.visible = false
	var ways: Array = main.interactables.filter(func(i): return i.prompt in ["E  Into the drain", "E  Down the hole you made", "E  In where the cover was", "E  Down the old crane well", "E  In by the water gate"])
	for i in ways.size():
		var at: Vector3 = ways[i].pos
		var mid := Vector3.ZERO
		for isl in main.islands:
			if Vector2(isl.pos.x - at.x, isl.pos.z - at.z).length() < 70.0 and isl.name in ["Stone Isle", "Ruin Isle", "Hookspire"]:
				mid = isl.pos
		var out: Vector3 = ((at - mid) * Vector3(1, 0, 1)).normalized()
		main.player.global_position = at + out.cross(Vector3.UP) * 3.0 + Vector3.UP
		await wait(6)
		look(at + out * 7.0 + out.cross(Vector3.UP) * 2.4 + Vector3.UP * 2.6, at + Vector3.UP * 0.4, 58.0)
		await snap("door_%d" % i)


func _swing() -> void:
	main.hud.visible = false
	var p: Node3D = main.player
	p.global_position = Vector3(2, 2.4, 20)
	await wait(10)
	for q in [[3, false, 2], [3, true, 1], [3, true, 2], [0, false, 2]]:
		p.global_position = Vector3(2, p.global_position.y, 20)
		p.facing = Vector3(0, 0, 1)
		p.attack_timer = 0.0
		await wait(6)
		var foe: Node3D = main.spawn_pirate(p.global_position + Vector3(0.2, 0.1, 2.0), p.global_position, 9.0)
		await wait(3)
		if q[0] == 0:
			main.shover.cool = 0.0
			main.shover.press()
		else:
			p.combo = 2
			p.combo_window = 1.0
			p._attack(q[1])
		await wait(q[2])
		look(p.global_position + Vector3(4.6, 1.9, 1.6), p.global_position + Vector3(0, 1.0, 1.2), 52.0)
		await snap("swing_%d_%s_%d" % [q[0], q[1], q[2]])
		await wait(8)
		if is_instance_valid(foe):
			foe.queue_free()
