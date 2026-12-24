extends Node
## Dev-only. finaleview models a,b,c   sculpts from three sides
##           finaleview maw|storm|sky|guns [day|dusk|night]   the set pieces in place
const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Dress = preload("res://scripts/dress.gd")
const OUT := "/tmp/claude-0/s/611976034616/scratchpad/wt/_out/finale/"
var main
var cam: Camera3D
var tag := ""


func _ready():
	var args := OS.get_cmdline_user_args()
	if args[0] == "models":
		await _models(args[1].split(","))
		get_tree().quit()
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.hud.visible = false
	var when: String = args[1] if args.size() > 1 else "day"
	main.tod = {"day": 0.42, "dusk": 0.74, "night": 0.95}[when]
	tag = when + "_"
	cam = Camera3D.new()
	cam.far = 1500
	cam.fov = 60
	main.add_child(cam)
	cam.make_current()
	main.cam_rig.set_process(false)
	main.player.set_physics_process(false)
	var only: PackedStringArray = args[2].split(",") if args.size() > 2 else PackedStringArray()
	await get_tree().create_timer(0.5).timeout
	await call("_" + args[0], only)
	get_tree().quit()


func _models(names):
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.7, 0.85)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.65, 0.85)
	e.ambient_light_energy = 0.35
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 40
	add_child(cam)
	cam.make_current()
	for n in names:
		var mi := Beasts._scenery(self, "isle", Dress.BASE, n, Vector3.ZERO, 0.0, 1.0, {})
		var bb: AABB = mi.get_aabb()
		var c := bb.get_center()
		var d: float = bb.size.length() * 1.35
		var strip := Image.create(1500, 500, false, Image.FORMAT_RGB8)
		var k := 0
		for a in [[0.5, 0.35], [2.6, 0.15], [-1.4, 1.1]]:
			cam.global_position = c + Vector3(sin(a[0]) * cos(a[1]), sin(a[1]), cos(a[0]) * cos(a[1])) * d
			cam.look_at(c)
			for f in 3: await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var s := mini(im.get_width(), im.get_height())
			im = im.get_region(Rect2i((im.get_width() - s) / 2, (im.get_height() - s) / 2, s, s))
			im.resize(500, 500)
			strip.blit_rect(im, Rect2i(0, 0, 500, 500), Vector2i(k * 500, 0))
			k += 1
		strip.save_png(OUT + "m_%s.png" % n)
		mi.queue_free()
		await get_tree().process_frame


func _snap(n: String, from: Vector3, at: Vector3, wait := 0.5) -> void:
	cam.global_position = from
	cam.look_at(at)
	main.cam_rig.global_position = from
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + tag + n + ".png")


func _maw(only):
	main.bounty_claimed = true
	main._maybe_spawn_flagship()
	var f: Node3D = main.flagship
	var c: Vector3 = f.global_position
	main.player.global_position = c + Vector3(-1.5, 2.8, 5.0)
	for q in [["side", Vector3(30, 7, -4), Vector3(0, 4, 0)], ["bow", Vector3(13, 5, -27), Vector3(0, 4, -8)], ["stern", Vector3(-9, 5.5, 26), Vector3(0, 3.2, 10)], ["sternclose", Vector3(3.5, 3.5, 19), Vector3(0, 2.6, 12)],
			["deck", Vector3(-1.2, 6.0, 9.8), Vector3(0.3, 2.4, -3)], ["deck2", Vector3(1.6, 4.8, -9.6), Vector3(-0.4, 2.8, 2)], ["gun", Vector3(0.2, 4.6, 5.0), Vector3(2.4, 3.1, 2.6)], ["quarter", Vector3(2.4, 5.4, 5.0), Vector3(-0.5, 3.6, 10)], ["far", Vector3(80, 9, 40), Vector3(0, 6, 0)], ["low", Vector3(9, 2.2, 7), Vector3(3, 2.6, -2)], ["high", Vector3(10, 17, 2), Vector3(0, 2, -2)]]:
		if only.size() == 0 or q[0] in only:
			await _snap("maw_" + q[0], c + q[1], c + q[2])


func _guns(_only):
	var f = main.FortTowerScript.new()
	f.main = main
	f.position = Vector3(60, 0, 60)
	main.add_child(f)
	var s: Node3D = main.spawn_sloop()
	s.set_physics_process(false)
	s.global_position = Vector3(60, 0.0, 30)
	s.rotation = Vector3.ZERO
	main.player.global_position = Vector3(75, 0, 50)
	await _snap("sloop", s.global_position + Vector3(6, 4.5, -5), s.global_position + Vector3(0, 1.4, 0))
	await _snap("sloop2", s.global_position + Vector3(3.2, 2.6, 1.0), s.global_position + Vector3(0.4, 1.1, -0.6))
	f.set_process(false)
	f.top.rotation.y = -1.2
	await _snap("tower", f.global_position + Vector3(9, 12, -4), f.global_position + Vector3(0, 7.2, 0))
	await _snap("tower2", f.global_position + Vector3(12, 5, -9), f.global_position + Vector3(0, 6, 0))


