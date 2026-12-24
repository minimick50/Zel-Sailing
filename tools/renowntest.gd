extends Node
## Plays the Captain's Papers: renown, ranks, knots and what they do, medals, the
## menu pages, a reload and credit for an old save. Arg "pics" saves shots.
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
const SAVE := "user://seaward_trials_save.json"
var main
var ok := 0
var bad := 0
func check(n: String, good: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if good else "FAIL", n, note])
	if good: ok += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s, true).timeout
func pic(n: String):
	if not OS.get_cmdline_user_args().has("pics"): return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "rn_" + n + ".png")
func boot():
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await hold(0.5)
class Post extends Node3D:
	var size := 1.0
	var took := 0
	func hit(_d, dmg): took += dmg
func post(at: Vector3) -> Post:
	var q := Post.new()
	q.add_to_group("hittable")
	main.add_child(q)
	q.global_position = at
	return q
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	await boot()
	var r = main.renown
	var p = main.player
	check("a new voyage starts at the bottom", r.points <= 10 and r.rank() == 0 and r.spare() == 0 and r.medals.is_empty())
	main.enemy_drop(Vector3(0, 2, 0), 1.0)
	r.review()
	check("first foe: renown and a medal", r.points == 2 + 15 + 10 and r.medals == ["toe"], "%d %s" % [r.points, str(r.medals)])
	main.lease.mine = {"Home Isle": "fought", "Breezy Isle": "fought"}
	r.review()
	check("a Lodestone makes you a Deckhand", r.points == 67 and r.rank() == 1 and r.into_rank() == 27 and r.spare() == 1, "%d rank %d" % [r.points, r.rank()])
	check("knots go in order", not r.tie("blade", 1) and r.tie("blade", 0) and r.has("heels") and r.spare() == 0 and not r.tie("sea", 0))
	r.points = 4000
	check("the top rank is the top", r.rank() == 15 and r.spare() == 14)
	for rope in r.ROPES:
		for i in 5: r.tie(rope, i)
	check("every knot can be tied by then", r.tied.size() == 15 and r.spare() == 0, str(r.tied.size()))
	# What they do.
	p.global_position = Vector3(3, 2.2, 3)
	await hold(0.5)
	var q := post(p.global_position + Vector3(0, 0, -3.5))
	p.facing = Vector3(0, 0, -1)
	p.combo_window = 0.0
	r.on_block()
	p._attack()
	check("Long Arm reaches it, Riposte doubles it", q.took == 2, str(q.took))
	p.combo_window = 0.0
	p._attack()
	check("only the once", q.took == 3, str(q.took))
	check("Quick Hands", is_equal_approx(main.weapons.spec("Flintlock").reload, 0.8))
	r.on_roll()
	check("Last Word", r.shot_mult() == 2 and r.shot_mult() == 1)
	main.has_bombs = true
	check("Deep Pockets", main.bomb_cap() == 15)
	main.boat.holes.append(Node3D.new())
	check("Sound Timbers", main.boat.leak_rate() < 0.0062 and main.boat.leak_rate() > 0.004, str(main.boat.leak_rate()))
	main.boat.holes.clear()
	check("Old Salt", main.boat.hands_mult() > 1.05)
	p.health = 3
	r.on_counter()
	r.on_counter()
	check("Second Breath, once", p.health == 4, str(p.health))
	var was: int = main.glass
	main.collect(main.spawn_pickup("glass", 20, Vector3(0, 5, 0)))
	check("Beachcomber", main.glass - was == 25, str(main.glass - was))
	# The menu.
	r.points = 700
	r.tied = ["heels", "arm", "hands", "salt", "timbers"]
	main.set_paused(true, "renown")
	await hold(0.5)
	var f = get_viewport().gui_get_focus_owner()
	check("the pointer lands on a knot you can tie", main.hud.menu.papers.knots.has(f), str(f))
	await pic("renown")
	var had: int = r.tied.size()
	f.pressed.emit()
	check("pressing it ties it", r.tied.size() == had + 1 and r.has("riposte"), str(r.tied))
	main.hud.menu._pick("medals")
	r.medals = ["toe", "counter", "stones", "hat", "racer", "crew", "mercy", "wall"]
	await hold(0.3)
	await pic("medals")
	main.set_paused(false)
	var pts: int = r.points
	main.save_game()
	main.queue_free()
	await hold(0.3)
	await boot()
	check("a reload keeps them", main.renown.tied.size() == had + 1 and main.renown.medals.size() >= 8 and main.renown.points >= pts, "%d %d" % [main.renown.points, pts])
	# A save from before.
	main.save_game()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	d.erase("papers")
	d["visited"] = ["Home Isle", "Breezy Isle"]
	d["castaways_saved"] = 3
	main.queue_free()
	await hold(0.3)
	var fa := FileAccess.open(SAVE, FileAccess.WRITE)
	fa.store_string(JSON.stringify(d))
	fa.close()
	await boot()
	check("an old voyage gets its credit at once", main.renown.points >= 20 + 45 + 15 and main.renown.medals.has("rescue"), "%d %s" % [main.renown.points, str(main.renown.medals)])
	print("RENOWN TEST DONE  %d ok, %d failed" % [ok, bad])
	get_tree().quit()
