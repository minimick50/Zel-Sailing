extends Node
## Dev-only: stills from the opening. SHOTS=folder.
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var main = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().create_timer(1.0).timeout
	main.start_game()
	var o = null
	for c in main.get_children():
		if c.get_script() and str(c.get_script().resource_path).ends_with("opening.gd"): o = c
	while o.shot < 0: await get_tree().process_frame
	for q in [[0, 5.6], [1, 1.6], [1, 5.0], [2, 1.6], [2, 5.0], [3, 1.2], [3, 4.6]]:
		o.shot = q[0]
		o.t = q[1]
		o.set_process(true)
		await get_tree().process_frame
		await get_tree().process_frame
		o.set_process(false)
		await get_tree().create_timer(0.7).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/open_%d_%d.png" % [q[0], int(q[1])])
	get_tree().quit()
