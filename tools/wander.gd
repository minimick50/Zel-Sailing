extends Node
## Dev-only: walk about. Drops the hero at places picked out of a hat all over an isle and takes what the game's own camera
## sees, so nobody chooses the nice bits. SHOTS= folder, N= how many each (8), SEED= another hatful, TOD, RAIN=1, WON=1 (the
## isle's yours and built on); args: isles with _ for spaces. The spot's written down with each, for looking again.
var main: Node


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	main.brine_heard = 3
	main.hud.visible = OS.get_environment("HUD") != ""
	main.tod = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.42
	main.weather_timer = 9999.0
	if OS.get_environment("RAIN") != "":
		main.rain = 1.0
		main.rain_target = 1.0
	var n := int(OS.get_environment("N")) if OS.get_environment("N") != "" else 8
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for a in OS.get_cmdline_user_args():
		var isl: Dictionary = main.lease._isle(a.replace("_", " "))
		var g := RandomNumberGenerator.new()
		g.seed = hash(a + OS.get_environment("SEED"))
		if main.player.in_boat: main._leave_boat()
		main.player.health = 99
		main.player.global_position = isl.pos + Vector3.UP * 40.0
		for i in 12: await get_tree().physics_frame
		var got := 0
		for k in 400:
			if got >= n: break
			var r: float = isl.r * 1.7 * sqrt(g.randf())
			var th := g.randf() * TAU
			var p: Vector3 = isl.pos + Vector3(cos(th) * r, 0, sin(th) * r)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 60.0, p + Vector3.DOWN * 2.0, 1))
			if hit.is_empty() or hit.normal.y < 0.8 or hit.position.y < 0.9: continue
			main.player.invuln = 99.0
			main.player.velocity = Vector3.ZERO
			main.player.global_position = hit.position + Vector3.UP * 0.2
			var yaw := g.randf() * TAU
			main.cam_rig.yaw = yaw
			main.player.facing = Vector3(-sin(yaw), 0, -cos(yaw))
			main.cam_rig.snap()
			for i in 7: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/wander_%s_%d.png" % [OS.get_environment("SHOTS"), a, got])
			print("[wander] %s %d at %s yaw %.2f" % [a, got, main.player.global_position.snappedf(0.1), yaw])
			got += 1
	get_tree().quit()
