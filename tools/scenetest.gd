extends Node
## Dev-only: every cutscene from end to end, and whether you get your game back afterwards.
## Parts: each (all of them, shot by shot; nothing in front of whoever's talking), lands (a landing on every isle), when (what sets
## them off, one at a time, and old saves), box (the picture box: watch it again, and back indoors), puss (the ship's cat), party.
var main
var p
var S
var R
var bad := 0
var good := 0
var tunes := {}
var setup := 0                 # ms to get everybody in their places
func ok(what: String, yes: bool, note = "") -> void:
	print("[%s] %s  %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(sec: float): await get_tree().create_timer(sec).timeout
func tap(key: String):
	await get_tree().process_frame
	Input.action_press(key)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(key)

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.8)
	main.sloop_timer = 9999.0
	main.weather_timer = 9999.0
	p = main.player
	S = main.scenes
	R = S.reels
	fit()
	var only := OS.get_cmdline_user_args()
	for part in ["each", "each2", "lands", "when", "box", "puss", "party"]:
		if only.is_empty() or part in only:
			fit()
			S.waiting.clear()
			await call("t_" + part)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func fit():
	p.max_health = 60
	p.health = 60
	main.tod = 0.36
	main.last_tod = 0.36
	if main.indoors.inside != "": main.indoors.leave()
	if p.in_boat: main._leave_boat()
	p.velocity = Vector3.ZERO
	p.global_position = Vector3(6, 2.4, 6)
	main.boat.global_position = main.BOAT_DOCK

func ready_for(id: String):
	fit()
	match id:
		"home":
			main.homestead.owned = true
			main.homestead.built = ["cottage"]
			main.homestead._dress()
		"crake": main.crew.hired = ["bex"]
		"sail":
			main._board_boat()
			main.boat.global_position = Vector3(66, 0, 34)
	for i in 3: await get_tree().physics_frame

func mine_again() -> String:
	## Everything back where it was?
	var w: Array = []
	if S.on: w.append("still on")
	if main.state != "play": w.append("state " + main.state)
	if not main.hud.visible: w.append("no hud")
	if not p.controls_enabled: w.append("no controls")
	if get_viewport().get_camera_3d() != main.cam_rig.cam: w.append("camera")
	if S.set_ != null or S.cabin != null or not S.cast.is_empty() or not S.props.is_empty() or not S.hidden.is_empty(): w.append("things left lying about")
	if main.indoors.inside != "" or main.in_cave or main.indoors.filming: w.append("still in somebody's house")
	if main.env.background_mode == Environment.BG_COLOR: w.append("no sky")
	if absf(main.tod - 0.36) > 0.02: w.append("time %.2f" % main.tod)
	if S.no_hero or not p.visual.visible: w.append("invisible")
	if S.cue != "": w.append("tune still going")
	for n in main.get_children():
		if "who" in n and n is StaticBody3D and n.has_method("_pose") and not n.visible and str(n.who) in ["Captain Brine", "Pell the Trader", "Marlo", "Professor Quill", "Morel the Lamplighter"]: w.append(str(n.who) + " never came back")
	return ", ".join(w)

func run(id: String, how: Callable) -> Array:
	## [how many shots, how long, what's wrong with them]
	var wrong: Array = []
	var began := Time.get_ticks_msec()
	how.call()
	setup = Time.get_ticks_msec() - began
	await get_tree().process_frame
	if not S.on: return [0, 0.0, ["it never started"]]
	var many: int = S.shots.size()
	for s in S.shots:
		if s.get("cue", "") != "": tunes[s.cue] = true
	var whole := 0.0
	var seen := -1
	for go in 900:
		if not S.on: break
		if S.shot != seen:
			seen = S.shot
			var s: Dictionary = S.shots[seen]
			whole += s.t
			for i in 4: await get_tree().physics_frame
			if not S.on or S.shot != seen: continue
			if s.has("say") and s.t < 1.2 + s.say.length() * 0.035: wrong.append("shot %d: nobody could read that in %.1f s" % [seen, s.t])
			if s.get("who", "") != "" and S.cast.has(s.who):
				# Is there anything between you and whoever's talking?
				var c: Dictionary = S.cast[s.who]
				var n: Node3D = c.n
				var head: Vector3 = n.global_position + Vector3.UP * (1.45 if c.act != "sit" else 1.0) * n.global_basis.get_scale().y
				var eye: Vector3 = S.cam.global_position
				var ray := PhysicsRayQueryParameters3D.create(eye, eye.lerp(head, 0.90), 1)
				for q in S.hidden:
					if q[0] is CollisionObject3D: ray.exclude += [q[0].get_rid()]
				var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(ray)
				if not hit.is_empty(): wrong.append("shot %d: something's in front of %s" % [seen, s.who])
				if S.cam.is_position_behind(head) or not get_viewport().get_visible_rect().grow(20).has_point(S.cam.unproject_position(head)): wrong.append("shot %d: %s isn't in it" % [seen, s.who])
				if eye.distance_to(head) < 0.9: wrong.append("shot %d: right up %s's nose (%.1f)" % [seen, s.who, eye.distance_to(head)])
			elif s.get("who", "") != "" and not s.who in ["B. Flounce", "Everybody", "Mr Loft, from inside", "The Undermanager", "The Foreman", "The Adjudicator", "Admiral Crake", "Pimm", "Captain Redmane", "Air Commodore Loft"]: wrong.append("shot %d: who's %s?" % [seen, s.who])
			if not s.t < 1.0 and s.has("look"):
				var eye: Vector3 = S.cam.global_position
				if main.indoors.inside == "" and eye.y < 200.0:
					if eye.y < main.wave_height(eye.x, eye.z) + 0.15: wrong.append("shot %d: under water" % seen)
					var q := PhysicsPointQueryParameters3D.new()
					q.position = eye
					q.collision_mask = 1
					if not main.get_world_3d().direct_space_state.intersect_point(q, 1).is_empty(): wrong.append("shot %d: inside something" % seen)
			S.t = 99.0
		await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	return [many, whole, wrong]

