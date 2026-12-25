extends Node
## Dev-only, and wants a screen: sets off blasts, smoke, splashes and rings by the dozen and watches how bright the picture
## is. One bad pixel anywhere and the glow whites the lot out, so nothing may jump. OLD=1 only prints.
const FXS = preload("res://scripts/fx.gd")


func bright() -> float:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(16, 9, Image.INTERPOLATE_BILINEAR)
	# Along the top and bottom, away from the bangs themselves.
	var sum := 0.0
	for x in 16: sum += im.get_pixel(x, 0).v + im.get_pixel(x, 8).v
	return sum / 32.0


func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	main.hud.visible = false
	main.tod = 0.42
	main.weather_timer = 9999.0
	var cam := Camera3D.new()
	cam.fov = 60.0
	main.add_child(cam)
	cam.global_position = Vector3(3, 4.2, 14)
	cam.look_at(Vector3(3, 2.4, 3))
	cam.make_current()
	main.cam_rig.set_process(false)
	main.player.global_position = Vector3(0, 1.9, 18)
	for i in 10: await get_tree().process_frame
	var base := await bright()
	var worst := base
	var jumps := 0
	var frames := 0
	for go in 9:
		main.spawn_burst(Vector3(randf_range(-1, 6), 2.4, 3), Color(1.0, 0.75, 0.3), 36, 0.30)
		FXS.smoke(main, Vector3(randf_range(-1, 6), 2.4, 4), 1.2, 7)
		FXS.splash(main, Vector3(randf_range(-1, 6), 2.0, 5), 1.4, 18)
		FXS.shock_ring(main, Vector3(randf_range(-1, 6), 2.0, 4), 3.0)
		FXS.muzzle(main, Vector3(1.5, 2.6, 5), Vector3(1, 0.05, 0), Color(1.0, 0.72, 0.30), 0.8)
		for i in 14:
			await get_tree().process_frame
			var b := await bright()
			frames += 1
			worst = maxf(worst, b)
			if b > base + 0.13: jumps += 1
	print("[flash] base %.3f worst %.3f, %d jumps in %d frames" % [base, worst, jumps, frames])
	print("[flash] done ok=%d fail=%d" % [1 if jumps == 0 else 0, 0 if jumps == 0 else 1])
	get_tree().quit(1 if jumps > 0 else 0)
