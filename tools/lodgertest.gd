extends Node
## Dev-only: the Lodger. The stair can be climbed on foot, the lamp lights, the Redsails
## come and go, it moves house in the night (never with you on it), and it all follows.
var main
var bad := 0
var good := 0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func frames(n: int):
	for i in n: await get_tree().physics_frame
func safe():
	main.player.health = main.player.max_health
	main.player.invuln = 9.0
func say(pick := 99) -> String:
	var g := 0
	var said := ""
	while main.state == "dialog" and g < 60:
		main.hud.dialog_chars = 9999.0
		said = str(main.hud.dialog_pages)
		if main.hud.dialog_page >= main.hud.dialog_pages.size() - 1 and not main.hud.dialog_options.is_empty():
			main.hud.dialog_choice = mini(pick, main.hud.dialog_options.size() - 1)
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
	return said

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.5)
	var L = main.lodger
	var p = main.player
	safe()
	var which := OS.get_cmdline_user_args()
	if which.is_empty() or "stair" in which: await stair(L, p)
	if which.is_empty() or "house" in which: await house(L, p)
	if which.is_empty() or "pot" in which: await pot(L, p)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func stair(L, p):
	p.global_position = L.at(Vector3(-2, 2.4, -4))
	p.velocity = Vector3.ZERO
	await hold(0.5)
	ok("you can stand on it", p.is_on_floor() and not p.swimming)
	var steps: Array = []
	for i in 7:
		var y := 0.94 * (i + 1)
		var a := -2.2 + i * 0.80
		var r := 1.62 - 0.055 * y + 0.72
		steps.append(L.LH + Vector3(sin(a) * r, y, cos(a) * r))
	var last := -2.2 + 7 * 0.80
	steps.append(L.LH + Vector3(sin(last + 0.35) * 2.1, 7.46, cos(last + 0.35) * 2.1))
	var from := L.at(steps[0] + Vector3(-1.4, 0.0, -0.9)) as Vector3
	from.y = 2.3
	p.global_position = from
	p.velocity = Vector3.ZERO
	await hold(0.4)
	var reached := 0
	for s in steps:
		var there := false
		for go in 3:
			var goal: Vector3 = L.at(s)
			var t := 0
			var up := false
			while t < 70:
				var to: Vector3 = (goal - p.global_position) * Vector3(1, 0, 1)
				main.cam_rig.yaw = atan2(-to.x, -to.z)
				if to.length() > 0.22: Input.action_press("move_forward")
				else: Input.action_release("move_forward")
				if t == 1: Input.action_press("jump")
				if t == 8: Input.action_release("jump")
				await frames(1)
				t += 1
				safe()
				if t > 12 and p.is_on_floor() and absf(p.global_position.y - goal.y) < 0.25 and to.length() < 0.7:
					there = true
					break
			Input.action_release("move_forward")
			await frames(4)
			if there: break
		if not there: break
		reached += 1
	ok("up the stair on foot, seven boards and a gallery", reached == 8, "%d of 8, at %s" % [reached, str(L.to_local(p.global_position).round())])
	var c: Array = main.interactables.filter(func(i): return i.prompt == "E  Open chest" and i.pos.distance_to(p.global_position) < 5.0)
	ok("there's a chest up here", c.size() == 1)

func house(L, p):
	p.global_position = L.at(Vector3(-0.6, 2.2, -4.4))
	await hold(0.3)
	L.talk()
	var said: String = await say()
	ok("the keeper blames the sea", L.met and said.contains("Very careless, the sea"))
	await hold(1.2)
	ok("the card came up", main.visited.has("The Lodger"))
	ok("nothing happens with you aboard", L.spot == 0)
	main.day_count += 1
	await hold(0.2)
	ok("not even at dawn", L.spot == 0 and L.position.distance_to(L.SPOTS[0]) < 0.1)
	p.global_position = Vector3(0, 2.4, 6)
	await hold(0.3)
	ok("but once you've gone, so has it", L.spot != 0 and L.position.distance_to(L.SPOTS[L.spot]) < 0.1, "to %s" % str(L.position))
	var talk: Array = main.interactables.filter(func(i): return i.prompt.contains("Ferrule"))
	ok("the keeper went with it", talk.size() == 1 and talk[0].pos.distance_to(L.at(Vector3(-0.6, 1.85, -2.4))) < 0.1)
	ok("and the chart knows", main.islands.any(func(i): return i.name == "The Lodger" and i.pos.distance_to(L.position) < 0.1))
	var been := {}
	for d in 40:
		var was: int = L.spot
		main.day_count += 1
		L._wander()
		been[L.spot] = true
		if L.spot == was: ok("never twice running", false)
	ok("it gets about", been.size() == L.SPOTS.size(), str(been.keys()))
	for q in L.SPOTS + [L.TREAT]:
		var near := 999.0
		var by := ""
		for i in main.islands:
			if i.name == "The Lodger": continue
			var g: float = Vector2(q.x - i.pos.x, q.z - i.pos.z).length() - i.r * 1.45 - 11.6
			if g < near: near = g; by = i.name
		for w in get_tree().get_nodes_in_group("whirlpools"):
			near = minf(near, q.distance_to(w.global_position * Vector3(1, 0, 1)) - w.radius - 11.6)
		for s in main.STACK_SPOTS: near = minf(near, q.distance_to(s) - 15.0)
		for lair in [main.TidecoilScript.LAIR, main.KrakenScript.LAIR, main.regatta.POS, main.STORM_CENTER]: near = minf(near, q.distance_to(lair * Vector3(1, 0, 1)) - 52.0 if lair != main.regatta.POS else 99.0)
		ok("room to sit down at %s" % str(q), near > 2.0, "%.0f m to spare" % near)
	L.saved = true
	L.lamp = true
	main.has_pane = true
	main.galley.larder["fine"] = 2
	L._feed(true)
	L._wander()
	ok("feed it and it comes close", L.spot == -1 and L.position == L.TREAT and int(main.galley.larder.fine) == 0)
	main.save_game()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://seaward_trials_save.json"))
	ok("it's in the save", int(d.lodger.spot) == -1 and d.lodger.lamp == true and d.has_pane == true)
	L.saved = false
	L.lamp = false
	main.has_pane = false
	L.basket.eternal = false
	L.basket.lit = false

