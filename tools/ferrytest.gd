extends Node
## The Ferret. ONLY = parts:
##   routes   every stop to every other: a way that keeps off the rocks, and somewhere to stand at both ends
##   ride     a ride with nobody bothering you, start to finish, walking about on her; and one asleep
##   tickets  they come aboard; off they go; over the side and back again
var bad := 0
var good := 0
var main: Node


func ok(what: String, yes: bool, more: Variant = "") -> void:
	print("[ferry] ", "ok    " if yes else "FAIL  ", what, "  ", more)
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
	main.might.grades = {"blade": 5, "coat": 6, "powder": 4, "cannon": 4}
	main.might.dress()
	for n in main.lease.sites:
		main.lease.mine[n] = "fought"
	main.lease.letter_due = -1
	main.lease.timer = 9999.0
	main.glass = 500
	var only := OS.get_environment("ONLY")
	for part in ["routes", "ride", "tickets"]:
		if only == "" or part in only.split(","):
			await call("_" + part)
	print("[ferry] done ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)


func near(n: String) -> bool:
	return main.player.global_position.distance_to(main.lease.sites[n].stop) < 4.0


func _routes() -> void:
	var f: Node3D = main.ferry
	var all: Array = f.stops()
	ok("every isle's got a stop", all.size() == main.lease.sites.size(), "%d of %d" % [all.size(), main.lease.sites.size()])
	for n in all:
		var b: Vector3 = main.lease.berth(n)
		var s: Vector3 = main.lease.sites[n].stop
		var deep: float = main.Land.ground(main.lease._isle(n), b)
		if deep > -0.9 or b.distance_to(s) > 45.0:
			ok("%s: a berth" % n, false, "%.1f deep, %.0f from the stop" % [deep, b.distance_to(s)])
		main.player.respawn(f._dry(s, Vector3(b.x - s.x, 0, b.z - s.z).normalized()))
		await wait(16)
		if not (main.player.is_on_floor() and main.player.global_position.distance_to(s) < 3.0):
			ok("%s: somewhere to get off" % n, false, [main.player.global_position.round(), s.round()])
	var worst := 99.0
	var which := ""
	for a in all:
		for b in all:
			if a >= b:
				continue
			var p: PackedVector3Array = f.way(main.lease.berth(a), main.lease.berth(b), main.islands)
			for i in range(2, p.size() - 2):
				for isl in main.islands:
					var off := Vector2(p[i].x - isl.pos.x, p[i].z - isl.pos.z).length() - float(main.Land.reach(isl, p[i]))
					if off < worst:
						worst = off
						which = "%s to %s, off %s" % [a, b, isl.name]
	ok("never on the rocks", worst > 2.0, "nearest %.1f: %s" % [worst, which])


func _ride() -> void:
	var f: Node3D = main.ferry
	main.player.respawn(main.lease.sites["Home Isle"].stop + Vector3(0, 0.6, 0.6))
	await wait(20)
	f.wait_at("Home Isle")
	ok("Moll's got a list", main.state == "dialog" and main.hud.dialog_options.size() == main.lease.sites.size(), main.hud.dialog_options.size())
	main.hud.dialog_choice = main.hud.dialog_options.size() - 1
	for i in 3:
		main.hud.dialog_chars = 9999.0
		if main.state == "dialog":
			main.hud.dialog_input(true, 0)
	ok("and you don't have to", main.state == "play" and not f.on)
	f.since = -99
	f.set_off("Home Isle", "Breezy Isle")
	await wait(30)
	ok("on her, and stood up", f.on and main.player.is_on_floor() and f.aboard(main.player.global_position), f.to_local(main.player.global_position))
	var from: Vector3 = f.global_position
	await wait(200)
	ok("she's going", f.global_position.distance_to(from) > 15.0, "%.0f m" % f.global_position.distance_to(from))
	ok("and so are you", f.aboard(main.player.global_position) and main.player.is_on_floor(), f.to_local(main.player.global_position).snapped(Vector3.ONE * 0.1))
	main.player.global_position = f.to_global(Vector3(0, 0.9, 1.0))
	main.cam_rig.yaw = f.heading
	main.cam_rig.snap()
	Input.action_press("move_forward")
	await wait(34)
	Input.action_release("move_forward")
	await wait(20)
	ok("you can walk up to the front", f.aboard(main.player.global_position) and f.to_local(main.player.global_position).z < -1.6, f.to_local(main.player.global_position).snapped(Vector3.ONE * 0.1))
	ok("your boat's coming", main.boat.global_position.distance_to(f.global_position) < 16.0, "%.0f m behind" % main.boat.global_position.distance_to(f.global_position))
	var secs := 0
	while f.on and secs < 4000:
		await wait(1)
		secs += 1
	await wait(20)
	ok("there", not f.on and near("Breezy Isle") and main.player.is_on_floor(), "%.0f seconds, at %s" % [(secs + 274) / 60.0, main.player.global_position.round()])
	ok("with your boat", main.boat.global_position.distance_to(main.player.global_position) < 40.0 and main.Land.ground(main.lease._isle("Breezy Isle"), main.boat.global_position) < -0.9)
	f.set_off("Breezy Isle", "Hookspire")
	await wait(60)
	f.nap()
	await wait(20)
	ok("asleep, and there", not f.on and near("Hookspire") and main.player.is_on_floor(), main.player.global_position.round())


func _tickets() -> void:
	var f: Node3D = main.ferry
	main.crew.hired = ["bex", "pudding"]
	main.crew.aboard = ["bex", "pudding"]
	main.crew.refresh()
	main.player.respawn(main.lease.sites["Home Isle"].stop + Vector3(0, 0.6, 0.6))
	await wait(20)
	main.shore.land()
	await wait(4)
	f.since = -99
	f.set_off("Home Isle", "Hookspire")
	f.hold_up = 60.0
	await wait(20)
	ok("your crew's come too", main.shore.hands.size() == 2 and main.shore.hands.all(func(a): return f.aboard(a.global_position)), main.shore.hands.map(func(a): return f.to_local(a.global_position).round()))
	for i in 1500:
		await wait(1)
		if f.state == "boarded" and f.men.size() > 0:
			break
	ok("tickets, please", f.state == "boarded" and f.men.size() >= 3, f.men.size())
	await wait(50)
	ok("they're on the deck", f.men.filter(func(m): return is_instance_valid(m) and f.aboard(m.global_position)).size() >= 2)
	# You, over the side.
	main.player.global_position = f.to_global(Vector3(4.5, 0.6, 0))
	main.player.invuln = 99.0
	await wait(130)
	ok("fished out", f.aboard(main.player.global_position), f.to_local(main.player.global_position).round())
	# Them.
	var over: int = int(main.renown.counts.get("overboard", 0))
	for i in 2400:
		await wait(1)
		main.player.health = main.player.max_health
		if f.state != "boarded":
			break
		var foes: Array = f.men.filter(func(m): return is_instance_valid(m) and not m.dead and f.aboard(m.global_position))
		if foes.is_empty() or i % 45 != 0:
			continue
		var m: Node3D = foes[0]
		var q: Vector3 = f.to_local(m.global_position)
		var side := 1.0 if q.x > 0.0 else -1.0
		main.player.global_position = f.to_global(Vector3(q.x - side * 1.3, 0.8, q.z))
		main.player.facing = f.global_transform.basis.x * side
		main.shover.cool = 0.0
		main.shover.press()
	ok("off they go", f.state == "going", f.state)
	print("      over a rail: ", int(main.renown.counts.get("overboard", 0)) - over)
	for i in 3000:
		await wait(1)
		main.player.health = main.player.max_health
		if not f.on:
			break
	await wait(20)
	ok("and there", near("Hookspire") and main.player.is_on_floor(), main.player.global_position.round())
	ok("with everybody", main.shore.hands.size() == 2 and main.shore.hands.all(func(a): return a.global_position.distance_to(main.player.global_position) < 8.0))
	# A rail with somebody leaning on it.
	f.since = -99
	f.set_off("Hookspire", "Home Isle")
	await wait(20)
	f.fast = 0.0
	f.state = "boarded"
	f.men.clear()
	var p: Node3D = main.spawn_pirate(f.to_global(Vector3(0.9, 1.0, -3.4)), f.global_position, 9.0)
	p.truce = true
	f.men.append(p)
	await wait(12)
	p.truce = false
	p.mode = "slash"
	p.timer = 4.0
	p.health = 9
	over = int(main.renown.counts.get("overboard", 0))
	main.shover.push(p, f.global_transform.basis.x, 1.0)
	await wait(70)
	ok("a rail doesn't stop you leaving", int(main.renown.counts.get("overboard", 0)) > over and (not is_instance_valid(p) or not f.aboard(p.global_position)), f.to_local(p.global_position).round() if is_instance_valid(p) else "gone")
	f._give_up()
