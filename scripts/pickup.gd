extends Area3D
## Collectibles: doubloons (currency), limes (health), and the Wind Pearls.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")

var main: Node
var kind := "glass"   # "glass", "heart", "pearl"
var value := 1
var collected := false
var model: Node3D
var t := 0.0
var magnet := true
var carried := false
var pearl_id := ""
var glint: MeshInstance3D
var floating := false
var beacon: Node3D
var beacon_mat: ShaderMaterial
var beacon_ring: ShaderMaterial


func _ready() -> void:
	add_to_group("pickups")
	collision_layer = 0
	collision_mask = 4
	monitoring = true
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.9 if kind == "pearl" else 0.6
	cs.shape = sh
	add_child(cs)
	model = Node3D.new()
	add_child(model)
	match kind:
		"glass":
			# Copper, silver and gold coins by value.
			var col := Color(0.78, 0.45, 0.26)
			if value >= 20:
				col = Color(0.95, 0.74, 0.28)
			elif value >= 5:
				col = Color(0.8, 0.82, 0.86)
			var r := 0.26 if value < 5 else (0.3 if value < 20 else 0.36)
			var coin := Toon.add(model, Toon.model("coin"), col, Vector3.ZERO, Vector3.ZERO, Vector3(r, r, r * 0.85))
			coin.material_override = Toon.mat(col, Color(col.r, col.g, col.b, 0.12))
			Toon.add(model, Toon.model("coin_star"), col.darkened(0.3), Vector3.ZERO, Vector3.ZERO, Vector3(r, r, r * 0.85))
			glint = MeshInstance3D.new()
			glint.mesh = FX._star_mesh()
			glint.material_override = FX._flash_mat(Color(1, 1, 1))
			glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			glint.position = Vector3(r * 0.45, r * 0.5, 0.12)
			glint.scale = Vector3.ONE * 0.01
			model.add_child(glint)
		"plank":
			# A lashed bundle of hull planks.
			for k in 3:
				Toon.add(model, Toon.box(Vector3(0.9, 0.08, 0.2)), Color(0.62, 0.47, 0.3).darkened(k * 0.06), Vector3(0, k * 0.09 - 0.09, (k - 1) * 0.06), Vector3(0, (k - 1) * 8, 0))
			for k in 2:
				Toon.add(model, Toon.box(Vector3(0.06, 0.32, 0.3)), Color(0.75, 0.66, 0.45), Vector3(-0.25 + k * 0.5, 0, 0))
		"bomb":
			Toon.add(model, Toon.sphere(0.28, 12, 6), Color(0.16, 0.18, 0.3))
			Toon.add(model, Toon.cyl(0.08, 0.1, 0.1, 8), Color(0.6, 0.62, 0.7), Vector3(0, 0.3, 0))
			Toon.add(model, Toon.sphere(0.06, 6, 3), Color(1.0, 0.8, 0.3), Vector3(0.05, 0.42, 0))
		"heart":
			# A fresh lime: keeps the scurvy off and the health up.
			var lime := Color(0.5, 0.78, 0.22)
			Toon.add(model, Toon.sphere(0.24, 12, 6), lime, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.85, 0.85))
			Toon.add(model, Toon.sphere(0.06, 6, 3), lime.darkened(0.3), Vector3(0.24, 0, 0))
			Toon.add(model, Toon.sphere(0.1, 8, 4), Color(0.25, 0.5, 0.18), Vector3(-0.2, 0.15, 0), Vector3(0, 0, 40), Vector3(1.4, 0.3, 0.7))
		"bottle":
			var glass_col := Color(0.45, 0.8, 0.55)
			Toon.add(model, Toon.cyl(0.22, 0.22, 0.6, 12), glass_col, Vector3(0, 0, 0), Vector3(0, 0, 80))
			Toon.add(model, Toon.cyl(0.08, 0.2, 0.2, 12), glass_col, Vector3(-0.38, 0.05, 0), Vector3(0, 0, 80))
			Toon.add(model, Toon.cyl(0.07, 0.07, 0.14, 8), Color(0.7, 0.5, 0.3), Vector3(-0.53, 0.08, 0), Vector3(0, 0, 80))
			Toon.add(model, Toon.box(Vector3(0.35, 0.18, 0.18)), Color(0.98, 0.95, 0.8), Vector3(0.02, 0, 0), Vector3(0, 0, -10))
			add_to_group("bottles")
			var glow := OmniLight3D.new()
			glow.light_color = Color(0.6, 1.0, 0.7)
			glow.omni_range = 4.0
			add_child(glow)
		"page":
			# A sheet of old paper that won't lie flat, with writing on both sides.
			add_to_group("pages")
			magnet = false
			var sheet := Toon.add(model, Toon.box(Vector3(0.46, 0.60, 0.012)), Color(0.95, 0.88, 0.70), Vector3.ZERO, Vector3(-14, 0, 8))
			for k in 7:
				Toon.add(sheet, Toon.box(Vector3(0.34 - 0.10 * float(k == 6) - 0.04 * float(k % 3 == 1), 0.018, 0.016)), Color(0.34, 0.26, 0.22), Vector3(-0.03 * float(k % 3 == 1) - 0.05 * float(k == 6), 0.21 - k * 0.066, 0))
			Toon.add(sheet, Toon.box(Vector3(0.13, 0.13, 0.0135)), Color(0.86, 0.76, 0.56), Vector3(0.19, 0.26, 0), Vector3(0, 0, 45))
			var pl := OmniLight3D.new()
			pl.light_color = Color(1.0, 0.86, 0.56)
			pl.omni_range = 3.2
			pl.light_energy = 0.9
			add_child(pl)
		"feather":
			add_to_group("feathers")
			var fm := Toon.add(model, Toon.sphere(0.3, 10, 5), Color(0.98, 0.98, 1.0), Vector3.ZERO, Vector3(0, 0, 25), Vector3(0.35, 1.5, 0.1))
			fm.material_override = Toon.mat(Color(0.98, 0.98, 1.0), Color(0.7, 0.9, 1.0, 0.5))
			Toon.add(model, Toon.sphere(0.12, 8, 4), Color(0.4, 0.75, 1.0), Vector3(0.12, 0.28, 0), Vector3(0, 0, 25), Vector3(0.6, 1.4, 0.3))
			Toon.add(model, Toon.cyl(0.015, 0.015, 0.9, 4), Color(0.85, 0.8, 0.7), Vector3(0, -0.05, 0.03), Vector3(0, 0, 25))
			var fl := OmniLight3D.new()
			fl.light_color = Color(0.75, 0.9, 1.0)
			fl.omni_range = 3.0
			fl.light_energy = 0.8
			add_child(fl)
		"pearl":
			magnet = false
			add_to_group("pearls")
			# A rough, dark lodestone wrapped in glowing rune bands, held in an iron cradle.
			Toon.add(model, Toon.sphere(0.5, 7, 4), Color(0.2, 0.22, 0.26), Vector3.ZERO, Vector3(12, 30, 8), Vector3(0.85, 1.15, 0.8))
			Toon.add(model, Toon.sphere(0.36, 6, 3), Color(0.26, 0.28, 0.32), Vector3(0.18, 0.25, -0.1), Vector3(40, 10, 0), Vector3(0.9, 1.0, 0.8))
			for k in 3:
				var band := TorusMesh.new()
				band.inner_radius = 0.43 - absf(k - 1) * 0.1
				band.outer_radius = band.inner_radius + 0.05
				band.rings = 16
				var bi := Toon.add(model, band, Color(0.4, 1.0, 0.85), Vector3(0, (k - 1) * 0.28, 0), Vector3(0, k * 40, 0), Vector3(1, 1, 0.9))
				bi.material_override = Toon.unshaded(Color(0.45, 1.0, 0.85))
			for k in 4:
				var ka := k * TAU / 4.0 + 0.4
				Toon.add(model, Toon.cyl(0.035, 0.035, 1.3, 5), Color(0.18, 0.18, 0.2), Vector3(cos(ka) * 0.5, 0.0, sin(ka) * 0.5), Vector3(0, -rad_to_deg(ka), 10))
			var cradle := TorusMesh.new()
			cradle.inner_radius = 0.48
			cradle.outer_radius = 0.56
			Toon.add(model, cradle, Color(0.18, 0.18, 0.2), Vector3(0, -0.5, 0))
			var light := OmniLight3D.new()
			light.light_color = Color(0.45, 1.0, 0.85)
			light.omni_range = 5.0
			light.light_energy = 0.6
			add_child(light)
			_build_beacon()
	t = randf() * TAU
	body_entered.connect(_on_body_entered)
	if beacon == null:
		add_to_group("bobbing")


