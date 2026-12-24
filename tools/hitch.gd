extends Node
## Dev-only: the longest frame when each effect or place is first seen, with an empty
## shader cache. Lots over the usual frame means a stutter for the player. WARM=0 skips the warm-up.
const FX = preload("res://scripts/fx.gd")
var main

func worst(what: String, f: Callable, wait := 14) -> void:
	for i in 6: await get_tree().process_frame
	var usual := 0.0
	for i in 5:
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		usual += (Time.get_ticks_usec() - t) / 5000.0
	f.call()
	var most := 0.0
	for i in wait:
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		most = maxf(most, (Time.get_ticks_usec() - t) / 1000.0)
	print("[hitch] %-10s usual %4d ms  worst %4d ms  extra %4d  shaders built so far %d" % [what, usual, most, most - usual, built()])

func built() -> int:
	var n := 0
	var stack := ["user://shader_cache"]
	while not stack.is_empty():
		var d: String = stack.pop_back()
		n += DirAccess.get_files_at(d).size()
		for k in DirAccess.get_directories_at(d): stack.append(d + "/" + k)
	return n

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = OS.get_environment("WARM") != "0"
	add_child(main)
	if main.warmup: main.warmup.patience = 999.0
	var t0 := Time.get_ticks_msec()
	for i in 3: await get_tree().process_frame
	while is_instance_valid(main.warmup): await get_tree().process_frame
	print("[hitch] title settled in %d ms, shaders %d" % [Time.get_ticks_msec() - t0, built()])
	main.start_game()
	main.weather_timer = 9999.0
	main.tod = 0.42
	await get_tree().create_timer(1.5).timeout
	var p: Vector3 = main.player.global_position
	var front: Vector3 = p + Vector3(0, 1.2, -4)
	var only := OS.get_environment("ONLY").split(",", false)
	var all := {
		"sword": func(): Input.action_press("attack"),
		"burst": func(): main.spawn_burst(front, Color(1, 0.6, 0.2), 30, 0.2),
		"fireball": func(): FX.fireball(main, front, 1.4),
		"splash": func(): main.spawn_burst(front, FX.WATER, 20, 0.2),
		"rain": func(): main.rain = 1.0,
		"cave": func(): main.enter_cave(),
		"vault": func(): main.enter_vault(),
		"hold": func(): main.enter_hold(),
		"quiet": func(): main.quiet.go_down(),
		"stair": func(): main.stair.go_down(1),
		"home": func(): main.in_cave = false; main._teleport(p, 0.0),
	}
	for k in only if not only.is_empty() else PackedStringArray(all.keys()):
		await worst(k, all[k], 20)
		Input.action_release("attack")
	get_tree().quit()
