extends CharacterBody3D
## One of your hands in a boarding fight. Picks the nearest foe, trades blows,
## and never quite gets killed.

const Fighter = preload("res://scripts/fighter.gd")

var main: Node
var who := "bex"
var foe: Node3D
var body: Node3D
var visual: Node3D
var face := Vector3(0, 0, -1)
var swing := 0.0
var wind := 0.0
var down := 0.0
var t := 0.0
var leash := Vector3.ZERO


func _ready() -> void:
	add_to_group("allies")
	collision_layer = 0
	collision_mask = 1 | 64
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.6
	cs.shape = cap
	cs.position.y = 0.8
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	body = Fighter.make(visual, who, "cutlass")
	swing = randf_range(0.4, 1.2)


func _physics_process(delta: float) -> void:
	t += delta
	swing = maxf(swing - delta, 0.0)
	velocity.y -= 24.0 * delta
	var act := "idle"
	var move := Vector3.ZERO
	if down > 0.0:
		down -= delta
		act = "stagger"
	else:
		if foe == null or not is_instance_valid(foe) or foe.dead:
			foe = _nearest()
		if foe != null:
			var to: Vector3 = foe.global_position - global_position
			to.y = 0.0
			face = face.slerp(to.normalized(), clampf(delta * 8.0, 0.0, 1.0)) if to.length() > 0.1 and face.dot(to.normalized()) > -0.98 else to.normalized()
			if wind > 0.0:
				wind -= delta
				act = "windup"
				if wind <= 0.0:
					act = "slash"
					swing = randf_range(1.3, 1.9)
					main.play_sfx("swing")
					if to.length() < 2.6:
						foe.hurt = 0.0
						main.might.strike(foe, to.normalized(), 2 if randf() < 0.35 else 1, "ally")
			elif to.length() > 1.9:
				move = to.normalized() * 3.8
			elif swing <= 0.0:
				wind = 0.45
			elif swing > 1.1:
				act = "slash"
		else:
			act = "roar" if sin(t * 0.7) > 0.3 else "idle"
			var back := leash - global_position
			back.y = 0.0
			if back.length() > 2.5:
				move = back.normalized() * 2.5
				face = move.normalized()
				act = "idle"
	velocity.x = move_toward(velocity.x, move.x, 30.0 * delta)
	velocity.z = move_toward(velocity.z, move.z, 30.0 * delta)
	move_and_slide()
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(12.0 * delta, 0.0, 1.0))
	body.animate(delta, act, Vector2(velocity.x, velocity.z).length())


func _nearest() -> Node3D:
	var best: Node3D = null
	var bd := 14.0
	for e in get_tree().get_nodes_in_group("boarders"):
		if is_instance_valid(e) and not e.dead:
			var d: float = e.global_position.distance_to(global_position)
			if d < bd:
				bd = d
				best = e
	return best
