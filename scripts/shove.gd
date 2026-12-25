extends Node
## Q. A good hard shove. It doesn't hurt much by itself: it's what's behind them that does the work.
## The sea, a wall, a keg, a fire, or somebody else. Catch one with his arm up and he drops whatever
## was in it.

const FX = preload("res://scripts/fx.gd")
const RopeScript = preload("res://scripts/rope.gd")
const REACH := 2.5
const REST := 0.75
const FLIGHT := 0.55

var main: Node
var cool := 0.0
var going: Array = []          # [who, which way, how long, how hard, home_radius as it was, hit already]


func ready_() -> bool:
	var p: Node3D = main.player
	return cool <= 0.0 and main.state == "play" and p.controls_enabled and p.input_lock <= 0.0 and not p.swimming and not p.diving and not p.riding and p.cart == null and p.roll_timer <= 0.0 and p.health > 0 and not main.rope.busy()


func press() -> void:
	if not ready_():
		return
	cool = REST
	var p: CharacterBody3D = main.player
	var foe := _in_front(p)
	if foe != null:
		var to: Vector3 = (foe.global_position - p.global_position) * Vector3(1, 0, 1)
		if to.length() > 0.05:
			p.facing = to.normalized()
	p.start_shove()
	main.play_sfx("swing")
	get_tree().create_timer(0.09).timeout.connect(func():
		if p.health > 0 and main.state == "play":
			_land(p))


func _in_front(p: Node3D) -> Node3D:
	var best: Node3D = null
	var low := 9.0
	for e in _shovable():
		var to: Vector3 = (e.global_position - p.global_position) * Vector3(1, 0, 1)
		var d := to.length()
		if d < REACH + 0.9 + _wide(e) * 0.4 and d > 0.01 and p.facing.dot(to / d) > 0.1 and absf(e.global_position.y - p.global_position.y) < 2.2:
			var s: float = d - p.facing.dot(to / d)
			if s < low:
				low = s
				best = e
	return best


func _shovable() -> Array:
	return get_tree().get_nodes_in_group("hittable").filter(func(e): return e is CharacterBody3D and e.get("dead") != true) + get_tree().get_nodes_in_group("loose")


static func _wide(e: Node3D) -> float:
	return float(e.get("size") if e.get("size") != null else 1.0)


func _land(p: Node3D) -> void:
	var any := false
	for e in _shovable():
		if not is_instance_valid(e):
			continue
		var to: Vector3 = (e.global_position - p.global_position) * Vector3(1, 0, 1)
		var d := to.length()
		if d > REACH + _wide(e) * 0.45 or absf(e.global_position.y - p.global_position.y) > 2.2 or (d > 0.4 and p.facing.dot(to / d) < 0.35):
			continue
		any = true
		push(e, (p.facing * 0.7 + (to / maxf(d, 0.05)) * 0.3).normalized(), 1.0)
	if any:
		main.play_sfx("hit")
		main.shake_camera(0.16)
		FX.shock_ring(main, p.global_position + p.facing * 1.2 + Vector3.UP * 0.9, 0.5)


func push(e: Node3D, dir: Vector3, hard: float, by_blade := false) -> void:
	## Off they go. The bigger they are the less they do. By_blade: they've been hit already, this is only the going.
	if e.has_method("shoved"):
		e.shoved(dir, hard * main.works.shove())
		return
	if e.is_in_group("loose"):
		going.append([e, dir, FLIGHT, 9.0 * hard, 0.0, false])
		return
	if e.get("truce") == true:
		main.lease.provoke(e)
	if not by_blade:
		main.renown.count("shoves")
	var wide := _wide(e)
	var arm_up: bool = not by_blade and e.has_method("off_guard") and e.off_guard()
	if by_blade:
		pass
	elif arm_up:
		main.renown.on_counter()
		main.might.strike(e, dir, 3.0, "shove")
		main.hitmarks.shout(["BUTTERFINGERS", "NOT LIKE THAT", "OFF BALANCE", "TOO SLOW"][randi() % 4], e.global_position + Vector3.UP * (1.6 + wide))
	else:
		main.might.strike(e, dir, 0.6, "shove")
	if not is_instance_valid(e) or e.get("dead") == true:
		return
	var weight := 0.14 if e.has_node("Guard") and wide > 1.3 else clampf(1.25 - wide * 0.45, 0.12, 1.0)
	if e.get("moored") == true or weight < 0.13:
		return
	if e.get("health") != null and "hurt" in e:
		e.hurt = maxf(e.hurt, 0.42 * weight + 0.1)
	var was: float = float(e.get("home_radius") if e.get("home_radius") != null else 0.0)
	for g in going:
		if g[0] == e:
			was = g[4]
			going.erase(g)
			break
	if was > 0.0:
		e.home_radius = was + 40.0
	if "velocity" in e:
		e.velocity = Vector3.UP * 3.4 * weight
	going.append([e, dir, FLIGHT, (12.5 if arm_up else 11.0) * hard * weight * main.works.shove(), was, false])


