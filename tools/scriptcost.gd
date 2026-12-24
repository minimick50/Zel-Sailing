extends Node
## Dev-only: how long the scripts take each frame, whatever draws the picture. Run with --headless.
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	main.tod = 0.42
	await get_tree().create_timer(1.0).timeout
	for q in [["home", Vector3(0, 2, 4)], ["emberwick", Vector3(-205, 3, 40)], ["driftmarket", Vector3(-226, 1.6, 160)]]:
		main.player.global_position = q[1]
		main.player.invuln = 99.0
		await get_tree().create_timer(1.0).timeout
		var pr: Array = []
		var ph: Array = []
		for i in 400:
			await get_tree().process_frame
			pr.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			ph.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		pr.sort()
		ph.sort()
		var by := {}
		var stack: Array = [main]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			stack.append_array(n.get_children())
			if n.get_script() and n.is_processing() and n.can_process() and n.has_method("_process"):
				var t0 := Time.get_ticks_usec()
				for i in 20: n._process(0.0001)
				var k: String = n.get_script().resource_path.get_file()
				if not by.has(k): by[k] = [0.0, 0]
				by[k][0] += (Time.get_ticks_usec() - t0) / 20.0
				by[k][1] += 1
		var ks := by.keys()
		ks.sort_custom(func(a, b): return by[a][0] > by[b][0])
		print("   ", ks.slice(0, 12).map(func(k): return "%s x%d %d us" % [k, by[k][1], by[k][0]]))
		print("[cost] %-12s frame %.2f ms  physics %.2f ms" % [q[0], pr[200], ph[200]])
	get_tree().quit()