func _storm(only):
	main._spawn_storm_isle()
	var c: Vector3 = main.STORM_CENTER
	main.player.global_position = c + Vector3(0, 2.0, 7)
	await get_tree().create_timer(1.5).timeout
	var boss = get_tree().get_nodes_in_group("enemies").filter(func(n): return n.get_script() == main.BossScript)[0]
	for q in [["far", Vector3(35, 9, 120), Vector3(0, 16, 0)], ["shore", Vector3(8, 4, 45), Vector3(0, 6, 0)], ["arena", Vector3(3, 4.6, 14), Vector3(-0.5, 3.4, 0)], ["wide", Vector3(-9, 7, 9), Vector3(4, 4, -4)], ["up", Vector3(0, 3, 9), Vector3(0, 26, -6)], ["wreck", Vector3(24, 6, 30), Vector3(11, 3, 13)], ["ground", Vector3(2, 6, 10), Vector3(0, 1.8, 3)]]:
		if only.size() == 0 or q[0] in only:
			if q[0] == "far": main.player.global_position = c + Vector3(35, 2, 110)
			else: main.player.global_position = c + Vector3(0, 2.0, 7)
			await _snap("storm_" + q[0], c + q[1], c + q[2])
	if only.size() == 0 or "fight" in only:
		boss.health = boss.max_hp / 2
		boss.summoned = 2
		boss.hop_timer = 99.0
		boss.leap_timer = 99.0
		main.player.health = 12
		main.player.max_health = 12
		boss.global_position = c + Vector3(0, 2, -3)
		var k := 0
		var seen := {}
		var t := 0.0
		cam.global_position = c + Vector3(1.5, 5.2, 13.5)
		cam.look_at(c + Vector3(0, 2.6, 0))
		main.cam_rig.global_position = cam.global_position
		while t < 40.0 and seen.size() < 5:
			await get_tree().process_frame
			t += get_process_delta_time()
			main.player.health = 12
			boss.hop_timer = 99.0
			var want := ""
			if boss.strikes.size() > 0:
				var s: Dictionary = boss.strikes[0]
				if s.t > 0.2 and s.t < 0.6: want = "marks"
				elif s.bolt != null and is_instance_valid(s.bolt): want = "bolt"
			elif seen.has("bolt") and not seen.has("scar"): want = "scar"
			if want == "" and seen.has("scar") and not seen.has("shock"):
				if boss.shock_r < 0.0: boss._land()
				elif boss.shock_r > 4.0: want = "shock"
			if want == "" and seen.has("shock"): want = "king"
			if want != "" and not seen.has(want):
				seen[want] = true
				if want == "king":
					cam.global_position = boss.global_position + Vector3(4.5, 4.6, 5.0)
					cam.look_at(boss.global_position + Vector3(0, 2, 0))
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(OUT + tag + "storm_" + want + ".png")


func _sky(only):
	var sky = main.sky
	var a: Vector3 = sky.ISLES[0].c
	var b: Vector3 = sky.ISLES[1].c
	var t: Vector3 = sky.ISLES[2].c
	for q in [["home", Vector3(4, 5, 14), t + Vector3(0, -4, 0), a], ["sea", Vector3(-10, 4, 60), t + Vector3(0, -8, 14), a], ["chain", a + Vector3(9, 5, 16), b + Vector3(-6, 2, -8), a], ["isle0", a + Vector3(1, 4.2, 9.5), a + Vector3(1, 1.5, -4), a], ["isle1", b + Vector3(-7, 5, 9), b + Vector3(0, 0, -4), b], ["shrine", t + Vector3(2.5, 4.6, 13.5), t + Vector3(-0.4, 2.2, -2), t], ["dais", t + Vector3(3, 6.5, 6), t + Vector3(0, 0, -0.5), t], ["nest", t + Vector3(-3, 5, -6), t + Vector3(1, 3, -17), t], ["under", a + Vector3(20, -16, 14), a + Vector3(4, 2, -14), a], ["falls", t + Vector3(27, -2, -20), t + Vector3(5, -7, -2), t], ["side", t + Vector3(-52, -4, 25), t + Vector3(4, -8, 16), t]]:
		if only.size() == 0 or q[0] in only:
			main.player.global_position = q[3] + Vector3(0, 0.6, 2)
			await _snap("sky_" + q[0], q[1], q[2])
