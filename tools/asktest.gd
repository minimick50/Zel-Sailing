extends "res://tools/soaktest.gd"
## Dev-only: presses E on everything there is, one after another, reads every page and picks from every list, and then sees
## that it can still walk about. Anything that doesn't fit its box, or its list, gets written down. RICH=1 a long way into a
## voyage, with money. PART=1/4 for a quarter of it. ROUNDS= how many times each, since there's more than one answer.
const Kit = preload("res://scripts/hud_kit.gd")
var seen := {}


func snug(where: String) -> void:
	## Does it all fit?
	var hud: Node = main.hud
	if not main.hud.dialog_open: return
	await get_tree().process_frame
	await get_tree().process_frame
	if not hud.dialog_open: return
	var box: Rect2 = hud.dialog_panel.get_global_rect()
	var wrong := []
	if box.position.y < 30.0: wrong.append("the box goes off the top (%d) with %d to pick from" % [box.position.y, hud.dialog_rows.size()])
	if box.end.y > get_viewport().get_visible_rect().size.y: wrong.append("the box goes off the bottom")
	if hud.dialog_text.get_line_count() * hud.dialog_text.get_line_height() > hud.dialog_text.size.y + 6.0: wrong.append("the words don't fit")
	if Kit.width(hud.dialog_speaker, 32, Kit.TITLE) > 700.0: wrong.append("the name's too long")
	if hud._choosing():
		var room: float = hud.dialog_list.size.x if hud.dialog_list.size.x > 300.0 else 820.0
		for r in hud.dialog_rows:
			var w: float = 36.0 + Kit.width(r.text, 22) + (Kit.width(r.extra, 17) + 16.0 if r.extra != "" else 0.0) + (90.0 if r.price > 0 else 0.0)
			if w > room: wrong.append("too long for the list: \"%s\"" % r.text)
	for x in wrong:
		var k := "%s: %s" % [hud.dialog_speaker, x]
		if seen.has(k): continue
		seen[k] = true
		bad += 1
		print("[FAIL] %s  %s  \"%s\"" % [where, k, str(hud.dialog_text.text).left(70)])


func read_on(where: String) -> void:
	## All the way through whatever they've got to say.
	for i in 80:
		if main.state != "dialog": return
		await snug(where)
		main.hud.dialog_chars = 999.0
		main.hud._refresh_dialog()
		await snug(where)
		if main.hud._choosing() and main.hud.dialog_options.size() > 0: main.hud.dialog_choice = g.randi() % main.hud.dialog_options.size()
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame


func rich() -> void:
	main.glass = 9000
	main.might.iron = 40
	for k in main.might.TRACKS: main.might.grades[k] = 4
	main.has_bombs = true; main.bombs = 9; main.fort_freed = true; main.has_harpoon = true; main.has_broadside = true
	main.letters_known = true; main.washing_known = true
	for n in main.lease.sites:
		if main.lease.mine.size() < 12: main.lease.mine[n] = "fought"
	for isl in main.islands:
		if not isl.name in main.visited: main.visited.append(isl.name)
	main.balloon.owned = true
	main.balloon.spoke = true
	main.homestead.owned = true
	main.player.max_health = 20


func fine() -> bool:
	return main.state == "play" and p.controls_enabled and p.cart == null and not p.in_boat and not main.in_cave and main.indoors.inside == "" and p.health > 0 and not main.theatre.on \
		and main.falls.on == "" and get_viewport().get_camera_3d() == main.cam_rig.cam and p.get_parent() == main and main.trials.on == ""


func up() -> void:
	## Off the bench, and put the rod down.
	for i in 6:
		for a in ["jump", "move_forward"]:
			await get_tree().process_frame       # (a timer goes off after everybody's looked at the keys, and they'd miss it)
			Input.action_press(a)
			await hold(0.12)
			Input.action_release(a)
			await hold(0.12)
		if main.state == "dialog": await read_on("getting up")
		if fine(): return


func out() -> void:
	## Back out into the open, however far in it's gone.
	if main.trials.on != "":
		main.trials._home()
		main.trials._clear()
	if main.falls.on != "": main.falls._clear()
	if p.in_boat: main._leave_boat()
	if main.indoors.inside != "": main.indoors.leave()
	await hold(0.3)


