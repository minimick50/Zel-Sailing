extends Node
## Proves the fixes to life at sea: wanted captains, dialogs under fire, the ring
## race, the conch, castaways, cargo across a reload, the harpoon, the Phantom,
## waterspouts, boss bars ashore, stopping distances and the pad buttons.
const SAVE := "user://seaward_trials_save.json"
const OPEN_SEA := Vector3(-120, 0, 215)
var main
var ok := 0
var bad := 0
func check(name_: String, good: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if good else "FAIL", name_, note])
	if good: ok += 1
	else: bad += 1
func run(sec: float):
	for i in int(sec * 60.0): await get_tree().physics_frame
	await get_tree().process_frame
func tap(a: String):
	Input.action_press(a)
	for i in 3: await get_tree().process_frame
	Input.action_release(a)
	await get_tree().process_frame
func close(choice := -1):
	var g := 0
	while main.state == "dialog" and g < 60:
		main.hud.dialog_chars = 9999.0
		if not main.hud.dialog_options.is_empty():
			main.hud.dialog_choice = choice if choice >= 0 else main.hud.dialog_options.size() - 1
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
func sail(at: Vector3, yaw := 0.0):
	if not main.player.in_boat: main._board_boat()
	main.boat.global_position = Vector3(at.x, 0, at.z)
	main.boat.heading = yaw
	main.boat.speed = 0.0
	main.boat.anchored = true
	main.boat.clear_damage()
	main.cam_rig.yaw = yaw
	main.cam_rig.snap()
func shells() -> int:
	return main.get_children().filter(func(n): return n.get_script() == load("res://scripts/tidebomb.gd")).size()
func boot():
	main = load("res://main.tscn").instantiate()
	add_child(main)
	get_viewport().disable_3d = true
	await get_tree().process_frame
	main.start_game()
	quiet()
func quiet():
	main.deep.fish_t = 1e9
	main.deep.crate_t = 1e9
	main.deep.star_t = 1e9
	main.castaways.timer = 1e9
	main.sloop_timer = 1e9
	main.squall_timer = 1e9
	main.weather_timer = 1e9
	main.player.invuln = 1e9
	main.player.max_health = 40
	main.player.health = 40
	main.tod = 0.40


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	await boot()
	await run(0.3)
	await wanted()
	await merchants()
	await flood()
	await race()
	await passenger()
	await harpooning()
	await bars()
	await phantom()
	await spouts()
	await stopping()
	await pad()
	await cargo()
	print("[done] ok=%d fail=%d" % [ok, bad])
	get_tree().quit(1 if bad > 0 else 0)


func wanted():
	main.pearls = 1
	main.wanted_active = "maddox"
	var lair: Vector3 = main.wanted_info("maddox").lair
	var spawns := [0]
	main.child_entered_tree.connect(func(n): if n.get_script() == main.CaptainShipScript: spawns[0] += 1)
	sail(main.BOAT_DOCK)
	await run(0.5)
	var b = main.boat
	var way: Vector3 = (lair - b.global_position) * Vector3(1, 0, 1)
	way = way.normalized()
	for i in 60 * 12:
		b.global_position += way * 17.0 / 60.0
		await get_tree().physics_frame
		if (lair - b.global_position).length() < 55.0: break
	await run(1.0)
	var s = main.wanted_ship
	check("captain appears once on the way from the dock", spawns[0] == 1, "spawns=%d" % spawns[0])
	check("and stands to fight", is_instance_valid(s) and not s.leaving)
	if not is_instance_valid(s): return
	s.global_position = b.global_position + Vector3(0, 0, -26)
	await run(0.3)
	check("engaged, with a boss bar", s.engaged and main.hud.boss_name.contains("Maddox"), main.hud.boss_name)
	s.fire_timer = 0.1
	await run(0.5)
	check("and fires", shells() > 0)
	main.open_dialog("", ["A long story."])
	await run(1.6)
	for n in main.get_children():
		if n.get_script() == load("res://scripts/tidebomb.gd"): n.queue_free()
	s.fire_timer = 0.1
	await run(2.0)
	check("a dialog holds its fire", shells() == 0 and is_instance_valid(s) and not s.leaving, "shells=%d" % shells())
	await close()
	await run(0.3)
	check("and it fights on afterwards", s.engaged)
	main._leave_boat()
	await run(0.2)
	var fled: bool = s.leaving
	main._board_boat()
	await run(0.3)
	check("hopping out and back does not buy a harmless captain", fled and not s.leaving and s.engaged)
	main.wanted_active = ""
	s.queue_free()
	await run(0.1)
	sail(lair)
	main.wanted_active = "maddox"
	await run(0.3)
	s = main.wanted_ship
	check("waiting on the lair, she comes from a distance", is_instance_valid(s) and s.global_position.distance_to(b.global_position) > 50.0)
	main.wanted_active = ""
	if is_instance_valid(s): s.queue_free()
	main.hud.set_boss("", 0.0)
	await run(0.1)


