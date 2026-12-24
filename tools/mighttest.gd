extends Node
## Dev-only: strength and danger. Checks that gear decides fights, that the ladder of
## bosses climbs, what the smith charges, and what opens the storm.
const BossScript = preload("res://scripts/boss.gd")
const QueenScript = preload("res://scripts/queen.gd")
var main
var bad := 0
var good := 0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1

func kit(g: int) -> void:
	main.sword_level = 0
	for k in main.might.TRACKS: main.might.grades[k] = g
	main.might.dress()

func swings(foe: Node3D, cap := 4000) -> int:
	## Swings of the plain three-hit combo until it drops, with nothing else going on.
	var n := 0
	while is_instance_valid(foe) and not foe.dead and n < cap:
		for k in ["hurt", "hurt_timer", "dazed"]:
			if k in foe: foe.set(k, 0.0)
		n += 1
		main.might.strike(foe, Vector3.FORWARD, 2.0 if n % 3 == 0 else 1.0, "spin" if n % 3 == 0 else "cut")
		var g: Node = foe.get_node_or_null("Guard")
		if g: g._process(0.36)
	return n

func toad(danger: int, size := 1.0) -> Node3D:
	var e: Node3D = main.spawn_enemy(Vector3(0, 3, -9), Vector3(0, 0, -9), 6.0, Color(0.4, 0.6, 0.3), size)
	e.set_meta("danger", danger)
	e.set_meta("looked", true)
	await get_tree().process_frame
	await get_tree().process_frame
	return e

