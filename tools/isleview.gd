extends Node
## Dev-only: every isle as you'd walk it. SHOTS = folder. Args: isle names (spaces as _), or nothing for all of them.
## One from the air, then WALK (2) from head height, looking across it, then two of each new quarter.
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	main.hud.visible = false
	main.tod = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.40
	main.weather_timer = 999.0
	main.player.set_physics_process(false)
	await get_tree().create_timer(0.4).timeout
	var cam := Camera3D.new()
	cam.fov = 58
	cam.far = 1500
	main.add_child(cam)
	cam.make_current()
	main.cam_rig.set_process(false)
	var want := OS.get_cmdline_user_args()
	var walks := int(OS.get_environment("WALK")) if OS.get_environment("WALK") != "" else 2
	for isl in main.islands:
		if isl.name == "" or (not want.is_empty() and not isl.name.replace(" ", "_") in want): continue
		var c: Vector3 = isl.pos
		var views := [[c + Vector3(isl.r * 1.6, isl.r * 1.9 + 14.0, isl.r * 2.1 + 26.0), c + Vector3(0, 2, 0)]]
		for k in walks:
			var a := 0.5 + k * TAU / walks
			var at: Vector3 = c + Vector3(sin(a), 0, cos(a)) * isl.r * 0.62
			var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 60.0, at - Vector3.UP * 10.0, 1))
			var eye: Vector3 = (hit.position if not hit.is_empty() else at + Vector3.UP * 1.5) + Vector3.UP * 2.3
			views.append([eye, c + Vector3(sin(a + 2.3), 0, cos(a + 2.3)) * isl.r * 0.25 + Vector3.UP * (eye.y - c.y - 0.7)])
		for line in isl.get("land", {}).get("path", []):
			var n: int = line.size() / 3
			var q := c + Vector3(line[n * 3 - 3], line[n * 3 - 1], line[n * 3 - 2])
			var w := c + Vector3(line[0], line[2], line[1])
			if Vector2(w.x - c.x, w.z - c.z).length() > isl.r * 0.95 or n < 6 or line[n * 3 - 1] > 11.0 or isl.land.look[0] - line[n * 3 - 3] < 6.0 and absf(isl.land.look[1] - line[n * 3 - 2]) < 6.0 and isl.land.look[0] - line[n * 3 - 3] > -6.0: continue
			var d := (q - w) * Vector3(1, 0, 1)
			d = d.normalized()
			views.append([q - d * 13.0 + Vector3.UP * 3.6, q + Vector3.UP * 1.0])
			views.append([q + d.rotated(Vector3.UP, 0.7) * 19.0 + Vector3.UP * 13.0, q])
		for i in views.size():
			cam.global_position = views[i][0]
			cam.look_at(views[i][1])
			main.cam_rig.global_position = cam.global_position
			main.player.global_position = views[i][0] + Vector3(0, -2.3, 0) if i > 0 else c + Vector3(0, -40, 0)
			main.player.visual.visible = false
			await get_tree().create_timer(0.35).timeout
			for j in 2: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/isle_%s_%d.png" % [OS.get_environment("SHOTS"), isl.name.replace(" ", "_").replace("'", ""), i])
	get_tree().quit()
