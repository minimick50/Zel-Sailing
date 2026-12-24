extends Node
## Dev-only: favours. Everybody who asks for something exists, can be talked to, asks at
## the right time, takes the right thing and pays for it, all the way to the last one.
var main
var bad := 0
var good := 0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func through(pick := -1):
	## Reads to the end and answers; -1 takes the last option.
	var g := 0
	while main.state == "dialog" and g < 80:
		main.hud.dialog_chars = 9999.0
		if main.hud.dialog_page >= main.hud.dialog_pages.size() - 1 and not main.hud.dialog_options.is_empty():
			main.hud.dialog_choice = pick if pick >= 0 else main.hud.dialog_options.size() - 1
			main.hud.dialog_input(true, 0)
			await get_tree().process_frame
			return
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
func beside(who: String):
	if not speaker(who).is_empty(): main.player.global_position = speaker(who).pos + Vector3(0, 0.3, 1.6)
func speaker(who: String) -> Dictionary:
	for i in main.interactables:
		if i.prompt == "E  Talk to " + who: return i
	return {}
func chat(who: String, pick := -1) -> String:
	beside(who)
	await hold(0.1)
	speaker(who).action.call()
	await get_tree().process_frame
	var said: String = main.hud.dialog_pages[0] if main.state == "dialog" else ""
	for i in 8:
		if main.state != "dialog": break
		var asks: bool = main.hud.dialog_options.size() == 2 and str(main.hud.dialog_options[0]) == "I'll see to it"
		await through(pick if asks else -1)
	# One more thing?
	await hold(0.7)
	if main.state == "dialog":
		said = main.hud.dialog_pages[0]
		await through(pick)
	return said

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.fort_freed = true
	main.start_game()
	await hold(0.5)
	var f = main.favours
	var g = main.galley
	var lost: Array = f.LIST.filter(func(q): return speaker(q.who).is_empty() and not q.who in ["Skipper Tess", "Tamsin the Shipwright"]).map(func(q): return q.who)
	ok("everybody who asks is somebody you can find", lost.is_empty(), str(lost))
	var odd: Array = f.LIST.filter(func(q): return (q.has("meal") and g.dish(q.meal).is_empty()) or (q.has("food") and not q.food.keys().all(func(k): return g.FOOD.has(k))) or (q.has("beat") and not f.BEASTS.has(q.beat[0])) or (q.has("then") and f.info(q.then).is_empty()) or (q.has("fact") and (not q.has("task") or not q.fact[0] in ["race", "fish", "pages", "lens", "built", "hunt"] or (q.fact[0] == "fish" and not main.FishingScript.FISH.has(q.fact[1])) or (q.fact[0] == "hunt" and main.hunts.info(q.fact[1]).is_empty()))))
	ok("and asks for things that are real", odd.is_empty(), str(odd.map(func(q): return q.id)))
	# The first time you meet somebody they're just themselves.
	ok("nobody asks a stranger", f.nod("Old Wren") == "")
	await chat("Old Wren")
	ok("but once you've met", f.nod("Old Wren") == "?")
	var said: String = await chat("Old Wren", 1)
	ok("she asks", said.begins_with("Divebirds"), said.left(30))
	ok("say not now and she leaves it", f.active.is_empty() and f.nod("Old Wren") == "")
	said = await chat("Old Wren")
	ok("and talks as usual", not said.begins_with("Divebirds"))
	main.playtime += 300.0
	ok("until later", f.nod("Old Wren") == "?")
	await chat("Old Wren", 0)
	ok("say yes and it's on the list", f.active.has("wren_eggs") and f.lines().size() == 1, str(f.lines()))
	g.larder = {"egg": 2}
	ok("with the eggs in your bag she's got a mark", f.nod("Old Wren") == "!")
	var gold: int = main.glass
	await chat("Old Wren")
	ok("hand them over and she pays", f.done == ["wren_eggs"] and main.glass == gold + 80 and int(g.larder.egg) == 0)
	ok("and there's another when she's had a moment", f.nod("Old Wren") == "")
	main.playtime += 60.0
	ok("there it is", f.nod("Old Wren") == "?" and f.offer_from("Old Wren").id == "wren_crabs")
	# Beating things.
	f.take("wren_crabs")
	for i in 6:
		var c: Node3D = main.spawn_crab(Vector3(0, 3, -9), Vector3(0, 0, -9), 6.0)
		await get_tree().process_frame
		await get_tree().process_frame
		c.health = 1
		main.might.strike(c, Vector3.FORWARD, 9.0, "counter")
		await get_tree().process_frame
	ok("six crabs counted", f.ready(f.info("wren_crabs")), f.line(f.info("wren_crabs")))
	await chat("Old Wren")
	# All the rest, by the book.
	main.ember_solved = true
	main.reach_cleared = true
	main.has_bombs = true
	main.fort_freed = true
	main.homestead.owned = true
	var stuck := []
	for turn in 4:
		for q in f.LIST:
			if f.done.has(q.id) or (q.has("then") and not f.done.has(q.then)): continue
			f.take(q.id)
			if q.has("food"):
				for k in q.food: g.larder[k] = q.food[k]
			elif q.has("meal"): g.bag = [q.meal]
			elif q.has("beat"):
				for i in q.beat[1]: f.felled(q.beat[0])
			elif q.has("fact"):
				if f.ready(q): stuck.append(q.id + " before it's begun")
				match q.fact[0]:
					"race": main.regatta.best[q.fact[1]] = q.fact[2]
					"fish": main.fish_log[q.fact[1]] = 1
					"pages": main.pages = range(q.fact[2])
					"lens": main.lens_lit = range(q.fact[2])
					"built": main.homestead.built = ["garden", "smoke", "wall"]
					"hunt": main.hunts.ever.append(q.fact[1])
			else:
				for i in q.tally[1]: main.renown.count(q.tally[0])
			var before := [main.glass, main.might.iron, main.star_iron, main.fire_shot]
			if speaker(q.who).is_empty(): f.talk(q.who, func(): pass)
			else: speaker(q.who).action.call()
			await get_tree().process_frame
			for i in 6:
				if main.state == "dialog": await through()
			var after := [main.glass, main.might.iron, main.star_iron, main.fire_shot]
			if not f.done.has(q.id) or before == after: stuck.append(q.id)
	ok("every favour can be done, and every one pays", f.done.size() == f.LIST.size() and stuck.is_empty(), "%d of %d %s" % [f.done.size(), f.LIST.size(), str(stuck)])
	main.glass = 999
	main._dye_menu()
	ok("and there's a sail in it", main.hud.dialog_options.any(func(o): return str(o).contains("Good Neighbour")))
	await through()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(f.pack()))
	f.unpack({})
	ok("an old save has done none", f.done.is_empty() and f.active.is_empty())
	f.unpack(saved)
	ok("a new one remembers", f.done.size() == f.LIST.size())
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
