extends CharacterBody3D
## Somebody on your side: one of your hands, or a villager who's had enough. Picks the nearest foe, trades blows,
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
var look := {}
var gear := "cutlass"
var mate := false              # one of yours, and goes where you go
var slot := 0
var told_to := 0.0             # you pointed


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
	body = Fighter.make(visual, who, gear, look)
	swing = randf_range(0.4, 1.2)


func _physics_process(delta: float) -> void:
	t += delta
	swing = maxf(swing - delta, 0.0)
	told_to = maxf(told_to - delta, 0.0)
	velocity.y -= 24.0 * delta
	var act := "idle"
	var move := Vector3.ZERO
	if down > 0.0:
		down -= delta
		act = "stagger"
	else:
		if foe == null or not is_instance_valid(foe) or foe.dead:
			foe = _nearest()
		if mate and foe != null and told_to <= 0.0 and foe.global_position.distance_to(leash) > 13.0:
			foe = null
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
				move = to.normalized() * (5.4 if mate else 3.8)
			elif swing <= 0.0:
				wind = 0.45
			elif swing > 1.1:
				act = "slash"
		else:
			act = "roar" if sin(t * 0.7) > 0.3 and not mate else "idle"
			var back := leash - global_position
			back.y = 0.0
			if back.length() > (1.1 if mate else 2.5):
				move = back.normalized() * (clampf(back.length() * 1.6, 2.0, 7.4) if mate else 2.5)
				face = move.normalized()
				act = "idle"
	move = _round(move, delta)
	velocity.x = move_toward(velocity.x, move.x, 30.0 * delta)
	velocity.z = move_toward(velocity.z, move.z, 30.0 * delta)
	main.might.step(self)
	if mate and is_on_wall() and is_on_floor() and move.length() > 1.0:
		velocity.y = 7.4
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(12.0 * delta, 0.0, 1.0))
	body.animate(delta, act, Vector2(velocity.x, velocity.z).length())


var bump := 0.0        # how long it's been walking into something
var round_t := 0.0     # and how long it's got left of going round it
var side := 1.0
var tries := 0


func _round(move: Vector3, delta: float) -> Vector3:
	## There's a table in the way. One way round it, then the other, and further each time.
	if move.length() < 1.0:
		bump = 0.0
		tries = 0
		return move
	if round_t > 0.0:
		round_t -= delta
		return move.rotated(Vector3.UP, side * (1.35 if is_on_wall() else 0.75))
	var going := Vector2(velocity.x, velocity.z).length()
	if is_on_wall() and going < move.length() * 0.55:
		bump += delta
	else:
		bump = maxf(bump - delta * 0.5, 0.0)
		if bump <= 0.0:
			tries = 0
	if bump > 0.3:
		bump = 0.15
		side = -side if tries > 0 else (1.0 if get_instance_id() % 2 == 0 else -1.0)
		tries += 1
		round_t = 0.45 + 0.35 * mini(tries, 5)
	return move


func _nearest() -> Node3D:
	var best: Node3D = null
	var bd := 14.0
	var list: Array = get_tree().get_nodes_in_group("boarders")
	if mate:
		bd = 9.0
		list = list + get_tree().get_nodes_in_group("enemies")
	for e in list:
		if is_instance_valid(e) and e.get("dead") != true and "hurt" in e and absf(e.global_position.y - global_position.y) < 3.0:
			var d: float = e.global_position.distance_to(global_position)
			if d < bd:
				bd = d
				best = e
	return best
