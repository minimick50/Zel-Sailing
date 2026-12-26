extends CharacterBody3D
## A Wrecker: a salvage-raider with a long musket. Keeps its distance, takes aim
## (a red sight line gives it away), then fires. Shoots at your boat too.
## Dodge sideways, roll, or block with your shield. Up close it's clumsy.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const Fighter = preload("res://scripts/fighter.gd")

var main: Node
var player: Node3D
var home := Vector3.ZERO
var home_radius := 10.0
var size := 1.0
var health := 4
var dead := false
var mode := "idle"
var timer := 1.5
var face := Vector3(0, 0, -1)
var hurt := 0.0
var aim_at := Vector3.ZERO
var visual: Node3D
var body: Node3D
var sight: MeshInstance3D
var stars: Node3D
var on_down := Callable()
var truce := false              # stood by a flag, being paid by the hour

const RANGE := 30.0
const BOAT_RANGE := 26.0


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	if not truce:
		add_to_group("enemies")
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.88
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	body = Fighter.make(visual, "wrecker", "musket")
	sight = MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.03, 0.03, 1.0)
	sight.mesh = sm
	sight.material_override = Toon.unshaded(Color(1.0, 0.2, 0.15, 0.55), true)
	sight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sight.visible = false
	main.add_child.call_deferred(sight)
	stars = Node3D.new()
	stars.position = Vector3(0, 2.25, 0)
	stars.visible = false
	visual.add_child(stars)
	for i in 3:
		var a := i * TAU / 3.0
		Toon.add(stars, Toon.sphere(0.1, 8, 4), Color(1.0, 0.95, 0.4), Vector3(cos(a) * 0.35, 0, sin(a) * 0.35))
	timer = randf_range(1.0, 2.5)


func _target() -> Node3D:
	if main.state != "play" or player.health <= 0 or truce:
		return null
	if player.in_boat:
		var b: Node3D = main.boat
		if b.global_position.distance_to(global_position) < BOAT_RANGE:
			return b
		return null
	var off: Vector3 = player.global_position - home
	off.y = 0.0
	if off.length() < home_radius + 4.0 and player.global_position.distance_to(global_position) < RANGE:
		return player
	return null


func _physics_process(delta: float) -> void:
	if dead:
		return
	hurt = maxf(hurt - delta, 0.0)
	velocity.y -= 24.0 * delta
	timer -= delta
	var tgt := _target()
	var move := Vector3.ZERO
	match mode:
		"idle":
			sight.visible = false
			if tgt != null:
				var to: Vector3 = tgt.global_position - global_position
				to.y = 0.0
				face = face.slerp(to.normalized(), clampf(6.0 * delta, 0.0, 1.0)).normalized() if to.length() > 0.1 else face
				# Keep a musket's length away: back off if you rush in, close in if you hang back.
				if tgt == player:
					if to.length() < 6.5:
						move = -to.normalized()
					elif to.length() > 15.0:
						move = to.normalized()
				if timer <= 0.0:
					mode = "aim"
					timer = 1.15
			elif timer <= 0.0:
				timer = randf_range(1.0, 2.0)
		"aim":
			if tgt == null:
				mode = "idle"
				timer = 1.0
			else:
				aim_at = tgt.global_position + Vector3.UP * (1.0 if tgt == player else 1.2)
				var to2: Vector3 = aim_at - global_position
				to2.y = 0.0
				face = face.slerp(to2.normalized(), clampf(10.0 * delta, 0.0, 1.0)).normalized()
				_show_sight(timer)
				if timer <= 0.0:
					_fire(tgt)
					mode = "reload"
					timer = randf_range(1.8, 2.6)
		"reload":
			sight.visible = false
			if tgt == player:
				var to3: Vector3 = player.global_position - global_position
				to3.y = 0.0
				if to3.length() < 5.0:
					move = -to3.normalized() * 0.8
			if timer <= 0.0:
				mode = "idle"
				timer = randf_range(0.6, 1.6)
		"staggered":
			sight.visible = false
			if timer <= 0.0:
				mode = "idle"
				stars.visible = false
				timer = 1.0
	# Stay on the island.
	var from_home := global_position - home
	from_home.y = 0.0
	if from_home.length() > home_radius * 0.85 and move.dot(from_home) > 0.0:
		move -= from_home.normalized() * move.dot(from_home.normalized())
	if hurt <= 0.0:
		velocity.x = move.x * 3.2
		velocity.z = move.z * 3.2
	else:
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	main.might.step(self)
	visual.rotation.y = atan2(-face.x, -face.z)
	if mode == "aim":
		var up := aim_at - (global_position + Vector3.UP * 1.35)
		body.pitch = atan2(up.y, maxf(Vector2(up.x, up.z).length(), 0.5))
	var act := str({"aim": "aim", "reload": "reload", "staggered": "stagger"}.get(mode, "idle"))
	body.animate(delta, act, Vector2(velocity.x, velocity.z).length() if hurt <= 0.0 else 0.0)
	if stars.visible:
		stars.rotation.y += delta * 6.0
	body.flash(Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0)))
	if global_position.y < -4.0:
		_die(false)


