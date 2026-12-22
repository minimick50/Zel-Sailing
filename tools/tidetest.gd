extends Node
## Plays the Redsail Tide: hiring hands, boarding a cutter, squadrons, an occupied
## isle, the Red Meridian, Admiral Crake, songs, the consort and a reload. Arg "pics" saves shots.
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
	get_viewport().get_texture().get_image().save_png(SHOTS + "td_" + n + ".png")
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
func wait_for(f: Callable, limit: float) -> bool:
	var g := 0.0
	while not f.call() and g < limit:
		await get_tree().process_frame
		g += get_process_delta_time()
	return f.call()
func clear_foes():
	for f in get_tree().get_nodes_in_group("boarders"):
		if is_instance_valid(f) and f.get_script() != load("res://scripts/crake.gd") and not f.dead:
			f.hurt = 0.0
			f.counter_hit(Vector3.FORWARD, 99) if f.has_method("counter_hit") else f.hit(Vector3.FORWARD, 99)
func act(prompt: String) -> bool:
	for it in main.interactables:
		if str(it.prompt).begins_with(prompt) and it.pos.distance_to(main.player.global_position) < it.r and (not it.has("valid") or it.valid.call()):
			it.action.call()
			return true
	return false
func go(at: Vector3):
	if main.player.in_boat: main._leave_boat()
	main.player.global_position = at
	main.player.velocity = Vector3.ZERO
