extends Node
## Dev-only: cooking. Where food comes from, what the pot will and won't do, and that
## each meal really does what it says.
var main
var bad := 0
var good := 0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func close():
	var g := 0
	while main.state == "dialog" and g < 80:
		main.hud.dialog_chars = 9999.0
		if not main.hud.dialog_options.is_empty(): main.hud.dialog_choice = main.hud.dialog_options.size() - 1
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.4)
	var g = main.galley
	var p = main.player
	# Getting it.
	main.fishing.fish_kind = "snapper"
	main.fishing._land_fish()
	main.fishing.stop()
	ok("a fish goes in the larder", int(g.larder.get("snapper", 0)) == 1)
	var got := 0
	for i in 60:
		var e: Node3D = main.spawn_enemy(Vector3(0, 3, -9), Vector3(0, 0, -9), 6.0, Color.WHITE, 1.0)
		await get_tree().process_frame
		e.health = 1
		main.might.strike(e, Vector3.FORWARD, 3.0, "spin")
	got = int(g.larder.get("toadleg", 0))
	ok("about a third of toads leave a leg", got >= 10 and got <= 35, "%d of 60" % got)
	# The pot.
	var pots: int = main.interactables.filter(func(i): return i.prompt == "E  Cook something").size()
	ok("there are pots about", pots == 7 + main.camps.sites.size(), str(pots))
	g.larder = {}
	g.look()
	ok("the pot lists everything", main.hud.dialog_options.size() == g.MENU.size() + 1)
	await close()
	g._cook(g.dish("chowder"))
	ok("nothing comes of nothing", g.bag.is_empty())
	await close()
	g.larder = {"claw": 9, "sardine": 9, "toadleg": 9, "hardtack": 9, "egg": 9, "snapper": 9, "puffcap": 9, "bone": 9, "moonfish": 9, "galefish": 9}
	for id in ["chowder", "bun", "pie"]:
		g._cook(g.dish(id))
		await close()
	ok("three meals packed, and the food's gone", g.bag == ["chowder", "bun", "pie"] and g.larder.claw == 7 and g.larder.sardine == 8 and g.larder.hardtack == 8, str(g.larder))
	g._cook(g.dish("eggs"))
	await close()
	ok("no room for a fourth", g.bag.size() == 3 and g.larder.egg == 8)
	# Eating.
	var had: int = p.max_health
	g.eat("chowder")
	ok("chowder: four more health", p.max_health == had + 4 and p.health == p.max_health)
	var d: Node3D = main.spawn_enemy(Vector3(0, 3, -9), Vector3(0, 0, -9), 6.0, Color.WHITE, 1.0)
	await get_tree().process_frame
	d.health = 500
	d.set_meta("hale", true)
	var blow := func(how: String) -> float:
		d.hurt_timer = 0.0
		d.set_meta("chip", 0.0)
		var h0: int = d.health
		main.might.strike(d, Vector3.FORWARD, 100.0, how)
		return float(h0 - d.health)
	var plain: float = blow.call("cut")
	g.eat("bun")
	ok("one meal at a time", p.max_health == had and p.health <= had)
	d.health = 500
	var better: float = blow.call("cut")
	d.health = 500
	var gun: float = blow.call("gun")
	ok("a bun: blade up a fifth, guns not", absf(better / plain - 1.2) < 0.02 and gun == plain, "%d, %d, %d" % [plain, better, gun])
	main.might.carry = 0.0
	g.eat("pie")
	ok("a pie: a quarter off", main.might.soak(4) == 3)
	g.bag = ["eggs", "sardines", "moonfish"]
	var slow: float = main.weapons.spec("Flintlock").reload
	g.eat("eggs")
	ok("eggs: quicker hands", main.weapons.spec("Flintlock").reload < slow * 0.75)
	g.eat("sardines")
	p.health = 1
	g.mend_t = 13.7
	await hold(0.6)
	ok("sardines: mends you", p.health == 2)
	g.eat("moonfish")
	p.health = 1
	p.invuln = 0.0
	p.take_damage(9, Vector3.FORWARD, true)
	ok("moonfish: up you get, once", p.health > 0 and main.died_timer < 0.0 and g.eaten == "")
	g.eat("hash")
	ok("hash: the boat likes it", main.boat.leak_rate() == 0.0 and g.gives("sail") > 1.1)
	g.left = 0.2
	await hold(0.5)
	ok("it wears off", g.eaten == "" and g.gives("sail") == 1.0)
	# By hand.
	g.bag = ["pie", "bun"]
	var ev := InputEventAction.new()
	ev.action = "warp"
	ev.pressed = true
	Input.parse_input_event(ev)
	await hold(0.2)
	ok("the key asks which when you've a choice", main.state == "dialog" and main.hud.dialog_options.size() == 3)
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	await close()
	g.eaten = "feast"
	g.left = 100.0
	var saved: Dictionary = JSON.parse_string(JSON.stringify(g.pack()))
	g.unpack({})
	ok("a save from before has an empty larder", g.larder.is_empty() and g.bag.is_empty() and g.eaten == "")
	g.unpack(saved)
	ok("and a new one keeps it", g.bag == ["pie", "bun"] and g.eaten == "feast" and int(g.larder.egg) == 8 and g.cooked.size() == 3)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
