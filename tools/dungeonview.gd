extends Node
## Dev-only: photographs every dungeon room. Args: room names (cave_a ...), or a dungeon name.
var OUT := OS.get_environment("OUT") + "/"
# name: [dungeon, hero position, camera position, look-at]; no camera means the game's own.
const VIEWS := {
	"cave_a": ["dungeon", Vector3(0, 0.3, 2.5), 0.0],
	"cave_a2": ["dungeon", Vector3(3, 0.3, -3), Vector3(4.6, 3.4, 5.6), Vector3(-5, 1.8, -2)],
	"cave_a3": ["dungeon", Vector3(-3, 0.3, 0), Vector3(-5.6, 3.4, 3.4), Vector3(6, 1.8, -2.4)],
	"cave_a4": ["dungeon", Vector3(0, 0.3, -1), Vector3(0, 3.2, -5.8), Vector3(0, 2.2, 7)],
	"cave_b": ["dungeon", Vector3(3.5, 0.3, -15.5), Vector3(6.6, 4.2, -13.4), Vector3(-5, 1.8, -24)],
	"cave_b2": ["dungeon", Vector3(-4, 0.3, -23), Vector3(-6.6, 3.8, -26.6), Vector3(6, 2.6, -16)],
	"cave_c": ["dungeon", Vector3(-17, 0.3, -20), Vector3(-15.2, 3.2, -18.2), Vector3(-24, 1.4, -22.5)],
	"cave_c2": ["dungeon", Vector3(-22, 0.3, -18), Vector3(-24.8, 3.6, -22.6), Vector3(-18, 1.6, -15.5)],
	"cave_d": ["dungeon", Vector3(0, 0.3, -35.5), 0.0],
	"cave_d2": ["dungeon", Vector3(3, 0.3, -40), Vector3(8.6, 4.4, -33.4), Vector3(-3, 2.6, -47)],
	"cave_t": ["dungeon", Vector3(0, 0.3, -9), 0.0],
	"vault_a": ["vault", Vector3(0, 0.3, 2.5), 0.0],
	"vault_a2": ["vault", Vector3(3, 0.3, 0), Vector3(5.4, 3.2, 4.6), Vector3(-6, 1.8, -2)],
	"vault_b": ["vault", Vector3(3, 0.3, -15.5), Vector3(7.0, 3.8, -13.4), Vector3(-6, 1.8, -24)],
	"vault_c": ["vault", Vector3(0, 0.3, -36), 0.0],
	"vault_c2": ["vault", Vector3(3, 0.3, -38.5), Vector3(8.6, 5.2, -33.2), Vector3(-5, -1.5, -47)],
	"vault_c3": ["vault", Vector3(3, 0.3, -52), Vector3(7.5, 4.0, -55.0), Vector3(-6, -1.5, -42)],
	"vault_k": ["vault", Vector3(-19, 0.3, -52), Vector3(-17.0, 3.2, -49.4), Vector3(-26, 1.2, -53)],
	"vault_d": ["vault", Vector3(0, 0.3, -66.5), 0.0],
	"vault_d2": ["vault", Vector3(3, 0.3, -72), Vector3(10.4, 4.6, -63.6), Vector3(-4, 2.4, -80)],
	"forge_a": ["underforge", Vector3(0, 0.3, 2.5), 0.0],
	"forge_b": ["underforge", Vector3(0, 0.3, -14), Vector3(0, 3.6, -11.6), Vector3(0, 2.4, -28)],
	"forge_b2": ["underforge", Vector3(0, 0.3, -22), Vector3(-5.6, 4.4, -13.6), Vector3(3, 1.0, -26)],
	"forge_c": ["underforge", Vector3(2, 0.3, -46.5), Vector3(5.5, 4.4, -45.2), Vector3(-3, 0.6, -58)],
	"forge_d": ["underforge", Vector3(0, 0.3, -79), Vector3(0, 3.4, -75.4), Vector3(0, 2.2, -90)],
	"forge_d2": ["underforge", Vector3(3, 0.3, -84), Vector3(9.5, 4.6, -75.5), Vector3(-3, 1.6, -92)],
	"hold_a": ["hold", Vector3(0, 0.3, 2.5), 0.0],
	"hold_a2": ["hold", Vector3(3, 0.3, 0), Vector3(5.6, 3.4, 4.8), Vector3(-6, 2.0, -3)],
	"hold_a3": ["hold", Vector3(-2, 0.3, 0), Vector3(-5.4, 3.2, 4.2), Vector3(6, 2.0, -2)],
	"hold_b": ["hold", Vector3(0, 0.3, -15), 0.0],
	"hold_b2": ["hold", Vector3(3, 0.3, -17), Vector3(7.6, 5.2, -13.4), Vector3(-4, -3.5, -27)],
	"hold_b3": ["hold", Vector3(3, 0.3, -36), Vector3(7.0, 4.2, -38.8), Vector3(-4, -1.5, -26)],
	"hold_c": ["hold", Vector3(3, 0.3, -48), Vector3(8.4, 4.4, -45.2), Vector3(-5, 2.2, -56)],
	"hold_c2": ["hold", Vector3(3, 0.3, -58), Vector3(7.4, 4.0, -62.6), Vector3(-6, 2.4, -50)],
	"hold_c3": ["hold", Vector3(-6, 4.3, -53), Vector3(-8.8, 7.0, -48.8), Vector3(2, 2.6, -58)],
	"hold_d": ["hold", Vector3(0, 0.3, -72.5), 0.0],
	"hold_d2": ["hold", Vector3(3, 0.3, -78), Vector3(10.2, 4.6, -69.8), Vector3(-4, 2.6, -86)],
}

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var want: Array = OS.get_cmdline_user_args()
	var fight := "fight" in want
	var hud := "hud" in want
	var main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	main.hud.visible = hud
	main.player.max_health = 20
	if not fight:
		main.cave_cleared = true
		main.vault_cleared = true
		main.hold_cleared = true
		main.dungeon.fight = "done"
		main.vault.fight = "done"
		main.hold.fight = "done"
	await get_tree().create_timer(0.3).timeout
	var cam := Camera3D.new()
	cam.fov = 65
	cam.far = 900
	main.add_child(cam)
	for v in VIEWS:
		if not want.any(func(a): return v == a or v.begins_with(a + "_")):
			continue
		var q: Array = VIEWS[v]
		var d: Node3D = main.get(q[0])
		main.in_cave = true
		main.player.health = 20
		main._teleport(d.to_global(q[1]), 0.0)
		if q[2] is float:
			main.cam_rig.yaw = q[2]
			main.cam_rig.pitch = -0.3
			main.cam_rig.snap()
			main.cam_rig.cam.make_current()
		else:
			var to: Vector3 = q[3] - q[1]
			main.cam_rig.yaw = atan2(-to.x, -to.z)
			cam.global_position = d.to_global(q[2])
			cam.look_at(d.to_global(q[3]))
			cam.make_current()
		main.player.facing = (q[3] - q[1]) * Vector3(1, 0, 1) if q.size() > 3 else Vector3(0, 0, -1)
		await get_tree().create_timer(3.2 if fight else 1.0).timeout
		for k in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OUT + v + ("_f" if fight else "") + ".png")
		print(v, " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
