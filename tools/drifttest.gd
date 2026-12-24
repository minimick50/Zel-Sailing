extends Node
## Plays Driftmarket and the open sea: harpoon, big fish, stars, figureheads,
## dice, Starburst, Old Shipback, broadside and a reload. Arg "pics" saves shots.
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
var main
var ok := 0
var bad := 0
var pics := false
func check(name_: String, good: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if good else "FAIL", name_, note])
	if good: ok += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func pic(n: String):
	if not pics: return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "dt_" + n + ".png")
func pick(c: int):
	## Reads through a dialog and chooses an option at the end.
	var g := 0
	await get_tree().process_frame
	while main.state == "dialog" and g < 80:
		main.hud.dialog_chars = 9999.0
		if main.hud.dialog_page >= main.hud.dialog_pages.size() - 1 and not main.hud.dialog_options.is_empty():
			main.hud.dialog_choice = c
			main.hud.dialog_input(true, 0)
			return
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
func close():
	var g := 0
	while main.state == "dialog" and g < 80:
		main.hud.dialog_chars = 9999.0
		if not main.hud.dialog_options.is_empty(): main.hud.dialog_choice = main.hud.dialog_options.size() - 1
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
func sail(at: Vector3, yaw: float):
	if not main.player.in_boat: main._board_boat()
	main.boat.global_position = at
	main.boat.heading = yaw
	main.boat.speed = 0.0
	main.boat.tow = Vector3.ZERO
	main.cam_rig.yaw = yaw
	main.cam_rig.idle_look = 0.0
	main.cam_rig.snap()
