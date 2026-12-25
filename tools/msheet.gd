extends Node3D
## Dev-only. NAMES="a b c" OUT=file COLS=n : those models, from in front, seen a bit from above. YAW= PLAIN=hex SURF=n PAL=mg
const Toon = preload("res://scripts/toon.gd")
const Dress = preload("res://scripts/dress.gd")
func _ready():
	var names: Array = OS.get_environment("NAMES").split(" ", false)
	var n: int = maxi(int(OS.get_environment("COLS")), 1)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 155, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.62, 0.70)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.75, 0.85)
	env.ambient_light_energy = 0.5
	we.environment = env
	add_child(we)
	RenderingServer.global_shader_parameter_set("player_pos", Vector3(0, -900, 0))
	var rows := ceili(float(names.size()) / n)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = rows * 1.15
	cam.position = Vector3(0, 0, -30)
	cam.rotation.y = PI
	cam.far = 80
	add_child(cam)
	var cols: Array = []
	for i in 16: cols.append(Dress.BASE.get(i, Color(0.6, 0.6, 0.6)))
	if OS.get_environment("PAL") == "mg":
		var mg := [Color(0.93, 0.70, 0.60), Color(0.62, 0.58, 0.54), Color(0.22, 0.20, 0.26), Color(0.60, 0.16, 0.16), Color(0.95, 0.93, 0.88), Color(0.62, 0.14, 0.13), Color(0.94, 0.76, 0.36), Color(0.42, 0.42, 0.47), Color(0.16, 0.42, 0.50), Color(0.88, 0.84, 0.74), Color(0.10, 0.09, 0.11), Color(0.96, 0.94, 0.86), Color(0.52, 0.36, 0.22)]
		for i in mg.size(): cols[i] = mg[i]
	var yaw := float(OS.get_environment("YAW")) if OS.get_environment("YAW") != "" else 28.0
	for i in names.size():
		var m: Mesh = Toon.model(names[i])
		if m == null: continue
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = Toon.mat_pal(cols) if OS.get_environment("PLAIN") == "" else Toon.mat_surface(Color(OS.get_environment("PLAIN")), int(OS.get_environment("SURF")))
		var box := m.get_aabb()
		var holder := Node3D.new()
		holder.position = Vector3((n * 0.5 - 0.5 - (i % n)) * 1.3, (rows * 0.5 - 0.5 - (i / n)) * 1.12, 0)
		holder.basis = Basis(Vector3.RIGHT, deg_to_rad(-20)) * Basis(Vector3.UP, deg_to_rad(yaw))
		holder.scale = Vector3.ONE * 1.4 / box.size.length()
		mi.position = -box.get_center()
		mi.lod_bias = 100.0
		holder.add_child(mi)
		add_child(holder)
	for f in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	get_tree().quit()
