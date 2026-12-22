extends Node
## Dev-only: one look at each big area after a merge.
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
var main
var cam: Camera3D
func snap(n: String, at: Vector3, to: Vector3, tod: float, wait := 0.8):
	main.tod = tod
	cam.make_current()
	cam.global_position = at
	cam.look_at(to)
	main.cam_rig.global_position = at
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "mv_" + n + ".png")
func _ready():
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "mv_title.png")
	main.start_game()
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "mv_play.png")
	main._board_boat()
	main.boat.global_position = Vector3(60, 0, 40)
	main.boat.heading = 0.8
	main.cam_rig.yaw = 0.8
	main.cam_rig.snap()
	main.boat.set_sail_level(2)
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "mv_boat.png")
	main.hud.map_open = true
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "mv_chart.png")
	main.hud.map_open = false
	main._leave_boat()
	cam = Camera3D.new()
	cam.far = 1500
	main.add_child(cam)
	main.cam_rig.set_process(false)
	main.hud.visible = false
	await snap("home", Vector3(30, 11, 30), Vector3(0, 3, 0), 0.42)
	await snap("night", Vector3(34, 8, 26), Vector3(0, 6, -4), 0.95)
	await snap("whirl", Vector3(0, 13, -140), Vector3(0, -1, -165), 0.45)
	await snap("storm", Vector3(0, 16, -170), main.STORM_CENTER + Vector3(0, 8, 0), 0.5)
	main._spawn_storm_isle()
	await snap("storm2", main.STORM_CENTER + Vector3(18, 12, 34), main.STORM_CENTER + Vector3(0, 5, 0), 0.5, 1.5)
	await snap("sky", main.sky.global_position + main.sky.BASE + Vector3(40, 70, 40), main.sky.BASE + Vector3(0, 45, 0), 0.45)
	main.in_cave = true
	for d in [["cave", main.dungeon], ["vault", main.vault], ["hold", main.hold]]:
		d[1].visible = true
		var o: Vector3 = d[1].global_position
		main.player.global_position = o + Vector3(0, 0.5, 0)
		await snap(d[0], o + Vector3(0, 3.2, 5.5), o + Vector3(0, 1.4, -8), 0.45)
	get_tree().quit()
