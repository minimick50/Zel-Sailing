extends Node
## Dev-only: the Grudge Bell. Who it will call, who it won't, and all four of them fought
## twice: once for the temper and once for the new trick. Parts: rules, phantom, coil,
## shipback, many, and pics (needs a screen, and SHOTS set to a folder).
var main
var bad := 0
var good := 0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func close(pick := 99) -> void:
	var g := 0
	while main.state == "dialog" and g < 60:
		main.hud.dialog_chars = 9999.0
		if main.hud.dialog_page >= main.hud.dialog_pages.size() - 1 and not main.hud.dialog_options.is_empty():
			main.hud.dialog_choice = mini(pick, main.hud.dialog_options.size() - 1)
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
func sail(at: Vector3) -> void:
	if not main.player.in_boat: main._board_boat()
	main.boat.global_position = at
	main.boat.anchored = true
	main.boat.speed = 0.0
func safe() -> void:
	main.player.health = main.player.max_health
	main.player.invuln = 9.0
	main.boat.clear_damage()

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.4)
	main.sloop_timer = 9999.0
	main.weather_timer = 9999.0
	main.phantom_tonight = true
	var B = main.bell
	var which := OS.get_cmdline_user_args()
	if which.is_empty() or "rules" in which: await rules(B)
	for f in B.FOES:
		if which.is_empty() or f.id in which: await fight(B, f)
	if "pics" in which: await pics(B)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func know(all := true) -> void:
	main.phantom_sunk = all
	main.tide_slain = all
	main.shipback_beaten = all
	main.many_beaten = all
	for n in [main.tidecoil, main.kraken]:
		if is_instance_valid(n): n.queue_free()
	for n in get_tree().get_nodes_in_group("enemies"):
		if n.get_script() == main.bell.ShipbackScript: n.queue_free()

func rules(B) -> void:
	for isl in main.islands:
		if Vector2(isl.pos.x - B.POS.x, isl.pos.z - B.POS.z).length() < isl.r * 1.4 + 12.0: ok("clear water round it", false, isl.name)
	ok("too far off to ring", not B.can_ring())
	sail(B.POS + Vector3(0, 0, 8))
	await hold(0.3)
	ok("alongside you can", B.can_ring() and main.hud.prompt_label.text.contains("bell"), main.hud.prompt_label.text)
	B.ring()
	ok("nobody owes you anything yet", main.state == "dialog" and B.owed().is_empty() and B.called == "")
	await close()
	main.tide_slain = true
	ok("only who you've beaten", B.owed().size() == 1 and B.owed()[0].id == "coil")
	B.ring()
	await get_tree().process_frame
	await close(0)
	ok("the ones you've not met don't come", B.called == "")
	know()
	await get_tree().process_frame
	ok("then all four", B.owed().size() == 4)
	var was := -1
	var rising := true
	for f in B.FOES:
		if int(f.danger) <= was: rising = false
		was = int(f.danger)
	ok("each worse than the last", rising)
	for f in B.FOES: ok("worse than the first time: %s" % f.name, int(f.danger) > int(main.might.GREAT[f.id][2]), "%d, was %d" % [f.danger, main.might.GREAT[f.id][2]])
	B.ring()
	await get_tree().process_frame
	await close(3)
	ok("say who, and they're waiting", B.called == "many" and is_instance_valid(B.foe) and B.foe.global_position.distance_to(main.KrakenScript.LAIR) < 5.0 and main.kraken == B.foe)
	ok("a danger worse, in the right place", main.might.danger_of(B.foe) == 7 and B.where() != null)
	B.ring()
	await get_tree().process_frame
	await close(1)
	await get_tree().process_frame
	ok("and you can ring them off", B.called == "" and not is_instance_valid(main.kraken))
	# Calling her on a night she's out already.
	var haunt: Node3D = B.GhostshipScript.new()
	haunt.main = main
	haunt.position = B.POS + Vector3(-90, 0, 40)
	main.add_child(haunt)
	main.phantom = haunt
	B.call_up(B.FOES[0])
	ok("there's only ever one of her", haunt.leaving and main.phantom == B.foe and not B.foe.leaving)
	B.send_home()
	haunt.queue_free()
	await get_tree().process_frame
	# Over the side, and what it pays.
	var w: Dictionary = B.worth(B.FOES[1])
	B.wins = {"coil": 2}
	ok("pays more each time", B.worth(B.FOES[1]).coin > w.coin and B.level(B.FOES[1]) == int(B.FOES[1].danger) + 2)
	# However good your cannon's got, it's never the same few shots.
	B.wins = {}
	for f in B.FOES:
		var hp: int = {"phantom": B.GhostshipScript, "coil": B.TidecoilScript, "shipback": B.ShipbackScript, "many": B.KrakenScript}[f.id].MAX_HP
		var first := hp / 3.0
		var least := 999.0
		for g in main.might.MAX_GRADE + 1:
			main.might.grades.cannon = g
			least = minf(least, hp * f.tough / 3.0 / main.might.bite("cannon", B.standing(f)))
		ok("%s always takes longer than it did" % f.name, least >= first * 1.24, "%.0f shots, was %.0f" % [least, first])
	main.might.grades.cannon = 0
	B.wins = {"coil": 2}
	B.plated = true
	main.figure = ""
	var rung := 0
	for i in 200:
		main.boat.clear_damage()
		main.player.invuln = 0.0
		main.sea_bite(Vector3.RIGHT)
		if main.boat.holes.is_empty(): rung += 1
	ok("the plates turn about one in four", rung > 28 and rung < 74, "%d of 200" % rung)
	safe()
	B.seen = true
	main.save_game()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://seaward_trials_save.json"))
	B.unpack({})
	ok("a save without it's no trouble", B.wins.is_empty() and not B.plated)
	B.unpack(d.bell)
	ok("it's in the save", B.times("coil") == 2 and B.plated and B.seen)
	B.unpack({"wins": {"nobody": 3, "many": 0}})
	ok("nonsense in the save stays out", B.wins.is_empty())

