extends Node
## Dev-only: the boat with everything new on it, plus fireworks and stars.
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
var main
func snap(n: String):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "fo_%s.png" % n)
func hold(s: float): await get_tree().create_timer(s).timeout
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.hud.visible = false
	main.has_harpoon = true
	main._board_boat()
	var b = main.boat
	b.global_position = Vector3(-60, 0, 60)
	b.heading = 0.4
	b.set_harpoon(true); b.set_broadside(true); b.set_ram(true)
	b.show_catch([["gildfin", 200], ["moonfish", 400], ["marlin", 300]])
	main.tod = 0.42
	await hold(0.5)
	var cam := Camera3D.new()
	cam.fov = 50
	cam.far = 1500
	main.add_child(cam)
	cam.make_current()
	main.cam_rig.set_process(false)
	if not OS.get_cmdline_user_args().has("works"): await rest(cam, b)
	main.tod = 0.95
	var c: Vector3 = main.driftmarket.POS
	cam.global_position = c + Vector3(14, 5, 40)
	main.cam_rig.global_position = cam.global_position
	cam.look_at(c + Vector3(0, 13, 0))
	for k in 5:
		main.driftmarket.Fireworks.launch(main, c + Vector3(-17 + k * 5, 5, -8), 17.0)
		await hold(0.16)
	for k in 9:
		await get_tree().process_frame
		await snap("w%d" % k)
		await hold(0.12)
	get_tree().quit()

func rest(cam, b):
	for f in ["Narwhal", "Dragon", "Turtle", "Stag"]:
		b.set_figure(f)
		await hold(0.25)
		cam.global_position = b.visual.global_transform * Vector3(4.6, 2.2, -6.6)
		cam.look_at(b.visual.global_transform * Vector3(0, 1.3, -2.6))
		main.cam_rig.global_position = cam.global_position
		await snap(f)
	cam.global_position = b.visual.global_transform * Vector3(-4.2, 4.2, -4.5)
	cam.look_at(b.visual.global_transform * Vector3(0, 0.8, -0.8))
	await snap("deck")
	cam.global_position = b.visual.global_transform * Vector3(7.5, 2.8, 2.6)
	cam.look_at(b.visual.global_transform * Vector3(0, 1.0, 0.2))
	main._fire_broadside()
	await hold(0.09)
	await snap("side")
	main.tod = 0.95
	main.deep.shower()
	main.cam_rig.set_process(true)
	main.cam_rig.cam.make_current()
	await hold(5.2)
	var st = get_tree().get_nodes_in_group("fallen_stars")
	if st.size() > 0:
		main.cam_rig.set_process(false)
		cam.make_current()
		cam.global_position = st[0].global_position + Vector3(7, 3, 9)
		cam.look_at(st[0].global_position + Vector3(0, 1.0, 0))
		await hold(0.3)
	await snap("star")