func _build_beacon() -> void:
	## A shaft of light so the stone can be spotted from far off.
	beacon = Node3D.new()
	add_child(beacon)
	beacon_mat = ShaderMaterial.new()
	beacon_mat.shader = preload("res://shaders/beacon.gdshader")
	beacon_mat.set_shader_parameter("noise_tex", preload("res://shaders/sea_noise.png"))
	var cone := Toon.cyl(2.6, 0.55, 96.0, 24)
	cone.rings = 8
	cone.cap_top = false
	cone.cap_bottom = false
	var beam := MeshInstance3D.new()
	beam.mesh = cone
	beam.material_override = beacon_mat
	beam.position.y = 47.4
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.add_child(beam)
	beacon_ring = ShaderMaterial.new()
	beacon_ring.shader = preload("res://shaders/pulse_ring.gdshader")
	var disc := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(5.0, 5.0)
	disc.mesh = pm
	disc.material_override = beacon_ring
	disc.position.y = -0.62
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.add_child(disc)
	var motes := CPUParticles3D.new()
	motes.amount = 14
	motes.lifetime = 3.6
	motes.preprocess = 3.6
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	motes.emission_ring_axis = Vector3.UP
	motes.emission_ring_radius = 0.9
	motes.emission_ring_inner_radius = 0.4
	motes.emission_ring_height = 0.6
	motes.direction = Vector3.UP
	motes.spread = 6.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 2.0
	motes.initial_velocity_max = 3.4
	motes.orbit_velocity_min = 0.0
	motes.tangential_accel_min = 0.5
	motes.tangential_accel_max = 1.2
	motes.scale_amount_min = 0.5
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0))
	fade.add_point(Vector2(0.2, 1))
	fade.add_point(Vector2(1, 0))
	motes.scale_amount_curve = fade
	var q := QuadMesh.new()
	q.size = Vector2(0.2, 0.2)
	q.material = Toon.soft(Color(0.7, 1.0, 0.9, 0.9))
	motes.mesh = q
	motes.visibility_range_end = 90.0
	beacon.add_child(motes)


