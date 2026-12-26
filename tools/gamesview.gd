extends "res://tools/hudview.gd"
## Dev-only: everything that draws its own bit of screen, while it's going on. Args: folder, then which (none for all).
const EACH := ["darts", "buns", "wrestle", "photo", "balloon", "bench", "chart", "claw", "scope", "swing", "tug", "daybook"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	dir = args[0]
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	rich()
	main.tod = 0.42
	main.weather_timer = 9999.0
	for isl in main.islands:
		if not isl.name in main.visited: main.visited.append(isl.name)
	main.pages = range(12)
	main.loft_beaten = true
	for q in (Array(args.slice(1)) if args.size() > 1 else EACH):
		await call("_" + q)
		main.player.health = 9
	get_tree().quit()


func _in(id: String) -> void:
	main.indoors.enter(id)
	await wait(1.2)


func _darts() -> void:
	await _in("pub")
	main.indoors.parlour.darts(20, main.indoors.houses._darted)
	await wait(1.6)
	await snap("darts")
	main.indoors.parlour.stop()
	main.indoors.leave()
	await wait(0.6)


func _buns() -> void:
	await _in("mill")
	main.indoors.parlour.buns(main.indoors.houses._baked)
	await wait(2.4)
	await snap("buns")
	main.indoors.parlour.stop()
	main.indoors.leave()
	await wait(0.6)


func _wrestle() -> void:
	await _in("hall")
	main.indoors.parlour.wrestle(1, main.indoors.houses._wrestled)
	await wait(0.5)
	await snap("wrestle")
	main.indoors.parlour.arm = 0.85
	await get_tree().process_frame
	await snap("wrestle2")
	main.indoors.parlour.arm = 0.2
	await get_tree().process_frame
	await snap("wrestle3")
	main.indoors.parlour.stop()
	main.indoors.leave()
	await wait(0.6)


func _photo() -> void:
	main.photo.open()
	await wait(0.8)
	await snap("photo")
	main.photo.close()
	await wait(0.4)


func _balloon() -> void:
	main.balloon.owned = true
	main.balloon.spoke = true
	main.player.global_position = main.balloon.global_position + Vector3(1.9, 0.4, 0)
	main.balloon._get_in()
	main.balloon.global_position += Vector3(30, 34, -10)
	main.balloon.landed = false
	await wait(1.5)
	await snap("balloon")
	main.balloon._get_out(true)
	await wait(0.4)


func _bench() -> void:
	for it in main.interactables:
		if it.prompt == "E  Sit down for a bit":
			main.player.global_position = it.pos + Vector3(0.6, 0.3, 0)
			it.action.call()
			break
	await wait(2.0)
	await snap("bench")
	Input.action_press("jump")
	await wait(0.2)
	Input.action_release("jump")
	await wait(0.6)


func _chart() -> void:
	main.regatta.seen = true
	main.bell.seen = true
	main.attic.seen = true
	main.managers.met = ["stoutly", "twins", "highmark", "approval"]
	main.reef.bucket = 1
	main.trials.met = true
	main.many_beaten = true
	main.hud.map_open = true
	await wait(0.4)
	await snap("chart")
	main.hud.map_open = false


func _daybook() -> void:
	main.set_paused(true)
	main.hud.menu.show_page("daybook")
	await wait(0.4)
	await snap("daybook")
	main.set_paused(false)


func _work(id: String) -> void:
	main.lease.mine[main.works.info(id).isle] = "fought"
	main.glass = 5000
	main.planks = 60
	main.might.iron = 60
	if not main.works.has(id): main.works.raise_(id)
	var s: Dictionary = main.works.sites[id]
	main._teleport(s.at + main.works._front(s, 1.6) + Vector3.UP * 0.4, s.yaw)
	await wait(6.0)


func _claw() -> void: await _toy("claw", "E  Have a go")
func _scope() -> void: await _toy("scope", "E  Have a look")
func _swing() -> void: await _toy("swing", "E  Get on")
func _tug() -> void: await _toy("tug", "E  Pick up the rope")


func _toy(id: String, says: String) -> void:
	await _work(id)
	for it in main.interactables:
		if it.prompt == says and (not it.has("valid") or it.valid.call()):
			main.player.global_position = it.pos + Vector3(0.5, 0.4, 0)
			main.cam_rig.snap()
			await wait(0.3)
			it.action.call()
			await wait(0.5)
			while main.state == "dialog":
				main.hud.dialog_chars = 999.0
				main.hud.dialog_input(true, 0)
				await get_tree().process_frame
			await wait(1.4)
			await snap(id)
			return
	print("nowhere to press for ", id)
