extends Node
## Dev-only: pictures of the last battle. Args: friends (each of them, close), fleet, or a signal's isle.
var OUT := OS.get_environment("OUT") + "/"
var main: Node
var cam: Camera3D


func snap(n: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + n + ".png")


func wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not main.lease.built:
		await get_tree().process_frame
	for n in main.lease.sites:
		main.lease.mine[n] = "fought"
	main.lease.letter_due = -1
	var b: Node3D = main.battle
	b.begin()
	cam = Camera3D.new()
	add_child(cam)
	cam.far = 1500.0
	cam.current = true
	main.hud.visible = false
	for want in OS.get_cmdline_user_args():
		if want.begins_with("f"):
			var k := int(want.substr(1))
			b.wait = 999.0
			await wait(10)
			for f in b.friends.slice(k, k + 4):
				var p: Vector3 = f.global_position + Vector3.UP * (1.4 + f.lift)
				var fw := Vector3(-sin(f.heading), 0, -cos(f.heading))
				var sd := fw.cross(Vector3.UP).normalized()
				cam.fov = 46.0
				cam.look_at_from_position(p + sd * 8.0 + fw * 5.6 + Vector3.UP * 2.6, p + Vector3.UP * 0.6)
				await wait(2)
				f.set_process(false)
				await snap("friend_" + f.isle.replace(" ", "_").replace("'", ""))
				f.set_process(true)
		elif want == "fleet":
			b.wait = 999.0
			await wait(12)
			var at: Vector3 = main.boat.global_position
			var f: Vector3 = main.boat.forward()
			var sd := f.cross(Vector3.UP).normalized()
			cam.fov = 60.0
			cam.look_at_from_position(at - f * 30.0 + Vector3.UP * 13.0 + sd * 18.0, at + f * 4.0)
			await snap("fleet_ours")
			b.wait = 0.0
			await wait(40)
			at = main.boat.global_position
			cam.look_at_from_position(at - f * 26.0 + Vector3.UP * 12.0, at + f * 40.0)
			await snap("fleet_both")
			var her: Vector3 = b.meridian.global_position
			cam.look_at_from_position(her - f * 58.0 + Vector3.UP * 12.0, her + Vector3.UP * 7.0)
			await snap("fleet_her")
		else:
			var isle: String = want.replace("_", " ")
			b.wait = 0.0
			b.line = 1
			await wait(80)
			for s in b.fleet:
				s.sight = 0.0
				s.stuck = 60.0
			b.hush = 60.0
			var f: Node3D = b.friends.filter(func(x): return x.isle == isle)[0]
			b.call_up(f)
			var big: Node3D = b.big()
			for i in 6:
				await wait(9)
				var p: Vector3 = big.global_position if is_instance_valid(big) else b.fleet[0].global_position
				cam.fov = 55.0
				var away: Vector3 = ((main.boat.global_position - p) * Vector3(1, 0, 1)).normalized()
				cam.look_at_from_position(p + away * 26.0 + away.cross(Vector3.UP) * 8.0 + Vector3.UP * 10.0, p + Vector3.UP * 3.0)
				await snap("sig_%s_%d" % [want.replace("'", ""), i])
	get_tree().quit()
