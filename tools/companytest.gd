extends Node
## Dev-only: going about with company. ONLY= any of sail fight signals leave (all if it isn't set).
var main: Node
var c: Node3D
var ok_n := 0
var bad := 0


func ok(what: String, yes: bool, more := "") -> void:
	print("[co] %s  %s  %s" % ["ok   " if yes else "FAIL ", what, more])
	if yes: ok_n += 1
	else: bad += 1


func wait(n: int) -> void:
	for i in n: await get_tree().physics_frame


func shut_up(pick := 0) -> void:
	for i in 200:
		if main.state != "dialog": return
		main.hud.dialog_chars = 9999.0
		if main.hud._choosing(): main.hud.dialog_choice = pick
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not main.lease.built: await get_tree().process_frame
	await wait(20)
	c = main.company
	main.lease.letter_due = -1
	main.brine_heard = 3
	for n in main.lease.sites:
		main.lease.mine[n] = "fought"
	main.lease.timer = 9999.0
	main.lease.supper_t = 9999.0
	main.towage.rent_t = 9999.0
	main.towage.look_t = 99999.0
	main._board_boat()
	await wait(5)
	put(Vector3(-10, 0, 78), 0.0)
	var only := OS.get_environment("ONLY")
	for part in ["sail", "fight", "signals", "leave"]:
		if only == "" or part in only.split(","):
			await call("_" + part)
	print("[co] done ok=%d fail=%d" % [ok_n, bad])
	if bad: print("%d FAILED" % bad)
	get_tree().quit(1 if bad else 0)


func put(at: Vector3, yaw := 0.0) -> void:
	var b: Node3D = main.boat
	b.global_position = Vector3(at.x, b.global_position.y, at.z)
	b.heading = yaw
	b.speed = 0.0
	b.anchored = false


func sail(secs: float) -> void:
	for i in int(secs * 60):
		main.wind_angle = main.boat.heading + PI
		main.wind_target = main.wind_angle
		main.boat.sail_level = 2
		main.boat.holes.clear()
		main.boat.water = 0.0
		main.player.health = main.player.max_health
		await get_tree().physics_frame


func off(n: String) -> float:
	return c.boats[n].global_position.distance_to(main.boat.global_position)


func _sail() -> void:
	main.lease._table("Gull Rock")
	ok("the table asks", main.hud.dialog_options.any(func(o): return str(o).contains("come along")), str(main.hud.dialog_options))
	await shut_up(9)
	c.ask("Gull Rock")
	c.ask("Breezy Isle")
	await wait(30)
	ok("two boats turn up", c.boats.size() == 2 and main.battle.friends.size() == 2)
	put(Vector3(0, 0, 215), -PI * 0.5)
	await sail(16.0)
	ok("and keep up", c.boats.keys().all(func(n): return off(n) < 34.0), str(c.boats.keys().map(func(n): return int(off(n)))))
	ok("somebody's said something", not c.said.is_empty() or c.next < 20.0, str(c.said))
	c.ask("Rimehold")
	await wait(20)
	ok("two's the most", c.asked == ["Breezy Isle", "Rimehold"] and c.boats.size() == 2, str(c.asked))
	c.send_home("Rimehold")
	await wait(5)
	ok("and they go home when told", c.asked == ["Breezy Isle"] and c.boats.size() == 1)
	put(main.boat.global_position + Vector3(0, 0, 0))
	main.boat.global_position += Vector3(0, 0, -160)
	await wait(4)
	ok("lost, they find you", off("Breezy Isle") < 70.0, "%.0f" % off("Breezy Isle"))


func _fight() -> void:
	c.asked = []
	for k in c.boats.keys(): c._gone(k)
	c.ask("Redsail Fort")
	c.ask("Gull Rock")
	put(Vector3(-20, 0, 220), 0.0)
	await wait(20)
	var s: Node3D = main.towage.send_ships(main.boat, 1)[0]
	s.health = 60
	s.position = main.boat.global_position + Vector3(30, 0, 10)
	await wait(10)
	ok("they've seen it", c.fighting() and main.battle.foes().has(s))
	var was: int = s.health
	for i in 60 * 45:
		main.player.health = main.player.max_health
		main.boat.holes.clear()
		main.boat.water = 0.0
		if not is_instance_valid(s) or s.dead:
			# Went off home, or went down all at once. Another, then.
			print("      that one's gone after %.1f s" % (i / 60.0))
			s = main.towage.send_ships(main.boat, 1)[0]
			s.health = 60
			s.position = main.boat.global_position + Vector3(30, 0, 10)
			await wait(2)
		if s.health < was: break
		await wait(1)
	ok("and hit it", s.health < was, "%d of %d" % [s.health, was])
	ok("you could run a signal up", c.can_signal())
	Input.action_press("warp")
	await wait(3)
	Input.action_release("warp")
	ok("the book's out", main.state == "dialog")
	await shut_up(0)
	await wait(5)
	ok("one's gone up", main.battle.called.size() == 1 and c.tired.size() == 1, str(main.battle.called))
	c.tired[c.tired.keys()[0]] = 0.05
	await wait(20)
	ok("and it'll do it again after a rest", main.battle.called.is_empty())
	if is_instance_valid(s): s.queue_free()


func _signals() -> void:
	for n in main.lease.Leases.ISLES:
		c.asked = []
		for k in c.boats.keys(): c._gone(k)
		main.battle.called.clear()
		c.tired.clear()
		c.ask(n)
		put(Vector3(-20, 0, 220), 0.0)
		await wait(8)
		var s: Node3D = main.towage.send_ships(main.boat, 1)[0]
		s.health = 80
		s.position = main.boat.global_position + Vector3(24, 0, 6)
		await wait(6)
		var there: bool = c.boats.has(n) and is_instance_valid(c.boats[n])
		if there: main.battle.call_up(c.boats[n])
		for i in 200:
			main.player.health = main.player.max_health
			main.boat.holes.clear()
			await wait(1)
		ok("%s does its thing" % n, there, "hp %s" % (str(s.health) if is_instance_valid(s) and not s.dead else "sunk"))
		for q in get_tree().get_nodes_in_group("sloops"): q.queue_free()
		await wait(3)


func _leave() -> void:
	c.asked = []
	c.ask("Lenswick")
	c.ask("Stone Isle")
	await wait(20)
	var d: Dictionary = JSON.parse_string(JSON.stringify(c.pack()))
	c.unpack({})
	ok("nobody", c.asked.is_empty() and c.boats.is_empty())
	c.unpack(d)
	await wait(20)
	ok("and both back", c.boats.size() == 2, str(c.asked))
	main.lease.mine.erase("Stone Isle")
	await wait(5)
	ok("not if they've lost their isle", c.asked == ["Lenswick"])
	main.battle.begin()
	await wait(30)
	ok("the big battle's got its own", c.boats.is_empty() and main.battle.friends.size() == main.lease.mine.size(), "%d" % main.battle.friends.size())
	main.battle.break_off("")
	put(Vector3(-20, 0, 220), 0.0)
	await wait(20)
	ok("and afterwards they're back", c.boats.size() == 1 and main.battle.friends.size() == 1)
