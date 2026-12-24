extends Node
## Puts main directly under the root (like the real game) to check the opening: that it plays to the end
## by itself, that any button gets out of it, and that either way the game's yours and as it was.
var main
var bad := 0
var good := 0
func ok(what: String, yes: bool, note = "") -> void:
	print("[%s] %s  %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout

func fresh():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	get_tree().root.add_child.call_deferred(main)
	await hold(1.0)

func opening():
	for c in main.get_children():
		if c.get_script() and str(c.get_script().resource_path).ends_with("opening.gd"): return c
	return null

func yours(how: String, tod: float) -> void:
	ok("%s: the game's yours" % how, main.state == "play" and main.player.controls_enabled and main.hud.visible, main.state)
	ok("%s: looking over your shoulder" % how, get_viewport().get_camera_3d() == main.cam_rig.cam and main.cam_rig.is_processing())
	ok("%s: fine out, and the time it was" % how, main.rain < 0.05 and absf(main.tod - tod) < 0.03, "rain %.2f, %.2f was %.2f" % [main.rain, main.tod, tod])
	ok("%s: and told where to start" % how, main.hud.banner.text.contains("Captain Brine"))
	var at: Vector3 = main.player.global_position
	Input.action_press("move_forward")
	await hold(0.6)
	Input.action_release("move_forward")
	ok("%s: and you can walk off" % how, main.player.global_position.distance_to(at) > 0.8)

func _ready():
	await fresh()
	main.start_game()
	var tod: float = main.tod     # the title has its own idea of what time it is
	await get_tree().process_frame
	ok("it opens", main.state == "opening" and opening() != null)
	await hold(2.6)
	var o = opening()
	ok("from the air", o.shot == 0 and get_viewport().get_camera_3d() == o.cam and not main.hud.visible)
	await get_tree().process_frame
	Input.action_press("interact")
	await hold(0.1)
	Input.action_release("interact")
	await hold(0.3)
	await yours("skipped", tod)
	main.queue_free()
	await hold(0.5)
	await fresh()
	main.start_game()
	tod = main.tod
	var seen := {}
	var end := Transform3D()
	for i in 700:
		await hold(0.05)
		o = opening()
		if o == null or not o.on: break
		seen[o.shot] = true
		end = o.cam.global_transform
	ok("all four, to the end", seen.has(0) and seen.has(1) and seen.has(2) and seen.has(3), str(seen.keys()))
	await hold(0.1)
	ok("and it comes to rest where the game's camera is", end.origin.distance_to(main.cam_rig.cam.global_position) < 1.6, "%.2f m" % end.origin.distance_to(main.cam_rig.cam.global_position))
	await yours("watched", tod)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
