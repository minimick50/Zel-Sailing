extends Node
## Dev-only: one overview and one eye-level shot of every named isle, or of those named as arguments.
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	main.hud.visible = false
	main.tod = 0.40
	main.weather_timer = 999.0
	main.player.set_physics_process(false)
	await get_tree().create_timer(0.4).timeout
	var cam := Camera3D.new(); cam.fov = 58; cam.far = 1500; main.add_child(cam); cam.make_current()
	main.cam_rig.set_process(false)
	var i := 0
	for isl in main.islands:
		if isl.name == "" or isl.name in ["Rimehold", "Lanternmire", "Driftmarket", "Wolf Skerry", "The Calving"]: continue
		if not OS.get_cmdline_user_args().is_empty() and not isl.name in OS.get_cmdline_user_args(): continue
		for k in 2:
			var a := 0.6 if k == 0 else 3.5
			var r: float = isl.r
			var off := Vector3(sin(a) * r * 1.6, r * 0.62, cos(a) * r * 1.6) if k == 0 else Vector3(sin(a) * r * 0.62, 4.0, cos(a) * r * 0.62)
			cam.global_position = isl.pos + off
			cam.look_at(isl.pos + Vector3(0, 2.6, 0))
			main.cam_rig.global_position = cam.global_position
			main.player.global_position = isl.pos + Vector3(0, -40, 0)
			await get_tree().create_timer(0.35).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(SHOTS + "gt_%02d_%d.png" % [i, k])
		print("[isle] %d %s" % [i, isl.name])
		i += 1
	get_tree().quit()
