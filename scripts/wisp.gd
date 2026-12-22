extends Node3D
## A stray lamp-flame. Wild ones dart away until you corner them or knock them
## silly; a caught one rides on your shoulder until it reaches a lantern (or you
## get hurt). A tame one leads you to things you've missed.

const Beasts = preload("res://scripts/beasts.gd")

var main: Node
var home := Vector3.ZERO
var mode := "wild"        # wild, dazed, carried, lamp, tame
var size := 0.5
var t := 0.0
var daze := 0.0
var slip := 0.0
var goal := Vector3.ZERO
var hurt := 0.0
var last_hp := 0
var lamp_at := Vector3.ZERO
var flame: MeshInstance3D
var light: OmniLight3D
var seek_t := 3.0
var lead := Vector3.ZERO
var lead_t := 0.0
var mire: Node3D


func _ready() -> void:
	t = randf() * 20.0
	flame = Beasts.mire(self, "wisp_flame", Vector3.ZERO, 0.0, 1.25)
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.80, 0.42)
	light.omni_range = 6.0
	light.light_energy = 1.1
	add_child(light)
	var sparks := CPUParticles3D.new()
	sparks.amount = 14
	sparks.lifetime = 0.9
	sparks.local_coords = false
	sparks.gravity = Vector3(0, 0.7, 0)
	sparks.spread = 180.0
	sparks.initial_velocity_max = 0.35
	sparks.scale_amount_min = 0.3
	sparks.scale_amount_max = 1.0
	var q := QuadMesh.new()
	q.size = Vector2(0.10, 0.10)
	q.material = Beasts.Toon.soft(Color(1.0, 0.85, 0.5, 0.9))
	sparks.mesh = q
	add_child(sparks)
	if mode == "wild":
		add_to_group("hittable")
		set_meta("hit_offset", 0.1)
		goal = home
	last_hp = main.player.health


func _process(delta: float) -> void:
	t += delta
	hurt = maxf(hurt - delta, 0.0)
	slip = maxf(slip - delta, 0.0)
	var p: Node3D = main.player
	var bob := sin(t * 2.6) * 0.12
	var flick := 1.0 + 0.08 * sin(t * 17.0) + 0.05 * sin(t * 29.0)
	flame.scale = Vector3(1.25, 1.25 * flick, 1.25)
	light.light_energy = 1.1 * flick
	match mode:
		"wild":
			var to: Vector3 = global_position - p.global_position
			to.y = 0.0
			var pace := 1.4
			if slip > 0.0:
				pace = 9.0
				goal = home
			elif to.length() < 4.6 and not p.in_boat:
				pace = 5.6
				goal = global_position + to.normalized() * 3.0 + Vector3(-to.z, 0, to.x).normalized() * sin(t * 1.7) * 2.4
			elif global_position.distance_to(goal) < 0.6:
				goal = home + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
			var off := goal - home
			off.y = 0.0
			if off.length() > 4.2:
				goal = home + off.normalized() * 4.2
			var spot := Vector3(goal.x, home.y + bob, goal.z)
			global_position = global_position.move_toward(spot, pace * delta)
			_face(goal - global_position, delta)
			if slip <= 0.0 and to.length() < 1.15 and absf(p.global_position.y + 1.0 - global_position.y) < 1.8 and mire.carried == null:
				_catch()
		"dazed":
			daze -= delta
			flame.rotation.y += delta * 11.0
			var d: Vector3 = global_position - (p.global_position + Vector3.UP)
			if d.length() < 1.7 and mire.carried == null:
				_catch()
			elif daze <= 0.0:
				mode = "wild"
				goal = home
		"carried":
			var at: Vector3 = p.global_position + Vector3(sin(t * 1.9) * 0.65, 1.85 + bob, cos(t * 1.9) * 0.65)
			global_position = global_position.lerp(at, clampf(9.0 * delta, 0.0, 1.0))
			_face(p.facing, delta)
			if p.health < last_hp or p.in_boat or global_position.distance_to(home) > 60.0:
				_escape()
			last_hp = p.health
		"lamp":
			global_position = global_position.lerp(lamp_at + Vector3(0, bob * 0.3, 0), clampf(5.0 * delta, 0.0, 1.0))
		"tame":
			_guide(delta, bob)


