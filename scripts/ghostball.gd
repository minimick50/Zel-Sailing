extends Node3D
## Phantom Ship cannonball: lobs toward where the boat is heading.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var velocity := Vector3.ZERO
var life := 6.0
var skull: MeshInstance3D


func _ready() -> void:
	# A grinning skull with its hair on fire.
	skull = MeshInstance3D.new()
	skull.mesh = Toon.model("ghost_shot")
	skull.material_override = _bone()
	skull.scale = Vector3.ONE * 1.35
	skull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(skull)
	for q in [[26, 0.55, 1.15, Color(0.32, 1.0, 0.62, 0.75)], [12, 1.3, 0.9, Color(0.10, 0.45, 0.36, 0.40)]]:
		var p := CPUParticles3D.new()
		p.local_coords = false
		p.amount = q[0]
		p.lifetime = q[1]
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.22
		p.direction = Vector3.UP
		p.spread = 40.0
		p.gravity = Vector3(0, 2.0, 0)
		p.initial_velocity_max = 0.8
		var c := Curve.new()
		c.add_point(Vector2(0, 1.0))
		c.add_point(Vector2(1, 0.0))
		p.scale_amount_curve = c
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * float(q[2])
		quad.material = Toon.soft(q[3])
		p.mesh = quad
		add_child(p)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.4, 1.0, 0.7)
	glow.light_energy = 1.6
	glow.omni_range = 7.0
	add_child(glow)


static var _bone_mat: ShaderMaterial


static func _bone() -> ShaderMaterial:
	if _bone_mat == null:
		var cols: Array = []
		for i in 16:
			cols.append(Color(0.72, 1.0, 0.84, 1.35) if i == 6 else Color(0.02, 0.16, 0.11))
		_bone_mat = Toon.mat_pal(cols)
		_bone_mat.set_shader_parameter("can_fade", false)
	return _bone_mat


func _physics_process(delta: float) -> void:
	life -= delta
	velocity.y -= 11.0 * delta
	global_position += velocity * delta
	skull.rotation = Vector3(atan2(velocity.y, Vector2(velocity.x, velocity.z).length()), atan2(-velocity.x, -velocity.z), sin(life * 9.0) * 0.3)
	var tgt: Node3D = main.boat if main.player.in_boat else main.player
	var d: Vector3 = tgt.global_position + Vector3.UP * 0.8 - global_position
	if d.length() < 2.2:
		main.sea_bite(Vector3(velocity.x, 0, velocity.z).normalized())
		main.spawn_burst(global_position, Color(0.5, 1.0, 0.75), 22, 0.22)
		main.play_sfx("hit")
		queue_free()
		return
	if global_position.y < main.wave_height(global_position.x, global_position.z) or life <= 0.0:
		main.spawn_burst(global_position, Color(0.7, 1.0, 0.85), 16, 0.22)
		main.play_sfx("splash")
		queue_free()
