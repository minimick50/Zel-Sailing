extends Node
## Dev-only: tries the title picture from several sides. Args: folder, then view,turn,hour triples.
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.5).timeout
	var st = main.hud.stage
	for i in range(1, args.size()):
		var v := args[i].split_floats(",")
		st.leave()
		st.view = v[0]; st.boat_turn = v[1]; st.hour = v[2]
		st.set_process(true)
		await get_tree().create_timer(1.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/t%d.png" % [args[0], i])
	get_tree().quit()