func _face(d: Vector3, delta: float) -> void:
	if Vector2(d.x, d.z).length() > 0.05:
		flame.rotation.y = lerp_angle(flame.rotation.y, atan2(-d.x, -d.z), clampf(8.0 * delta, 0.0, 1.0))


func _catch() -> void:
	mode = "carried"
	mire.carried = self
	last_hp = main.player.health
	remove_from_group("hittable")
	main.play_sfx("chime")
	main.spawn_burst(global_position, Color(1.0, 0.86, 0.5), 14, 0.1)
	main.hud.show_message("Got it! Carry the wisp to a dark lantern.\nIt'll bolt if you get hurt.", 2.6)


func _escape() -> void:
	mode = "wild"
	slip = 1.6
	mire.carried = null
	add_to_group("hittable")
	goal = home
	main.play_sfx("whirr")
	main.hud.show_message("The wisp slipped away!", 1.8)


func into_lamp(at: Vector3) -> void:
	mode = "lamp"
	lamp_at = at
	light.omni_range = 11.0
	flame.scale = Vector3.ONE * 1.6
	if is_in_group("hittable"):
		remove_from_group("hittable")


func hit(_dir: Vector3, _dmg: int) -> void:
	if mode == "wild" and hurt <= 0.0:
		hurt = 0.4
		mode = "dazed"
		daze = 3.2
		main.play_sfx("pop")
		main.spawn_burst(global_position, Color(1.0, 0.9, 0.6), 10, 0.1)


# ------------------------------------------------------------------ companion

func _guide(delta: float, bob: float) -> void:
	var p: Node3D = main.player
	visible = main.state != "title" and not main.in_cave
	seek_t -= delta
	lead_t = maxf(lead_t - delta, 0.0)
	if seek_t <= 0.0:
		seek_t = 7.0
		var s = secret_near(p.global_position, 150.0 if p.in_boat else 60.0)
		if s != null:
			lead = (s as Vector3) - p.global_position
			lead.y = clampf(lead.y, -1.0, 6.0) * 0.2
			lead_t = 3.2
			main.spawn_burst(global_position, Color(1.0, 0.88, 0.55), 6, 0.06)
	var base: Vector3 = (main.boat.global_position + Vector3(0, 3.4, 0)) if p.in_boat else p.global_position + Vector3(0, 1.75, 0)
	var ride := Vector3(sin(t * 0.8) * 0.75, bob, cos(t * 0.8) * 0.75) * (2.2 if p.in_boat else 1.0)
	if lead_t > 0.0:
		ride = lead.normalized() * (6.0 if p.in_boat else 2.5) + Vector3(0, bob, 0)
		_face(lead, delta)
	else:
		_face(p.facing, delta)
	var at := base + ride
	if global_position.distance_to(at) > 25.0:
		global_position = at
	global_position = global_position.lerp(at, clampf((4.0 if lead_t > 0.0 else 3.0) * delta, 0.0, 1.0))


func secret_near(from: Vector3, reach: float) -> Variant:
	## The closest unopened chest, feather, bottle or sunken treasure.
	var best = null
	var best_d := reach
	var spots: Array = []
	for c in main.get_tree().get_nodes_in_group("chests"):
		if not c.opened:
			spots.append(c.global_position)
	for g in ["feathers", "bottles", "salvage", "pages"]:
		for n in main.get_tree().get_nodes_in_group(g):
			spots.append(n.global_position)
	for s in spots:
		if absf(s.y - from.y) > 40.0:
			continue
		var d: float = from.distance_to(s)
		if d < best_d and d > 2.5:
			best_d = d
			best = s
	return best
