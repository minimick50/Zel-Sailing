extends Node
## Dev-only: the Driftmarket Players. Parts: barge (you can walk on and climb out of the sea), book
## (what's on), good (a bot gets five roses), bad (one that just stands there), quit, save, all.
var main
var p
var th
var bad_ := 0
var good_ := 0
func ok(what: String, yes: bool, note = "") -> void:
	print("[%s] %s  %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good_ += 1
	else: bad_ += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func talk_out(pick := -1):
	for i in 90:
		if main.state != "dialog": return
		main.hud.dialog_chars = 999.0
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(1.0)
	main.sloop_timer = 9999.0
	main.weather_timer = 9999.0
	p = main.player
	th = main.theatre
	var only := OS.get_cmdline_user_args()
	for part in ["barge", "book", "good", "bad", "quit", "all", "save"]:
		if only.is_empty() or part in only: await call("t_" + part)
	print("[done] ok=%d fail=%d" % [good_, bad_])
	get_tree().quit(1 if bad_ else 0)

func t_barge():
	var o: Vector3 = main.driftmarket.POS
	p.global_position = o + Vector3(15.2, 1.9, 2.4)
	p.velocity = Vector3.ZERO
	await hold(0.4)
	main.cam_rig.yaw = -PI * 0.5
	Input.action_press("move_forward")
	await hold(2.2)
	Input.action_release("move_forward")
	var at: Vector3 = p.global_position - o
	ok("over the gangway on foot", at.x > 21.8 and at.y > 1.0 and p.is_on_floor(), str(at.round()))
	for q in [Vector3(33.6, 3.2, -5.2), Vector3(35.0, 3.2, 3.0), Vector3(23.0, 2.0, 6.0), Vector3(29.8, 2.0, 0.6)]:
		p.global_position = o + q
		p.velocity = Vector3.ZERO
		await hold(0.4)
		ok("floor at %s" % q, p.is_on_floor() and p.global_position.y - o.y > 1.0, "%.2f" % (p.global_position.y - o.y))
	p.global_position = o + Vector3(33.6, 1.7, -7.3)
	await hold(0.2)
	main.cam_rig.yaw = PI
	Input.action_press("move_forward")
	await hold(0.8)
	Input.action_release("move_forward")
	ok("up the steps onto the stage", p.global_position.y - o.y > 2.2, "%.2f" % (p.global_position.y - o.y))
	p.global_position = o + Vector3(40.6, -0.6, 0.6)
	await hold(0.8)
	var near = main.interactables.filter(func(i): return i.prompt == "E  Climb up" and i.pos.distance_to(p.global_position) < i.r and (not i.has("valid") or i.valid.call()))
	ok("a way out of the water", p.swimming and not near.is_empty())
	if not near.is_empty():
		near[0].action.call()
		await hold(0.5)
		ok("and you're out", p.is_on_floor() and not p.swimming)

func t_book():
	ok("nothing to put on yet", th.bill().is_empty())
	th.talk()
	await get_tree().process_frame
	ok("and he says so", main.state == "dialog")
	await talk_out()
	ok("every great foe's got a play", main.might.GREAT.keys().all(func(k): return th.PLAYS.has(k)) and th.PLAYS.keys().all(func(k): return main.might.GREAT.has(k)), str(th.PLAYS.size()))
	main.cave_cleared = true
	main.boss_defeated = true
	ok("they turn up as you beat them", th.bill() == ["mother", "king"], str(th.bill()))
	main.boss_defeated = false

func perform(which: String, skill: String) -> Dictionary:
	var said := {}
	th.start(which)
	var t := 0.0
	var pressed := ""
	var cues := {}
	while th.on and t < 110.0:
		await get_tree().process_frame
		if not th.on: break
		t += get_process_delta_time()
		if pressed != "":
			Input.action_release(pressed)
			pressed = ""
		if main.state == "dialog":
			if th.state == "asking":
				said["asked"] = true
				main.hud.dialog_chars = 999.0
				var opts: Array = main.hud.dialog_options
				var want := 0
				for i in opts.size():
					if str(opts[i]) in th.LAST[th.mood]: want = i
				await get_tree().process_frame
				# The right one, however the page is turned.
				for k in 4:
					if main.state != "dialog": break
					main.hud.dialog_choice = want
					main.hud.dialog_chars = 999.0
					main.hud.dialog_input(true, 0)
					await get_tree().process_frame
			else:
				await talk_out()
			continue
		if th.state == "cue":
			cues[th.cue] = true
			if skill == "good" and th.cue != "noble" and absf(th.due - th.t) < 0.05:
				pressed = th.CUES[th.cue][0]
				Input.action_press(pressed)
	if pressed != "": Input.action_release(pressed)
	said["t"] = t
	said["cues"] = cues.size()
	return said

func t_good():
	for which in ["mother", "crake"]:
		var had: int = main.glass
		var r: Dictionary = await perform(which, "good")
		await hold(0.3)
		ok("%s: five roses for getting it right" % which, int(th.best.get(which, 0)) == 5, "%d, %.0f s, %d sorts of cue" % [int(th.best.get(which, 0)), r.t, r.cues])
		ok("%s: paid" % which, main.glass > had, "+%d" % (main.glass - had))
		ok("%s: he has something to say about it" % which, main.state == "dialog")
		await talk_out()
		ok("%s: and you're back in the house, able to move" % which, main.state == "play" and p.controls_enabled and get_viewport().get_camera_3d() == main.cam_rig.cam and p.global_position.distance_to(th.global_position + Vector3(23.6, 1.4, 2.4)) < 1.5)

func t_bad():
	th.best = {}
	var r: Dictionary = await perform("laird", "bad")
	ok("standing there gets you next to nothing", int(th.best.get("laird", 9)) <= 1, str(th.best.get("laird")))
	await talk_out()

func t_quit():
	th.start("mother")
	await hold(1.0)
	p.health = 0
	await hold(0.3)
	ok("it stops if you do", not th.on and not is_instance_valid(th.pup))
	p.health = 6
	main.died_timer = -1.0
	p.controls_enabled = true
	await hold(0.3)

func t_all():
	# Every puppet stands up, and fits on the stage.
	for k in th.PLAYS:
		th.play = k
		th._make_puppet()
		await get_tree().process_frame
		var tall := 0.0
		var wide := 0.0
		var n := 0
		for mi in th.pup.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = th.pup.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
			tall = maxf(tall, b.end.y)
			wide = maxf(wide, b.size.z)
			n += 1
		ok("%s fits" % k, tall > 1.2 and tall < 4.4 and wide < 4.6 and n > 2, "%.1f high, %.1f long" % [tall, wide])
		th.pup.queue_free()
		th.hand.queue_free()
		await get_tree().process_frame

func t_save():
	th.best = {"mother": 5, "laird": 3}
	th.played = {"mother": 2}
	var d: Dictionary = JSON.parse_string(JSON.stringify(th.pack()))
	th.unpack({})
	ok("an old save's no trouble", th.best.is_empty())
	th.unpack(d)
	ok("the notices are kept", th.best == {"mother": 5, "laird": 3} and th.played == {"mother": 2}, str(th.best))
