extends Node3D
## Dev-only: every model on numbered sheets, 48 to a page, to compare one build with another.
const Toon = preload("res://scripts/toon.gd")
const Dress = preload("res://scripts/dress.gd")
func _ready():
	var out: String = OS.get_environment("SHEETS")
	var names: Array = FileAccess.get_file_as_string(OS.get_environment("NAMES")).split("\n", false)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.shadow_enabled = false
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
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 6.6
	cam.position = Vector3(0, 0, 30)
	cam.far = 80
	add_child(cam)
	RenderingServer.global_shader_parameter_set("player_pos", Vector3(0, -900, 0))
	var cols: Array = []
	for i in 16: cols.append(Dress.BASE.get(i, Color(0.6, 0.6, 0.6)))
	var page := 0
	while page * 48 < names.size():
		var shown: Array = []
		for i in 48:
			var k := page * 48 + i
			if k >= names.size(): break
			var m: Mesh = Toon.model(names[k])
			var mi := MeshInstance3D.new()
			mi.mesh = m
			var plain: bool = not (m.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR)
			mi.material_override = Toon.mat_unique(Color(0.72, 0.58, 0.42), false) if plain else Toon.mat_pal(cols)
			var box := m.get_aabb()
			var s := 1.0 / maxf(box.size.length(), 0.001) * 1.25
			var holder := Node3D.new()
			holder.position = Vector3(-4.55 + (i % 8) * 1.3, 2.7 - (i / 8) * 1.08, 0)
			holder.rotation_degrees = Vector3(18, -32, 0)
			holder.scale = Vector3.ONE * s
			mi.position = -box.get_center()
			mi.lod_bias = 100.0
			holder.add_child(mi)
			add_child(holder)
			shown.append(holder)
		for f in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [out, page])
		for h in shown: h.queue_free()
		page += 1
	get_tree().quit()