func beat(B, id: String, secs: float) -> Dictionary:
	## Fight whatever's up the way it has to be fought, and note what happens.
	var saw := {"pair": 0, "arms": 0, "most": 0.0, "plates": 0, "shots": 0, "t": 0.0, "bar": 0.0, "name": ""}
	var t := 0.0
	var gap := 0.0
	var off_before := 0
	while B.called == id and t < secs:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		gap -= 1.0 / 60.0
		safe()
		if main.state == "dialog": await close()
		if main.hud.boss_name != "":
			saw.name = main.hud.boss_name
			saw.bar = maxf(saw.bar, main.hud.boss_frac)
		saw.pair = maxi(saw.pair, [B.foe, B.mate].filter(func(n): return is_instance_valid(n) and not n.dead).size())
		if id == "many" and is_instance_valid(B.foe):
			var K = B.foe
			if K.mode == "up": saw.arms = maxi(saw.arms, K.arms.size())
			else: saw.most = maxf(saw.most, K.arms.size())
			if gap <= 0.0 and K.mode == "arms" and K.timer <= 0.5:
				for a in K.arms:
					if is_instance_valid(a) and not a.dead and a.has_method("hit"):
						if "hurt" in a: a.hurt = 0.0
						a.hit(Vector3.FORWARD, 60)
		if id == "shipback" and is_instance_valid(B.foe) and not B.foe.dead:
			var s = B.foe
			if s.plates_left() > 0 and not s.mode in ["wreck", "rise", "sink"] and gap <= 0.0:
				for p in s.plates:
					if p.can_harpoon():
						p.on_torn()
						saw.plates += 1
						gap = 0.35
						break
				continue
		if gap <= 0.0:
			gap = 0.25
			for n in [B.foe, B.mate]:
				if is_instance_valid(n) and not n.dead:
					if "hurt" in n: n.hurt = 0.0
					if "hits_this_rise" in n: n.hits_this_rise = 0
					main.might.strike(n, Vector3.FORWARD, 6.0, "cannon")
	saw.t = t
	return saw

func snap(what: String) -> void:
	for i in 2: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOTS"), what])

func aim(at: Vector3) -> void:
	var d: Vector3 = at - main.boat.global_position
	main.boat.heading = atan2(-d.x, -d.z)
	main.cam_rig.yaw = main.boat.heading
	main.cam_rig.snap()

