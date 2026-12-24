extends Node
## Dev-only: pictures of the smith, the hunt board, the gear page, named beasts and Marlo's ring.
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
var main
func hold(s: float): await get_tree().create_timer(s).timeout
func pic(n: String):
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "nv_" + n + ".png")
	print("[pic] ", n)
func full():
	main.hud.dialog_chars = 9999.0
func to_options():
	var g := 0
	while main.state == "dialog" and main.hud.dialog_page < main.hud.dialog_pages.size() - 1 and g < 40:
		main.hud.dialog_chars = 9999.0
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
	full()
func shut():
	var g := 0
	while main.state == "dialog" and g < 80:
		main.hud.dialog_chars = 9999.0
		if not main.hud.dialog_options.is_empty(): main.hud.dialog_choice = main.hud.dialog_options.size() - 1
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
func look(at: Vector3, back: Vector3):
	main.player.global_position = at + back
	main.player.velocity = Vector3.ZERO
	main.cam_rig.yaw = atan2(back.x, back.z)
	main.cam_rig.snap()
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.5)
	var which := OS.get_cmdline_user_args()
	main.might.lessons = ["clinker", "iron", "guard"]
	if "ui" in which:
		main.might.iron = 12
		main.glass = 430
		main.might.grades = {"blade": 2, "coat": 1, "powder": 1, "cannon": 0}
		main.might.dress()
		main.cave_cleared = true
		look(main.smithy.POS + Vector3(-1, 2.0, 1), Vector3(3.0, 0, 3.4))
		await hold(0.6)
		main.smithy.talk()
		await to_options()
		await pic("smith")
		await shut()
		main.hunts.done = ["wartface"]
		main.hunts.read_board()
		await to_options()
		main.hud.dialog_choice = 2
		await pic("board")
		await shut()
		main.set_paused(true)
		main.hud.menu.show_page("gear")
		await hold(0.4)
		await pic("gear")
		main.renown.medals = ["toe", "counter", "stones", "shift", "papers", "smith"]
		main.hud.menu.show_page("medals")
		main.hud.menu.papers.turn()
		await pic("medals")
		main.set_paused(false)
	if "beasts" in which:
		for k in main.might.TRACKS: main.might.grades[k] = 3
		main.might.dress()
		main.boss_defeated = true
		for id in which.slice(1):
			var h: Dictionary = main.hunts.info(id)
			main.hunts.take(id)
			look(main.hunts.where(h), Vector3(0, 0, 6.5))
			main.player.invuln = 60.0
			var t := 0.0
			while main.hunts.beast == null and t < 8.0:
				await get_tree().process_frame
				t += 0.1
			await hold(1.4)
			if is_instance_valid(main.hunts.beast):
				look(main.hunts.beast.global_position, Vector3(1.0, 0.2, 5.0))
			await hold(0.5)
			await pic("h_" + id)
	if "ring" in which:
		for k in main.might.TRACKS: main.might.grades[k] = 5
		main.might.dress()
		main.arena_won = true
		for f in ["cave_cleared", "boss_defeated", "forge_beaten", "jarl_beaten"]: main.set(f, true)
		for i in [4, 5]:
			main.arena.call_out(main.arena.GRUDGES[i])
			main.player.invuln = 60.0
			await hold(3.6)
			if i == 5: main.arena.rival._call_ring()
			await hold(0.5)
			await pic("ring%d" % i)
			main.player.global_position = Vector3(0, 3, 4)
			await hold(0.4)
	if "stair" in which:
		for k in main.might.TRACKS: main.might.grades[k] = 4
		main.might.dress()
		for n in [5, 15]:
			main.stair.inside = true
			main.in_cave = true
			main.stair.floor_n = n - 1
			main.stair._next()
			main.player.invuln = 60.0
			await hold(3.4)
			if is_instance_valid(main.stair.keeper): look(main.stair.keeper.global_position, Vector3(1.0, 0.2, 5.0))
			await hold(0.4)
			await pic("stair%d" % n)
	if "mother" in which:
		var d = main.dungeon
		main.in_cave = true
		main.player.invuln = 90.0
		main.player.global_position = d.to_global(Vector3(0, 0.3, -36.5))
		await hold(3.2)
		var q = d.queen
		var from: Vector3 = d.to_global(Vector3(2.0, 0.3, -40.5))
		var set_up := func():
			q.global_position = d.to_global(Vector3(0, 0.1, -46.5))
			q.velocity = Vector3.ZERO
			look(q.global_position, from - q.global_position)
			main.cam_rig.yaw = 0.9
			main.cam_rig.snap()
		set_up.call()
		q.last = "leap"
		q._begin("lash")
		q.mt = 0.7
		while q.mt < 1.0: await get_tree().process_frame
		q.set_physics_process(false)
		q.tongue.scale.z = 2.6
		q.tongue.get_node("tip").scale.z = 1.0 / 2.6
		q.tongue.visible = true
		await pic("mother_lash")
		q.set_physics_process(true)
		q._begin("hop")
		set_up.call()
		q._lay()
		await hold(2.4)
		await pic("mother_eggs")
	if "iron" in which:
		var v = main.vault
		main.in_cave = true
		main.player.invuln = 90.0
		main.player.global_position = v.to_global(Vector3(0, 0.3, -66))
		await hold(3.0)
		var b = v.boss
		b.mode = "spin"
		b.timer = 9.0
		b.spin = 20.0
		b.half = true
		b.global_position = v.to_global(Vector3(-1, 0.2, -74))
		look(v.to_global(Vector3(0, 0.3, -73)), Vector3(1.5, 0, 6.5))
		b._bring_down()
		await hold(0.7)
		await pic("iron_spin")
	if "cook" in which:
		main.galley.larder = {"claw": 2, "sardine": 3, "egg": 2, "toadleg": 1}
		main.galley.bag = ["bun", "pie"]
		main.galley.eaten = "chowder"
		main.galley.left = 240.0
		main.has_boomerang = true
		main.tonics = 1
		main.crew.refresh()
		look(Vector3(1.4, 2.0, 9.4), Vector3(1.6, 0, 2.6))
		await hold(0.8)
		await pic("pot_home")
		main.galley.look()
		await to_options()
		main.hud.dialog_choice = 2
		await pic("pot_menu")
		await shut()
		look(main.smithy.POS + Vector3(-3.4, 2.0, 7.4), Vector3(4.6, 0, 3.6))
		await hold(0.6)
		await pic("pot_clinker")
		main.set_paused(true)
		main.hud.menu.show_page("settings")
		await hold(0.4)
		await pic("settings")
		main.renown.medals = ["toe", "counter", "stones", "shift", "papers", "smith"]
		main.hud.menu.show_page("medals")
		await pic("medals")
		main.set_paused(false)
	if "strays" in which:
		var cam := Camera3D.new()
		cam.fov = 45.0
		add_child(cam)
		for q in which.slice(1):
			var bits := q.split(":")
			var e: Node3D = null
			for f in get_tree().get_nodes_in_group("enemies"):
				if main.might._kind(f) == bits[0] and main.might._kind(f) != "" and e == null:
					for isl in main.islands:
						if isl.name.begins_with(bits[1]) and Vector2(f.home.x - isl.pos.x, f.home.z - isl.pos.z).length() < isl.r + 3.0: e = f
			main.player.global_position = e.home + Vector3(0, 0.6, 4.5)
			main.player.invuln = 60.0
			main.hud.visible = false
			for f in get_tree().get_nodes_in_group("enemies"):
				if f != e and f.global_position.distance_to(e.home) < 12.0: f.queue_free()
			await hold(1.2)
			var wait_: String = {"burrowmaw": "up", "spinejack": "bristle", "hushlight": "gather", "powdermonkey": "wind"}[bits[0]]
			var t := 0.0
			while e.mode != wait_ and t < 16.0:
				await get_tree().process_frame
				t += 0.05
			await hold(0.35 if bits[0] != "burrowmaw" else 0.8)
			var mid: Vector3 = e.global_position + Vector3.UP * 0.9
			var back: Vector3 = (main.player.global_position - e.global_position) * Vector3(1, 0, 1)
			back = back.normalized().rotated(Vector3.UP, 0.8) * 5.0
			cam.look_at_from_position(mid + back + Vector3.UP * 1.3, mid, Vector3.UP)
			cam.make_current()
			await pic("s_%s_%s" % [bits[0], bits[1].substr(0, 4)])
	if "kraken" in which:
		var k = main.kraken
		main.might.grades.cannon = 5
		main._board_boat()
		main.boat.global_position = k.LAIR + Vector3(0, 0, 36)
		main.boat.heading = 0.0
		main.boat.anchored = false
		main.cam_rig.yaw = 0.0
		main.cam_rig.snap()
		main.player.invuln = 999.0
		await hold(3.6)
		for i in k.arms.size():
			var a = k.arms[i]
			a.timer = 50.0
			var ang: float = -0.9 + 0.45 * i
			a.global_position = main.boat.global_position + Vector3(sin(ang), 0, -cos(ang)) * (12.0 + 2.0 * (i % 2))
			a.facing = atan2(-(main.boat.global_position - a.global_position).x, -(main.boat.global_position - a.global_position).z)
		var w = k.arms[1]
		w._wind_up(main.boat)
		await hold(0.9)
		await pic("kr_arms")
		w.timer = 0.0
		for q in k.arms: q.set_physics_process(false)
		w._unmark()
		w.global_position = main.boat.global_position + Vector3(9.0, 0, -7.0)
		w.facing = atan2(-(main.boat.global_position - w.global_position).x, -(main.boat.global_position - w.global_position).z)
		w.lean = 1.0
		w.rise = 1.0
		w.wait = 0.0
		w._show()
		await pic("kr_slap")
		k._clear_arms()
		k.timer = 0.0
		await get_tree().physics_frame
		k._come_up()
		k.global_position = main.boat.global_position + Vector3(1.5, 0, -17)
		while k.mode != "up": await get_tree().process_frame
		await hold(0.8)
		main.boat.global_position = k.global_position + Vector3(-1.5, 0, 15)
		main.cam_rig.snap()
		await get_tree().process_frame
		await pic("kr_head")
	if "errands" in which:
		main.favours.met = {"Captain Brine": 1, "Pell the Trader": 1}
		look(Vector3(9.6, 2.0, -2.2), Vector3(-1.0, 0, 4.2))
		await hold(1.2)
		await pic("nod")
		main.favours.done = ["wren_eggs", "pell_claws"]
		for id in ["brine_sardines", "wren_crabs", "clinker_broth", "zuzu_monkeys"]: main.favours.take(id)
		main.favours.active.zuzu_monkeys = 3
		main.hunts.active = "scold"
		main.galley.larder = {"sardine": 3, "claw": 2, "bone": 1}
		main.galley.bag = ["sardines", "pie"]
		main.set_paused(true)
		main.hud.menu.show_page("errands")
		await hold(0.4)
		await pic("errands")
		for v in ["cave_cleared", "vault_cleared", "hold_cleared", "has_grapple", "has_boomerang", "tide_slain", "forge_beaten", "many_beaten", "jarl_beaten", "gulper_beaten", "fort_freed", "arena_won", "boss_defeated"]: main.set(v, true)
		main.arena.wins = {"mother": 1}
		main.galley.cooked = ["pie"]
		main.hunts.total = 3
		main.stair.best = 6
		main.hud.menu.show_page("log")
		await hold(0.3)
		await pic("log")
		main.set_paused(false)
	if "lens" in which:
		var L = main.lenswick
		var cam := Camera3D.new()
		cam.fov = 60.0
		add_child(cam)
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.global_position.distance_to(L.POS) < 30.0: e.queue_free()
		main.hud.visible = false
		var sol := [3, 3, 1, 1]
		for i in 4:
			while L.turns[i] != sol[i]: L.turn(i)
		main.player.global_position = L.POS + Vector3(-7.0, 2.2, 3.4)
		main.player.facing = Vector3(-1, 0, -1).normalized()
		await hold(1.8)
		cam.look_at_from_position(L.POS + Vector3(-11, 7.5, 12), L.POS + Vector3(0, 1.6, -3), Vector3.UP)
		cam.make_current()
		await pic("lens_puzzle")
		main.weapons.give("Burning Glass")
		main.player.global_position = L.POS + Vector3(2, 2.2, 7)
		main.cam_rig.cam.make_current()
		main.cam_rig.yaw = 0.5
		var t: Node3D = main.spawn_enemy(L.POS + Vector3(-2.2, 2.6, -1.5), L.POS + Vector3(-2, 1.85, -1.5), 3.0, Color(0.9, 0.4, 0.3), 1.5)
		await hold(0.4)
		t.set_physics_process(false)
		t.health = 200
		main.hud.visible = true
		Input.action_press("aim")
		await hold(0.8)
		Input.action_press("attack")
		await hold(0.5)
		main.weapons.ray.heat = 0.45
		await pic("lens_gun")
		cam.look_at_from_position(main.player.global_position + Vector3(1.7, 1.5, -1.4), main.player.global_position + Vector3(-0.2, 1.15, -0.3), Vector3.UP)
		cam.make_current()
		main.weapons.ray.heat = 0.2
		await pic("lens_hand")
	if "medals" in which:
		main.set_paused(true)
		main.hud.menu.show_page("medals")
		await hold(0.4)
		await pic("medals_1")
		main.hud.papers.sheet = 1
		main.hud.papers.queue_redraw()
		await hold(0.3)
		await pic("medals_2")
		main.set_paused(false)
	if "asks" in which:
		for id in ["brine_race", "zuzu_fuse", "fitch_plot", "morel_lens", "tess_needle", "wren_fine", "pell_pike"]: main.favours.take(id)
		main.galley.larder = {"fine": 3, "egg": 2}
		main.set_paused(true)
		main.hud.menu.show_page("errands")
		await hold(0.4)
		await pic("asks")
		main.set_paused(false)
	if "raiders" in which:
		main._board_boat()
		main.boat.global_position = Vector3(-150, 0, 240)
		main.boat.heading = 0.0
		main.boat.anchored = true
		var cam := Camera3D.new()
		cam.fov = 52.0
		add_child(cam)
		main.hud.visible = false
		await hold(0.8)
		for q in [["fire", 1.0], ["mortar", 1.0], ["mines", 4.6]]:
			main.boat.clear_damage()
			var s = main.RaiderScript.new()
			s.kind = q[0]
			s.main = main
			s.position = main.boat.global_position + Vector3(12 if q[0] == "mines" else 34, 0, -30)
			s.heading = 0.6
			s.fire_timer = 0.4
			main.add_child(s)
			await hold(q[1])
			var f: Vector3 = Vector3(-sin(s.heading), 0, -cos(s.heading))
			cam.look_at_from_position(s.global_position + (f.rotated(Vector3.UP, 0.9) if q[0] != "mines" else -f.rotated(Vector3.UP, 0.5)) * (12.0 if q[0] != "mines" else 15.0) + Vector3.UP * 5.0, s.global_position + Vector3.UP * 2.2, Vector3.UP)
			cam.make_current()
			await hold(0.12)
			await pic("raider_" + q[0])
			if q[0] == "mortar":
				cam.look_at_from_position(main.boat.global_position + Vector3(-13, 11, 16), main.boat.global_position + Vector3(1, 0, -2), Vector3.UP)
				await hold(0.5)
				await pic("raider_shells")
			s.queue_free()
			await hold(0.3)
		main.hud.visible = true
	if "lodger" in which:
		var L = main.lodger
		var cam := Camera3D.new()
		cam.fov = 58.0
		cam.far = 1200.0
		add_child(cam)
		main.hud.visible = false
		main.player.global_position = L.at(Vector3(-1.4, 2.4, -5.0))
		L.peek = 1.0
		await hold(1.6)
		L.peek = 1.0
		cam.look_at_from_position(L.at(Vector3(-13, 7.5, -21)), L.at(Vector3(0.3, 3.0, -1)), Vector3.UP)
		cam.make_current()
		await hold(1.2)
		await pic("lodger_front")
		cam.look_at_from_position(L.at(Vector3(19, 9, 12)), L.at(Vector3(0.5, 3.6, 0)), Vector3.UP)
		await pic("lodger_side")
		cam.look_at_from_position(L.at(Vector3(-4.0, 4.2, -7.0)), L.at(Vector3(0.6, 4.0, 0.5)), Vector3.UP)
		await pic("lodger_keeper")
		cam.look_at_from_position(L.at(Vector3(-5.0, 10.6, 6.6)), L.at(Vector3(1.3, 8.2, 1.5)), Vector3.UP)
		await pic("lodger_top")
		main.player.invuln = 999.0
		L.begin()
		L.wave = 2
		L.wait = 0.0
		await hold(0.5)
		L.stomp_t = 0.0
		for i in 60:
			await get_tree().process_frame
			if not L.stomp.is_empty(): break
			L.stomp_t = 0.0
		cam.look_at_from_position(L.at(Vector3(-9.0, 6.5, -11.0)), L.at(Vector3(0, 2.6, 0)), Vector3.UP)
		await hold(0.55)
		await pic("lodger_stomp")
		L._call_off()
		main.has_pane = true
		main.player.set_shield("pane")
		main.player.global_position = Vector3(6, 2.6, 5)
		main.player.facing = Vector3(-0.3, 0, 1)
		await hold(0.6)
		Input.action_press("shield")
		await hold(0.5)
		cam.look_at_from_position(main.player.global_position + main.player.facing * 2.3 + Vector3(0.7, 1.3, 0), main.player.global_position + Vector3(0, 0.95, 0), Vector3.UP)
		await pic("lodger_pane")
		Input.action_release("shield")
		main.hud.visible = true
	if "king" in which:
		var A = main.arena
		var c: Vector3 = A.CENTER
		var p = main.player
		main.hud.visible = false
		p.global_position = c + Vector3(0, 3.0, 4.5)
		await hold(0.6)
		p.facing = Vector3(0, 0, -1)
		var g := Vector3(c.x, p.global_position.y, c.z)
		var b = load("res://scripts/barnacle.gd").new()
		b.main = main
		b.home = g
		b.home_radius = 8.5
		b.position = g + Vector3(0, 0.1, -2.5)
		main.add_child(b)
		await hold(0.2)
		var cam := Camera3D.new()
		cam.fov = 60.0
		add_child(cam)
		cam.look_at_from_position(g + Vector3(8.0, 4.0, 7.5), g + Vector3(-0.5, 0.8, -1.2), Vector3.UP)
		cam.make_current()
		p.invuln = 9.0
		b.begin("pound_wind")
		await hold(0.6)
		await pic("king_up")
		while b.mode == "pound_wind": await get_tree().process_frame
		await hold(0.28)
		await pic("king_ring")
		await hold(1.0)
		b.plates = 0
		for n in b.plate_nodes: n.visible = false
		b.passes = 1
		b.begin("side_wind")
		await hold(0.4)
		await pic("king_side")
		b.queue_free()
		main.hud.visible = true
	if "photo" in which:
		process_mode = Node.PROCESS_MODE_ALWAYS
		main.process_mode = Node.PROCESS_MODE_PAUSABLE
		var P = main.photo
		main.player.global_position = Vector3(6, 2.6, 5)
		await hold(1.0)
		P.open()
		P.cam.global_position = main.player.global_position + Vector3(-1.6, 0.9, 3.4)
		P.yaw = -0.42
		P.pitch = -0.02
		P._look_here()
		P._next_pose()
		await hold(0.3)
		await pic("photo_words")
		P.quiet = true
		P.note_t = 0.0
		for i in 6:
			P._next_filter()
			P.note_t = 0.0
			await hold(0.2)
			await pic("photo_f%d" % (i + 1))
		P._next_filter()
		for i in 5:
			P.note_t = 0.0
			await hold(0.15)
			P.note_t = 0.0
			await pic("photo_pose%d" % i)
			P._next_pose()
		P._set_hour(0.77)
		P.note_t = 0.0
		await hold(0.2)
		await pic("photo_dusk")
		P.close()
	if "coats" in which:
		var P = main.photo
		process_mode = Node.PROCESS_MODE_ALWAYS
		main.process_mode = Node.PROCESS_MODE_PAUSABLE
		main.player.global_position = Vector3(6, 2.6, 5)
		await hold(1.0)
		P.open()
		P.cam.global_position = main.player.global_position + Vector3(-0.9, 1.0, 2.5)
		P.yaw = -0.35
		P.pitch = -0.05
		P._look_here()
		P.quiet = true
		for c in main.Wardrobe.COATS:
			main.outfit = c.id
			main.player.set_coat(0)
			P.note_t = 0.0
			await hold(0.12)
			await pic("coat_" + (c.id if c.id != "" else "own"))
		P.close()
	if "race" in which:
		var R = main.regatta
		main.tod = 0.4
		main._board_boat()
		main.boat.global_position = R.POS + Vector3(-9, 0, 8)
		main.boat.heading = -0.5
		main.cam_rig.yaw = -0.7
		main.cam_rig.snap()
		await hold(1.0)
		await pic("race_barge")
		R.hail()
		main.hud.dialog_chars = 9999.0
		await hold(0.2)
		main.hud.dialog_input(true, 0)
		main.hud.dialog_chars = 9999.0
		await hold(0.4)
		await pic("race_list")
		while main.state == "dialog":
			main.hud.dialog_choice = main.hud.dialog_options.size() - 1
			main.hud.dialog_chars = 9999.0
			main.hud.dialog_input(true, 0)
			await get_tree().process_frame
		R.start(R.COURSES[0])
		await hold(1.6)
		await pic("race_line")
		main.boat.set_sail_level(2)
		while R.state == "line": await get_tree().process_frame
		main.boat.set_sail_level(2)
		await hold(3.2)
		await pic("race_off")
		var g0: Node3D = R.gusts[0].node
		R.passed = 2
		R._light()
		main.boat.global_position = g0.global_position + g0.global_basis.z * 20.0 - g0.global_basis.x * 5.0
		main.boat.speed = 13.0
		main.boat.heading = g0.rotation.y
		main.cam_rig.yaw = main.boat.heading
		for r in R.racers: r.global_position += Vector3(0, 0, 400)
		main.cam_rig.snap()
		await hold(0.12)
		await pic("race_paw")
		main.boat.global_position = R.gates[1].lerp(R.gates[0], 0.75)
		main.boat.speed = 13.0
		main.boat.heading = atan2(-(R.gates[1] - R.gates[0]).x, -(R.gates[1] - R.gates[0]).z)
		main.cam_rig.yaw = main.boat.heading
		R.passed = 1
		R._light()
		for k in 3:
			R.racers[k].passed = 1
			R.racers[k].global_position = main.boat.global_position + main.boat.forward() * (6.0 + 5.0 * k) + main.boat.forward().cross(Vector3.UP) * [-6.0, 5.0, -1.0][k]
			R.racers[k].heading = main.boat.heading
		main.cam_rig.snap()
		await hold(0.5)
		await pic("race_gust")
		R.passed = R.last_gate()
		R._your_gate(main.boat)
		main.boat.global_position = R.next_gate()
		R._your_gate(main.boat)
		await hold(1.0)
		await pic("race_won")
	if "duel" in which:
		var cam := Camera3D.new()
		cam.fov = 58.0
		add_child(cam)
		for k in main.might.TRACKS: main.might.grades[k] = 3
		var h = main.sky.hawk
		var top: Vector3 = main.sky.ISLES[2].c
		var p = main.player
		p.invuln = 999.0
		p.global_position = top + Vector3(1.5, 0.6, 4)
		await hold(0.6)
		cam.look_at_from_position(top + Vector3(3, 6.0, 17), top + Vector3(0, 1.4, 0), Vector3.UP)
		cam.make_current()
		h.global_position = top + Vector3(-9, 6, 1)
		main.hud.visible = false
		h.begin("line")
		await hold(0.45)
		await pic("hawk_line")
		await hold(0.7)
		await pic("hawk_rake")
		h._clear_path()
		h.again = 0
		h.furious = true
		h.global_position = top + Vector3(0, 7, -9)
		h.begin("call")
		await hold(1.55)
		await pic("hawk_call")
		h.to_call = 0
		h.global_position = top + Vector3(0, 6, -9)
		h.begin("gale")
		await hold(1.6)
		await pic("hawk_gale")
		var A = main.arena
		var c: Vector3 = A.CENTER
		p.global_position = c + Vector3(0, 3.0, 2.6)
		p.facing = Vector3(0, 0, -1)
		await hold(0.6)
		var g := Vector3(c.x, p.global_position.y, c.z)
		var r = A.CaptainScript.new()
		r.main = main
		r.ship = A
		r.area_center = g
		r.area_half = Vector2(6.8, 6.8)
		r.position = g + Vector3(0, 0.1, -3.4)
		main.add_child(r)
		await hold(0.3)
		cam.look_at_from_position(g + Vector3(-2.6, 1.9, -0.8), g + Vector3(0, 1.2, -2.8), Vector3.UP)
		r.begin("draw", 1.6)
		await hold(0.6)
		await pic("red_pistol")
		cam.look_at_from_position(g + Vector3(4.6, 2.4, 1.4), g + Vector3(0, 1.1, -1.2), Vector3.UP)
		await hold(1.0)
		r.global_position = g + Vector3(0, 0.1, -0.4)
		r.begin("whirl_wind", 0.62)
		await hold(0.4)
		await pic("red_whirl_wind")
		await hold(0.3)
		await pic("red_whirl")
		r.global_position = g + Vector3(0, 0.1, -3.4)
		p.global_position = g + Vector3(0, 0.1, 2.6)
		r._lob()
		await hold(0.75)
		await pic("red_bombs")
		r.queue_free()
	if "plot" in which:
		var H = main.homestead
		var cam := Camera3D.new()
		cam.fov = 58.0
		add_child(cam)
		main.hud.visible = false
		main.player.global_position = H.POS + Vector3(1.4, 2.3, 7.4)
		await hold(0.8)
		cam.look_at_from_position(H.POS + Vector3(-4, 9, 24), H.POS + Vector3(0, 1, -1), Vector3.UP)
		cam.make_current()
		await pic("plot_bare")
		H.owned = true
		H._dress()
		await pic("plot_stakes")
		for k in main.might.GREAT:
			if k != "crake": main.set(main.might.GREAT[k][0], true)
		main.tide.beaten = true
		main.glass = 9000
		main.might.iron = 40
		for p in H.PLANS:
			main.planks = 25
			H.raise_(p.id)
		await hold(1.6)
		main.hud.visible = false
		await pic("plot_all")
		main.player.visible = false
		for q in [["plot_wall", H.sites["wall"].node, Vector3(1.2, 2.6, 6.4), 1.7], ["plot_store", H.sites["store"].node, Vector3(3, 3.4, 8.5), 1.4], ["plot_bench", H.sites["bench"].node, Vector3(1.2, 2.6, 4.6), 0.5], ["plot_smoke", H.sites["smoke"].node, Vector3(2.5, 3.0, 7.0), 1.3], ["plot_garden", H.sites["garden"].node, Vector3(1.0, 3.2, 5.6), 0.3], ["plot_vane", H.sites["vane"].node, Vector3(3.0, 4.4, 4.4), 3.0], ["plot_cottage", H.sites["cottage"].node, Vector3(2.5, 3.2, 9.0), 1.6], ["plot_jetty", H.sites["jetty"].node, Vector3(4, 4.0, 9.0), -0.6]]:
			var n: Node3D = q[1]
			cam.look_at_from_position(n.global_transform * (q[2] as Vector3), n.global_position + Vector3.UP * float(q[3]), Vector3.UP)
			await hold(0.15)
			await pic(q[0])
		main.player.visible = true
	if "pages" in which:
		var at: Vector3 = main.daybook.spots[3]
		look(at, Vector3(1.4, 0.2, 2.8))
		await hold(0.6)
		await pic("page_found")
		main.pages = [0, 1, 2, 3, 5, 6, 8, 9, 10, 11]
		main.set_paused(true)
		main.hud.menu.show_page("daybook")
		await hold(0.4)
		await pic("daybook")
		main.set_paused(false)
		var f: Vector3 = main.fishing.places["Lanternmire"]
		look(f, Vector3(2.4, 0.4, 2.6))
		await hold(0.6)
		await pic("fishing_spot")
		var L = main.lenswick
		look(L.POS + Vector3(3.0, 2.0, -2.4), Vector3(-2.6, 0, 1.6))
		await hold(0.6)
		await pic("lens_tower")
	if "chart" in which:
		main.visited = ["Home Isle", "Clinker's Rock", "Stone Isle", "Breezy Isle"]
		main.hunts.active = "pinch"
		main.regatta.seen = true
		main.visited.append("The Plot")
		main.homestead.built = ["cottage"]
		main.hud.map_open = true
		await hold(1.0)
		await pic("chart")
	get_tree().quit()