func merchants():
	sail(OPEN_SEA)
	var m = main.spawn_merchant_raid()
	if m == null:
		check("raid spawned", false)
		return
	await run(0.3)
	main.open_dialog("", ["Hm."])
	await run(0.3)
	await close()
	await run(0.2)
	check("a dialog does not send raiders home", m.guards.size() == 2 and not m.guards[0].leaving and not m.guards[1].leaving)
	for g in m.guards: g.queue_free()
	await run(0.2)
	check("raiders that slip away earn nothing", m.state == "leaving" and not m.can_hail(), m.state)
	m.queue_free()
	await run(0.1)
	m = main.spawn_merchant_raid()
	while m == null: m = main.spawn_merchant_raid()      # it looks for open sea, and there isn't always some
	await run(0.2)
	for g in m.guards:
		g.health = 1
		g.hit(Vector3.FORWARD, 3)
	await run(0.2)
	check("raiders sunk: the merchant can be hailed", m.can_hail() and m.sunk == 2, m.state)
	m.queue_free()
	await run(3.0)


func flood():
	sail(OPEN_SEA)
	for k in 4: main.boat.punch_hole(Vector3(1, 0, 0))
	main.open_dialog("", ["You have a BROADSIDE!"])
	await run(0.1)
	var w0: float = main.boat.water
	main.player.invuln = 0.0
	main.sea_bite(Vector3(1, 0, 0))
	await run(2.0)
	check("no water comes in during a dialog", main.boat.water == w0 and main.boat.holes.size() == 4, "%.3f holes=%d" % [main.boat.water, main.boat.holes.size()])
	await close()
	await run(1.0)
	check("but it does afterwards", main.boat.water > w0 + 0.02, "%.3f" % main.boat.water)
	main.player.invuln = 1e9
	main.boat.clear_damage()


func race():
	main._arm_race()
	sail(Vector3(6, 0, -72) + Vector3(0, 0, -30))
	await run(0.2)
	check("an armed race survives the approach", main.race_state == "armed")
	sail(Vector3(0, 0, 140))
	await run(0.2)
	check("sailing off calls it off", main.race_state == "" and main.race_rings.is_empty())
	main._arm_race()
	main._respawn()
	check("being towed home clears it too", main.race_state == "")


func passenger():
	sail(Vector3(60, 0, 20))
	main.has_conch = true
	main.visited = ["Home Isle", "Stone Isle"]
	main.castaways.look = {}
	main.castaways.pick_up()
	main.castaways.port = "Home Isle"
	await run(0.2)
	await tap("warp")
	check("the conch refuses a passenger", main.state == "play" and main.hud.banner.text.contains("passenger"), main.hud.banner.text)
	var g0: int = main.glass
	var n0: int = main.castaways_saved
	main.boat.punch_hole(Vector3(1, 0, 0))
	main.boat.water = 1.0
	await run(0.4)
	check("swamped with a castaway pays nothing", not main.castaways.active() and main.castaways_saved == n0 and main.glass <= g0, main.hud.banner.text.replace("\n", " / "))
	check("and says so", main.hud.banner.text.contains("another ride"))


