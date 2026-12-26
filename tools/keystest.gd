extends Node
## Dev-only: your keys, your settings and your save. Every sentence in the game that says which key to press has to go on
## being right when the keys have been moved, so it reads the scripts and tries them all.
const Keys = preload("res://scripts/key_names.gd")
const Keep = preload("res://scripts/keep.gd")
var main: Node
var good := 0
var bad := 0


func ok(n: String, c: bool, more := "") -> void:
	if c: good += 1
	else: bad += 1
	print("[%s] %s  %s" % ["ok" if c else "FAIL", n, more])


func press(key: int, down := true) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key as Key
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _ready() -> void:
	disk()
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	for i in 20: await get_tree().process_frame
	await keys()
	pad()
	words()
	settings()
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)


func disk() -> void:
	var p := "user://try.json"
	for end in ["", ".new", ".before", ".broken"]:
		if FileAccess.file_exists(p + end): DirAccess.remove_absolute(ProjectSettings.globalize_path(p + end))
	ok("nothing there, nothing back", Keep.take(p).is_empty() and not Keep.rescued)
	ok("one goes in", Keep.put(p, "{\"n\": 1}") and Keep.take(p).get("n") == 1.0)
	ok("and another, and the last one's kept", Keep.put(p, "{\"n\": 2}") and Keep.take(p).get("n") == 2.0 and Keep._read(p + ".before").get("n") == 1.0)
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string("{\"n\": 3, \"half of i")
	f.close()
	var d := Keep.take(p)
	ok("cut off halfway, you get the one before, and it says so", d.get("n") == 1.0 and Keep.rescued)
	ok("the bits are kept", FileAccess.file_exists(p + ".broken"))
	Keep.put(p, "{\"n\": 4}")
	DirAccess.rename_absolute(ProjectSettings.globalize_path(p), ProjectSettings.globalize_path(p + ".new"))
	ok("lights out in the middle of swapping them", Keep.take(p).get("n") == 4.0)
	Keep.put(p, "{\"n\": 5}")
	Keep.start_again(p)
	ok("starting again leaves nothing to load", Keep.take(p).is_empty())
	ok("but the old one's in a drawer", Keep._read("user://try_last_voyage.json").get("n") == 5.0)


func keys() -> void:
	Keys.put_back()
	var start: Vector3 = main.player.global_position
	ok("E is E", Keys.one("E") == "E" and Keys.line("Press E to dig.") == "Press E to dig.")
	ok("moved", Keys.move("W", KEY_I) == "" and Keys.code("W") == KEY_I)
	press(KEY_W)
	ok("the old one does nothing", not Input.is_action_pressed("move_forward"))
	press(KEY_W, false)
	press(KEY_I)
	ok("the new one walks", Input.is_action_pressed("move_forward"))
	for i in 40: await get_tree().physics_frame
	press(KEY_I, false)
	ok("and gets somewhere", main.player.global_position.distance_to(start) > 1.0)
	press(KEY_UP)
	ok("the arrows still do as well", Input.is_action_pressed("move_forward"))
	press(KEY_UP, false)
	ok("onto one that's in use", Keys.move("E", KEY_F) == "" and Keys.code("E") == KEY_F and Keys.code("F") == KEY_E)
	press(KEY_E)
	ok("they've changed places", Input.is_action_pressed("shield") and not Input.is_action_pressed("interact"))
	press(KEY_E, false)
	ok("not onto Escape", Keys.move("E", KEY_ESCAPE) != "" and Keys.code("E") == KEY_F)
	Keys.move("G", KEY_L)
	ok("both things on a key go with it", InputMap.action_get_events("bomb").any(func(e): return e is InputEventKey and e.physical_keycode == KEY_L)
		and InputMap.action_get_events("harpoon").any(func(e): return e is InputEventKey and e.physical_keycode == KEY_L))
	var was := Keys.pack()
	Keys.put_back()
	Keys.unpack(JSON.parse_string(JSON.stringify(was)))
	Keys.fit()
	ok("off the disk the same", Keys.pack() == was and Keys.code("F") == KEY_E, str(Keys.pack()))
	Keys.unpack({"E": KEY_O, "F": KEY_O})
	ok("nonsense off the disk is ignored", Keys.own.is_empty())
	Keys.fit()
	ok("the menu page", main.hud.menu.slots.get_child_count() == Keys.SLOTS.size() + 1)
	main.set_paused(true)
	main.hud.menu._pick("controls")
	await get_tree().process_frame
	var slot: Control = main.hud.menu.slots.get_children().filter(func(c): return c.label == "X")[0]
	main.hud.menu.slots.pick(slot)
	press(KEY_O)
	await get_tree().process_frame
	ok("asked for, pressed, and it's moved", Keys.code("X") == KEY_O, OS.get_keycode_string(Keys.code("X")))
	ok("written down there and then", Keep.take(main.SETTINGS_PATH).get("keys", {}).get("X", 0) == float(KEY_O))
	press(KEY_O, false)
	main.hud.menu.slots.pick(main.hud.menu.slots.get_children().filter(func(c): return c.label == "")[0])
	ok("and back", Keys.own.is_empty())
	main.set_paused(false)


