extends Node
## Dev-only: the hero with each thing you can swing, at rest, slung, and part-way through each swing.
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
var main
var cam: Camera3D
func hold(s: float): await get_tree().create_timer(s, true, false, true).timeout
func aim(off: Vector3):
	var p: Vector3 = main.player.global_position + Vector3(0, 1.0, 0)
	cam.look_at_from_position(p + off, p, Vector3.UP)
func pic(n: String):
	cam.make_current()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "av_" + n + ".png")
	print("[pic] ", n)
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.5)
	main.hud.visible = false
	main.might.grades.blade = 3
	main.might.arms = ["Cutlass", "Boarding Axe", "Whale Lance"]
	cam = Camera3D.new()
	cam.fov = 42.0
	add_child(cam)
	var p = main.player
	p.global_position = Vector3(2, 2.2, 4)
	p.facing = Vector3(0, 0, -1)
	await hold(1.0)
	var which: String = OS.get_cmdline_user_args()[0]
	main.might.take_up({"axe": "Boarding Axe", "lance": "Whale Lance", "cutlass": "Cutlass"}[which])
	p.armed = 0.0
	await hold(0.8)
	aim(Vector3(1.6, 0.5, 3.6))
	await pic(which + "_back")
	if "back" in OS.get_cmdline_user_args():
		aim(Vector3(-2.6, 0.7, 2.4))
		await pic(which + "_back2")
		get_tree().quit()
		return
	p.armed = 3.0
	await hold(0.5)
	aim(Vector3(2.4, 0.5, -3.2))
	await pic(which + "_armed")
	for k in [1, 2, 3]:
		p.combo = k - 1
		p.combo_window = 1.0 if k > 1 else 0.0
		p.attack_timer = 0.0
		p._attack()
		Engine.time_scale = 0.12
		for f in [0.18, 0.52]:
			var g := 0
			while 1.0 - p.attack_timer / p.attack_len < f and g < 200:
				await get_tree().process_frame
				g += 1
			aim(Vector3(3.6, 0.9, -2.6))
			await pic("%s_%d%s" % [which, k, "a" if f < 0.3 else "b"])
		Engine.time_scale = 1.0
		await hold(0.8)
	get_tree().quit()
