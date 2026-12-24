extends Node
## The last battle. ONLY = parts:
##   signals  every isle's signal, one at a time, against a line of ships: does it do what it says
##   lines    three lines, then the flagship's masts and guns, the deck, the Admiral, and home
##   quit     get out, sail off, get sunk; and come back to where you'd got to
##   law      twelve pages, read out
var bad := 0
var good := 0
var main: Node


func ok(what: String, yes: bool, more: Variant = "") -> void:
	print("[battle] ", "ok    " if yes else "FAIL  ", what, "  ", more)
	if yes:
		good += 1
	else:
		bad += 1


func wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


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
	main.might.grades = {"blade": 6, "coat": 6, "powder": 6, "cannon": 6}
	main.might.dress()
	for n in main.lease.sites:
		main.lease.mine[n] = "fought"
	main.lease.paid = 40
	main.lease.letter_due = -1
	var only := OS.get_environment("ONLY")
	for part in ["signals", "lines", "quit", "law"]:
		if only == "" or part in only.split(","):
			await call("_" + part)
	print("[battle] done ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)


func whole() -> void:
	main.player.health = main.player.max_health
	main.boat.holes.clear()
	main.boat.water = 0.0


func until(what: Callable, most: int) -> bool:
	for i in most:
		await wait(1)
		whole()
		if what.call():
			return true
	return false


func _signals() -> void:
	var b: Node3D = main.battle
	b.begin()
	await wait(4)
	ok("sixteen of them, and you", b.friends.size() == 16 and main.player.in_boat, b.friends.size())
	ok("the Meridian's there, and she's waiting", is_instance_valid(b.meridian) and b.meridian.held)
	await until(func(): return b.phase == "line", 400)
	for f in b.friends:
		f.fire_t = 9999.0
	for q in [["Home Isle", "cheer"], ["Breezy Isle", "fair"], ["Gull Rock", "hush"], ["Clinker's Rock", "iron"], ["Lanternmire", "hush"], ["Wreckers' Reach", "mend"]]:
		b.hush = 0.0
		main.boat.punch_hole(Vector3.FORWARD)
		var f: Node3D = b.friends.filter(func(x): return x.isle == q[0])[0]
		b.call_up(f)
		await get_tree().process_frame
		ok("%s: %s" % [q[0], q[1]], main.boat.holes.is_empty() if q[1] == "mend" else float(b.get(q[1])) > 10.0)
		ok("  and that's it spent", b.called.has(q[0]) and not b.left().has(f))
	main.player.invuln = 0.0
	main.boat.holes.clear()
	b.iron = 5.0
	main.sea_bite(Vector3.FORWARD)
	ok("nothing gets past Ma", main.boat.holes.is_empty())
	b.iron = 0.0
	main.player.invuln = 0.0
	main.sea_bite(Vector3.FORWARD)
	ok("and then it does", not main.boat.holes.is_empty())
	for n in ["Stone Isle", "Ruin Isle", "Windspire Islet", "Hookspire", "Emberwick Isle", "Brawler's Ring", "Lenswick", "The Mainland", "Rimehold", "Redsail Fort"]:
		# A fresh line for each of them.
		for s in b.fleet:
			if is_instance_valid(s):
				s.queue_free()
		b.fleet.clear()
		await wait(2)
		b.line = 1
		b._next_line()
		for s in b.fleet:
			s.stuck = 0.0
		await wait(30)
		var had: Array = b.fleet.map(func(s): return s.health)
		var ships: Array = b.fleet.duplicate()
		var crowd: int = b.friends.size()
		var f: Node3D = b.friends.filter(func(x): return x.isle == n)[0]
		b.hush = 999.0
		b.call_up(f)
		var held := 0
		for i in 720:
			await wait(1)
			whole()
			b.hush = 999.0
			for s in ships:
				if is_instance_valid(s) and s.stuck > 5.0:
					held = maxi(held, 1)
		var hurt := 0
		for i in ships.size():
			if not is_instance_valid(ships[i]) or ships[i].dead or ships[i].health < had[i]:
				hurt += 1
		var crip: bool = ships.any(func(s): return is_instance_valid(s) and "phase" in s and s.phase == "crippled")
		var did: bool = {"Ruin Isle": held > 0, "Rimehold": held > 0, "Hookspire": crip, "Brawler's Ring": b.friends.size() > crowd}.get(n, hurt > 0)
		ok("%s: %s" % [n, main.lease.info(n).signal[0]], did, "hurt %d of %d, held %d" % [hurt, ships.size(), held])
	b.break_off("")
	await wait(6)
	ok("all gone home", b.friends.is_empty() and b.fleet.is_empty() and not b.on())


func _lines() -> void:
	var b: Node3D = main.battle
	b.line = 0
	b.begin()
	var began: int = Engine.get_physics_frames()
	for k in 3:
		await until(func(): return b.phase == "line" and b.line == k, 900)
		ok("line %d is out" % (k + 1), b.phase == "line" and b.foes().size() >= 4, b.objective())
		# Left to the fleet, with a shot from you now and then.
		var t0 := Engine.get_physics_frames()
		for i in 9000:
			await wait(1)
			whole()
			if i % 150 == 0:
				var foe: Node3D = b.nearest(main.boat.global_position)
				if foe:
					b.smite(foe)
			for s in b.fleet:
				if is_instance_valid(s) and "phase" in s and s.phase == "crippled":
					s.phase = "done"
			if b.line > k:
				break
		ok("and then it isn't", b.line == k + 1, "%.0f seconds" % ((Engine.get_physics_frames() - t0) / 60.0))
	await until(func(): return b.phase == "flag", 900)
	var m: Node3D = b.meridian
	ok("only her left", b.phase == "flag" and not m.held)
	main.boat.global_position = m.global_position + Vector3(-40, 0, 0)
	main.boat.anchored = true
	for i in 1500:
		await wait(1)
		whole()
		if i % 20 == 0:
			for x in b.foes():
				b.smite(x)
		if m.phase == "board":
			break
	ok("masts, then guns", m.phase == "board", m.phase)
	main.boat.global_position = m.global_position + Vector3(-9.4, 0, 0)
	ok("close enough to climb", main.boardable() == m)
	m.board()
	await wait(10)
	ok("aboard", m.phase == "deck" and m.foes.size() >= 2, m.foes.size())
	for i in 4000:
		await wait(1)
		whole()
		if i % 15 == 0:
			for e in get_tree().get_nodes_in_group("enemies"):
				if e.global_position.distance_to(m.global_position) < 30.0:
					e.hurt = 0.0
					main.might.strike(e, Vector3.FORWARD, 6.0, "charged")
		if main.state == "dialog":
			main.hud.dialog_chars = 9999.0
			main.hud.dialog_input(true, 0)
		if b.phase == "won":
			break
	ok("she's struck her colours", b.phase == "won" and main.lease.beaten, m.phase if is_instance_valid(m) else "")
	ok("everything's everybody's", main.lease.count() == main.lease.sites.size())
	ok("a hat, a sail, and your fees back", main.hat == "Admiral's Bicorne" and main.sail_dye == "White Ensign" and main.lease.paid == 0)
	print("      %.0f seconds, all told" % ((Engine.get_physics_frames() - began) / 60.0))
	var said := ""
	for i in 1500:
		await wait(1)
		if main.state == "dialog":
			said = str(main.hud.dialog_pages)
			break
	ok("and a word at the end", "Crake" in said or "leases" in said, said.left(120))
	while main.state == "dialog":
		main.hud.dialog_chars = 9999.0
		main.hud.dialog_input(true, 0)
		await wait(1)


func _quit() -> void:
	var b: Node3D = main.battle
	b.line = 0
	b.begin()
	await until(func(): return b.phase == "line", 900)
	b.line = 1
	main.boat.global_position = Vector3(-60, 0, 60)
	await wait(4)
	ok("sail off, and they do too", not b.on() and b.friends.is_empty(), b.phase)
	b.begin()
	await until(func(): return b.phase == "line", 900)
	ok("back to the second line, not the first", b.line == 1 and b.foes().size() >= 4)
	main.save_game()
	var saved: Dictionary = main.lease.pack()
	ok("and it's written down", int(saved.get("line", 0)) == 1, saved.get("line"))
	main.player.health = 0
	main.player_died() if main.has_method("player_died") else main.player.take_damage(99, Vector3.FORWARD)
	await wait(4)
	ok("sunk, so it's off", not b.on())
	await wait(400)
	ok("and you're somewhere, in one piece", main.player.health > 0 and main.state == "play", main.player.global_position.round())


func _law() -> void:
	var b: Node3D = main.battle
	main.pages = range(12)
	b.line = 1
	b.begin()
	await until(func(): return b.fleet.is_empty() and b.line == 2, 900)
	ok("the legal department takes its own advice", b.line == 2)
	await until(func(): return b.phase == "line", 1500)
	ok("which leaves Personnel", b.phase == "line" and b.line == 2, b.objective())
	b.break_off("")
	main.pages = []
