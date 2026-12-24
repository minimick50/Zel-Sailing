extends Node
## Dev-only: everybody who stands about on the isles, where they stand, in their own pose. OUT = where to, less the number; TALK=1 to have them mid-sentence.
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	main.hud.visible = false
	main.tod = 0.42
	main.weather_timer = 999.0
	main.player.set_physics_process(false)
	await get_tree().create_timer(0.4).timeout
	var cam := Camera3D.new()
	cam.fov = 40
	main.add_child(cam)
	cam.make_current()
	main.cam_rig.set_process(false)
	var count := 0
	var want := OS.get_cmdline_user_args()
	for n in main.get_children():
		if n.get_script() == null or n.get_script().resource_path.get_file() != "npc.gd":
			continue
		if not want.is_empty() and not n.style in want:
			continue
		var at: Vector3 = n.global_position
		var face: Vector3 = -n.global_basis.z if n.get("visual") == null else -n.visual.global_basis.z
		var side := face.rotated(Vector3.UP, 0.55)
		var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
		for a in [0.55, -0.55, 0.0, 0.9, -0.9]:
			var d := face.rotated(Vector3.UP, a)
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.3, at + d * 3.4 + Vector3.UP * 1.5, 1)).is_empty():
				side = d
				break
		main.player.global_position = at + face * 40.0 + Vector3.UP * 30.0
		main.player.visual.visible = false
		cam.global_position = at + side * 3.0 + Vector3.UP * 1.5
		cam.look_at(at + Vector3.UP * 0.98)
		main.cam_rig.global_position = cam.global_position
		if OS.get_environment("TALK") != "": n.chat = 1.0
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.save_png("%s_%d.png" % [OS.get_environment("OUT"), count])
		count += 1
		print("FOLK ", n.style)
	await get_tree().create_timer(0.3).timeout
	get_tree().quit()
