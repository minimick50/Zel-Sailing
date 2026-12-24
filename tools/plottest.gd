extends Node
## Dev-only: the Plot. Buying it, building on it, what each thing does, and that it's all
## still there after a save.
var main
var bad := 0
var good := 0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func say(pick: int) -> void:
	var g := 0
	while main.state == "dialog" and g < 60:
		main.hud.dialog_chars = 9999.0
		if main.hud.dialog_page >= main.hud.dialog_pages.size() - 1 and not main.hud.dialog_options.is_empty():
			main.hud.dialog_choice = pick
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.6)
	var H = main.homestead
	var p = main.player
	p.invuln = 999.0
	p.global_position = H.POS + Vector3(1.6, 2.3, 7.0)
	await hold(0.4)
	ok("you can stand on it", p.is_on_floor() and not p.swimming)
	ok("it's for sale", H.notice.visible and not H.table.visible)
	main.glass = 100
	H._read()
	await say(0)
	ok("not for a hundred", not H.owned and main.glass == 100)
	main.glass = 160
	H._read()
	await say(0)
	ok("yours for a hundred and fifty", H.owned and main.glass == 10 and H.table.visible and not H.notice.visible)
	ok("pegged out", H.sites["cottage"].stakes != null)
	ok("can't build on hope", not H.raise_("cottage") and H.built.is_empty())
	main.hud.close_dialog() if main.hud.has_method("close_dialog") else null
	await say(99)
	var caps := [main.plank_cap(), main.bomb_cap(), H.bag()]
	main.glass = 5000
	main.might.iron = 20
	var paid := true
	for pl in H.PLANS:
		main.planks = 15
		var was := [main.glass, main.might.iron]
		var did: bool = H.raise_(pl.id)
		paid = paid and did and main.glass == was[0] - pl.coin and main.might.iron == was[1] - pl.iron and main.planks == 15 - pl.plank
		await hold(0.1)
	ok("all eight go up, and each takes what it said", paid and H.built.size() == 8, str(H.built))
	ok("nothing twice", not H.raise_("cottage"))
	ok("every plan can be afforded with what you can carry", H.PLANS.all(func(q): return q.plank <= 15))
	ok("storehouse", main.plank_cap() == caps[0] + 10 and main.bomb_cap() == caps[1] + 5 and H.bag() == 5, "%s" % str([main.plank_cap(), main.bomb_cap(), H.bag()]))
	await hold(0.9)
	# Everything can be walked up to.
	var spots: Array = main.interactables.filter(func(i): return i.pos.distance_to(H.POS) < 26.0)
	for i in spots:
		if i.prompt == "E  Read the notice": continue
		var best := 99.0
		for k in 12:
			var a := TAU * k / 12.0
			p.global_position = i.pos + Vector3(cos(a), 0, sin(a)) * 1.2 + Vector3.UP * 0.5
			p.velocity = Vector3.ZERO
			await get_tree().physics_frame
			await get_tree().physics_frame
			await hold(0.32)
			if p.is_on_floor() and not p.swimming and absf(p.global_position.y - i.pos.y) < 1.2:
				best = minf(best, p.global_position.distance_to(i.pos))
				if best < i.r: break
		ok("reach: " + i.prompt, best < i.r, "%.1f of %.1f" % [best, i.r])
	# What they do.
	var day: int = main.day_count
	main.planks = 0
	H._haul()
	H._haul()
	ok("one haul a day off the jetty", main.planks == 5)
	main.galley.larder = {}
	H._pick()
	H._pick()
	ok("one picking a day", main.galley.larder.values().reduce(func(a, b): return a + b, 0) == 3, str(main.galley.larder))
	main.might.iron = 0
	main.glass = 500
	H._melt()
	await say(0)
	H._melt()
	await say(0)
	ok("one melt a day", main.might.iron == 2 and main.glass == 400 and main.planks == 3, "%d iron" % main.might.iron)
	var most: int = p.max_health
	main.tod = 0.6
	H._sleep()
	await say(0)
	await get_tree().process_frame
	ok("a night's sleep", p.max_health == most + 4 and p.health == p.max_health and main.day_count == day + 1 and absf(main.tod - 0.27) < 0.02, "%d health, day %d" % [p.max_health, main.day_count])
	H._haul()
	ok("and a new day's planks", main.planks == 8)
	main.tod = 0.4
	main.last_tod = 0.4
	var moon: int = main.moon_day
	main.sleep_until(0.845)
	ok("an afternoon's nap isn't a day", main.day_count == day + 1 and main.moon_day == moon + 1)
	H.rested = 0.01
	await hold(0.1)
	ok("it wears off", p.max_health == most)
	main.galley.bag = ["broth"]
	main.galley.eat("broth")
	ok("smoked meals last", absf(main.galley.left - 540.0) < 2.0, "%.0f s" % main.galley.left)
	ok("the wall: nothing yet", H.hung.is_empty() and H.edge() == 1.0)
	main.cave_cleared = true
	main.vault_cleared = true
	main.jarl_beaten = true
	H._hang()
	ok("the wall: three up", H.hung.size() == 3 and absf(H.edge() - 1.03) < 0.001)
	ok("something for every great foe", main.might.GREAT.keys().all(func(k): return H.TROPHIES.has(k)))
	for c in 4:
		H._point()
		await say(c)
		var t0 := 0.0
		while main.wind_told and t0 < 700.0:
			main._update_wind(0.25)
			t0 += 0.25
		var want: Vector3 = [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)][c]
		ok("wind to the " + ["north", "east", "south", "west"][c], main.wind_dir.dot(want) > 0.99 and t0 < 25.0, "%.0f s" % t0)
	for i in 1000: main._update_wind(0.5)
	ok("holds for most of ten minutes", main.wind_dir.dot(Vector3(-1, 0, 0)) > 0.99)
	main.save_game()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://seaward_trials_save.json"))
	ok("it's in the save", d.homestead.owned == true and d.homestead.built.size() == 8 and int(d.day_count) == main.day_count)
	# And the real thing: shut the game and start it again.
	main.lens_lit = [0, 1]
	main.pages = [2, 5]
	main.fish_log = {"glasseel": 2}
	H.rested = 200.0
	main.crew.refresh()
	var strong: int = main.player.max_health
	main.save_game()
	main.lease.mine = {"Home Isle": "fought"}     # or there's a fee for landing
	main.save_game()
	var coins: int = main.glass
	var day2: int = main.day_count
	main.queue_free()
	await hold(0.3)
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.6)
	H = main.homestead
	ok("and out again", H.owned and H.built.size() == 8 and H.table.visible and not H.notice.visible and H.sites["cottage"].has("up"))
	ok("with everything else", main.glass == coins and main.day_count == day2 and main.pages == [2, 5] and main.lens_lit.size() == 2 and int(main.fish_log.get("glasseel", 0)) == 2, "%d coins, day %d, pages %s" % [main.glass, main.day_count, str(main.pages)])
	ok("still rested", main.player.max_health == strong, str(main.player.max_health))
	ok("trophies back up", H.hung.size() == 3)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
