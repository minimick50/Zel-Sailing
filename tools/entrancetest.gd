extends Node
## Dev-only: every great foe's entrance. It finds the right one, gives the camera and the
## controls back, leaves time running as it should, and only does it once. With SHOTS set
## it takes pictures on the way.
var main
var bad := 0
var good := 0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func real(ms: int):
	var end := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < end: await get_tree().process_frame

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await real(500)
	var E = main.entrance
	ok("off while testing", not E.enabled)
	E.enabled = true
	for k in main.might.TRACKS: main.might.grades[k] = 4
	main.player.max_health = 20
	main.player.health = 20
	for t in E.FOES:
		ok("there's a script for %s" % t, ResourceLoader.exists("res://scripts/%s.gd" % E.FOES[t][0]))
		ok("and it's a name we know", main.might.GREAT.keys().any(func(g): return main.might.GREAT[g][1] == t) or main.managers.LIST.any(func(q): return q.name == t), t)
	var A = main.arena
	var shots := OS.get_environment("SHOTS")
	for g in A.GRUDGES:
		if not E.FOES.has(g.name): continue
		A.call_out(g)
		var start := Time.get_ticks_msec()
		while not E.on and Time.get_ticks_msec() - start < 2500:
			main.player.health = main.player.max_health
			await get_tree().process_frame
		var came: bool = E.on and E.title == g.name and main.might._kind(E.foe) == E.FOES[g.name][0]
		var held: bool = not main.player.controls_enabled and not main.hud.visible
		await real(1100)
		var slow: bool = Engine.time_scale < 0.5
		var eye: float = E.cam.global_position.distance_to(E.foe.global_position) if E.on and is_instance_valid(E.foe) else 99.0
		if shots != "":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/ent_%s.png" % [shots, g.id])
		start = Time.get_ticks_msec()
		while E.on and Time.get_ticks_msec() - start < 6000: await get_tree().process_frame
		var back: bool = not E.on and Engine.time_scale == 1.0 and main.player.controls_enabled and main.hud.visible and get_viewport().get_camera_3d() == main.cam_rig.cam
		ok(g.name, came and held and slow and back and eye < 13.0, "%s %s %s %s, from %.1f m" % [came, held, slow, back, eye])
		A._clear_rival()
		A.active = false
		A.grudge = {}
		main.hud.set_boss("", 0.0)
		await real(150)
	var again: Dictionary = A.GRUDGES[0]
	A.call_out(again)
	await real(1200)
	ok("only the first time", not E.on)
	A._clear_rival()
	A.active = false
	main.hud.set_boss("", 0.0)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
