extends Node3D
## Dev-only: a few models side by side. Args: names. OUT = file. Figures come from people.gd or
## beasts.gd; anything else is painted with dress.gd's colours. TURN = degrees, HIGH = camera height.
func _ready():
	var People = load("res://scripts/people.gd")
	var Beasts = load("res://scripts/beasts.gd")
	var Toon = load("res://scripts/toon.gd")
	var Dress = load("res://scripts/dress.gd")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.42, 0.55, 0.66)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.70, 0.90)
	env.environment.ambient_light_energy = 0.55
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	Toon.add(self, Toon.box(Vector3(60, 0.1, 40)), Color(0.52, 0.56, 0.44), Vector3(0, -0.06, 0))
	var x := 0.0
	var tall := 1.0
	for n in OS.get_cmdline_user_args():
		var holder := Node3D.new()
		add_child(holder)
		var box: AABB = Toon.model(n).get_aabb()
		if People.LOOKS.has(n): People.make(holder, n)
		elif Beasts.LOOKS.has(n): Beasts.make(holder, n)
		else: Beasts._scenery(holder, "x", Dress.BASE, n, Vector3(0, -minf(box.position.y, 0.0), 0), 0.0, 1.0, {})
		holder.rotation_degrees.y = float(OS.get_environment("TURN"))
		var half := maxf(box.size.x, box.size.z) * 0.5
		x += half
		holder.position.x = x
		x += half + 0.4
		tall = maxf(tall, box.size.y)
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	var d := maxf(x * 0.80, tall * 1.7)
	var h := float(OS.get_environment("HIGH")) if OS.has_environment("HIGH") else tall * 0.75
	cam.look_at_from_position(Vector3(x * 0.5, h, -d), Vector3(x * 0.5, tall * 0.46, 0))
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	get_tree().quit()
