extends Node3D
## Dev-only: fighters in each act on a plain stage. Args: tag who:act,who:act...
const Fighter = preload("res://scripts/fighter.gd")
const Gear = preload("res://scripts/gear.gd")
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
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	RenderingServer.global_shader_parameter_set("player_pos", Vector3(0, -50, 0))
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 30)
	fl.mesh = pm
	fl.material_override = preload("res://scripts/toon.gd").mat(Color(0.42, 0.58, 0.3), false)
	add_child(fl)
	var list: PackedStringArray = args[1].split(",")
	var cols := 7
	var figs := []
	for i in list.size():
		var q := list[i].split(":")
		var h := Node3D.new()
		h.position = Vector3((i % cols - (cols - 1) * 0.5) * 1.75, 0, 0)
		h.rotation.y = PI - 0.65
		add_child(h)
		var weapon: String = {"wrecker": "musket", "ollie": ""}.get(q[0], "cutlass")
		var f = Fighter.make(h, q[0], weapon, Fighter.raider(i * 7 + 3) if q[0] == "redsail" else {})
		if q[0] == "redmane":
			Gear.make(f.j["head"], "hat_tricorn", {3: Color(0.13, 0.11, 0.14), 9: Color(0.58, 0.10, 0.13)})
		f.rig.mat.set_shader_parameter("can_fade", false)
		figs.append([f, q[1], i / cols])
	var cam := Camera3D.new()
	cam.fov = 26
	add_child(cam)
	var rows: int = (list.size() - 1) / cols + 1
	var out: Image
	for r in rows:
		for q in figs:
			q[0].get_parent().visible = q[2] == r
			for k in 40:
				q[0].animate(0.016, "idle" if q[1] == "walk" else q[1], 3.4 if q[1] == "walk" else 0.0)
		cam.position = Vector3(0, 1.7, 12.5)
		cam.look_at(Vector3(0, 1.1, 0))
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		if out == null:
			out = Image.create(im.get_width(), im.get_height() * rows, false, Image.FORMAT_RGBA8)
		out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(0, r * im.get_height()))
	out.save_png(OUT + "foe_" + args[0] + ".png")
	get_tree().quit()
