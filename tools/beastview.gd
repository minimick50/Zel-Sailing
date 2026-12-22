extends Node3D
## Dev-only: creatures on a stage, several angles. Args: tag model[:scale],model...
const Rig = preload("res://scripts/rig.gd")
const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const OUT := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	var args := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.42, 0.62, 0.78)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.7, 0.88)
	e.ambient_light_energy = 0.3
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 0.78
	sun.rotation_degrees = Vector3(-42, 205, 0)
	sun.shadow_enabled = true
	add_child(sun)
	RenderingServer.global_shader_parameter_set("player_pos", Vector3(0, -50, 0))
	var cam := Camera3D.new()
	cam.fov = 30
	add_child(cam)
	var out: Image
	var list: PackedStringArray = args[1].split(",")
	var views := [[PI - 0.6, 0.25], [PI * 0.5, 0.15], [0.5, 0.45]]
	for i in list.size():
		var q := list[i].split(":")
		var r: Node3D = Beasts.show(self, q[0])
		var foc := Vector3(0, float(q[2]) if q.size() > 2 else 0.5, 0)
		var dist := float(q[1]) if q.size() > 1 else 4.0
		for v in views.size():
			cam.position = foc + Vector3(sin(views[v][0]), views[v][1], cos(views[v][0])) * dist
			cam.look_at(foc)
			for k in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			if out == null:
				out = Image.create(im.get_width() * 6, im.get_height() * ((list.size() + 1) / 2), false, Image.FORMAT_RGBA8)
			out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i((v + 3 * (i % 2)) * im.get_width(), (i / 2) * im.get_height()))
		r.free()
	out.save_png(OUT + "beast_" + args[0] + ".png")
	get_tree().quit()
