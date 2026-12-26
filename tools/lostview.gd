extends Node3D
## Dev-only: the eight lost things from the Attic, close to, on one picture. OUT= file, BACK=1 from behind.
const Attic = preload("res://scripts/attic.gd")


func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.52, 0.66, 0.80)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.70, 0.76, 0.90)
	env.environment.ambient_light_energy = 0.55
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 205 if OS.get_environment("BACK") == "" else 25, 0)
	sun.light_energy = 1.2
	add_child(sun)
	for i in Attic.LOST.size():
		var n := Node3D.new()
		n.position = Vector3(-(i % 4) * 1.15, -(i / 4) * 1.15, 0)
		add_child(n)
		n.rotation.y = 0.35 if OS.get_environment("BACK") == "" else PI + 0.35
		Attic._make_thing(n, Attic.LOST[i][3])
	var cam := Camera3D.new()
	cam.fov = 24.0
	add_child(cam)
	cam.look_at_from_position(Vector3(-1.72, 0.45, -6.0), Vector3(-1.72, 0.18, 0))
	cam.make_current()
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	get_tree().quit()
