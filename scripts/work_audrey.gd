extends "res://scripts/work.gd"
## Big Audrey. You get in. Tess lights it. You arrive. There's a mattress on the water at the other
## end, if you can steer, and there's water all round it if you can't. The boat's sent on after you.

const MOUTH := Vector3(0, 3.95, -2.05)
const RAFT := 3.0

var phase := ""
var t := 0.0
var secs := 5.0
var to := ""
var a := Vector3.ZERO
var b := Vector3.ZERO
var high := 60.0
var off := Vector2.ZERO        # how far wide you're going to be
var blow := Vector2.ZERO
var bed: Node3D
var fuse: Node3D


func build() -> void:
	piece("wk_audrey", Vector3.ZERO, 0.0, 1.0, {11: Color(0.24, 0.26, 0.32)})
	solid(Vector3(2.4, 1.8, 3.7), Vector3(0, 0.9, 0.0))
	solid(Vector3(1.1, 0.3, 2.9), Vector3(0, 1.0, -2.65), 0.0, 0.80)
	who("tess", "arm", Vector3(1.75, 0, 1.3), 0.6)
	label("AUDREY", Vector3(-1.13, 0.80, 0.0), 0.0080, Color(1.0, 0.86, 0.50), -PI * 0.5)
	fuse = Node3D.new()
	fuse.position = Vector3(0, 1.3, 1.75)
	add_child(fuse)
	spot(Vector3(0, 0.6, -3.9), 1.9, "E  Get in the gun", ask)


func stops() -> Array:
	return main.lease.sites.keys().filter(func(n): return n != spec.isle and main.visited.has(n))


func ask() -> void:
	var all := stops()
	if all.is_empty():
		main.open_dialog("Tess", ["\"You've got to have BEEN somewhere before I can aim at it.\""])
		return
	all.sort_custom(func(x, y): return main.lease._isle(x).pos.distance_to(global_position) < main.lease._isle(y).pos.distance_to(global_position))
	var rows: Array = []
	for n in all:
		rows.append("%s%s" % [n, "" if main.lease.ours(n) else "  (theirs)"])
	rows.append("Not today")
	main.open_dialog("Tess", ["\"Mind the cushion, it's got a singe. Where d'you want to be? I'll send the boat on.\""], rows, func(c: int):
		if c < all.size():
			fire.call_deferred(all[c]))


func fire(n: String) -> void:
	to = n
	works.begin(self, "flat")
	phase = "fuse"
	t = 0.0
	off = Vector2(randf_range(5.0, 10.0) * (1.0 if randf() < 0.5 else -1.0), randf_range(-8.0, 8.0))
	blow = Vector2.ZERO
	a = to_global(MOUTH)
	var berth: Vector3 = main.lease.berth(n)
	var isl: Dictionary = main.lease._isle(n)
	var out: Vector3 = ((berth - isl.pos) * Vector3(1, 0, 1)).normalized()
	b = berth + out * 9.0 + out.cross(Vector3.UP) * 9.0
	b.y = 0.0
	secs = clampf(a.distance_to(b) / 46.0, 3.6, 8.0)
	high = clampf(a.distance_to(b) * 0.24, 26.0, 80.0)
	bed = Node3D.new()
	main.add_child(bed)
	bed.global_position = b
	Toon.add(bed, Toon.cyl(RAFT, RAFT, 0.34, 26), Color(0.93, 0.88, 0.76), Vector3(0, 0.10, 0))
	Toon.add(bed, Toon.torus(RAFT - 0.18, RAFT + 0.10, 30, 8), Color(0.72, 0.18, 0.16), Vector3(0, 0.26, 0))
	Toon.add(bed, Toon.cyl(1.1, 1.1, 0.36, 20), Color(0.72, 0.18, 0.16), Vector3(0, 0.13, 0))
	main.play_sfx("tick")
	main.hud.show_message("\"Knees in!\"", 1.4)


func at(k: float) -> Vector3:
	var p := a.lerp(b, k)
	p.y = lerpf(a.y, 0.4, k) + 4.0 * high * k * (1.0 - k)
	var d := ((b - a) * Vector3(1, 0, 1)).normalized()
	return p + (d.cross(Vector3.UP) * off.x + d * off.y) * smoothstep(0.0, 1.0, k)


