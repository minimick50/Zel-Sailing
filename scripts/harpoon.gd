extends Node3D
## The bow harpoon: a barbed spear on a line. Hauls in flotsam and fallen stars,
## rips planks off ships, and lets a big fish tow you about while you wear it out.
## Anything in the "harpoonable" group says how it behaves with harpoon_kind:
## reel (comes to you), fight (a fish), tear (hold on until it gives) or hit.

const Gear = preload("res://scripts/gear.gd")
const Toon = preload("res://scripts/toon.gd")

const REACH := 46.0
const SPEED := 58.0
const LINE_MAX := 58.0

var main: Node
var mode := "ready"        # ready, out, hooked, back
var target: Node3D
var kind := ""
var spear: Node3D
var line: MeshInstance3D
var line_mesh := ImmediateMesh.new()
var vel := Vector3.ZERO
var fly := 0.0
var cool := 0.0
var strain := 0.0
var dist := 0.0
var tear := 0.0
var running := false
var run_t := 0.0
var held := false
var hold_test := false     # tests press the key through this
var hints := {}
var creak := 0.0


func _ready() -> void:
	spear = Gear.make(self, "harpoon_spear")
	spear.top_level = true
	spear.scale = Vector3.ONE * 1.5
	spear.visible = false
	line = MeshInstance3D.new()
	line.mesh = line_mesh
	line.top_level = true
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.material_override = Toon.unshaded(Color(0.72, 0.60, 0.42))
	add_child(line)


func busy() -> bool:
	return mode != "ready"


func gun_tip() -> Vector3:
	var g: Node3D = main.boat.harpoon_gun
	return g.global_transform * Vector3(0, 0.225, -0.36) if g else main.boat.global_position + Vector3.UP * 1.6


func fire() -> bool:
	if mode != "ready" or cool > 0.0:
		return false
	var from := gun_tip()
	var yaw: float = main.cam_rig.yaw
	var dir := Vector3(-sin(yaw), 0, -cos(yaw))
	var best: Node3D = null
	var best_s := 0.30
	for e in get_tree().get_nodes_in_group("harpoonable") + get_tree().get_nodes_in_group("sloops"):
		if not can_hook(e):
			continue
		var to := point_of(e) - from
		var d := Vector2(to.x, to.z).length()
		if d > REACH or d < 1.0:
			continue
		var off := absf(dir.signed_angle_to(Vector3(to.x, 0, to.z).normalized(), Vector3.UP)) + d * 0.002
		if off < best_s:
			best_s = off
			best = e
	if best != null:
		var aim := point_of(best)
		if "velocity" in best:
			aim += best.velocity * (from.distance_to(aim) / SPEED)
		vel = (aim - from).normalized() * SPEED
		target = best
	else:
		vel = (dir * 1.0 + Vector3.UP * 0.02).normalized() * SPEED
		target = null
	spear.visible = true
	spear.global_position = from
	mode = "out"
	fly = 0.0
	main.play_sfx("swing")
	main.play_sfx("whirr")
	main.boat.harpoon_kick = 0.25
	return true


static func can_hook(e: Node) -> bool:
	if not is_instance_valid(e) or e.is_queued_for_deletion() or ("dead" in e and e.dead):
		return false
	return e.can_harpoon() if e.has_method("can_harpoon") else true


static func point_of(e: Node3D) -> Vector3:
	return e.harpoon_point() if e.has_method("harpoon_point") else e.global_position + Vector3.UP * 1.1


func let_go() -> void:
	if is_instance_valid(target) and target.has_method("on_loosed"):
		target.on_loosed()
	target = null
	kind = ""
	main.cam_rig.lock_target = main.lock_target
	mode = "back" if spear.visible else "ready"
	main.boat.tow = Vector3.ZERO
	strain = 0.0


func stow() -> void:
	## Lets go and puts the spear straight back on the gun, for when the boat is about to be somewhere else.
	if mode == "ready":
		return
	let_go()
	mode = "ready"
	spear.visible = false


