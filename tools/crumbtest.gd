extends Node
## Dev-only: Crumb. She turns up when she should, sits in the boat, gets out when you do, keeps up,
## swims, smells chests and says so, has a go at pirates, stays out of the way of E, and can be left.
var main
var p
var c
var bad := 0
var good := 0
func ok(what: String, yes: bool, note = "") -> void:
	print("[%s] %s  %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func talk_out(pick := 0):
	for i in 90:
		if main.state != "dialog": return
		main.hud.dialog_chars = 999.0
		main.hud.dialog_choice = pick
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame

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
	p.max_health = 20
	p.health = 20
	c = main.crumb
	main._board_boat()
	main.boat.global_position = Vector3(60, 0, 330)
	main.boat.anchored = false
	main.boat.sail_level = 2
	await hold(1.5)
	c.sail_t = 0.0
	await hold(1.0)
	ok("no goats home, no Crumb", not c.met and c.sail_t == 0.0)
	for h in main.mainland.HERD: main.mainland.home.append(h.id)
	for i in 100:
		main.boat.speed = 5.0
		if c.met: break
		await hold(0.1)
	ok("all home, and there's a noise from the locker", c.met and main.state == "dialog", "%.1f s" % c.sail_t)
	await talk_out()
	await hold(0.4)
	var on_deck: Vector3 = main.boat.to_local(c.global_position)
	ok("she's in the boat", c.visible and on_deck.distance_to(c.SPOT) < 0.4, str(on_deck.snapped(Vector3.ONE * 0.1)))
	# At sea she points at things.
	var sv = null
	for s in get_tree().get_nodes_in_group("salvage"):
		sv = s
		break
	main.boat.global_position = sv.global_position + Vector3(0, 0, 40)
	main.boat.heading = 0.0
	c.told_of.clear()
	c.scent = null
	c.scent_t = 0.0
	await hold(1.6)
	ok("she smells what's sunk", is_instance_valid(c.scent) and c.scent_t > 0.0 and c.mark.visible)
	# Ashore.
	var isl: Dictionary = main.islands.filter(func(i): return i.name == "Home Isle")[0]
	main._leave_boat()
	p.global_position = Vector3(2, 2.2, 6)
	p.velocity = Vector3.ZERO
	main.boat.global_position = Vector3(28, 0, 0)
	for e in get_tree().get_nodes_in_group("enemies"): e.queue_free()
	c.told_of = {}
	for e in get_tree().get_nodes_in_group("chests"): c.told_of[e.get_instance_id()] = main.time + 500.0
	for g in ["pages", "pearls", "feathers"]:
		for e in get_tree().get_nodes_in_group(g): c.told_of[e.get_instance_id()] = main.time + 500.0
	c.scent_t = 0.0
	await hold(1.2)
	ok("she gets out when you do", c.visible and c.global_position.distance_to(p.global_position) < 4.0 and c.is_on_floor(), "%.1f m" % c.global_position.distance_to(p.global_position))
	main.cam_rig.yaw = 0.9
	Input.action_press("move_forward")
	var worst := 0.0
	for i in 120:
		await get_tree().physics_frame
		worst = maxf(worst, c.global_position.distance_to(p.global_position))
	Input.action_release("move_forward")
	await hold(0.8)
	ok("and keeps up", worst < 9.0 and c.global_position.distance_to(p.global_position) < 4.0, "never more than %.1f m off" % worst)
	# E does what it should.
	p.global_position = Vector3(1, 2.2, 3)
	await hold(2.6)
	var others = main.interactables.filter(func(i): return i != c.ask and i.pos.distance_to(p.global_position) < i.r and (not i.has("valid") or i.valid.call()))
	ok("stand about, and she wants scratching", c.may_scratch or not others.is_empty(), "%s, %d other things to do" % [c.may_scratch, others.size()])
	p.health = 10
	c._scratch()
	ok("which does you good", p.health == 12, str(p.health))
	c._scratch()
	ok("but not twice running", p.health == 12, str(p.health))
	var spot: Vector3 = main.interactables.filter(func(i): return str(i.prompt).contains("Pell") or str(i.prompt).contains("Brine"))[0].pos
	p.global_position = spot + Vector3(0.9, 0.3, 0.9)
	p.velocity = Vector3.ZERO
	await hold(2.4)
	ok("never in the way of talking to people", not c.may_scratch)
	# The nose.
	var ch = null
	for e in get_tree().get_nodes_in_group("chests"):
		if ch == null and e.global_position.y < 8.0 and e.global_position.y > 1.0 and e.global_position.distance_to(Vector3(23, 1.85, 128)) < 60.0: ch = e
	p.global_position = ch.global_position + Vector3(9, 1.0, 3)
	p.velocity = Vector3.ZERO
	c._come_here()
	c.told_of.erase(ch.get_instance_id())
	for i in 40:
		await hold(0.1)
		p.global_position = ch.global_position + Vector3(9, maxf(p.global_position.y - ch.global_position.y, 0.0), 3)
		if c.scent == ch: break
	ok("she smells a chest", c.scent == ch and c.scent_t > 0.0)
	await hold(1.0)
	var to: Vector3 = ((ch.global_position - c.global_position) * Vector3(1, 0, 1)).normalized()
	ok("and looks straight at it", c.face.dot(to) > 0.9 and c.mark.visible, "%.2f" % c.face.dot(to))
	# Up a bank, on her own four feet.
	c.scent_t = 0.0
	for g in ["chests", "pages", "pearls", "feathers"]:
		for e in get_tree().get_nodes_in_group(g): c.told_of[e.get_instance_id()] = main.time + 500.0
	var plot: Vector3 = main.islands.filter(func(i): return i.name == "The Plot")[0].pos
	p.global_position = plot + Vector3(4, 2.4, 8)
	p.velocity = Vector3.ZERO
	await hold(0.5)
	c._go(plot + Vector3(5.5, 1.2, 14.8))
	var longest := 0.0
	for i in 30:
		await hold(0.1)
		if c.global_position.distance_to(p.global_position) < 3.2: break
		longest += 0.1
	ok("she gets up a bank", c.global_position.distance_to(p.global_position) < 3.2, "%.1f s, %.1f m off" % [longest, c.global_position.distance_to(p.global_position)])
	# Views on pirates.
	c.scent_t = 0.0
	c.told_of[ch.get_instance_id()] = main.time + 500.0
	for e in get_tree().get_nodes_in_group("enemies"): e.queue_free()
	await hold(0.3)
	c.butt = 0.0
	c.cross = 0.0
	var foe = main.spawn_enemy(p.global_position + Vector3(3.4, 0.5, 0), p.global_position, 6.0, Color.WHITE, 1.0)
	await get_tree().process_frame
	foe.health = 40
	var hurt := false
	await hold(0.8)
	ok("she won't start it", is_instance_valid(foe) and foe.health == 40 and c.dash <= 0.0)
	for i in 60:
		p.attack_timer = 0.1
		await hold(0.05)
		p.health = 20
		if not is_instance_valid(foe) or foe.health < 40: hurt = true; break
	ok("she has a go at a toad", hurt)
	if is_instance_valid(foe): foe.queue_free()
	# In the wet.
	p.global_position = Vector3(40, 0.2, 40)
	p.velocity = Vector3.ZERO
	await hold(1.6)
	ok("she can swim", p.swimming and c.visible and absf(c.global_position.y - main.wave_height(c.global_position.x, c.global_position.z)) < 0.8, "%.2f" % (c.global_position.y - main.wave_height(c.global_position.x, c.global_position.z)))
	# Off a great height.
	p.global_position = main.mainland.POS + Vector3(-55, 90, -38)
	p.velocity = Vector3.ZERO
	await hold(0.1)
	c._go(Vector3(2, 2.2, 6))
	await hold(0.4)
	ok("she doesn't jump off things after you", not c.visible)
	p.global_position = Vector3(2, 2.2, 6)
	p.velocity = Vector3.ZERO
	await hold(0.8)
	ok("and she's there when you land", c.visible and c.global_position.distance_to(p.global_position) < 8.0, "%.1f m" % c.global_position.distance_to(p.global_position))
	# Not underground.
	main.enter_mine()
	await hold(0.4)
	ok("she isn't going down there", not c.visible)
	main.exit_mine()
	await hold(0.8)
	ok("but she's there when you come up", c.visible and c.global_position.distance_to(p.global_position) < 8.0, "%.1f m" % c.global_position.distance_to(p.global_position))
	# At Ishbel's.
	main.mainland.met = true
	main.mainland.beaten = true
	main.laird_beaten = true
	p.global_position = main.mainland.POS + Vector3(0, 2.4, 8)
	await hold(0.6)
	main.mainland._chat()
	await talk_out(0)
	await hold(0.4)
	await talk_out(0)
	ok("Ishbel will mind her", not c.with and c.global_position.distance_to(main.mainland.pen_middle()) < 5.0, "%.1f m from the pen" % c.global_position.distance_to(main.mainland.pen_middle()))
	var d: Dictionary = JSON.parse_string(JSON.stringify(c.pack()))
	ok("it's in the save", d.met and not d.with)
	main.mainland._chat()
	await talk_out(0)
	await hold(0.4)
	await talk_out(0)
	await hold(0.5)
	ok("and give her back", c.with and c.visible and c.global_position.distance_to(p.global_position) < 8.0, "%.1f m" % c.global_position.distance_to(p.global_position))
	c.unpack({})
	ok("an old save's no trouble", not c.met)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