func boss(what: String) -> Node3D:
	var b: Node3D = BossScript.new() if what == "king" else QueenScript.new()
	b.main = main
	b.player = main.player
	b.home = main.STORM_CENTER if what == "king" else Vector3(700, 300, 656)
	b.home_radius = 8.0
	b.size = 3.2 if what == "king" else 2.6
	b.color = Color(0.4, 0.4, 0.5)
	b.position = b.home + Vector3(0, 5, 0)
	b.set_meta("danger", 6 if what == "king" else 2)
	main.add_child(b)
	await get_tree().process_frame
	b.set_physics_process(false)
	return b

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await get_tree().create_timer(0.3).timeout
	var m = main.might
	main.player.set_physics_process(false)
	# Ordinary foes.
	kit(0)
	var t1: int = swings(await toad(1))
	var t5: int = swings(await toad(5))
	kit(4)
	var t5b: int = swings(await toad(5))
	var t1b: int = swings(await toad(1))
	print("      swings for a toad: danger 1 with starter gear %d, danger 5 with starter gear %d, danger 5 with matching gear %d, danger 1 with that gear %d" % [t1, t5, t5b, t1b])
	ok("a matched toad is quick work, early or late", t1 <= 3 and t5b <= 5)
	ok("the same toad is hard work four grades up", t5 >= t1 * 3)
	ok("and a pushover once you've outgrown it", t1b == 1)
	# The first boss and the last.
	kit(1)
	var q1: int = swings(await boss("queen"))
	kit(5)
	var k5: int = swings(await boss("king"))
	kit(1)
	var k1: int = swings(await boss("king"))
	kit(0)
	var k0: int = swings(await boss("king"))
	print("      plain swings: Bogtoad Mother with matching gear %d, Squall King with matching gear %d, with the gear you beat her with %d, with starter gear %d" % [q1, k5, k1, k0])
	ok("the last boss is a much longer fight than the first", k5 >= q1 * 3)
	ok("and out of reach in the gear that did for her", k1 >= k5 * 3 and k1 >= q1 * 10)
	# Every boss at a fair match, by its health against its danger.
	var ladder := [["The Bogtoad Mother", 2, QueenScript.MAX_HP], ["The Ironshell", 3, load("res://scripts/ironshell.gd").MAX_HP], ["The Barnacle King", 3, load("res://scripts/hold.gd").BOSS_HP], ["Captain Redmane", 4, load("res://scripts/captain.gd").MAX_HP], ["The Thunderhawk", 4, load("res://scripts/thunderhawk.gd").MAX_HP],
		["The Rime Jarl", 5, load("res://scripts/jarl.gd").MAX_HP], ["The Foreman", 5, load("res://scripts/foreman.gd").MAX_HP], ["The Squall King", 6, BossScript.MAX_HP]]
	var climbs := true
	for i in range(1, ladder.size()): climbs = climbs and ladder[i][2] * m.EDGE[ladder[i][1] - 1] > ladder[i - 1][2] * m.EDGE[ladder[i - 1][1] - 1]
	ok("each step up the ladder is a tougher foe", climbs, str(ladder.map(func(l): return int(l[2] * m.EDGE[l[1] - 1]))))
	# What hits you.
	kit(0)
	main.player.health = 6; main.player.max_health = 6
	main.player.global_position = main.STORM_CENTER + Vector3(0, 3, 0)
	main.open_storm()
	await get_tree().process_frame
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(main.STORM_CENTER) < 40.0: e.queue_free()
	await get_tree().process_frame
	m.carry = 0.0
	var h6: int = m.soak(2)
	kit(5)
	m.carry = 0.0
	main.player.max_health = 20
	var h6b: int = m.soak(2)
	print("      a two-point blow at danger 6 costs %d in a sailor's coat, %d in a storm-iron one" % [h6, h6b])
	ok("a poor coat costs you dearly up there", h6 >= 4 and h6b <= 3)
	ok("but nothing kills you outright from full health", h6 < 6)
	main.player.global_position = Vector3(0, 3, 4)
	# The fights above really did beat people. Put the world back before counting great foes.
	for f in ["boss_defeated", "cave_cleared", "vault_cleared", "hold_cleared", "sky_cleared", "jarl_beaten", "forge_beaten"]: main.set(f, false)
	ok("nobody's been beaten yet", m.beaten() == 0, str(m.beaten()))
	# The smith.
	kit(0)
	m.iron = 0; main.glass = 1000
	ok("no iron, no work", not m.forge("blade") and m.grade("blade") == 0)
	m.iron = 50
	ok("iron and coin buy a grade", m.forge("blade") and m.grade("blade") == 1 and m.iron == 48 and main.glass == 960)
	ok("and the second", m.forge("blade") == false or m.PROOF[1] == 0, "needs %d great foes" % m.PROOF[1])
	main.cave_cleared = true
	ok("a great foe beaten lets her do better", m.forge("blade") and m.grade("blade") == 2)
	ok("the third wants more proof", not m.forge("blade"))
	main.sword_level = 1
	ok("Marlo's blade is worth a grade", m.grade("blade") == 3)
	main.sword_level = 0
	# The storm.
	main.cave_cleared = false
	main.pearls = 3
	ok("three stones alone don't open the storm", not m.storm_open())
	for f in ["cave_cleared", "vault_cleared", "hold_cleared", "sky_cleared"]: main.set(f, true)
	ok("nor do four great foes", not m.storm_open(), str(m.toward_storm()))
	main.jarl_beaten = true
	ok("five do", m.storm_open())
	main.pearls = 2
	ok("but not without the stones", not m.storm_open())
	# Old saves and new ones.
	m.iron = 7; m.grades.coat = 3
	var d: Dictionary = JSON.parse_string(JSON.stringify(m.pack()))
	m.unpack({})
	ok("a save from before all this starts clean", m.iron == 0 and m.grades.coat == 0)
	m.unpack(d)
	ok("and a new one comes back as it was", m.iron == 7 and m.grades.coat == 3)
	m.paid = []
	m.tick = 0.0
	await get_tree().create_timer(0.7).timeout
	ok("great foes already beaten are paid for", m.iron > 7 and m.paid.size() == 5, "%d iron" % m.iron)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