func _process(delta: float) -> void:
	cool = maxf(cool - delta, 0.0)
	if mode == "ready":
		if line.visible:
			line.visible = false
			spear.visible = false
		return
	if not main.player.in_boat or main.player.health <= 0:
		if mode == "hooked":
			let_go()
	var tip := gun_tip()
	held = hold_test or (main.state == "play" and Input.is_action_pressed("harpoon"))
	match mode:
		"out":
			_fly(delta)
		"hooked":
			if not is_instance_valid(target) or not can_hook(target):
				let_go()
			else:
				spear.global_position = point_of(target)
				_face(spear.global_position - tip)
				if main.state == "play":
					_pull(delta, tip)
				else:
					main.boat.tow = Vector3.ZERO
		"back":
			var d := tip - spear.global_position
			var step := 75.0 * delta
			if d.length() <= step + 0.4:
				mode = "ready"
				cool = 0.35
				spear.visible = false
				main.play_sfx("tick")
			else:
				spear.global_position += d.normalized() * step
	_draw_line(tip)


func _fly(delta: float) -> void:
	fly += delta
	var from := spear.global_position
	if is_instance_valid(target) and can_hook(target):
		var want := (point_of(target) - from).normalized() * SPEED
		vel = vel.lerp(want, clampf(delta * 9.0, 0.0, 1.0)).normalized() * SPEED
	else:
		vel.y -= 5.0 * delta
	var to := from + vel * delta
	_face(vel)
	for e in get_tree().get_nodes_in_group("harpoonable") + get_tree().get_nodes_in_group("sloops"):
		if not can_hook(e):
			continue
		var c := point_of(e)
		var near := Geometry3D.get_closest_point_to_segment(c, from, to)
		var r: float = float(e.get_meta("hook_r", 1.5)) if not e.is_in_group("sloops") else 2.6
		if near.distance_to(c) < r:
			spear.global_position = c
			_hook(e)
			return
	spear.global_position = to
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var wall := not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	var wet: bool = to.y < main.wave_height(to.x, to.z) - 0.3
	if wall or wet or fly > REACH / SPEED + 0.15:
		if wet:
			main.spawn_burst(to, Color(0.9, 0.97, 1.0), 10, 0.14)
		target = null
		mode = "back"


func _hook(e: Node3D) -> void:
	target = e
	kind = str(e.get("harpoon_kind")) if "harpoon_kind" in e else "tear"
	main.play_sfx("hit")
	main.spawn_burst(spear.global_position, Color(0.95, 0.9, 0.75), 10, 0.1)
	if kind == "hit":
		main.might.strike(e, (spear.global_position - gun_tip()).normalized() * Vector3(1, 0, 1), 3, "cannon")
		let_go()
		return
	mode = "hooked"
	strain = 0.0
	tear = 0.0
	running = true
	run_t = 1.2
	var d := spear.global_position - gun_tip()
	dist = Vector2(d.x, d.z).length()
	if e.has_method("on_harpooned"):
		e.on_harpooned(self)
	if kind != "reel":
		main.cam_rig.lock_target = e
	match kind:
		"fight":
			_hint("fight", "Fish on! Hold X to reel while it's tired.\nEase off when it runs, or the line snaps!")
		"tear":
			_hint("tear", "Hooked! Hold X to heave. Ease off if the line creaks.")


