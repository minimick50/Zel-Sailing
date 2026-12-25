extends Node3D
## A Redsail pirate sloop. Patrols by day, closes in on your boat and circles it
## broadside, lobbing cannonballs. Two good cannon hits send it to the bottom.

const Land = preload("res://scripts/land.gd")
const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const Fighter = preload("res://scripts/fighter.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const WakeTrail = preload("res://scripts/wake_trail.gd")
const ShipStatusScript = preload("res://scripts/ship_status.gd")
const TidebombScript = preload("res://scripts/tidebomb.gd")

const MAX_HP := 6

var main: Node
var status: Node3D
var size := 2.6
var health := MAX_HP
var dead := false
var heading := 0.0
var fire_timer := 2.5
var hurt := 0.0
var engaged := false
var leaving := false
var visual: Node3D
var mats: Array = []
var sail: Node3D
var t := 0.0
var announced := false
var guard: Node3D = null
var tide_ship := false
var mate: Node3D               # whoever's at the tiller
var stays := false             # it isn't going anywhere till it's told
var stuck := 0.0               # it isn't going anywhere
var sight := 55.0              # how near you have to be before it takes an interest
var hail_text := "A Redsail sloop! Its cannons are aimed your way.\nSink it with your cannon (click)!"


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("sloops")
	set_meta("hit_offset", 1.2)
	visual = Node3D.new()
	add_child(visual)
	var hull := Color(0.45, 0.28, 0.16)
	for mi in Toon.ship_parts(visual, 2.3, 1.1, 6.4, Vector3(0, 0.3, -0.5), hull, Color(0.82, 0.16, 0.14), Color(0.66, 0.5, 0.32)):
		mats.append(mi.material_override)
	WakeTrail.attach(main, self, 2.6, 0.8, WakeTrail.ship_outline(3.0, 1.0, -0.6))
	_model("cabin_walls", hull.lightened(0.12), Vector3(0, 0.75, 1.7), Vector3(1.4, 0.75, 1.2))
	_model("cabin_roof", Color(0.82, 0.16, 0.14), Vector3(0, 0.75, 1.7), Vector3(1.4, 0.75, 1.2))
	_model("cabin_trim", Color(0.3, 0.2, 0.14), Vector3(0, 0.75, 1.7), Vector3(1.4, 0.75, 1.2))
	_model("cabin_glass", Color(1.0, 0.85, 0.5), Vector3(0, 0.75, 1.7), Vector3(1.4, 0.75, 1.2))
	_part(Toon.cyl(0.1, 0.13, 5.2, 8), Color(0.35, 0.25, 0.15), Vector3(0, 3.3, -0.3), Vector3.ZERO)
	sail = Node3D.new()
	sail.position = Vector3(0, 3.4, -0.25)
	visual.add_child(sail)
	var sm := MeshInstance3D.new()
	sm.mesh = Toon.sail_mesh()
	sm.scale = Vector3(2.9, 2.7, 2.2)
	var smat: ShaderMaterial = Toon.mat_cloth(Color(0.85, 0.18, 0.16), Color(0.95, 0.92, 0.85), Color(0, 0, 0, 0), 6.0, 1, Color(0.12, 0.1, 0.12), false)
	sm.material_override = smat
	sail.add_child(sm)
	mats.append(smat)
	Toon.add(sail, Toon.cyl(0.06, 0.06, 3.1, 6), Color(0.35, 0.25, 0.15), Vector3(0, 1.35, -0.02), Vector3(0, 0, 90))
	Toon.flag(visual, Vector2(1.15, 0.6), Color(0.12, 0.1, 0.13), Vector3(0, 6.05, -0.25), -90.0, Color(0.95, 0.9, 0.8), 1, Color(0.12, 0.1, 0.13), 0.0, 0.3)
	for side in [-1.0, 1.0]:
		for g in [["gun_carriage", 0.74], ["naval_gun", 1.115]]:
			var mi := Toon.sculpt(visual, g[0], Beasts._pal(DressScript.BASE, {7: Color(0.40, 0.25, 0.15), 11: Color(0.21, 0.21, 0.26)}), Vector3(0.74 * side, g[1], -0.6))
			mi.scale = Vector3.ONE * 0.5
			mi.rotation.y = -PI * 0.5 * side
			mats.append(mi.material_override)
	# A pirate at the tiller.
	mate = Fighter.crew(visual, "redsail", "tiller", Vector3(0, 1.32, 2.2), 0.0, 0.86, Fighter.raider(randi()))

	status = ShipStatusScript.new()
	status.ship = self
	status.sail = sail
	add_child(status)


func _model(model_name: String, color: Color, pos: Vector3, scl: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Toon.model(model_name)
	var m: ShaderMaterial = Toon.mat_unique(color)
	mi.material_override = m
	mi.position = pos
	mi.scale = scl
	visual.add_child(mi)
	mats.append(m)


func _part(mesh: Mesh, color: Color, pos: Vector3, rot: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m: ShaderMaterial = Toon.mat_unique(color)
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	visual.add_child(mi)
	mats.append(m)


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	hurt = maxf(hurt - delta, 0.0)
	var boat: Node3D = main.boat
	var to_b: Vector3 = boat.global_position - global_position
	to_b.y = 0.0
	var dist := to_b.length()
	stuck = maxf(stuck - delta, 0.0)
	if not leaving and not stays and (not main.player.in_boat or (main.night > 0.5 and not tide_ship) or main.player.health <= 0 or dist > 120.0):
		leaving = true
	elif leaving and main.player.in_boat and main.night <= 0.5 and main.player.health > 0 and dist < 60.0:
		# Run down before it got clear: it turns and fights.
		leaving = false
	var guarding := not leaving and not announced and guard != null and is_instance_valid(guard) and dist > 42.0
	engaged = not leaving and not guarding and dist < sight * (0.5 if main.lease.ours("Lanternmire") and not tide_ship else 1.0)
	if engaged and not announced:
		announced = true
		main.hud.show_message(hail_text, 3.5)
	var holding: bool = main.state != "play" or stuck > 0.0 or main.battle.hush > 0.0 or not main.player.in_boat
	var dir: Vector3
	if leaving:
		dir = -to_b.normalized() if dist > 0.1 else Vector3.FORWARD
		if dist > 140.0:
			queue_free()
			return
	elif guarding:
		var to_g: Vector3 = guard.global_position - global_position
		to_g.y = 0.0
		var gd := to_g.length()
		var gr := to_g / maxf(gd, 0.01)
		dir = (Vector3(-gr.z, 0, gr.x) + gr * clampf((gd - 15.0) / 6.0, -1.0, 1.0)).normalized()
		fire_timer -= delta
		if fire_timer <= 0.0 and gd < 30.0 and not holding:
			fire_timer = randf_range(3.0, 4.5)
			_fire(guard)
	elif engaged:
		dir = _engage(to_b, dist, delta, holding)
		if dead:
			return
	else:
		dir = to_b.normalized()
	dir = _avoid_islands(dir)
	heading = lerp_angle(heading, atan2(-dir.x, -dir.z), clampf(delta * _handy(), 0.0, 1.0))
	rotation.y = heading
	var fwd := Vector3(-sin(heading), 0, -cos(heading))
	global_position += fwd * (_pace() * status.speed_mult() if stuck <= 0.0 else 0.0) * delta
	global_position.y = main.wave_height(global_position.x, global_position.z) - 0.3
	visual.rotation.z = sin(t * 1.1) * 0.07
	visual.rotation.x = sin(t * 0.8) * 0.05
	sail.rotation.y = sin(t * 1.4) * 0.08
	var flash := clampf(hurt * 3.0, 0.0, 1.0)
	for m in mats:
		m.set_shader_parameter("flash", Color(1, 1, 1, flash))


func _pace() -> float:
	return 8.0 if engaged else 11.0


func _handy() -> float:
	return 1.5


func _engage(to_b: Vector3, dist: float, delta: float, holding: bool) -> Vector3:
	## Round and round you, broadside on.
	var radial := to_b / maxf(dist, 0.01)
	var tangent := Vector3(-radial.z, 0, radial.x)
	fire_timer -= delta
	if fire_timer <= 0.0 and dist < 40.0 and not holding:
		fire_timer = randf_range(2.4, 3.4)
		_fire(main.battle.mark_for(self))
	return (tangent + radial * clampf((dist - 20.0) / 8.0, -1.0, 1.0)).normalized()


func called() -> String:
	return "Sloop"


func _avoid_islands(dir: Vector3) -> Vector3:
	for isl in main.managers.shoals():
		var off: Vector3 = global_position - isl.pos
		off.y = 0.0
		var r: float = Land.reach(isl, global_position) + isl.r * 0.3 + 6.0
		if off.length() < r:
			return (dir + off.normalized() * 2.0).normalized()
	return dir


func _fire(tgt: Node3D) -> void:
	var b := TidebombScript.new()
	b.main = main
	b.color = Color(0.2, 0.2, 0.24)
	if tgt != main.boat:
		b.mark = tgt
	main.add_child(b)
	var to_t: Vector3 = tgt.global_position - global_position
	to_t.y = 0.0
	var side := 1.0 if to_t.dot(global_transform.basis.x) > 0.0 else -1.0
	var from: Vector3 = global_position + global_transform.basis.x * 1.2 * side + Vector3.UP * 1.0
	b.global_position = from
	var lead: Vector3 = tgt.global_position
	if tgt == main.boat:
		lead += main.boat.velocity * randf_range(0.6, 1.3)
	var d := lead - from
	var flat := Vector3(d.x, 0, d.z)
	var flight := clampf(flat.length() / 20.0, 0.8, 2.2)
	b.velocity = flat / flight + Vector3.UP * ((d.y + 0.5 * 11.0 * flight * flight) / flight)
	main.play_sfx("boom")
	FX.muzzle(main, from, (global_transform.basis.x * side + Vector3.UP * 0.25).normalized(), Color(1.0, 0.68, 0.28), 1.5, 9)


func hit(_dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	if dmg < 3:
		main.play_sfx("clang")
		return
	health -= dmg
	hurt = 0.4
	main.play_sfx("hit")
	main.spawn_burst(global_position + Vector3.UP * 1.5, Color(0.95, 0.75, 0.5), 22, 0.25)
	main.shake_camera(0.15)
	if health <= 0:
		_sink()


func _sink() -> void:
	dead = true
	remove_from_group("hittable")
	remove_from_group("sloops")
	if guard != null and is_instance_valid(guard):
		guard.sunk += 1
	main.on_sloop_sunk(global_position, called())
	var tw := create_tween()
	tw.tween_property(visual, "rotation:z", 0.9, 2.0)
	tw.parallel().tween_property(visual, "position:y", -7.0, 2.5).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)