func pot(L, p):
	L.spot = 0
	L._settle()
	p.global_position = L.at(Vector3(-0.6, 2.2, -4.4))
	await hold(0.3)
	L.met = true
	L.talk()
	await say()
	ok("no light, no visitors", L.fight == "")
	# A flame, off a bolt.
	main.hitting_shot = p.Blaze.new()
	L.basket.hit(Vector3.UP, 1)
	main.hitting_shot = null
	ok("the lamp catches", L.lamp and L.basket.lit)
	await hold(0.2)
	L.talk()
	await say(1)
	ok("not just yet", L.fight == "")
	L.talk()
	await say(0)
	ok("let them come", L.fight == "on")
	# Everybody gone while a claw's still in the air: it mustn't stop there.
	var up := 0.0
	while L.stomp.is_empty() and up < 14.0:
		await frames(1)
		up += 1.0 / 60.0
		safe()
	for e in L.foes:
		if is_instance_valid(e): e.queue_free()
	L.wait = 0.2
	var began: bool = not L.stomp.is_empty()
	await hold(3.2)
	ok("a claw comes down even if there's nobody left under it", began and L.wave == 2 and (L.stomp.is_empty() or L.stomp.t < 2.0), "wave %d" % L.wave)
	var most := 0
	var stomps := 0
	var was := false
	var t := 0.0
	var helped := 0
	while L.fight == "on" and t < 75.0:
		await frames(1)
		t += 1.0 / 60.0
		safe()
		if Vector2(L.to_local(p.global_position).x, L.to_local(p.global_position).z).length() > 6.5: p.global_position = L.at(Vector3(-2.0, 2.2, -3.0))
		most = maxi(most, L.foes.size())
		if not L.stomp.is_empty():
			if not was: stomps += 1
			was = true
		else: was = false
		# Leave them to the crab for a bit, then see to them.
		if t > 14.0 and fmod(t, 1.4) < 0.02:
			for e in L.foes:
				if is_instance_valid(e) and not e.dead:
					if "hurt" in e: e.hurt = 0.0
					main.might.strike(e, Vector3.FORWARD, 9.0, "charged")
					break
	ok("three waves, and you see them off", L.saved and L.fight == "" and L.wave == 3 and most == 5, "%.0f s, %d at once" % [t, most])
	ok("with some help", stomps >= 2, "%d claws" % stomps)
	ok("nothing left lying about", L.stomp.is_empty() and L.foes.is_empty())
	await hold(0.3)
	L.talk()
	var said: String = await say()
	ok("and a shield for it", main.has_pane and said.contains("PANE!"))
	p.blocking = true
	p.facing = Vector3(0, 0, -1)
	ok("it covers your side", p.blocks(Vector3(1, 0, 0.1)))
	main.has_pane = false
	ok("which the buckler didn't", not p.blocks(Vector3(1, 0, 0.1)))
	main.has_pane = true
	# A musket ball goes home.
	p.blocking = false
	p.global_position = Vector3(0, 2.4, 6)
	await hold(0.3)
	var gun = load("res://scripts/musketeer.gd").new()
	gun.main = main
	gun.home = Vector3(0, 1.85, -1)
	gun.position = Vector3(0, 2.4, -1)
	main.add_child(gun)
	await frames(3)
	gun.set_physics_process(false)
	var hp: int = gun.health
	var ball = gun.MusketBall.new()
	ball.main = main
	ball.velocity = Vector3(0, 0, 30)
	main.add_child(ball)
	ball.global_position = gun.global_position + Vector3(0, 1.0, 1.2)
	p.set_physics_process(false)
	p.invuln = 0.0
	p.blocking = true
	p.facing = Vector3(0, 0, -1)
	await hold(0.8)
	ok("shot goes back where it came from", not is_instance_valid(gun) or gun.health < hp, "%s" % ("gone" if not is_instance_valid(gun) else "%d to %d" % [hp, gun.health]))
	p.set_physics_process(true)
	p.blocking = false