func harpooning():
	main.has_harpoon = true
	main.boat.set_harpoon(true)
	var h = main.harpoon
	sail(OPEN_SEA)
	var cr = main.deep.drop("crate", OPEN_SEA + Vector3(0, 0, 24))
	await run(0.1)
	main.cam_rig.yaw = PI
	main.cam_rig.idle_look = 0.0
	h.cool = 0.0
	h.fire()
	h.hold_test = true
	var hooked := false
	for i in 60 * 6:
		await get_tree().physics_frame
		hooked = hooked or h.mode == "hooked"
		if hooked and not is_instance_valid(cr): break
	await run(1.0)
	h.hold_test = false
	check("a crate that lands itself frees the harpoon", hooked and not is_instance_valid(cr) and h.mode == "ready", h.mode)
	sail(OPEN_SEA)
	var f = main.deep.spawn_fish(OPEN_SEA + Vector3(0, 0, -20), "gildfin")
	await run(0.1)
	h.cool = 0.0
	h.fire()
	for i in 90:
		await get_tree().physics_frame
		if h.mode == "hooked": break
	check("fish on", h.mode == "hooked", h.mode)
	# Swing it at a beach: it has to stay in the water.
	var isl: Dictionary = main.islands.filter(func(q): return q.name == "Stone Isle")[0]
	sail(isl.pos + Vector3(0, 0, isl.r + 22.0))
	var low := 999.0
	for i in 60 * 3:
		h.dist = 24.0
		h.running = true
		h.run_t = 1.0
		f.bear = -PI * 0.5
		await get_tree().process_frame
		var o: Vector3 = f.global_position - isl.pos
		low = minf(low, Vector2(o.x, o.z).length())
		if h.mode != "hooked": break
	check("a hooked fish stays off the land", low > isl.r + 5.0 and h.mode == "hooked", "%.1f of %.1f" % [low, isl.r])
	main.open_dialog("", ["Hold that thought."])
	await run(0.2)
	h.running = true
	h.strain = 0.5
	var d0: float = h.dist
	await run(1.5)
	check("the fish waits for a dialog", h.mode == "hooked" and h.dist == d0)
	await close()
	await tap("warp")
	check("conch menu opens", main.state == "dialog")
	await close(0)
	await get_tree().process_frame
	check("the conch lets the fish go", h.mode == "ready" and main.boat.tow == Vector3.ZERO and (not is_instance_valid(f) or f.hook == null), h.mode)
	if is_instance_valid(f):
		f.queue_free()


func bars():
	main.bounty_claimed = true
	main._maybe_spawn_flagship()
	var maw = main.flagship
	sail(maw.global_position + Vector3(-64, 0, -20))
	await run(0.3)
	check("the Maw shows its bar from the boat", main.hud.boss_name == "The Crimson Maw", main.hud.boss_name)
	main._leave_boat()
	await run(0.3)
	check("and drops it when you step ashore", main.hud.boss_name == "")
	var tc = main.tidecoil
	sail(tc.LAIR + Vector3(10, 0, 8))
	await run(0.3)
	tc.health = 12
	main.open_dialog("", ["Look at the size of it."])
	await run(1.0)
	check("a dialog does not heal the Tidecoil", tc.engaged and tc.health == 12)
	await close()
	await run(0.2)
	main._leave_boat()
	await run(0.3)
	check("leaving the boat ends the Tidecoil fight", not tc.engaged and main.hud.boss_name == "")
	sail(OPEN_SEA)


func phantom():
	main.tod = 0.97
	main.phantom_tonight = true
	await run(0.3)
	var ph = main.GhostshipScript.new()
	ph.main = main
	main.add_child(ph)
	main.phantom = ph
	ph.rise = 1.0
	main._leave_boat()
	main.player.global_position = Vector3(12, 2.5, 6)
	main.player.velocity = Vector3.ZERO
	ph.global_position = Vector3(45, 0, 6)
	await run(0.5)
	var hp0: int = ph.health
	ph.hit(Vector3.FORWARD, 3)
	check("the Phantom leaves you alone ashore", not ph.engaged and ph.health == hp0 and not ph.leaving)
	sail(Vector3(-32, 0, 0))
	ph.global_position = Vector3(36, 0, 0)
	ph.heading = PI * 0.5
	var low := 999.0
	var was := false
	for i in 60 * 25:
		await get_tree().physics_frame
		was = was or ph.engaged
		low = minf(low, Vector2(ph.global_position.x, ph.global_position.z).length())
		main.boat.global_position = Vector3(-32, 0, 0)
		main.boat.water = 0.0
		main.player.health = main.player.max_health
	check("hunts the boat, round the island", was and low > 16.0, "closest %.1f to a 16 m isle, engaged=%s" % [low, was])
	ph.hurt = 0.0
	ph.hit(Vector3.FORWARD, 3)
	check("and can be hurt from it", ph.health == hp0 - 3)
	ph.queue_free()
	main.hud.set_boss("", 0.0)
	main.tod = 0.40
	await run(0.3)


func spouts():
	sail(OPEN_SEA)
	main.rain = 1.0
	main.rain_target = 1.0
	main.race_state = "armed"
	main.spout_timer = 0.0
	for i in 12:
		main.race_state = "armed"
		await get_tree().physics_frame
	check("no waterspout in a race", not is_instance_valid(main.spout))
	main.race_state = ""
	main._spawn_waterspout()
	main.spout_timer = 1e9
	var sp = main.spout
	sp.grow = 1.0
	main.player.invuln = 0.0
	sp.global_position = main.boat.global_position + Vector3(1, 0, 0)
	main.open_dialog("", ["What a lot of wind."])
	await run(1.2)
	check("a waterspout waits for a dialog", main.boat.holes.is_empty())
	sp.dying = true
	await close()
	sp.global_position = main.boat.global_position + Vector3(1, 0, 0)
	sp.grow = 1.0
	sp.bite_cd = 0.0
	await run(0.6)
	check("a burst one does no harm", main.boat.holes.is_empty())
	main.player.invuln = 1e9
	main.rain = 0.0
	main.rain_target = 0.0
	if is_instance_valid(sp): sp.queue_free()


