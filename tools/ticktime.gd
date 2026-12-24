extends Node
## Dev-only: script time per frame and per tick (headless), and what it falls by when something's switched off.
func took(n := 150) -> Array:
	var a := 0.0
	var b := 0.0
	for i in n:
		await get_tree().process_frame
		a += Performance.get_monitor(Performance.TIME_PROCESS)
		b += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	return [a / n * 1000.0, b / n * 1000.0]
func _ready():
	var main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	if "lease" in main:
		while not main.lease.built: await get_tree().process_frame
	for where in [["home", Vector3(0, 2, 4)], ["ember", Vector3(-205, 3, 40)]]:
		main.player.global_position = where[1]
		main.player.invuln = 9999.0
		await get_tree().create_timer(2.0).timeout
		var all := await took()
		print("[t] %s everything: frame %.2f ms, tick %.2f ms" % [where[0], all[0], all[1]])
		for k in ["lease", "rope", "shover", "shore", "ferry", "battle", "falls", "meadow", "fauna", "places"]:
			if not k in main or main.get(k) == null: continue
			var n: Node = main.get(k)
			n.process_mode = Node.PROCESS_MODE_DISABLED
			var now := await took(90)
			n.process_mode = Node.PROCESS_MODE_INHERIT
			if absf(all[0] - now[0]) > 0.12 or absf(all[1] - now[1]) > 0.12: print("[t]    without %s: %.2f, %.2f" % [k, now[0], now[1]])
	get_tree().quit()