func _ready():
	pics = OS.get_cmdline_user_args().has("pics")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	if not pics: get_viewport().scaling_3d_scale = 0.3
	await hold(0.8)
	var p = main.player
	var d = main.driftmarket
	var c: Vector3 = d.POS
	var h = main.harpoon
	p.max_health = 40
	p.health = 40
	main.glass = 2000
	main.tod = 0.45
	# Sail in, step ashore, fall in, climb out.
	sail(c + Vector3(-3.0, 0, 11.4), PI * 0.5)
	await hold(0.4)
	main._leave_boat()
	await hold(0.9)
	check("steps from boat to deck", p.is_on_floor() and p.global_position.y > 1.2, str(p.global_position - c))
	await pic("ashore")
	p.global_position = c + Vector3(0, 0, 10.6)
	await hold(0.9)
	var ladder = null
	for it in main.interactables:
		if it.prompt == "E  Climb up" and it.pos.distance_to(p.global_position) < it.r: ladder = it
	check("a ladder is in reach when you swim", p.swimming and ladder != null and ladder.valid.call(), str(p.global_position - c))
	if ladder: ladder.action.call()
	await hold(0.6)
	check("climbs out", p.is_on_floor() and p.global_position.y > 1.2)
	# Over the rail to the tavern ship.
	p.global_position = c + Vector3(3.6, 1.6, -7.6)
	p.velocity = Vector3.ZERO
	main.cam_rig.yaw = 0.0
	Input.action_press("move_forward")
	await hold(2.4)
	Input.action_release("move_forward")
	check("walks over the bridge onto a hull", p.global_position.z - c.z < -10.8 and p.global_position.z - c.z > -16.4 and p.global_position.y > 1.2, str(p.global_position - c))
	# Grett: harpoon.
	d.talk_grett()
	await pick(0)
	await hold(0.2)
	check("harpoon bought and fitted", main.has_harpoon and main.boat.harpoon_gun != null and main.glass == 1880, str(main.glass))
	# Fight a fish: reel when it tires, ease when it runs.
	var sea := Vector3(-120, 0, 215)
	sail(sea, 0.0)
	main.deep.fish_t = 999.0
	main.deep.crate_t = 999.0
	var landed := 0
	for kind in ["gildfin", "moonfish", "marlin"]:
		sail(sea, 0.0)
		var f = main.deep.spawn_fish(sea + Vector3(2, 0, -22), kind)
		await hold(0.3)
		var to: Vector3 = f.global_position - main.boat.global_position     # they dart about: look at it first
		main.cam_rig.yaw = atan2(-to.x, -to.z)
		h.cool = 0.0
		h.fire()
		var g := 0
		while h.mode == "out" and g < 200:
			await get_tree().process_frame
			g += 1
		if kind == "gildfin": check("harpoon hits the fish", h.mode == "hooked" and h.target == f, h.mode)
		var shot := false
		for i in 1600:
			await get_tree().physics_frame
			h.hold_test = not h.running or h.strain < 0.25
			if h.mode != "hooked": break
			if not shot and h.running and i > 25:
				shot = true
				await pic("fight_" + kind)
		h.hold_test = false
		landed = main.game_catch.size()
	check("three kinds landed", landed == 3, str(main.game_catch))
	await hold(0.5)
	await pic("catch")
	# Holding on regardless snaps the line.
	main.game_catch.pop_back()
	var f2 = main.deep.spawn_fish(main.boat.global_position + Vector3(0, 0, -20), "marlin")
	main.cam_rig.yaw = 0.0
	for i in 240:
		if h.mode == "ready": break
		await get_tree().physics_frame
	h.cool = 0.0
	h.fire()
	h.hold_test = true
	var snapped_ := false
	for i in 1200:
		await get_tree().physics_frame
		if h.mode == "hooked": h.running = true; h.run_t = 1.0
		if h.mode == "back" and h.cool > 0.5: snapped_ = true
		if snapped_: break
	h.hold_test = false
	check("line snaps if you never ease off", snapped_)
	if is_instance_valid(f2): f2.queue_free()
	main.game_catch.append(["marlin", 300])
	# A crate and a star come in on the line.
	await hold(0.8)
	h.cool = 0.0
	sail(sea, 0.0)
	var cr = main.deep.drop("crate", sea + Vector3(0, 0, -24))
	h.fire()
	for i in 400:
		await get_tree().physics_frame
		if i == 45: await pic("crate")
		if not is_instance_valid(cr): break
	check("crate hauled in", not is_instance_valid(cr))
	main.tod = 0.95
	await hold(0.3)
	main.deep.shower()
	check("star shower starts", main.deep.falling == 4)
	await hold(3.4)
	await pic("stars")
	await hold(2.6)
	for s in get_tree().get_nodes_in_group("fallen_stars"):
		if not is_instance_valid(s): continue     # two close together get caught at once
		sail(s.spot + Vector3(0, 0, 2.0), 0.0)
		await hold(0.2)
	check("stars caught", main.star_iron >= 2, str(main.star_iron))
	main.star_iron = 12
	main.stars_total = 12
	# Sell, carve, gun.
	main.tod = 0.45
	main._leave_boat()
	p.global_position = c + Vector3(2.0, 1.7, 5.6)
	await hold(0.4)
	var g0: int = main.glass
	d.talk_grett()
	await close()
	check("catch sold, all three kinds earn a charm", main.glass > g0 and main.game_catch.is_empty() and main.angler_paid, "+%d" % (main.glass - g0))
	d.talk_fitch()
	await pick(0)
	await hold(0.2)
	check("figurehead carved and mounted", main.figures == ["Narwhal"] and main.boat.figure == "Narwhal" and main.star_iron == 9, str(main.figures))
	for f in ["Dragon", "Turtle", "Stag"]: main.figures.append(f)
	d.talk_zuzu()
	await pick(0)
	await hold(0.2)
	check("Starburst bought", main.weapons.owned.has("Starburst") and main.weapons.current == "Starburst")
	var foes: Array = []
	for k in 3:
		foes.append(main.spawn_pirate(c + Vector3(-4 + k * 1.3, 1.6, -2.5), c + Vector3(0, 1.4, 0), 9.0))
	await hold(0.3)
	var hp0 := 0
	for f in foes: hp0 += f.health
	load("res://scripts/shot.gd").bang(main, c + Vector3(-2.7, 2.2, -2.5), 3.6, 3, null)
	var hp1 := 0
	for f in foes: hp1 += maxi(f.health, 0) if is_instance_valid(f) else 0
	check("firework hits everyone near it", hp1 <= hp0 - 6, "%d -> %d" % [hp0, hp1])
	await hold(0.12)
	await pic("burst")
	for f in foes:
		if is_instance_valid(f): f.queue_free()
	# Dice.
	var dc = d.dice
	p.global_position = dc.global_position + Vector3(0, 0.4, 2.0)
	main.cam_rig.yaw = 0.0
	await hold(0.4)
	var purse: int = main.glass
	dc.cheat = [6, 5, 1]
	dc.sit()
	await pick(0)
	await hold(0.5)
	await pic("dice")
	await pick(0)
	await hold(0.1)
	await pick(1)
	await hold(0.1)
	check("dice: beating Bo pays", main.glass == purse + 10 and main.dice_wins == 1, "%d wins=%d" % [main.glass - purse, main.dice_wins])
	await close()
	main.dice_wins = 2
	dc.cheat = [6, 1]
	dc.sit(); await pick(0); await hold(0.05); await pick(1); await hold(0.05)
	await close()
	await close()
	check("third win earns the bowler", main.hat == "Bo's Bowler", main.hat)
	# Old Shipback.
	var sb = main.deep.shipback
	sail(sb.LAIR + Vector3(0, 0, 46), 0.0)
	main.boat.set_figure("Dragon")
	await hold(0.6)
	check("lies low as a wreck", sb.mode == "wreck")
	await pic("wreck")
	sail(sb.LAIR + Vector3(0, 0, 24), 0.0)
	await hold(1.2)
	check("rises", sb.mode == "rise")
	await hold(2.2)
	await pic("risen")
	var seen := {}
	var torn := 0
	for i in 5200:
		await get_tree().physics_frame
		if not is_instance_valid(sb) or sb.dead: break
		if not seen.has(sb.mode):
			seen[sb.mode] = true
			if sb.mode in ["slam_hold", "lob_wind"]: await pic(sb.mode)
		main.boat.clear_damage()
		if sb.plates_left() > 0 and h.mode == "ready" and h.cool <= 0.0 and sb.mode != "rise":
			# Sit off whichever side still has iron on it.
			var pl = null
			for q in sb.plates:
				if not q.gone: pl = q
			var out: Vector3 = sb.global_transform.basis.x * pl.side
			var at: Vector3 = sb.global_position + out * 15.0
			sail(Vector3(at.x, 0, at.z), atan2(out.x, out.z))
			h.fire()
		h.hold_test = h.mode == "hooked" and (not h.running or h.strain < 0.3)
		if 4 - sb.plates_left() > torn:
			torn = 4 - sb.plates_left()
			if torn == 2: await pic("torn")
		if sb.plates_left() == 0:
			if seen.has("slam_hold") and seen.has("lob_wind"): break
			main.boat.speed = 0.0
	h.hold_test = false
	check("four plates torn away", torn == 4, str(torn))
	check("slams and throws", seen.has("slam_hold") and seen.has("lob_wind"), str(seen.keys()))
	if is_instance_valid(sb):
		sb.health = 3
		sb.hurt = 0.0
		sb.hit(Vector3.FORWARD, 3)
	await hold(5.2)
	check("beaten, broadside fitted", main.shipback_beaten and main.has_broadside and main.boat.side_guns.size() == 4 and main.state == "dialog")
	await close()
	sail(Vector3(258, 0, -170), 0.0)
	await hold(0.4)
	var before := 0
	for n in main.get_children():
		if n.get_script() == main.CannonballScript: before += 1
	main._fire_broadside()
	var after := 0
	for n in main.get_children():
		if n.get_script() == main.CannonballScript: after += 1
	check("eight balls in a broadside", after - before == 8, str(after - before))
	await hold(0.08)
	await pic("broadside")
	main.save_game()
	main.queue_free()
	await hold(0.3)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await hold(0.5)
	check("save keeps it all", main.has_harpoon and main.boat.harpoon_gun != null and main.figures.size() == 4 and main.has_broadside and main.shipback_beaten and main.deep.shipback == null and main.game_best.size() == 3)
	print("[done] ok=%d fail=%d" % [ok, bad])
	get_tree().quit(1 if bad > 0 else 0)