func _stop(kind: String) -> float:
	var b = main.boat
	sail(Vector3(700, 0, 700))
	b.anchored = false
	b.sail_level = 1
	b.sail_amount = 0.0
	b.speed = 17.0
	b.set_sail_level(0)
	if kind == "anchor": b.toggle_anchor()
	if kind == "back": Input.action_press("move_back")
	var at: Vector3 = b.global_position
	for i in 60 * 15:
		await get_tree().physics_frame
		if b.speed <= 0.0: break
	Input.action_release("move_back")
	return at.distance_to(b.global_position)


func stopping():
	var coast: float = await _stop("coast")
	var back: float = await _stop("back")
	var anchor: float = await _stop("anchor")
	check("from 17 m/s: coast, back water, anchor", coast < 48.0 and back < 32.0 and anchor < 24.0 and anchor < back and back < coast, "%.0f, %.0f, %.0f m" % [coast, back, anchor])
	sail(Vector3(0, 0, 48), 0.0)
	main.boat.anchored = false
	main.boat.speed = 16.0
	await get_tree().process_frame
	await get_tree().process_frame
	check("running at a beach suggests the anchor", main.hud.prompt_label.text.begins_with("R  Drop anchor"), main.hud.prompt_label.text)
	sail(OPEN_SEA)
	main.boat.anchored = false
	main.boat.speed = 16.0
	await get_tree().process_frame
	await get_tree().process_frame
	check("out at sea it does not", not main.hud.prompt_label.text.begins_with("R"), main.hud.prompt_label.text)


func _press(b: int):
	for on in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = on
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func pad():
	print("ui_cancel is ", InputMap.action_get_events("ui_cancel").map(func(e): return e.as_text()))
	await _press(JOY_BUTTON_B)
	var b_pauses := get_tree().paused
	await _press(JOY_BUTTON_START)
	var on := get_tree().paused
	await _press(JOY_BUTTON_START)
	check("Start pauses and unpauses, B does not", not b_pauses and on and not get_tree().paused)
	sail(OPEN_SEA)
	main.harpoon.cool = 0.0
	var m := InputEventJoypadMotion.new()
	m.axis = JOY_AXIS_TRIGGER_RIGHT
	m.axis_value = 1.0
	Input.parse_input_event(m)
	await get_tree().process_frame
	await get_tree().process_frame
	check("right trigger fires the harpoon", main.harpoon.mode == "out" and main.harpoon.held, main.harpoon.mode)
	m = m.duplicate()
	m.axis_value = 0.0
	Input.parse_input_event(m)
	await run(2.0)


func cargo():
	sail(Vector3(-190, 0, 120), 1.2)
	var o: Dictionary = main.cargo.offers("Driftmarket")[0]
	o.to = "Home Isle"
	main.cargo.start(o)
	await run(0.3)
	main.save_game()
	var at: Vector3 = main.boat.global_position
	main.queue_free()
	await run(0.2)
	await boot()
	await run(0.4)
	var now: Vector3 = main.boat.global_position
	check("a voyage picks up where it was saved", main.cargo.active() and Vector2(now.x - at.x, now.z - at.z).length() < 3.0 and absf(angle_difference(main.boat.heading, 1.2)) < 0.1, str(now))
	check("with you at the helm", main.player.in_boat and main.boat.occupied and main.cam_rig.target == main.boat, main.hud.banner.text.replace("\n", " / "))
	main.cargo.cancel()
	main.save_game()
	main.queue_free()
	await run(0.2)
	await boot()
	await run(0.3)
	check("without cargo you wake at home as before", main.boat.global_position.distance_to(main.BOAT_DOCK) < 3.0 and not main.player.in_boat)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	data.erase("boat_at")
	data["cargo_job"] = o
	main.queue_free()
	await run(0.2)
	var fl := FileAccess.open(SAVE, FileAccess.WRITE)
	fl.store_string(JSON.stringify(data))
	fl.close()
	await boot()
	await run(0.3)
	check("an old save with cargo still loads", main.cargo.active() and not main.player.in_boat)