func some(ids: Array):
	S.enabled = true
	for id in ids:
		if id == "party": continue
		await ready_for(id)
		var r: Array = await run(id, func(): S.show_(id))
		await get_tree().physics_frame
		var left := mine_again()
		ok("%s: %d shots, %.0f s, set up in %d ms" % [R.TITLES[id], r[0], r[1], setup], r[2].is_empty() and left == "" and r[0] >= 2 and r[1] < 75.0, "%s %s" % [r[2] if not r[2].is_empty() else "", left])
		S.waiting.clear()
		if main.state == "dialog": main.hud.dialog_open = false
	S.enabled = false

func t_each():
	ok("every one's got a name", R.TITLES.size() >= 38 and R.TITLES.keys().all(func(id): return S.has_method("_scene_" + id) or R.has_method(id)), R.TITLES.size())
	await some(R.TITLES.keys().slice(0, 20))

func t_each2():
	await some(R.TITLES.keys().slice(20))
	ok("tunes to go with them", tunes.keys().all(func(q): return ResourceLoader.exists("res://audio/%s_theme.wav" % q)) and ["puppet", "after", "meridian"].all(func(q): return tunes.has(q)), tunes.keys())

func t_lands():
	S.enabled = true
	var gags := 0
	for isl in main.islands:
		if isl.name == "" or isl.name in S.NO_ARRIVAL: continue
		fit()
		main._board_boat()
		main.boat.global_position = isl.pos + Vector3(0, 0, isl.r + 30.0)
		main.boat.speed = 0.0
		for i in 3: await get_tree().physics_frame
		var r: Array = await run(isl.name, func(): S.landing(isl))
		if r[0] > 1: gags += 1
		await get_tree().physics_frame
		var left := mine_again()
		ok("%s: %d shots, %.0f s" % [isl.name, r[0], r[1]], r[2].is_empty() and left == "" and r[1] < 24.0, "%s %s" % [r[2] if not r[2].is_empty() else "", left])
	ok("somebody at nearly every landing", gags >= 18, gags)
	S.enabled = false

func t_when():
	S.enabled = true
	S.look_t = 99.0
	main.might.lessons = main.might.lessons.filter(func(l): return not str(l).begins_with("scene") and l != "reels_begun")
	main.might.told("scenes_begun")
	# Somebody who's already done half of it.
	main.fort_freed = true
	main.pages = [0, 1, 2, 3, 4]
	S._what_has_happened()
	ok("an old hand isn't told what they were there for", S.waiting.is_empty() or not (S.waiting.has("fort") or S.waiting.has("puppets1")), S.waiting)
	S.waiting.clear()
	for q in [["reach", "reach_cleared"], ["jarl", "jarl_beaten"], ["coil", "tide_slain"], ["dark", "many_beaten"], ["bell", "quiet_beaten"], ["forge", "forge_beaten"], ["laird", "laird_beaten"], ["mine", "mine_beaten"], ["moth", "moth_beaten"], ["mire", "gulper_beaten"]]:
		main.set(q[1], true)
		S._what_has_happened()
		ok("%s sets off %s" % [q[1], q[0]], S.waiting.has(q[0]), S.waiting)
		main.might.told("scene_" + q[0])
		S.waiting = []
	main.pages = [0, 1, 2, 3, 4, 5, 6, 7]
	S._what_has_happened()
	ok("eight pages, part two", S.waiting.has("puppets2") and not S.waiting.has("puppets3"), S.waiting)
	S.waiting.clear()
	fit()
	S.rest = 0.0
	S.later("reach2")
	S.waiting = ["bell"]
	main.might.lessons.erase("scene_bell")
	for i in 60:
		await hold(0.1)
		if S.on: break
	ok("starts by itself when it's quiet", S.on)
	await hold(0.5)
	await tap("roll")
	await get_tree().process_frame
	ok("roll and it's over", not S.on and mine_again() == "", mine_again())
	ok("and a breather before the next", S.rest > 30.0, S.rest)
	S.waiting.clear()
	S.enabled = false

