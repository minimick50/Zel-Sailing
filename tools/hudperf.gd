extends Node
## Dev-only: how many draw calls the on-screen display costs, on foot and in the boat.
var main

func _total() -> Array:
	for k in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)]

func _measure(what: String) -> void:
	main.process_mode = Node.PROCESS_MODE_DISABLED
	main.hud.visible = true
	var a: Array = await _total()
	main.hud.controls_label.modulate.a = 0.0
	var b: Array = await _total()
	main.hud.visible = false
	var c: Array = await _total()
	main.hud.visible = true
	print("%s: whole display %d draws / %d objects, of which the controls list %d / %d" % [what, a[0] - c[0], a[1] - c[1], a[0] - b[0], a[1] - b[1]])
	main.process_mode = Node.PROCESS_MODE_INHERIT

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(1.0).timeout
	main.hud.show_message("", 0.0)
	await _measure("on foot")
	main.has_harpoon = true; main.has_conch = true; main.fort_freed = true; main.has_bombs = true; main.tonics = 1
	main._board_boat()
	main.hud.controls_label.modulate.a = 1.0
	await get_tree().create_timer(1.0).timeout
	await _measure("in the boat")
	get_tree().quit()