func pad() -> void:
	## With a pad in your hands: nothing does two things at once, at the wheel or on your feet.
	Keys.pad = true
	for q in [[true, ["attack", "interact", "anchor", "repair", "ammo", "harpoon", "shove", "rope", "warp", "spyglass", "map", "jump", "pause"]],
			[false, ["attack", "interact", "jump", "roll", "shield", "shove", "rope", "aim", "bomb", "order", "warp", "weapon_next", "swap_arm", "spyglass", "map", "pause"]]]:
		var used := {}
		var twice := []
		for a in q[1]:
			for ev in InputMap.action_get_events(a):
				if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
					var k := "b%d" % ev.button_index if ev is InputEventJoypadButton else "a%d%s" % [ev.axis, signf(ev.axis_value)]
					if used.has(k): twice.append("%s and %s" % [used[k], a])
					used[k] = a
		ok("a button each, %s" % ("at the wheel" if q[0] else "on foot"), twice.is_empty(), str(twice))
	ok("and it's called what it is", Keys.one("G", true) == "RT" and Keys.one("R", true) == "RB" and Keys.one("X", true) == "D-pad left", "%s %s %s" % [Keys.one("G", true), Keys.one("R", true), Keys.one("X", true)])
	Keys.pad = false


func words() -> void:
	## Everything moves along to a key nobody mentions, and then nobody should be mentioning the old ones.
	var spare := [KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_F9, KEY_F10, KEY_F12, KEY_KP_0, KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5, KEY_KP_6, KEY_KP_7, KEY_KP_8, KEY_KP_9, KEY_INSERT, KEY_HOME, KEY_END]
	for i in Keys.SLOTS.size(): Keys._put(Keys.SLOTS[i][0], spare[i])
	Keys.fit()
	var lit := RegEx.new()
	lit.compile("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var tells := RegEx.new()
	tells.compile("\\b([Pp]ress|[Hh]old|[Tt]ap|[Ww]ith|that's) ([A-Z]|Space|Shift)\\b(?!')|\\b([B-Z]|Space|Shift) (raises|lowers|drops|again|throws|shoves|runs|climbs|lets)\\b|\\((Shift|Q to|X, and)|[Hh]ammer E\\b|Click, or E|^T: |Z, or d-pad|\\bA/D\\b|\\bA and D\\b|\\(([A-Z])\\)")
	var seen := 0
	var wrong := []
	for f in DirAccess.get_files_at("res://scripts"):
		if not f.ends_with(".gd") or f in ["key_names.gd", "photo.gd"]: continue
		for m in lit.search_all(FileAccess.get_file_as_string("res://scripts/" + f)):
			var s: String = m.get_string(1)
			if tells.search(s) == null: continue
			seen += 1
			var out := Keys.line(s)
			if tells.search(out) != null: wrong.append("%s: %s" % [f, tells.search(out).get_string()])
	ok("every sentence that names a key names the new one", wrong.is_empty() and seen > 30, "%d of them; %s" % [seen, wrong])
	ok("and the caps", Keys.one("E") != "E" and Keys.one("WASD") != "WASD", Keys.one("WASD"))
	Keys.put_back()


func settings() -> void:
	main.set_setting("SFX", 0.35)
	main.set_setting("view", 2.0)
	main.save_settings()
	ok("a wider look", main.cam_rig.wide > 70.0)
	ok("settings are kept by themselves", is_equal_approx(Keep.take(main.SETTINGS_PATH).get("SFX", 0.0), 0.35))
	main.save_game()
	Keep.start_again(main.SAVE_PATH)
	var kept: Dictionary = main.settings.duplicate()
	main.settings["SFX"] = 0.8
	main._load_settings()
	ok("and a new game doesn't lose them", is_equal_approx(main.settings.SFX, 0.35), str(kept.SFX))
	main.set_setting("SFX", 0.8)
	main.set_setting("view", 1.0)
	main.save_settings()
	main.state = "play"
	main.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	ok("only the real game stops for somebody at the door", not get_tree().paused)