func _update_beacon() -> void:
	beacon.visible = main.state != "title"
	if not beacon.visible or main.player == null:
		return
	var d: float = main.player.global_position.distance_to(global_position)
	var s := lerpf(0.62, 1.0, main.night) * smoothstep(5.0, 17.0, d)
	beacon_mat.set_shader_parameter("strength", s)
	beacon_ring.set_shader_parameter("strength", lerpf(0.55, 0.9, main.night))


func pop_from(start: Vector3) -> void:
	# Used for enemy drops: hop out of the defeated foe.
	position = start
	var target := start + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
	var tw := create_tween()
	tw.tween_property(self, "position:x", target.x, 0.5)
	tw.parallel().tween_property(self, "position:z", target.z, 0.5)


func _process(delta: float) -> void:
	if collected:
		return
	t += delta
	if beacon:
		_update_beacon()
	model.rotation.y += delta * (1.0 if kind == "pearl" or kind == "bottle" or kind == "feather" or kind == "page" else 2.5)
	model.position.y = sin(t * 2.5) * 0.15 + 0.5
	if glint:
		glint.scale = Vector3.ONE * (0.01 + pow(maxf(sin(t * 1.7), 0.0), 24.0) * 0.32)
	if carried:
		return
	if floating:
		global_position.y = main.wave_height(global_position.x, global_position.z) - 0.1
	if magnet and main.player:
		var range_ := 6.0 if main.player.in_boat else 3.0
		var d: Vector3 = main.player.global_position + Vector3.UP * 0.8 - global_position
		if d.length() < range_:
			global_position += d.normalized() * minf(d.length(), 12.0 * delta)


func _on_body_entered(body: Node) -> void:
	if collected or body != main.player:
		return
	if kind == "heart" and main.player.health >= main.player.max_health:
		return
	collected = true
	if beacon:
		beacon.visible = false
	remove_from_group("pearls")
	remove_from_group("bottles")
	remove_from_group("feathers")
	remove_from_group("pages")
	main.collect(self)
	var tw := create_tween()
	tw.tween_property(model, "scale", Vector3.ONE * 1.6, 0.08)
	tw.tween_property(model, "scale", Vector3.ZERO, 0.12)
	tw.tween_callback(queue_free)