func pics(B) -> void:
	know()
	B.wins = {"phantom": 1, "coil": 1, "shipback": 1, "many": 1}
	B.seen = true
	B._light_up()
	main.tod = 0.40
	sail(B.POS + Vector3(3, 0, 11))
	aim(B.POS)
	await hold(0.2)
	B.ring()
	main.hud.dialog_chars = 9999.0
	await hold(0.2)
	main.hud.dialog_chars = 9999.0
	await snap("ring")
	await close()
	if "ringonly" in OS.get_cmdline_user_args():
		main.arena.wins = {"mother": 1}
		main.arena_won = true
		for k in ["cave_cleared", "vault_cleared", "hold_cleared", "flagship_beaten", "gulper_beaten", "sky_cleared"]: main.set(k, true)
		main.arena._letters()
		main.hud.dialog_chars = 9999.0
		await hold(0.3)
		main.hud.dialog_chars = 9999.0
		await snap("letters")
		return
	B.call_up(B.FOES[1])
	var L: Vector3 = main.TidecoilScript.LAIR
	sail(L + Vector3(0, 0, 24))
	await get_tree().physics_frame
	B.half(B.foe)
	await hold(0.2)
	for q in [[B.foe, -9.0], [B.mate, 8.0]]:
		q[0]._engage(true)
		q[0].global_position = L + Vector3(q[1], 0, 2)
		q[0].mode = "surfaced"
		q[0].rise = 1.0
		q[0].timer = 9.0
		q[0].shot_timer = 0.3
	aim(L)
	main.player.invuln = 9.0
	await hold(0.25)
	await snap("coils")
	B.send_home()
	sail(B.POS + Vector3(0, 0, 40))
	B.call_up(B.FOES[0])
	B.foe.rise = 1.0
	B.foe.global_position = B.POS + Vector3(-26, 0, 28)
	aim(B.foe.global_position)
	await hold(0.3)
	await snap("phantom")
	B.send_home()
	B.call_up(B.FOES[2])
	main.hud.map_open = true
	await hold(0.4)
	await snap("chart")

func fight(B, f: Dictionary) -> void:
	know()
	main.might.grades.cannon = 5
	main.might.dress()
	main.has_harpoon = true
	B.wins = {}
	await hold(1.2)     # you're paid once for each great foe, which isn't what this is about
	await close()
	for n in 2:
		var iron0: int = main.might.iron
		var coin0: int = main.glass
		var w: Dictionary = B.worth(f)
		sail(B.POS + Vector3(0, 0, 8))
		await hold(0.1)
		B.call_up(f)
		await get_tree().process_frame
		var full0: int = B.foe.full
		ok("%s, %d: comes up stronger" % [f.name, n + 1], full0 > B.foe.MAX_HP and full0 % 3 == 0 and B.foe.anger == n and main.might.danger_of(B.foe) == B.level(f) and B.level(f) == maxi(int(f.danger), 6) + n, "%d health, danger %d" % [full0, main.might.danger_of(B.foe)])
		if "LAIR" in B.foe: sail(B.foe.LAIR + Vector3(0, 0, 16))
		var saw: Dictionary = await beat(B, f.id, 75.0)
		ok("%s, %d: goes down and pays" % [f.name, n + 1], B.times(f.id) == n + 1 and B.called == "" and main.might.iron == iron0 + int(w.iron) and main.glass >= coin0 + int(w.coin), "%.0f s, %d iron, %d doubloons" % [saw.t, main.might.iron - iron0, main.glass - coin0])
		match f.id:
			"phantom", "coil":
				ok("%s, %d: %s" % [f.name, n + 1, "on its own" if n == 0 else "brings the other one"], saw.pair == n + 1 and saw.name == (f.name if n == 0 else f.pair), saw.name)
			"shipback":
				ok("%s, %d: %s" % [f.name, n + 1, "four plates to pull" if n == 0 else "puts two back on"], saw.plates == (4 if n == 0 else 6), "%d pulled" % saw.plates)
			"many":
				ok("%s, %d: %s" % [f.name, n + 1, "an arm more" if n == 0 else "arms up while its head is"], (saw.most >= 6 and saw.arms <= 1) if n == 0 else saw.arms >= 2, "%d at most, %d with the head" % [saw.most, saw.arms])
		main.hud.set_boss("", 0.0)
		await hold(4.0)
		await close()
	var lit: int = B.lamps.filter(func(m): return m.albedo_color.v > 0.5).size()
	ok("%s: one lamp lit" % f.name, lit == 1, "%d" % lit)
	# Running away.
	B.call_up(f)
	await get_tree().process_frame
	if "LAIR" in B.foe: sail(B.foe.LAIR + Vector3(0, 0, 16))
	await hold(5.0)
	var began: bool = main.hud.boss_name != ""
	safe()
	sail(Vector3(20, 0, -40) if f.id != "phantom" else B.foe.global_position + Vector3(-260, 0, -100))
	await hold(5.5)
	ok("%s: you can always sail off" % f.name, began and main.hud.boss_name == "" and (B.called == "" if f.id == "phantom" else is_instance_valid(B.foe) and B.foe.health == B.foe.full), "%s %s %s" % [began, main.hud.boss_name, B.called])
	B.send_home()
	await get_tree().process_frame
