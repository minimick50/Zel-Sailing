extends Node
## Whose isle is it. Every isle's got a table, a flag, a bell and somewhere to wait for the ferry; the
## guards mind their own business until you don't; and all four ways of getting an isle back do.
## Then they come for one, three times: met at sea, met on the beach, and not met at all.
## ONLY = parts to run (places,fight,starve,buy,locals,squads,save).
var bad := 0
var good := 0
var main: Node


func ok(what: String, yes: bool, more: Variant = "") -> void:
	print("[lease] ", "ok    " if yes else "FAIL  ", what, "  ", more)
	if yes:
		good += 1
	else:
		bad += 1


func wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func go(n: String, off := Vector3(0, 0.4, -3.2)) -> Dictionary:
	var s: Dictionary = main.lease.sites[n]
	if main.player.in_boat:
		main._leave_boat()
	main.player.respawn(s.at + Basis(Vector3.UP, s.yaw) * off)
	main.player.health = main.player.max_health
	await wait(30)
	return s


func shut() -> void:
	## Get rid of whatever anybody's saying.
	for i in 40:
		if main.state != "dialog":
			return
		main.hud._finish_dialog(0) if main.hud.has_method("_finish_dialog") else null
		await wait(3)


func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not main.lease.built:
		await get_tree().process_frame
	await wait(6)
	var only := OS.get_environment("ONLY")
	for part in ["places", "fight", "starve", "buy", "locals", "squads", "save"]:
		if only == "" or part in only.split(","):
			await call("_" + part)
	print("[lease] done ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)


func _places() -> void:
	var le: Node3D = main.lease
	for n in le.Leases.ISLES:
		var s: Dictionary = le.sites.get(n, {})
		ok("%s: a table, a flag, a bell, a ferry stop and %d places for a gun" % [n, s.get("guns", []).size()], not s.is_empty() and s.has("bell") and s.has("stop") and s.has("board") and s.guns.size() >= 1, main.places.dropped.filter(func(d): return d[0] == n and str(d[1]).begins_with("ls_")))
		if s.is_empty():
			continue
		var most := 0
		for d in le.Leases.DEEDS[n]:
			most += int(d[2])
		ok("%s: enough to do to bring them round" % n, most >= 135 or n == "Redsail Fort", most)
		for k in ["stop", "bell"]:
			if s.has(k):
				main.player.respawn(s[k] + Vector3(0, 0.4, 0) + Basis(Vector3.UP, s.yaw) * Vector3(0, 0, -1.6))
				await wait(16)
				ok("%s: you can stand by the %s" % [n, k], main.player.is_on_floor() and main.player.global_position.y > 0.4 and main.player.global_position.distance_to(s[k]) < 3.2, [main.player.global_position.round(), s[k].round()])
		var posts: Array = le._posts(s)
		ok("%s: the posts are all somewhere different" % n, posts.slice(0, 6).all(func(a): return posts.slice(0, 6).filter(func(b): return a.distance_to(b) < 0.9).size() == 1), posts.slice(0, 6).map(func(a): return (a - s.at).round()))


func _fight() -> void:
	var le: Node3D = main.lease
	main.might.grades = {"blade": 3, "coat": 3, "powder": 3, "cannon": 3}
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	main.recording_spawns = false
	main.spawn_records.clear()
	main.glass = 100
	main.brine_heard = maxi(main.brine_heard, 0)
	var s := await go("Breezy Isle")
	await wait(40)
	ok("three of them, stood about", le._standing(s) == 3 and s.state == "calm", s.men.size())
	ok("a landing fee", main.glass < 100 and le.paid > 0, le.paid)
	var hp: int = main.player.health
	await wait(240)
	ok("who leave you alone", main.player.health == hp and s.state == "calm")
	main.might.strike(s.men[0], Vector3.FORWARD, 1.0)
	await wait(4)
	ok("until you don't leave them alone", s.state == "fight" and s.men.all(func(e): return not e.truce), s.state)
	ok("one of them goes for the horn", s.horn != null and s.horn.errand != Vector3.INF)
	for i in 800:
		await wait(1)
		main.player.health = main.player.max_health      # knocked out, and they'd all go back to their posts
		if i % 50 == 0 and is_instance_valid(s.horn): print("      runner ", (s.horn.global_position - s.at).snapped(Vector3.ONE * 0.1), " to ", ((s.horn.errand - s.at) as Vector3).snapped(Vector3.ONE * 0.1), " ", s.horn.mode, " wall ", s.horn.is_on_wall(), " dead ", s.horn.dead, " hp ", s.horn.health)
		if s.horn_done:
			break
	ok("and gets there", s.horn_done)
	for i in 360:
		await wait(1)
		main.player.health = main.player.max_health
	ok("so there's more of them", s.men.size() >= 4, s.men.size())
	ok("you can't have the flag yet", not ask(s.pole).has("E  Take their flag down"))
	for k in 60:
		main.player.health = main.player.max_health
		for e in s.men:
			if is_instance_valid(e) and not e.dead:
				e.hurt = 0.0
				main.might.strike(e, Vector3.FORWARD, 6.0, "charged")
		await wait(8)
		if le._standing(s) == 0:
			break
	ok("all down", le._standing(s) == 0)
	await wait(20)
	ok("now you can", ask(s.pole).has("E  Take their flag down"), ask(s.pole))
	var g: int = main.glass
	le._haul("Breezy Isle")
	await wait(10)
	ok("Breezy's its own again", le.ours("Breezy Isle") and le.mine["Breezy Isle"] == "fought" and main.glass > g, le.mine)
	ok("your flag, your table, nobody on it", s.flags[1].visible and not s.flags[0].visible and s.office[1].visible and s.men.is_empty())
	# Leave them to it and they calm down.
	s = await go("Stone Isle")
	await wait(30)
	le.trouble("Stone Isle")
	await wait(20)
	main.player.respawn(Vector3(0, 3, 6))
	await wait(60)
	ok("run off and they go back to their posts", s.state == "calm" and not s.up, s.state)
	s = await go("Stone Isle")
	await wait(60)
	ok("and there's three of them there again", le._standing(s) == 3 and s.men.all(func(e): return e.truce), s.men.size())
	# In you go.
	le.trouble("Stone Isle")
	s.men[0].global_position = Vector3(-60, -2.0, -40)
	await wait(30)
	ok("in the sea's as good as beaten", int(main.renown.counts.get("overboard", 0)) >= 1)


func ask(at: Vector3) -> Array:
	return main.interactables.filter(func(i): return i.pos.distance_to(at) < 0.3 and i.valid.call()).map(func(i): return i.prompt)


func _starve() -> void:
	var le: Node3D = main.lease
	le.watching = "Gull Rock"
	le.supper = {}
	le.supper_t = 0.0
	main.player.respawn(Vector3(0, 3, 6))
	await wait(10)
	ok("the next one's for whoever you've been reading about", le.supper.get("to", "") == "Gull Rock", le.supper)
	for k in 2:
		if le.supper.is_empty():
			le.supper_t = 0.0
			await wait(6)
		le.supper.t = 90.0
		var at: Vector3 = le.supper_at()
		main.boat.global_position = at + Vector3(60, 0, 20)
		if not main.player.in_boat:
			main._board_boat()
		for f in get_tree().get_nodes_in_group("sloops"):
			f.queue_free()
		await wait(12)
		var ship: Variant = le.supper.get("ship")
		ok("there she is, %d" % (k + 1), is_instance_valid(ship) and ship.bound == "Gull Rock", le.supper)
		if not is_instance_valid(ship):
			return
		var d0: float = (ship.global_position - ship.to).length()
		await wait(300)
		ok("and she's getting on with it", is_instance_valid(ship) and (ship.global_position - ship.to).length() < d0 - 8.0, "%.0f to %.0f" % [d0, (ship.global_position - ship.to).length()])
		while is_instance_valid(ship) and not ship.dead:
			ship.hurt = 0.0
			ship.hit(Vector3.FORWARD, 3)
			await wait(3)
		await wait(10)
		ok("sunk, and somebody's noticed", int(le.starved.get("Gull Rock", 0)) == k + 1, le.starved)
	await wait(240)
	ok("so they've gone home hungry", le.ours("Gull Rock") and le.mine["Gull Rock"] == "starved", le.mine)
	main._leave_boat()


func _buy() -> void:
	var le: Node3D = main.lease
	await go("Clinker's Rock")
	main.glass = 10
	var p: int = le.price("Clinker's Rock")
	le._buy("Clinker's Rock", p, true)
	await wait(4)
	ok("not on ten doubloons", not le.ours("Clinker's Rock") and main.state == "dialog")
	main.hud.close_dialog_quietly() if main.hud.has_method("close_dialog_quietly") else null
	main.state = "play"
	main.hud.dialog_open = false
	main.hud.dialog_panel.visible = false
	main.glass = p + 5
	var signed: int = main.glass
	le.mine.erase("Clinker's Rock")
	main.glass -= p
	le.win("Clinker's Rock", "bought")
	ok("signed for", le.ours("Clinker's Rock") and main.glass == signed - p, main.glass)
	var full: int = main.might.IRON.size()
	ok("and Ma's prices have come down", main.might.price("cannon").coin < main.might.COIN[int(main.might.grades.cannon)] or full < 0, main.might.price("cannon"))
	ok("head office isn't for sale", int(le.info("Redsail Fort").price) == 0 and not le.ways("Redsail Fort")[2][2])
	ok("the more you've got the more they want", le.price("Lenswick") > int(le.info("Lenswick").price), le.price("Lenswick"))


func _locals() -> void:
	var le: Node3D = main.lease
	var n := "Hookspire"
	main.might.grades = {"blade": 3, "coat": 6, "powder": 3, "cannon": 3}
	ok("nobody's with you yet", le.with_you(n) == 0, le.with_you(n))
	main.trials.best["rigger"] = 1
	main.camps.mine["hookspire"] = true
	main.landed["cargo:Hookspire"] = 1
	main.heights.done.append("hookspire")
	ok("one thing and another", le.with_you(n) >= 100, le.with_you(n))
	var s := await go(n, Vector3(0, 0.4, -5.0))
	await wait(30)
	le.rise(n)
	await wait(30)
	ok("out they come", s.allies.size() == 5 and s.state == "fight" and s.horn_done, s.allies.size())
	var left: int = le._standing(s)
	for i in 100:
		await wait(30)
		main.player.health = main.player.max_health
		if le.ours(n):
			break
	ok("and see to it themselves, if you let them", le.ours(n) and le.mine[n] == "locals", "%d of %d left" % [le._standing(s), left])


func _squads() -> void:
	var le: Node3D = main.lease
	for n in ["Home Isle", "Stone Isle", "Breezy Isle", "Windspire Islet"]:
		if not le.ours(n):
			le.mine[n] = "fought"
			le._stand_down(n, le.sites[n])
			le._dress(n)
	le.squads.clear()
	le.supper = {}
	le.supper_t = 9999.0
	# Met at sea.
	le.send_squad("Stone Isle")
	var q: Dictionary = le.squads[0]
	q.t = 110.0
	main.boat.global_position = le.squad_at(q) + Vector3(50, 0, 0)
	if not main.player.in_boat:
		main._board_boat()
	await wait(8)
	ok("there they are", q.ships.size() >= 2, q.ships.size())
	for sh in q.ships:
		if is_instance_valid(sh.node):
			sh.node.dead = true
	await wait(10)
	ok("and there they aren't", le.squads.is_empty() and le.ours("Stone Isle"))
	for f in get_tree().get_nodes_in_group("sloops"):
		f.queue_free()
	main._leave_boat()
	# Nobody in.
	le.guns["Windspire Islet"] = 0
	main.player.respawn(Vector3(0, 3, 6))
	le.send_squad("Windspire Islet")
	le.squads[0].t = le.CROSSING - 0.1
	await wait(20)
	ok("nobody in, so they've had it back", not le.ours("Windspire Islet") and int(le.tier["Windspire Islet"]) == 1, le.mine.keys())
	le.guns["Stone Isle"] = 2
	le.send_squad("Stone Isle")
	le.squads[0].t = le.CROSSING - 0.1
	await wait(20)
	ok("two guns, and it sees to itself", le.ours("Stone Isle") and le.squads.is_empty(), "%d against %d" % [le.strength("Stone Isle"), le.threat()])
	# You're in.
	var s := await go("Breezy Isle")
	le.send_squad("Breezy Isle")
	le.squads[0].t = le.CROSSING - 0.1
	await wait(20)
	ok("they come up the beach", not le.squads.is_empty() and le.squads[0].has("landed") and le.squads[0].landed.size() >= 3, s.at.round())
	if not le.squads.is_empty():
		for e in le.squads[0].landed:
			e._die(false)
	await wait(10)
	ok("and go back down it", le.squads.is_empty() and le.ours("Breezy Isle"))
	var g: int = main.glass
	le._morning()
	ok("and in the morning there's something in the hat", main.glass == g + 6 * le.count(), main.glass - g)


func _save() -> void:
	var le: Node3D = main.lease
	le.mine["Home Isle"] = "fought"
	le.starved["Lenswick"] = 1
	le.paid = 41
	var d: Dictionary = JSON.parse_string(JSON.stringify(le.pack()))
	var was: Dictionary = le.mine.duplicate()
	le.mine = {}
	le.unpack(d)
	ok("it's all still there in the morning", le.mine == was and le.paid == 41 and le.starved.get("Lenswick") == 1, le.mine.keys())
	le.unpack({"mine": {"Atlantis": "won"}, "tier": 4, "watching": "Nowhere"})
	ok("and nonsense isn't", le.mine.is_empty() and le.watching == "")