func _pull(delta: float, tip: Vector3) -> void:
	var away := spear.global_position - tip
	away.y = 0.0
	var dir := away.normalized()
	if kind == "reel":
		target.global_position -= dir * 13.0 * delta
		if away.length() < 4.6:
			var t := target
			let_go()
			spear.visible = false
			mode = "ready"
			cool = 0.3
			t.on_landed()
		return
	run_t -= delta
	if run_t <= 0.0:
		running = not running
		var pluck: float = target.get("pluck") if "pluck" in target else 1.0
		run_t = randf_range(1.0, 1.9) * pluck if running else randf_range(1.7, 2.6)
		if running and target.has_method("on_run"):
			target.on_run()
	# Old Many's arm makes a very good rope.
	var stout: float = (0.72 if main.has_deckhand else 1.0) * (0.34 if main.many_beaten else 1.0)
	if held:
		strain += (0.62 if running else 0.03) * stout * delta
	else:
		strain -= 0.75 * delta
	strain = maxf(strain, 0.0)
	creak -= delta
	if strain > 0.6 and creak <= 0.0:
		creak = 0.45
		main.play_sfx("tick")
	if strain >= 1.0:
		main.play_sfx("clang")
		main.hud.show_message("The line snapped!", 2.0)
		main.shake_camera(0.2)
		let_go()
		cool = 1.0
		return
	if kind == "tear":
		dist = away.length()
		tear += (0.52 if not running else 0.22) * delta if held else -0.10 * delta
		tear = maxf(tear, 0.0)
		main.boat.tow = dir * (3.0 if held else 1.0) if away.length() > 7.0 else Vector3.ZERO
		if away.length() > LINE_MAX:
			main.hud.show_message("The line ran out!", 1.8)
			let_go()
		elif tear >= 1.0:
			_torn()
		return
	# A fish: it decides which way to run, the line decides how far.
	var haul := 0.0
	if held:
		haul = (-7.5 if not running else -1.0) * (1.5 if main.many_beaten else 1.0)
	else:
		haul = 6.5 if running else 1.0
	dist += haul * delta
	main.boat.tow = dir * (5.5 if running else 1.5)
	if dist > LINE_MAX:
		main.hud.show_message("It took all the line and got away!", 2.2)
		let_go()
	elif dist < 5.0:
		var f := target
		let_go()
		spear.visible = false
		mode = "ready"
		cool = 0.4
		f.on_landed()


func _torn() -> void:
	var t := target
	var at := spear.global_position
	let_go()
	main.shake_camera(0.35)
	main.play_sfx("boom")
	main.spawn_burst(at, Color(0.72, 0.55, 0.36), 26, 0.22)
	if t.has_method("on_torn"):
		t.on_torn()
	elif t.is_in_group("sloops"):
		t.hurt = 0.0
		main.might.strike(t, (at - gun_tip()).normalized() * Vector3(1, 0, 1), 4, "cannon")
		main.spawn_pickup("plank", 2, at, false, true)
		main.hud.show_message("You ripped a plank clean off her!", 1.8)


func _hint(key: String, text: String) -> void:
	if not hints.has(key):
		hints[key] = true
		main.hud.show_message(text, 3.2)


func _face(d: Vector3) -> void:
	if d.length() > 0.05:
		spear.look_at(spear.global_position + d, Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.FORWARD)


func _draw_line(tip: Vector3) -> void:
	line.visible = spear.visible
	line_mesh.clear_surfaces()
	if not spear.visible:
		return
	var end := spear.global_transform * Vector3(0, 0, 0.55)
	var span := tip.distance_to(end)
	var sag := span * 0.075 * (1.0 - clampf(strain * 1.4 + (0.6 if held else 0.0), 0.0, 1.0)) if mode == "hooked" else span * 0.02
	var side := (end - tip).cross(Vector3.UP).normalized() * 0.028
	var shiver := sin(Time.get_ticks_msec() * 0.09) * 0.05 * strain
	line_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 17:
		var k := i / 16.0
		var p := tip.lerp(end, k) - Vector3.UP * (sin(k * PI) * sag) + Vector3.UP * sin(k * 19.0) * shiver * sin(k * PI)
		line_mesh.surface_add_vertex(p - side)
		line_mesh.surface_add_vertex(p + side)
		line_mesh.surface_add_vertex(p + Vector3.UP * 0.028)
	line_mesh.surface_end()
