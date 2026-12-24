extends Node
## Dev-only: photographs sea and sky. Args: a name prefix, then place:condition
## pairs, e.g. "after sea:day home:night". "all" is every place in every condition.
## A place with no condition (sun, moon, title...) sets its own.
const OUT := "/tmp/claude-0/s/611976034616/scratchpad/wt/_out/sky/"
const PLACES := {
	"sea": [Vector3(64, 5.2, 226), Vector3(60, 3.0, 210)],
	"home": [Vector3(30, 7.5, 40), Vector3(0, 5.0, 0)],
	"rime": [Vector3(-60, 8, -240), Vector3(-95, 8, -305)],
	"mire": [Vector3(-196, 7, -40), Vector3(-244, 7, -78)],
	"mkt": [Vector3(-190, 10, 196), Vector3(-226, 5, 158)],
	"low": [Vector3(60, 2.0, 226), Vector3(50, 1.2, 180)],
	"high": [Vector3(60, 60, 226), Vector3(40, 30, 160)],
}
const TIMES := {"day": 0.42, "dusk": 0.74, "night": 0.95, "dawn": 0.25, "rain": 0.42, "squall": 0.42, "noon": 0.5, "gold": 0.70, "nrain": 0.95, "early": 0.3}
var main: Node
var cam: Camera3D
var pre := "x"


func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + pre + "_" + n + ".png")


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func look(from: Vector3, at: Vector3) -> void:
	cam.global_position = from
	cam.look_at(at)
	main.cam_rig.global_position = from
	main.cam_rig.rotation.y = cam.rotation.y


func squall_on(at: Vector3) -> void:
	if not is_instance_valid(main.squall):
		main.squall = main.SquallScript.new()
		main.squall.main = main
		main.squall.position = at
		main.add_child(main.squall)
	main.squall.global_position = at
	main.squall.vel = Vector3.ZERO
	main.squall.strength = 1.0
	main.squall.life = 1e9
	main.squall.age = 0.0
	main.squall.dying = false


func hold_squall(at: Vector3, n: int) -> void:
	for i in n:
		squall_on(at)
		await get_tree().process_frame


func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	seed(7)
	var args := OS.get_cmdline_user_args()
	pre = args[0]
	var list: Array = []
	for a in args.slice(1):
		if a == "all":
			for p in ["sea", "home", "rime", "mire", "mkt"]:
				for c in ["day", "dusk", "night", "rain", "squall"]:
					list.append(p + ":" + c)
		else:
			list.append(a)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	if list.has("title"):
		await get_tree().create_timer(1.5).timeout
		await shot("title")
	main.start_game()
	main.hud.visible = false
	main.lease.mine = {}
	main.player.health = 99
	main.weather_timer = 9999.0
	main.squall_timer = 9999.0
	main.boat.global_position = Vector3(60, 0, 210)
	main._board_boat()
	main.boat.heading = 0.35
	main.boat.anchored = true
	cam = Camera3D.new()
	cam.fov = 60
	cam.far = 900
	main.add_child(cam)
	cam.make_current()
	main.cam_rig.set_process(false)
	for s in list:
		if s == "title":
			continue
		var bits: PackedStringArray = s.split(":")
		var place := bits[0]
		var cond := bits[1] if bits.size() > 1 else ""
		main.tod = TIMES.get(cond, 0.42)
		main.rain = 1.0 if cond in ["rain", "nrain", "squall"] else 0.0
		main.rain_target = 1.0 if cond in ["rain", "nrain"] else 0.0
		if cond != "squall" and is_instance_valid(main.squall):
			main.squall.queue_free()
			await get_tree().process_frame
		if PLACES.has(place):
			var pl: Array = PLACES[place]
			look(pl[0], pl[1])
			if cond == "squall":
				await hold_squall(Vector3(pl[1].x, 0, pl[1].z).lerp(Vector3(pl[0].x, 0, pl[0].z), 0.7), 5)
			elif cond in ["rain", "nrain"]:
				await get_tree().create_timer(1.6).timeout
			await frames(3)
		else:
			await special(place, cond)
		await shot(s.replace(":", "_"))
	get_tree().quit()


func dir_look(d: Vector3) -> void:
	look(Vector3(60, 5, 226), Vector3(60, 5, 226) + d * 50.0)


func special(place: String, cond: String) -> void:
	var a: float = (main.tod - 0.25) * TAU
	match place:
		"sun":
			var v := Vector3(cos(a), 0.0, 0.45)
			dir_look(v.normalized() + Vector3(0, clampf(sin(a) * 0.7, 0.05, 0.5), 0))
			await frames(3)
		"moon":
			var v := -Vector3(cos(a), 0.0, 0.45)
			dir_look(v.normalized() + Vector3(0, clampf(-sin(a) * 0.7, 0.05, 0.6), 0))
			await frames(3)
		"pearl":
			var p: Node3D = get_tree().get_nodes_in_group("pearls")[0]
			look(p.global_position + Vector3(14, 5, 22), p.global_position + Vector3(0, 6, 0))
			await frames(4)
		"beam":
			main.lighthouse_beam.rotation.y = 0.5
			look(Vector3(18, 6, 26), Vector3(-6, 9, -6))
			await frames(3)
		"beamon":
			main.lighthouse_beam.rotation.y = atan2(-20.0, 34.0)
			look(Vector3(34, 6, 24), Vector3(-6, 9, -6))
			await frames(2)
		"sqfar":
			look(Vector3(64, 5.2, 226), Vector3(60, 22, 120))
			await hold_squall(Vector3(50, 0, 95), 6)
		"bolt":
			look(Vector3(64, 5.2, 232), Vector3(60, 16, 190))
			await hold_squall(Vector3(60, 0, 190), 5)
			main.squall._strike(Vector3(50, 0, 180), false)
			Engine.time_scale = 0.05
			await frames(3)
			Engine.time_scale = 1.0
		"warn":
			look(Vector3(64, 5.2, 226), Vector3(60, 3.0, 200))
			await hold_squall(Vector3(60, 0, 200), 5)
			main.squall.warn_pos = Vector3(56, 0, 206)
			main.squall.warn_t = 0.0
			main.squall.warn.visible = true
			while main.squall.warn_t < 0.9:
				squall_on(Vector3(60, 0, 200))
				await get_tree().process_frame
		"skyisle":
			look(Vector3(-60, 60, 190), Vector3(-60, 40, 100))
			await frames(3)
		"wake":
			main.boat.anchored = false
			main.boat.set_sail_level(2)
			main.boat.speed = 9.0
			for i in 22:
				main.boat.speed = 9.0
				var b: Vector3 = main.boat.global_position
				look(b + Vector3(9, 6.5, 12), b + Vector3(-2, 0.5, 2))
				await get_tree().process_frame
			main.boat.set_sail_level(0)
			main.boat.anchored = true