func play(delta: float) -> void:
	t += delta
	var p: CharacterBody3D = main.player
	var d := ((b - a) * Vector3(1, 0, 1)).normalized()
	match phase:
		"fuse":
			p.global_position = to_global(Vector3(0, 1.6, 0.2))
			p.visual.visible = false
			p.facing = (global_transform.basis * Vector3(0, 0, -1)).normalized()
			works.view(to_global(Vector3(4.6, 3.6, -4.6)), to_global(Vector3(0, 2.0, 0)), delta, 56.0, 4.0)
			if fmod(t, 0.10) < delta:
				FX.sparks(main, fuse.global_position, Color(1.0, 0.80, 0.40), 5, 0.05)
			if fmod(t, 0.42) < delta:
				main.play_sfx("tick")
			if t > 1.9:
				phase = "fly"
				t = 0.0
				main.play_sfx("boom")
				main.shake_camera(1.2)
				main.spawn_burst(a, Color(0.95, 0.92, 0.86), 70, 0.6)
				main.spawn_burst(a, Color(1.0, 0.72, 0.30), 40, 0.4)
				FX.shock_ring(main, a, 3.0)
				p.global_position = a
				p.facing = d
				works.view(a - d * 8.0 + Vector3.UP * 2.0, a + d * 10.0, delta, 74.0, 0.0)
		"fly":
			var lean := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_back", "move_forward"))
			blow = blow.move_toward(lean * 5.2, 14.0 * delta)
			off += blow * delta
			off = off.limit_length(26.0)
			var k := clampf(t / secs, 0.0, 1.0)
			var was := p.global_position
			p.global_position = at(k)
			var go := (p.global_position - was).normalized() if p.global_position.distance_to(was) > 0.01 else d
			p.facing = (go * Vector3(1, 0, 1)).normalized() if (go * Vector3(1, 0, 1)).length() > 0.05 else d
			p.tumble = asin(clampf(go.y, -1.0, 1.0)) * 0.9 + 0.12 * sin(t * 9.0)
			p.visual.rotation.z = -blow.x * 0.07
			if fmod(t, 0.5) < delta:
				main.play_sfx("wind")
			# Behind you going up, and well above you coming down, so you can see what you're aiming at.
			var tip := smoothstep(0.35, 0.75, k)
			works.view(p.global_position - d * lerpf(8.0, 7.0, tip) + Vector3.UP * lerpf(1.6, 9.0, tip), p.global_position.lerp(at(1.0), 0.35 * tip) + d * 4.0 * (1.0 - tip), delta, 72.0, 7.0)
			if k >= 1.0:
				_down(p)
		"down":
			works.view(p.global_position - d * 7.0 + Vector3.UP * 4.0, p.global_position, delta, 60.0, 3.0)
			if t > 1.1:
				_arrive(p)


func _down(p: CharacterBody3D) -> void:
	phase = "down"
	t = 0.0
	var miss := off.length()
	main.shake_camera(0.6)
	p.tumble = 0.0
	if miss < RAFT + 0.4:
		p.posed = "sat"
		p.global_position = b + (p.global_position - b) * Vector3(1, 0, 1) + Vector3.UP * 0.35
		main.play_sfx("hit")
		main.spawn_burst(p.global_position, Color(0.95, 0.93, 0.86), 40, 0.3)
		main.hitmarks.shout("TEN" if miss < 1.2 else "ON THE BED", p.global_position + Vector3.UP * 2.0)
		main.glass += 20 if miss < 1.2 else 10
		main.renown.count("beds")
	else:
		p.global_position.y = main.wave_height(p.global_position.x, p.global_position.z) - 1.15
		p.posed = ""
		main.play_sfx("splash")
		main.spawn_burst(Vector3(p.global_position.x, 0.2, p.global_position.z), Color(0.9, 0.97, 1.0), 60, 0.5)
		main.hitmarks.shout("%d OFF" % int(miss), p.global_position + Vector3.UP * 2.0)


func _arrive(p: CharacterBody3D) -> void:
	var n := to
	var berth: Vector3 = main.lease.berth(n)
	main.boat.global_position = Vector3(berth.x, main.boat.global_position.y, berth.z)
	main.boat.speed = 0.0
	main.boat.anchored = true
	var on_bed: bool = off.length() < RAFT + 0.4
	works.finish(p.global_position + (Vector3.UP * 0.2 if on_bed else Vector3.ZERO), atan2(p.global_position.x - berth.x, p.global_position.z - berth.z))
	main.shore.follow_to(p.global_position)
	phase = ""
	main.hud.show_message("%s. The boat's coming on behind." % n, 2.8)
	_tidy()
	main.save_game()


func _tidy() -> void:
	if is_instance_valid(bed):
		var old := bed
		var tw := old.create_tween()
		tw.tween_interval(6.0)
		tw.tween_property(old, "position:y", -1.5, 1.5)
		tw.tween_callback(old.queue_free)
	bed = null


func stop() -> void:
	phase = ""
	main.player.visual.visible = true
	_tidy()


func paint(ci: Control) -> void:
	if phase == "fly":
		says(ci, "WASD  Steer for the mattress")


func line() -> String:
	return "To %s" % to
