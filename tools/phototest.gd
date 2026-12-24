extends Node
## Dev-only: photo mode puts everything back as it found it, and the wardrobe dresses you.
var main
var bad := 0
var good := 0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s, true).timeout
func key(code: int, down := true):
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await get_tree().process_frame
	await get_tree().process_frame
	if down:
		await key(code, false)

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	main.start_game()
	await hold(0.6)
	var P = main.photo
	var p = main.player
	p.global_position = Vector3(0, 2.4, 6)
	await hold(0.4)
	var tod: float = main.tod
	var day: int = main.day_count
	var arm: Quaternion = p.j["arm_l"].quaternion
	var yaw: float = p.visual.rotation.y
	var cam: Camera3D = get_viewport().get_camera_3d()
	await key(KEY_P)
	await key(KEY_P, false)
	ok("P opens it", P.on and get_tree().paused and get_viewport().get_camera_3d() == P.cam and not main.hud.visible)
	var t0: float = main.time
	var at: Vector3 = P.cam.global_position
	Input.action_press("move_forward")
	await hold(0.5)
	Input.action_release("move_forward")
	ok("the camera flies and nothing else moves", P.cam.global_position.distance_to(at) > 0.8 and main.time == t0, "%.1f m" % P.cam.global_position.distance_to(at))
	P.cam.global_position = Vector3(300, 5, 300)
	await hold(0.1)
	ok("but not out of sight", P.cam.global_position.distance_to(p.global_position) < 46.0)
	P._set_hour(0.86)
	ok("it's evening", main.night > 0.5 or main.tod == 0.86)
	P._set_hour(0.2)
	P._set_hour(0.3)
	for i in 7: await key(KEY_F)
	ok("round all the filters and back to none", P.filter == 0 and not P.veil.visible)
	await key(KEY_V)
	ok("wave", p.j["arm_r"].quaternion.angle_to(arm) > 0.5)
	await key(KEY_C)
	P.folder()
	P.snap()
	await hold(0.4)
	ok("the picture's on the disk", FileAccess.file_exists(P.last), P.last)
	DirAccess.remove_absolute(P.last)
	await key(KEY_ESCAPE)
	await hold(0.1)
	ok("and out", not P.on and not get_tree().paused and get_viewport().get_camera_3d() == cam and main.hud.visible)
	ok("same hour, same day", absf(main.tod - tod) < 0.002 and main.day_count == day, "%.3f %.3f" % [main.tod, tod])
	ok("same stance", absf(wrapf(p.visual.rotation.y - yaw, -PI, PI)) < 0.05, "%.2f %.2f, facing %s" % [p.visual.rotation.y, yaw, p.facing])
	main.open_dialog("Nobody", ["Hello."])
	await key(KEY_P)
	ok("not in the middle of a chat", not P.on)
	main.hud.dialog_chars = 9999.0
	main.hud.dialog_input(true, 0)
	await get_tree().process_frame
	# The wardrobe.
	var W = main.Wardrobe
	var pal: Variant = p.rig.mat.get_shader_parameter("pal")
	ok("six coats to start with", W.COATS.filter(func(c): return W.yours(main, c)).size() == 6)
	W.open(main)
	main.hud.dialog_chars = 9999.0
	main.hud.dialog_choice = 1
	main.hud.dialog_input(true, 0)
	await hold(0.1)
	ok("blue", main.outfit == "harbour" and str(p.rig.mat.get_shader_parameter("pal")) != str(pal) if pal != null else main.outfit == "harbour")
	main.jarl_beaten = true
	ok("the Jarl's comes later", W.yours(main, W.coat("rime")) and not W.yours(main, W.coat("squall")))
	main.hats_owned = ["Diver's Helm", "Straw Hat"]
	ok("and hats", W.HATS.filter(func(h): return main.hat_unlocked(h)).size() == 2)
	ok("every coat waits on something real", W.COATS.all(func(c): return not c.has("needs") or c.needs == "race" or c.needs in main))
	main.save_game()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://seaward_trials_save.json"))
	ok("it's in the save", d.outfit == "harbour")
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