func _ready():
	pics = OS.get_cmdline_user_args().has("pics")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	if not pics: get_viewport().scaling_3d_scale = 0.3
	await hold(0.6)
	var p = main.player
	var crew = main.crew
	var tide = main.tide
	p.max_health = 6
	main.tod = 0.45
	main.glass = 10
	main.sloop_timer = 9999.0
	check("no crew, no tide on a new game", crew.hired.is_empty() and not tide.on and main.consort == null)
	# Mags: too poor, then not.
	var mp: Vector3 = crew._isle_pos("Driftmarket") + crew.MEET.mags.at
	go(mp + Vector3(0.9, 0.3, 0.9))
	await hold(0.6)
	check("Mags stands on the deck beside you", p.is_on_floor() and absf(p.global_position.y - mp.y) < 0.35, str(p.global_position - mp))
	await pic("mags")
	check("talk to the stranger", act("E  Talk to the stranger"))
	await pick(0)
	await close()
	check("can't pay the tab", crew.hired.is_empty())
	main.glass = 200
	act("E  Talk to the stranger")
	await pick(0)
	await hold(0.1)
	await close()
	check("Mags joins for sixty", crew.aboard == ["mags"] and main.glass == 140 and crew.deck.has("mags"), str(crew.aboard) + str(main.glass))
	# Others need their moment.
	check("Pike waits for castaways", not crew._ready_to_meet("pike"))
	main.castaways_saved = 2
	main.arena_won = true
	main.reach_cleared = true
	for id in ["pike", "pudding", "ines"]:
		var at: Vector3 = crew._isle_pos(crew.MEET[id].isle) + crew.MEET[id].at
		go(at + Vector3(0.8, 0.8, 0.8))
		await hold(0.9)
		check("%s is standing on solid ground" % id, p.is_on_floor() and absf(p.global_position.y - at.y) < 0.4, str(p.global_position - at))
		await pic(id)
		check("meet %s" % id, act("E  Talk to the stranger"))
		await pick(0)
		await hold(0.1)
		await close()
	check("two berths, the rest wait at home", crew.aboard == ["mags", "pike"] and crew.hired.size() == 4, str(crew.aboard) + str(crew.hired))
	var bench: Vector3 = crew.HANDS.pudding.bench
	go(bench + Vector3(0.7, 0.8, 0.7))
	await hold(0.8)
	check("Pudding's spot at home is on the ground", absf(p.global_position.y - bench.y) < 0.4, str(p.global_position - bench))
	await pic("bench")
	check("talk to Pudding", act("E  Talk to Pudding"))
	await pick(1)
	await hold(0.1)
	check("Pudding takes Pike's berth and feeds you", crew.aboard == ["mags", "pudding"] and p.max_health == 8, str(crew.aboard) + str(p.max_health))
	crew.time_with["pike"] = 2000.0
	for k in 3:
		crew._talk("pike")
		await close()
	check("three tales make a veteran", crew.veteran("pike") and crew.told.pike == 3, str(crew.told))
	# Sing.
	sail(Vector3(60, 0, 60), 0.0)
	await hold(0.4)
	main.shanty.press()
	await hold(0.4)
	check("the crew sing", main.shanty.on and main.shanty.solo.playing)
	main.shanty.solo.seek(2 * 4 * 0.56 - 0.05)
	await hold(0.02)
	for k in 40:
		if absf(main.shanty.solo.get_playback_position() - 2 * 4 * 0.56) < 0.24: break
		main.shanty.solo.seek(2 * 4 * 0.56 - 0.2)
		await get_tree().process_frame
	print("song at ", main.shanty.solo.get_playback_position())
	main.shanty.press()
	check("a HAUL on the beat lifts the boat", main.shanty.lift > 0.04 and main.boat.hands_mult() > 1.04, str(main.shanty.lift))
	await pic("sing")
	main.shanty.stop()
	# A cutter.
	var cut = load("res://scripts/prize.gd").new()
	cut.main = main
	cut.position = Vector3(60, 0, 30)
	main.add_child(cut)
	await hold(1.2)
	check("cutter engages", cut.engaged and cut.phase == "sail" and main.sea_fight(), cut.phase)
	await pic("cutter")
	for k in 4:
		cut.hurt = 0.0
		cut.hit(Vector3.FORWARD, 3)
	check("half her health and she's helpless", cut.phase == "crippled", "%s %d" % [cut.phase, cut.health])
	await hold(2.2)
	sail(cut.global_position + cut.global_transform.basis.x * 7.0, cut.rotation.y)
	await hold(0.4)
	check("you can board", main.boardable() == cut)
	await pic("crippled")
	p.max_health = 60
	p.health = 60
	cut.board()
	await hold(0.9)
	check("over the rail with your crew", cut.phase == "fight" and not p.in_boat and p.is_on_floor() and cut.allies.size() == 2 and cut.foes.size() >= 2, "%s allies %d foes %d y %.2f" % [cut.phase, cut.allies.size(), cut.foes.size(), p.global_position.y])
	await pic("deck")
	await hold(1.5)
	await pic("deck2")
	if is_instance_valid(cut.halyard): cut.halyard.hit(Vector3.FORWARD, 1)
	await hold(0.6)
	await pic("sailfall")
	for w in 2:
		await hold(0.3)
		clear_foes()
	await wait_for(func(): return main.state == "dialog", 12.0)
	if cut.phase != "struck":
		clear_foes()
		await wait_for(func(): return main.state == "dialog", 12.0)
	check("she strikes her colours", cut.phase == "struck" and main.boardings == 1, cut.phase)
	await pick(1)
	await hold(0.4)
	check("sent home as a prize, you're back at the helm", main.prizes == 1 and p.in_boat and main.boat.occupied, "%d" % main.prizes)
	check("nobody left behind", get_tree().get_nodes_in_group("allies").is_empty() and get_tree().get_nodes_in_group("boarders").is_empty())
	await wait_for(func(): return main.state == "dialog", 8.0)
	await pick(0)
	await hold(0.1)
	await close()
	check("Bex signs on", crew.hired.has("bex"), str(crew.hired))
	main.prizes = 3
	main._check_consort()
	await hold(0.6)
	check("a consort keeps company", main.consort != null and main.consort.global_position.distance_to(main.boat.global_position) < 80.0)
	# The Tide.
	main.boss_defeated = true
	tide.begin()
	tide.since_letter = 99.0
	await wait_for(func(): return main.state == "dialog", 8.0)
	check("a letter arrives", main.state == "dialog" and tide.on)
	await close()
	tide.timer = 0.0
	await wait_for(func(): return not tide.squad.is_empty(), 4.0)
	check("a squadron sets out", not tide.squad.is_empty() and main.objective_text().contains("squadron"), main.objective_text())
	main.hud.map_open = true
	tide.squad.t = 90.0
	await hold(0.3)
	await pic("chart")
	main.hud.map_open = false
	sail(tide.spot() + Vector3(0, 0, 40), 0.0)
	await wait_for(func(): return not tide.squad.ships.is_empty(), 5.0)
	check("you cut them off", tide.squad.get("ships", []).size() == 2, str(tide.squad.get("ships", []).size()))
	await hold(0.5)
	await pic("squadron")
	for s in tide.squad.ships.duplicate():
		if is_instance_valid(s.node): 
			s.node.hurt = 0.0
			s.node.hit(Vector3.FORWARD, 99)
	await wait_for(func(): return tide.flags == 1, 5.0)
	check("squadron broken, one flag", tide.flags == 1 and tide.squad.is_empty(), str(tide.flags))
	# One gets through.
	tide._occupy("Breezy Isle")
	var fp: Vector3 = tide.poles["Breezy Isle"].global_position
	go(fp + Vector3(1.2, 1.2, 1.2))
	await hold(0.9)
	check("the flag stands on the ground", absf(p.global_position.y - fp.y) < 0.5 and tide._left("Breezy Isle") == 4, "%s left %d" % [str(p.global_position - fp), tide._left("Breezy Isle")])
	await pic("occupied")
	check("can't touch it while they're there", not tide.held.is_empty() and act("E  Look at the flag"))
	for f in tide.garrison["Breezy Isle"]:
		if is_instance_valid(f):
			f.hurt = 0.0
			f.health = 1
			f.counter_hit(Vector3.FORWARD, 9) if f.has_method("counter_hit") else f.hit(Vector3.FORWARD, 9)
	await hold(0.4)
	check("haul it down", act("E  Haul down"), str(tide._left("Breezy Isle")))
	check("isle free, two flags", tide.held.is_empty() and tide.flags == 2, str(tide.flags))
	for n in ["Stone Isle", "Ruin Isle", "Gull Rock", "Emberwick Isle"]:
		var q: Vector3 = tide.poles[n].global_position
		go(q + Vector3(0.9, 2.0, 0.9))
		await hold(0.9)
		check("flag spot on %s is on the ground" % n, absf(p.global_position.y - q.y) < 0.6, str(p.global_position - q))
	tide.letter_due = -1
	tide.flags = 4
	tide._flag("Test.")
	tide.letter_due = -1
	await close()
	check("five flags bring her out", tide.meridian != null)
	var m = tide.meridian
	main.spared = 2
	sail(m.global_position + Vector3(-42, 0, -10), PI)
	await hold(1.0)
	check("the Meridian sees you", m.announced and main.hud.boss_name == "The Red Meridian")
	await pic("meridian")
	m.broad_t = 0.0
	await hold(1.6)
	await pic("broadside")
	for k in m.masts:
		k.hurt = 0.0
		k.get_node("Status").chain()
		k.hit(Vector3.FORWARD, 99)
		await hold(0.5)
	await pic("timber")
	check("masts down, guns wake", m.phase == "guns" and not m.guns[0].dead, m.phase)
	for g in m.guns:
		g.hurt = 0.0
		g.hit(Vector3.FORWARD, 99)
	check("guns silenced", m.phase == "board" and m.can_board(), m.phase)
	sail(m.global_position + Vector3(-11, 0, -8), 0.0)
	await hold(0.5)
	check("alongside", main.boardable() == m)
	p.health = 60
	m.board()
	await hold(1.0)
	check("on her deck", p.is_on_floor() and p.global_position.y > 4.0 and m.phase == "deck" and m.foes.size() == 5, "%.2f %s %d" % [p.global_position.y, m.phase, m.foes.size()])
	await pic("mdeck")
	clear_foes()
	await wait_for(func(): return main.state == "dialog", 8.0)
	await close()
	await hold(0.5)
	var c = m.crake
	check("Admiral Crake", c != null and m.phase == "duel" and main.hud.boss_name == "Admiral Crake")
	p.global_position = c.global_position + Vector3(0, 0.1, -3.2)
	await hold(1.4)
	await pic("crake")
	c.mode = "guard"
	c.hurt = 0.0
	var hp: int = c.health
	c.face = (p.global_position - c.global_position).normalized() * Vector3(1, 0, 1)
	c.hit(-c.face, 1)
	check("she turns a head-on swing and answers", c.health == hp and c.mode == "riposte", c.mode)
	c._open(1.0)
	c.hurt = 0.0
	c.hit(-c.face, 2)
	check("open guard takes it", c.health == hp - 3, str(c.health))
	c.hurt = 0.0
	c._open(2.0)
	c.hit(-c.face, 13)
	await hold(0.4)
	check("half way she calls the marines", c.second and m.foes.size() >= 2)
	p.health = 60
	c._open(2.0)
	c.hurt = 0.0
	c.hit(-c.face, 60)
	await wait_for(func(): return main.state == "dialog", 6.0)
	check("she yields", m.phase == "won")
	await pic("yield")
	await close()
	await hold(0.6)
	check("the Tide is turned", tide.beaten and p.in_boat and main.hats_owned.has("Admiral's Bicorne") and main.sail_dye == "White Ensign")
	await pic("won")
	for k in 3: 
		await close()
		await hold(0.1)
	main.save_game()
	main.queue_free()
	await hold(0.4)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await hold(0.8)
	check("a reload keeps crew, prizes and peace", main.crew.hired.size() == 5 and main.crew.aboard.size() == 2 and main.prizes == 3 and main.tide.beaten and main.tide.meridian == null and main.consort != null, str(main.crew.aboard))
	print("TIDE TEST DONE  %d ok, %d failed" % [ok, bad])
	get_tree().quit()