func _show_sight(left: float) -> void:
	var from: Vector3 = body.muzzle_position()
	var d := aim_at - from
	if d.length() < 0.5:
		sight.visible = false
		return
	sight.visible = fmod(left, 0.2) > 0.05 or left > 0.45
	sight.global_position = from + d * 0.5
	sight.look_at(aim_at, Vector3.UP)
	sight.scale = Vector3(1, 1, d.length())


func _fire(tgt: Node3D) -> void:
	sight.visible = false
	var from: Vector3 = body.muzzle_position()
	var dir: Vector3 = (aim_at - from).normalized()
	main.play_sfx("boom")
	FX.muzzle(main, from, dir, Color(1.0, 0.72, 0.30), 0.85)
	var ball := MusketBall.new()
	ball.main = main
	ball.velocity = dir * 32.0
	ball.at_boat = tgt != player
	main.add_child(ball)
	ball.global_position = from


func off_guard() -> bool:
	return false


func tripped() -> void:
	if dead:
		return
	mode = "staggered"
	timer = 1.6
	stars.visible = true
	sight.visible = false
	hurt = 0.3


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	if truce:
		main.lease.provoke(self)
	health -= dmg
	hurt = 0.35
	velocity = dir * 7.0 + Vector3.UP * 3.0
	if mode == "aim":
		mode = "reload"
		timer = 1.2
		sight.visible = false
	main.spawn_burst(global_position + Vector3.UP * 1.0, Color(1, 0.95, 0.5), 10, 0.12)
	if health <= 0:
		_die(true)


func _die(drop: bool) -> void:
	if dead:
		return
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	if is_instance_valid(sight):
		sight.queue_free()
	main.spawn_burst(global_position + Vector3.UP * 0.9, Color(0.6, 0.55, 0.45), 24, 0.2)
	if drop:
		main.enemy_drop(global_position + Vector3.UP * 0.6, 1.3)
	main.play_sfx("pop")
	if on_down.is_valid():
		on_down.call()
	var tw := create_tween()
	tw.tween_property(visual, "rotation:x", 1.4, 0.3)
	tw.parallel().tween_property(visual, "scale", Vector3(1.1, 0.25, 1.1), 0.35)
	tw.tween_callback(queue_free)


func _exit_tree() -> void:
	if is_instance_valid(sight):
		sight.queue_free()


class MusketBall extends Node3D:
	var main: Node
	var velocity := Vector3.ZERO
	var at_boat := false
	var life := 1.4
	var turned := false        # off the Keeper's Pane, and on its way home

	func _ready() -> void:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.08
		sm.height = 0.16
		mi.mesh = sm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.85, 0.5)
		mi.material_override = m
		add_child(mi)

	func _physics_process(delta: float) -> void:
		life -= delta
		var from := global_position
		var to := from + velocity * delta
		var p: Node3D = main.player
		if turned:
			for e in get_tree().get_nodes_in_group("hittable"):
				if e.is_in_group("enemies") and (e.global_position + Vector3.UP * 1.0).distance_to(to) < 1.1:
					main.might.strike(e, velocity.normalized() * Vector3(1, 0, 1), 5.0, "shove")
					queue_free()
					return
		elif at_boat:
			var b: Node3D = main.boat
			if to.distance_to(b.global_position + Vector3.UP * 0.8) < 2.2:
				if p.in_boat:
					main.sea_bite(velocity.normalized())
				queue_free()
				return
		else:
			var chest: Vector3 = p.global_position + Vector3.UP * 1.0
			var seg := to - from
			var along := clampf((chest - from).dot(seg.normalized()), 0.0, seg.length())
			if (from + seg.normalized() * along).distance_to(chest) < 0.6:
				if p.take_damage(2, Vector3(velocity.x, 0, velocity.z).normalized()) and main.has_pane:
					turned = true
					velocity = -velocity
					life = 1.4
					return
				queue_free()
				return
		var q := PhysicsRayQueryParameters3D.create(from, to, 1)
		var res := get_world_3d().direct_space_state.intersect_ray(q)
		if not res.is_empty() or life <= 0.0 or to.y < main.wave_height(to.x, to.z) - 0.2:
			main.spawn_burst(to, Color(0.8, 0.78, 0.72), 6, 0.08)
			queue_free()
			return
		global_position = to
