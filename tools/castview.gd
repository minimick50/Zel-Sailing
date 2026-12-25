extends Node3D
## Dev-only: everybody, or whoever's named, standing up and close to. OUT = file. Args: names, or raider:7 for whoever the seventh Redsail off the boat is.
const People = preload("res://scripts/people.gd")
const Fighter = preload("res://scripts/fighter.gd")
func _ready():
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.46, 0.60, 0.70)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.7, 0.88)
	e.ambient_light_energy = 0.34
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.06
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.light_energy = 0.80
	sun.rotation_degrees = Vector3(-40, 212, 0)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.directional_shadow_max_distance = 14.0
	add_child(sun)
	RenderingServer.global_shader_parameter_set("player_pos", Vector3(0, -50, 0))
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(300, 12)
	floor_.mesh = pm
	floor_.material_override = preload("res://scripts/toon.gd").mat(Color(0.50, 0.54, 0.46))
	add_child(floor_)
	var who := Array(OS.get_cmdline_user_args())
	if who.is_empty(): who = People.LOOKS.keys()
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	get_window().size = Vector2i(300, 520)
	var cols := mini(who.size(), 9)
	var rows := ceili(who.size() / float(cols))
	var out := Image.create(300 * cols, 820 * rows, false, Image.FORMAT_RGBA8)
	for i in who.size():
		var h := Node3D.new()
		h.position.x = i * 9.0
		add_child(h)
		var f = Fighter.make(h, "redsail", "", Fighter.raider(int(who[i].get_slice(":", 1)))) if who[i].begins_with("raider:") else Fighter.make(h, who[i])
		f.rig.mat.set_shader_parameter("can_fade", false)
		f.rig.mat.set_shader_parameter("face_seed", 0.1)
		var act: String = OS.get_environment("ACT") if OS.get_environment("ACT") != "" else "idle"
		for k in 30: f.animate(0.1, act, 0.0)
		f.t = 1.0
		f.animate(0.0, act, 0.0)
		var head: Vector3 = f.j["head"].global_position
		for shot in 2:
			if shot == 0:
				get_window().size = Vector2i(300, 520)
				cam.fov = 30.0
				cam.global_position = h.position + Vector3(-1.5, 1.35, -4.7)
				cam.look_at(h.position + Vector3(0, 1.06, 0))
			else:
				get_window().size = Vector2i(300, 300)
				cam.fov = 26.0
				var mid := head + Vector3(0, 0.19 * head.y / 1.5, -0.03)
				cam.global_position = mid + Vector3(-0.42, 0.04, -1.25)
				cam.look_at(mid)
			for k in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			out.blit_rect(im, Rect2i(0, 0, 300, 520 if shot == 0 else 300), Vector2i((i % cols) * 300, (i / cols) * 820 + (0 if shot == 0 else 520)))
		h.queue_free()
	out.save_png(OS.get_environment("OUT"))
	get_tree().quit()