func _physics_process(delta: float) -> void:
	cool = maxf(cool - delta, 0.0)
	for g in going.duplicate():
		var e: Variant = g[0]
		if not is_instance_valid(e) or e.get("dead") == true:
			going.erase(g)
			continue
		g[2] -= delta
		var k := clampf(g[2] / FLIGHT, 0.0, 1.0)
		var step: Vector3 = g[1] * g[3] * (0.35 + 0.65 * k) * delta
		if g[2] <= -0.9 or (g[2] <= 0.0 and (not e is CharacterBody3D or e.is_on_floor() or float(g[3]) < 4.0)):
			_settle(g)
			continue
		if g[2] > 0.0:
			_carry(g, e, step)


func _over(e: CharacterBody3D, dir: Vector3) -> bool:
	## A rail's only waist high. So's a waist.
	if _wide(e) > 1.4:
		return false
	var from: Vector3 = e.global_position + Vector3.UP * 1.45
	if not e.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * 1.5, 1)).is_empty():
		return false
	e.global_position += Vector3.UP * 1.2 + dir * 0.25
	e.velocity = Vector3.UP * 2.6 + dir * 5.0
	main.renown.count("overboard")
	main.hitmarks.shout(["MIND THE EDGE", "GOODBYE", "OVER YOU GO", "WRONG BOAT"][randi() % 4], e.global_position + Vector3.UP * 1.6)
	return true


func _settle(g: Array) -> void:
	going.erase(g)
	var e: Node3D = g[0]
	if float(g[4]) > 0.0:
		# Wherever he's ended up, that's where he lives now.
		var off: Vector3 = (e.global_position - e.home) * Vector3(1, 0, 1)
		e.home_radius = maxf(float(g[4]), minf(off.length() + 1.0, float(g[4]) + 12.0))


func _carry(g: Array, e: Node3D, step: Vector3) -> void:
	var at: Vector3 = e.global_position
	var fast: float = g[3]
	if e is CharacterBody3D:
		var hit: KinematicCollision3D = RopeScript.shift(e, step)
		if hit != null and absf(hit.get_normal().dot(g[1])) > 0.5 and fast > 4.0 and not g[5] and _over(e, g[1]):
			g[2] = maxf(g[2], 0.34)
			return
		if hit != null and absf(hit.get_normal().dot(g[1])) > 0.5 and fast > 6.0 and not g[5]:
			g[5] = true
			g[2] = 0.0
			_crunch(e, "CRUNCH", 2.0)
			return
	else:
		main.rope._drag(e, step)
	if fast < 4.0:
		return
	for o in get_tree().get_nodes_in_group("hittable"):
		if o == e or not o is CharacterBody3D or o.get("dead") == true or o.get("truce") == true:
			continue
		var d: Vector3 = (o.global_position - at) * Vector3(1, 0, 1)
		if d.length() < 0.95 + 0.3 * _wide(o) and absf(o.global_position.y - at.y) < 1.6 and d.normalized().dot(g[1]) > 0.0 and not g[5]:
			g[5] = true
			g[3] *= 0.35
			_crunch(e, "", 1.0)
			_crunch(o, ["SKITTLES", "SORRY", "BOTH OF YOU"][randi() % 3], 1.5)
			push.call_deferred(o, g[1], 0.7)
			main.renown.count("skittles")
			return
	for k in get_tree().get_nodes_in_group("kegs"):
		if k != e and is_instance_valid(k) and k.global_position.distance_to(at) < 1.5:
			k.light_up()
			return
	for f in get_tree().get_nodes_in_group("cleats"):
		if f.has_method("alight") and f.alight() and f.global_position.distance_to(at) < 1.6 and not g[5]:
			g[5] = true
			if e.is_in_group("kegs"):
				e.light_up()
			else:
				main.spawn_burst(at + Vector3.UP, Color(1.0, 0.6, 0.2), 18, 0.14)
				main.might.strike(e, g[1], 3.0, "bomb")
				main.hitmarks.shout("HOT", at + Vector3.UP * 2.0)
			return


func _crunch(e: Node3D, say: String, much: float) -> void:
	if "hurt" in e:
		e.hurt = 0.0
	main.might.strike(e, Vector3.ZERO, much, "shove")
	main.play_sfx("hit")
	main.spawn_burst(e.global_position + Vector3.UP, Color(1, 0.95, 0.6), 12, 0.12)
	if is_instance_valid(e) and e.get("dead") != true and e.has_method("tripped"):
		e.tripped()
	if say != "":
		main.hitmarks.shout(say, e.global_position + Vector3.UP * 2.2)
	main.shake_camera(0.2)
