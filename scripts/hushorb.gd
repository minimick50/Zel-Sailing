extends Node3D
## The light a Hushlight lets go of. It isn't fast, but it does follow.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var shooter: Node3D
var velocity := Vector3.ZERO
var tint := Color(0.62, 1.0, 0.86)
var cold := false
var reflected := false
var life := 6.5
var t := 0.0
var core: MeshInstance3D
var halo: MeshInstance3D


func _ready() -> void:
	add_to_group("projectiles")
	core = MeshInstance3D.new()
	core.mesh = Toon.sphere(0.17, 12, 7)
	core.material_override = Toon.unshaded(tint.lerp(Color.WHITE, 0.6))
	add_child(core)
	halo = MeshInstance3D.new()
	halo.mesh = Toon.sphere(0.36, 14, 8)
	halo.material_override = Toon.unshaded(Color(tint.r, tint.g, tint.b, 0.35), true)
	add_child(halo)
	for m in [core, halo]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := OmniLight3D.new()
	l.light_color = tint
	l.omni_range = 3.5
	l.light_energy = 1.4
	add_child(l)


func reflect(dir: Vector3) -> void:
	if reflected:
		return
	reflected = true
	life = 3.0
	velocity = dir * 17.0
	main.play_sfx("hit")


func _physics_process(delta: float) -> void:
	t += delta
	life -= delta
	halo.scale = Vector3.ONE * (1.0 + 0.16 * sin(t * 11.0))
	var p: Node3D = main.player
	var goal: Vector3 = p.global_position + Vector3.UP * 0.9
	if reflected and is_instance_valid(shooter):
		goal = shooter.global_position + Vector3.UP * 1.35
	var to := goal - global_position
	if reflected:
		if is_instance_valid(shooter):
			velocity = velocity.lerp(to.normalized() * 17.0, clampf(6.0 * delta, 0.0, 1.0))
		for e in get_tree().get_nodes_in_group("hittable"):
			var d: Vector3 = e.global_position + Vector3.UP * float(e.get_meta("hit_offset", 0.5 * e.size)) - global_position
			if d.length() < 0.7 + e.size * 0.5:
				main.might.strike(e, velocity.normalized() * Vector3(1, 0, 1), 3, "counter")
				_pop()
				return
	else:
		# It can turn, but not sharply: step aside late and it sails by.
		velocity = velocity.move_toward(to.normalized() * 4.8, 7.0 * delta)
		if to.length() < 0.75 and not p.in_boat:
			var push := velocity * Vector3(1, 0, 1)
			if p.blocks(push) and p.invuln <= 0.0:
				p.block_flash = 0.25
				main.play_sfx("clang")
				reflect(p.facing)
				return
			p.take_damage(1, push)
			if cold:
				p.slowed = 2.5 if main.galley.gives("proof", 0.0) < 1.0 else 0.0
			_pop()
			return
	var from := global_position
	global_position += velocity * delta
	if life <= 0.0 or not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, global_position, 1)).is_empty():
		_pop()


func _pop() -> void:
	main.spawn_burst(global_position, tint, 14, 0.12)
	main.play_sfx("ice" if cold else "pop")
	queue_free()