func say_all(pick := -1) -> void:
	for i in 14:
		if main.state != "dialog": return
		main.hud.dialog_chars = 9999.0
		var last: bool = main.hud.dialog_page >= main.hud.dialog_pages.size() - 1
		if last and main.hud.dialog_options.size() > 0:
			main.hud.dialog_choice = pick if pick >= 0 else main.hud.dialog_options.size() - 1
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		await get_tree().process_frame
		if last: return

func t_box():
	S.enabled = false        # it works even if you've turned them off
	main.might.lessons.erase("scene_bell")
	S.waiting = ["bell"]
	await get_tree().process_frame
	await get_tree().process_frame
	ok("turned off, it's still on the roll", not S.on and S.waiting.is_empty() and R.seen().has("bell"))
	var I = main.indoors
	main.might.lessons = main.might.lessons.filter(func(l): return not str(l).begins_with("scene_"))
	main.visited = ["Home Isle"]
	I.enter("pub")
	await get_tree().physics_frame
	I.houses._pictures(0)
	ok("nothing on the roll yet", main.state == "dialog" and main.hud.dialog_options.is_empty())
	await say_all()
	for id in R.TITLES: main.might.told("scene_" + id)
	main.visited = ["Home Isle", "Gull Rock"]
	I.houses._pictures(0)
	ok("eight to a page, and a handle", main.hud.dialog_options.size() == 11, main.hud.dialog_options.size())
	await say_all(8)
	ok("turned the handle", main.state == "dialog" and main.hud.dialog_pages.size() == 1)
	await say_all(1)
	for i in 4: await get_tree().process_frame
	ok("watching it", S.on and I.inside != "pub" and (I.inside == "" or I.filming), [S.on, I.inside])
	for go in 400:
		if not S.on: break
		S.t = 99.0
		await get_tree().process_frame
	for i in 6: await get_tree().physics_frame
	ok("and back in the pub", I.inside == "pub" and main.in_cave and p.controls_enabled and main.state == "play", [I.inside, main.state])
	I.leave()
	ok("by the right door", p.global_position.distance_to(I.doors.filter(func(d): return d.id == "pub")[0].at) < 2.0)
	I.enter("pub")
	await get_tree().physics_frame
	I.houses._replay(R.isle("Gull Rock"))
	for i in 3: await get_tree().process_frame
	ok("a landing, again", S.on)
	S._end()
	for i in 4: await get_tree().process_frame
	ok("back again", I.inside == "pub")
	I.houses.gifts = I.houses.GIFTS.keys()
	I.houses.partied = true
	I.houses._replay("party")
	for i in 3: await get_tree().process_frame
	ok("the party, again", S.on and I.filming and S.cast.has("Big Inga"))
	S._end()
	for i in 4: await get_tree().process_frame
	ok("back, and it only counts once", I.inside == "pub" and not I.filming and I.houses.partied and main.hat != "Party Hat", main.hat)
	I.leave()

func t_puss():
	main.might.lessons.erase("ships_cat")
	if is_instance_valid(R.puss): R.puss.free()
	R.puss = null
	R.puss_about(0.1)
	ok("no cat", R.puss == null)
	S.enabled = true
	fit()
	S.show_("cat")
	for i in 3: await get_tree().process_frame
	while S.on:
		S.t = 99.0
		await get_tree().process_frame
	for i in 4: await get_tree().process_frame
	ok("cat", is_instance_valid(R.puss) and R.puss.is_visible_in_tree() and main.might.lessons.has("ships_cat"))
	main.rain = 0.8
	R.puss_about(0.1)
	ok("not in the wet", not R.puss.visible)
	main.rain = 0.0
	S.enabled = false

func t_party():
	var I = main.indoors
	S.enabled = true
	main.might.lessons.erase("scene_party")
	I.houses.gifts = I.houses.GIFTS.keys()
	I.houses.partied = false
	if not I.doors.any(func(d): return d.id == "own"): I.doors.append({"id": "own", "at": Vector3(0, 3, 0), "away": Vector3.BACK})
	I.enter("own")
	for i in 300:
		await get_tree().process_frame
		if S.on: break
	ok("surprise", S.on and I.inside == "own")
	var r: Array = await run("party", func(): pass)
	ok("everybody says something", r[0] >= 7 and r[2].is_empty(), r)
	for i in 4: await get_tree().process_frame
	ok("hat on, and still at home", I.houses.partied and main.hat == "Party Hat" and I.inside == "own" and main.in_cave and p.controls_enabled)
	I.leave()
	S.enabled = false