func _ready() -> void:
	seed(int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 5)
	g.seed = int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 5
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	p = main.player
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	main.scenes.enabled = false
	main.lease.timer = 99999.0
	if OS.get_environment("RICH") != "": rich()
	for i in 30: await get_tree().process_frame
	var part := OS.get_environment("PART").split("/") if OS.get_environment("PART") != "" else PackedStringArray(["1", "1"])
	var rounds := int(OS.get_environment("ROUNDS")) if OS.get_environment("ROUNDS") != "" else 2
	var all: Array = main.interactables.duplicate() if OS.get_environment("INDOORS") == "" else []
	var asked := 0
	var shut := 0
	for i in all.size():
		if i % int(part[1]) != int(part[0]) - 1: continue
		var it: Dictionary = all[i]
		for r in rounds:
			if not main.interactables.has(it): break
			p.health = p.max_health
			p.invuln = 5.0
			p.velocity = Vector3.ZERO
			p.global_position = it.pos + Vector3(0.9, 0.5, 0.0)
			main.cam_rig.snap()
			await get_tree().physics_frame
			await get_tree().process_frame
			if it.has("valid") and not it.valid.call():
				shut += 1
				break
			var where := "%s @%s" % [it.prompt, it.pos.snappedf(1.0)]
			if Kit.width(it.prompt, 22) > 900.0: print("[FAIL] too long: ", it.prompt); bad += 1
			it.action.call()
			asked += 1
			await get_tree().process_frame
			await read_on(where)
			await hold(0.25)
			await read_on(where)
			if fine(): continue
			await up()
			if fine(): continue
			var why := await settled()
			if why != "":
				bad += 1
				print("[FAIL] after %s: %s" % [where, why])
			await out()
			if not fine():
				# Too far in to climb out of here. The other tests go down there.
				print("[far] %s: %s" % [where, [main.state, p.controls_enabled, p.cart, p.in_boat, main.in_cave, main.indoors.inside, main.trials.on]])
				for way in ["exit_cave", "exit_vault", "exit_hold", "exit_mine", "exit_forge"]:
					if main.in_cave: main.call(way)
				await hold(0.5)
	for i in main.indoors.doors.size():
		if i % int(part[1]) == int(part[0]) - 1: asked += await _house(str(main.indoors.doors[i].id), rounds)
	print("[done] asked %d times, %d had nothing to say just now, %d wrong" % [asked, shut, bad])
	get_tree().quit(1 if bad else 0)


func _house(id: String, rounds: int) -> int:
	## Indoors, and everything in it.
	var n := 0
	var tried := {}
	for go in 60:
		if main.indoors.inside != id:
			await hold(0.4)
			main.indoors.enter(id)
			await hold(0.5)
			if main.state == "dialog": await read_on("into " + id)
		if main.indoors.inside != id: break
		var it: Variant = null
		for a in main.indoors.asks:
			var k := "%s %s" % [a.prompt, a.pos.snappedf(0.5)]
			if a.prompt == "E  Go out" or int(tried.get(k, 0)) >= rounds or (a.has("valid") and not a.valid.call()): continue
			tried[k] = int(tried.get(k, 0)) + 1
			it = a
			break
		if it == null: break
		p.velocity = Vector3.ZERO
		p.global_position = it.pos * Vector3(1, 0, 1) + Vector3(0, main.indoors.ORIGIN.y + 0.2, 0)
		await get_tree().physics_frame
		var where := "%s, %s" % [id, it.prompt]
		it.action.call()
		n += 1
		await get_tree().process_frame
		await read_on(where)
		await hold(0.3)
		await read_on(where)
		if main.indoors.parlour.game != "": main.indoors.parlour.stop()
		if main.indoors.seated: main.indoors._get_up()
		await hold(0.2)
		await read_on(where)
		if main.state == "play" and p.controls_enabled and p.health > 0: continue
		var why := await settled()
		if why != "":
			bad += 1
			print("[FAIL] %s: %s" % [where, why])
	if main.indoors.inside != "": main.indoors.leave()
	await hold(0.4)
	print("[house] %s: %d things to press" % [id, n])
	return n
