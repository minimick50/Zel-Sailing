extends Node
## The Counting House, the Records Office and the Impound. Every way in goes in, and comes out again
## somewhere you can stand; the people on duty go to and fro, and see you, and run for the bell; you can
## get to the bottom without any of that; and whatever's down there is asleep if you do.
## ONLY = parts (cave,vault,hold).
var bad := 0
var good := 0
var main: Node


func ok(what: String, yes: bool, more: Variant = "") -> void:
	print("[strong] ", "ok    " if yes else "FAIL  ", what, "  ", more)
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
	main.entrance.set("enabled", false)
	main.start_game()
	while not main.lease.built:
		await get_tree().process_frame
	await wait(10)
	main.might.grades = {"blade": 4, "coat": 6, "powder": 4, "cannon": 4}
	main.might.dress()
	var only := OS.get_environment("ONLY")
	for part in [["cave", main.dungeon, "cave_cleared", 7], ["vault", main.vault, "vault_cleared", 7], ["hold", main.hold, "hold_cleared", 7]]:
		if only == "" or part[0] in only.split(","):
			await _place(part[0], part[1], part[2])
	print("[strong] done ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)


func asks(den: Node3D) -> Array:
	return main.interactables.filter(func(i): return i.pos.distance_to(den.global_position) < 140.0)


func at(p: Vector3) -> void:
	main.player.global_position = p
	main.player.velocity = Vector3.ZERO
	main.player.health = main.player.max_health
	await wait(14)


func _place(id: String, den: Node3D, flag: String) -> void:
	var w: Node3D = den.watch
	# Every way in from outside.
	var ins: Array = main.interactables.filter(func(i): return i.prompt in ["E  Into the drain", "E  Down the hole you made", "E  In where the cover was", "E  Down the old crane well", "E  In by the water gate"] and i.pos.distance_to(main.lease._isle({"cave": "Stone Isle", "vault": "Ruin Isle", "hold": "Hookspire"}[id]).pos) < 70.0)
	ok("%s: two ways round, as well as the front" % id, ins.size() == 2, ins.map(func(i): return i.prompt))
	for i in ins:
		main.player.respawn(i.pos + Vector3.UP * 0.4)
		await wait(20)
		ok("%s: you can stand at \"%s\"" % [id, i.prompt], main.player.is_on_floor() and main.player.global_position.distance_to(i.pos) < 2.2, [main.player.global_position.snapped(Vector3.ONE * 0.1), i.pos.snapped(Vector3.ONE * 0.1), main.player.is_on_floor(), main.player.swimming, main.Land.ground(main.lease._isle({"cave": "Stone Isle", "vault": "Ruin Isle", "hold": "Hookspire"}[id]), main.player.global_position)])
		i.action.call()
		await wait(24)
		ok("  and that takes you in", main.in_cave and w.inside and main.player.is_on_floor(), (main.player.global_position - den.global_position).round())
		var outs: Array = asks(den).filter(func(o): return o.pos.distance_to(main.player.global_position) < 2.2 and (o.prompt.begins_with("E  Out") or o.prompt.begins_with("E  Up")) and o.prompt != "E  Up the paper chute" and (not o.has("valid") or o.valid.call()))
		ok("  with a way back", not outs.is_empty(), outs.map(func(o): return o.prompt))
		if not outs.is_empty():
			outs[0].action.call()
			await wait(24)
			ok("  that comes out in the open", not main.in_cave and main.player.is_on_floor() and main.player.global_position.y > 0.3 and main.player.global_position.distance_to(i.pos) < 6.0, main.player.global_position.round())
	# The front way, and who's there.
	w.enter()
	await wait(30)
	ok("%s: people on duty, none the wiser" % id, w.men.size() >= 4 and w.men.all(func(m): return not m.awake), w.men.size())
	var was: Array = w.men.map(func(m): return m.global_position)
	at(den.to_global(Vector3(0, 0.3, 5.6)))
	await wait(280)
	var moved := 0
	for i in w.men.size():
		if is_instance_valid(w.men[i]) and w.men[i].global_position.distance_to(was[i]) > 1.0:
			moved += 1
	ok("%s: walking up and down" % id, moved >= w.men.size() - 2, "%d of %d" % [moved, w.men.size()])
	ok("%s: on their feet, not in a wall" % id, w.men.all(func(m): return not is_instance_valid(m) or m.is_on_floor()))
	# The crawl.
	for l in asks(den).filter(func(o): return ("pipe" in o.prompt or "grating" in o.prompt or "chute" in o.prompt)):
		await at(l.pos + Vector3(0, 0.2, 0))
		var near: bool = main.player.is_on_floor() and absf(main.player.global_position.y - l.pos.y) < 0.9
		l.action.call()
		await wait(20)
		ok("%s: \"%s\"" % [id, l.prompt], near and main.player.is_on_floor() and main.player.global_position.y > l.pos.y - 6.0, (main.player.global_position - den.global_position).round())
	# One from behind.
	var m: Node3D = w.men[0]
	await at(m.global_position - m.face * 1.5 + Vector3.UP * 0.1)
	main.might.strike(m, m.face, 1.0)
	await wait(4)
	ok("%s: he never knew" % id, not is_instance_valid(m) or m.dead)
	# And one from in front.
	var left: Array = w.men.filter(func(x): return is_instance_valid(x) and not x.dead)
	for i in 600:
		m = left[(i / 120) % left.size()]
		if m.awake:
			break
		main.player.global_position = m.global_position + m.face * 3.0
		main.player.velocity = Vector3.ZERO
		main.player.health = main.player.max_health
		await wait(1)
	ok("%s: he's seen you" % id, is_instance_valid(m) and m.awake and (m.errand != Vector3.INF or w.whistling != null or w.loud))
	main.player.global_position = den.to_global(Vector3(0, 0.3, 5.6))
	for i in 1100:
		await wait(1)
		main.player.health = main.player.max_health
		if w.loud:
			break
	ok("%s: and he's got to the bell" % id, w.loud, (m.global_position - den.global_position).round() if is_instance_valid(m) else "gone")
	ok("%s: everybody's up" % id, w.men.all(func(x): return not is_instance_valid(x) or x.dead or x.get("awake") != false))
	w.leave(Vector3(0, 3, 6))
	await wait(10)
	ok("%s: out you go, and they've packed up" % id, w.men.is_empty() and not main.in_cave)
	# The gate: a keg does it.
	w.enter()
	await wait(20)
	for x in w.men:
		x.queue_free()
	w.men.clear()
	var g: Node3D = w.gates[0].node
	ok("%s: there's a gate" % id, is_instance_valid(g))
	var k: Node3D = main.KegScript.new()
	k.main = main
	k.position = g.global_position + Vector3(0, 0, 1.3)
	main.add_child(k)
	k.light_up()
	await wait(100)
	ok("%s: and then there isn't" % id, not is_instance_valid(g) or g.off)
	# Whatever's at the bottom.
	var deep := {"cave": Vector3(0, 0.4, -36.4), "vault": Vector3(0, 0.4, -66.4), "hold": Vector3(0, 0.4, -72.6)}
	await at(den.to_global(deep[id]))
	await wait(40)
	ok("%s: it's asleep" % id, is_instance_valid(w.dozing) and den.fight == "on" and not is_instance_valid(den.shutter), den.fight)
	var b: Node3D = w.dozing
	if not is_instance_valid(b):
		return
	var hp: int = b.health
	await wait(60)
	ok("%s: still asleep" % id, is_instance_valid(w.dozing))
	main.might.strike(b, Vector3.FORWARD, 2.0)
	await wait(6)
	ok("%s: it isn't now" % id, not is_instance_valid(w.dozing) and b.health < hp and is_instance_valid(den.shutter), "%d to %d" % [hp, b.health])
	for i in 2400:
		await wait(1)
		main.player.health = main.player.max_health
		main.player.invuln = 1.0
		if i % 6 == 0:
			for e in get_tree().get_nodes_in_group("enemies"):
				if e.global_position.distance_to(den.global_position) < 120.0:
					if "hurt" in e:
						e.hurt = 0.0
					if e.has_method("snag") and e.has_method("can_rope") and e.can_rope() and i % 60 == 0:
						e.snag()
					main.might.strike(e, Vector3.FORWARD, 5.0, "charged")
		if main.get(flag):
			break
	ok("%s: done" % id, bool(main.get(flag)), b.health if is_instance_valid(b) else "")
	await wait(80)
	var safe: Array = asks(den).filter(func(o): return o.prompt == "E  Open the safe" and o.valid.call())
	ok("%s: a safe" % id, safe.size() == 1)
	if safe.size() == 1:
		var had: int = main.glass
		safe[0].action.call()
		ok("%s: with something in it" % id, main.glass > had + 100 and main.landed.has("safe:" + id))
	main.state = "play"
	w.leave(Vector3(0, 3, 6))
	await wait(6)
	w.enter()
	await wait(20)
	ok("%s: nobody's on duty any more" % id, w.men.is_empty())
	w.leave(Vector3(0, 3, 6))
	await wait(6)
