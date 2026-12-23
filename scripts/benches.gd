extends CanvasLayer
## Somewhere to sit. Somebody's put a bench wherever there's something to look at, and a small brass plate
## on it. While you're sat down the day goes by a bit quicker, you mend a bit, and things come to look at you.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Land = preload("res://scripts/land.gd")
const Kit = preload("res://scripts/hud_kit.gd")
# isle, whereabouts from the middle of it, and what it says on the plate
const LIST := [
	["Home Isle", Vector2(-13, 9), "For Dorothy, who never once sat down."],
	["Breezy Isle", Vector2(14, -14), "Please hold on to this bench."],
	["Stone Isle", Vector2(12, -15), "In loving memory of a better bench."],
	["Ruin Isle", Vector2(-24, 6), "Built on the site of some other things."],
	["Gull Rock", Vector2(-20, -16), "Wipe first."],
	["Windspire Islet", Vector2(9, 9), "It's further down than it looks."],
	["The Plot", Vector2(-13, 13), "Reserved for whoever buys the place."],
	["Hookspire", Vector2(-13, -12), "For Arthur. He always said this was a bad idea."],
	["Emberwick Isle", Vector2(-22, 22), "Heated seating."],
	["Wreckers' Reach", Vector2(22, -14), "Everybody ends up here."],
	["Lenswick", Vector2(-14, 24), "From here you can see everything except what you're looking for."],
	["Lanternmire", Vector2(13, -16), "Sinks four inches a year. Worth it."],
	["The Mainland", Vector2(40, 20), "The Laird has asked us not to."],
	["Rimehold", Vector2(20, 12), "You may have to be chipped off."],
]
const HASTE := 16.0            # how much quicker a day goes sat down
const SEAT := 0.05

var main: Node
var seats: Array = []          # {n, at, yaw, id, says, solid}
var sat: Array = []
var on := {}
var cam: Camera3D
var t := 0.0
var mend := 0.0
var board: Control
var hp := 0
var lean := 0.6                # which shoulder to look over
var lift := 1.0


func _ready() -> void:
	layer = 6
	board = Control.new()
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.draw.connect(_draw_board)
	add_child(board)
	visible = false


func build() -> void:
	# When there's a floor to put them on.
	for i in 2:
		await get_tree().physics_frame
	if not is_inside_tree():
		return
	for q in LIST:
		for isl in main.islands:
			if isl.name == q[0]:
				_place(isl, q)


func _place(isl: Dictionary, q: Array) -> void:
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var mid := Vector2(isl.pos.x, isl.pos.z)
	var want: Vector2 = mid + q[1]
	for go in 140:
		var a := go * 2.399
		var p := want + Vector2(cos(a), sin(a)) * 0.75 * sqrt(float(go))
		var out := (p - mid).normalized()
		var side := Vector2(-out.y, out.x)
		var y := Land.y_at(isl.land, p.x - mid.x, p.y - mid.y) if isl.has("land") and not isl.land.is_empty() else 1.9
		if y < 1.0:
			continue
		var low := 99.0
		var high := -99.0
		var top := 0.0
		for o in [Vector2.ZERO, side * 0.8, -side * 0.8, out * 0.9, -out * 0.5, out * 1.6]:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x + o.x, y + 3.5, p.y + o.y), Vector3(p.x + o.x, y - 2.0, p.y + o.y), 1))
			var h: float = -50.0 if hit.is_empty() else hit.position.y
			low = minf(low, h)
			high = maxf(high, h)
			if o == Vector2.ZERO:
				top = h
		if high - low > 0.42 or top > y + 1.1:
			continue
		if main.interactables.any(func(it): return Vector2(it.pos.x - p.x, it.pos.z - p.y).length() < 3.2):
			continue
		# And something to look at.
		var eye := Vector3(p.x, top + 1.25, p.y)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + Vector3(out.x, 0.0, out.y) * 9.0, 1)).is_empty():
			continue
		_bench(q[0], q[2], Vector3(p.x, low - 0.02, p.y), atan2(-out.x, -out.y))
		return


func _bench(id: String, says: String, at: Vector3, yaw: float) -> void:
	var n := StaticBody3D.new()
	n.position = at
	n.rotation.y = yaw
	main.add_child(n)
	var b := Beasts.piece(n, "bench")
	b.visibility_range_end = 120.0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.8, 0.5, 0.66)
	cs.shape = bx
	cs.position = Vector3(0, 0.25, 0.02)
	n.add_child(cs)
	var seat := {"n": n, "at": at, "yaw": yaw, "id": id, "says": says, "solid": cs}
	seats.append(seat)
	main.add_interactable(at + Vector3.UP * 0.4, 1.9, "E  Sit down for a bit", sit.bind(seat), func(): return on.is_empty() and main.state == "play" and main.hud.boss_name == "")


func sit(seat: Dictionary) -> void:
	if not on.is_empty() or main.player.in_boat or main.player.riding:
		return
	on = seat
	t = 0.0
	mend = 0.0
	hp = main.player.health
	visible = true
	seat.solid.disabled = true
	var p: Node3D = main.player
	p.controls_enabled = false
	p.clear_buffers()
	p.velocity = Vector3.ZERO
	var ahead := Vector3(-sin(seat.yaw), 0, -cos(seat.yaw))
	p.global_position = seat.at + ahead * SEAT + Vector3.UP * 0.05
	p.facing = ahead
	p.sat_down = true
	main.haste = HASTE
	main.hud.visible = false
	main.sounds.at("wood1", seat.at, -4.0)
	main.cam_rig.set_process(false)
	cam = Camera3D.new()
	cam.fov = 52.0
	cam.far = 1500.0
	main.add_child(cam)
	cam.global_transform = main.cam_rig.cam.global_transform
	cam.make_current()
	_pick_a_side(seat)
	if not sat.has(seat.id):
		sat.append(seat.id)
		main.play_sfx("chime")
		if sat.size() == LIST.size():
			main.might.iron += 5
			main.hud.toast("That's every bench there is. Your legs would like to thank you.  (+5 storm iron)", "quest", 7.0)
		else:
			main.hud.toast("Benches sat on: %d of %d" % [sat.size(), LIST.size()], "quest", 4.0)


func _pick_a_side(seat: Dictionary) -> void:
	## Whichever way there's most room to stand back.
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var head: Vector3 = seat.at + Vector3.UP * 1.1
	var most := 0.0
	for q in [[0.55, 1.0], [-0.55, 1.0], [0.95, 1.1], [-0.95, 1.1], [0.55, 2.2], [-0.55, 2.2], [1.35, 1.0], [-1.35, 1.0], [0.2, 3.0]]:
		var eye: Vector3 = head + Vector3(sin(seat.yaw + q[0]), 0, cos(seat.yaw + q[0])) * 4.4 + Vector3.UP * q[1]
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(head, eye, 1))
		var room := 5.0 if hit.is_empty() else head.distance_to(hit.position)
		if room > most + 0.3:
			most = room
			lean = q[0]
			lift = q[1]


func get_up() -> void:
	if on.is_empty():
		return
	var seat := on
	on = {}
	visible = false
	var p: Node3D = main.player
	p.sat_down = false
	p.controls_enabled = true
	p.input_lock = 0.25
	p.clear_buffers()
	p.global_position = seat.at + Vector3(-sin(seat.yaw), 0, -cos(seat.yaw)) * 0.95 + Vector3.UP * 0.25
	seat.solid.set_deferred("disabled", false)
	main.haste = 1.0
	main.hud.visible = true
	main.cam_rig.set_process(true)
	main.cam_rig.yaw = seat.yaw
	main.cam_rig.snap()
	main.cam_rig.cam.make_current()
	if is_instance_valid(cam):
		cam.queue_free()
	cam = null
	main.save_game()


func _process(delta: float) -> void:
	if on.is_empty():
		return
	t += delta
	board.queue_redraw()
	var p: Node3D = main.player
	if p.health < hp or p.health <= 0 or main.state != "play" or main.in_cave:
		get_up()
		return
	mend += delta
	if mend > 3.0:
		mend = 0.0
		if p.health < p.max_health:
			p.heal(1)
	hp = p.health
	if t > 0.5 and ["move_forward", "move_back", "move_left", "move_right", "jump", "interact", "roll", "attack", "pause"].any(func(a): return InputMap.has_action(a) and Input.is_action_just_pressed(a)):
		get_up()
		return
	# Round behind you, slowly, and in no particular hurry to come back.
	var head: Vector3 = on.at + Vector3.UP * 1.1
	var a: float = on.yaw + lean + 0.22 * sin(t * 0.07)
	var back := Vector3(sin(a), 0, cos(a))
	var eye := head + back * 4.4 + Vector3.UP * (lift + 0.25 * sin(t * 0.09))
	var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(head, eye, 1))
	if not hit.is_empty():
		eye = head.lerp(hit.position, 0.88)
	var look := head - Vector3(sin(on.yaw), 0, cos(on.yaw)) * 5.0 + Vector3.UP * 0.1
	var to := Transform3D(Basis.IDENTITY, eye).looking_at(look, Vector3.UP)
	cam.global_transform = cam.global_transform.interpolate_with(to, 1.0 - exp(-delta * 1.8))
	main.cam_rig.global_position = cam.global_position


func _draw_board() -> void:
	if on.is_empty():
		return
	var z := board.get_viewport_rect().size
	var a := smoothstep(0.6, 1.6, t)
	var bar := z.y * 0.07 * smoothstep(0.0, 0.9, t)
	board.draw_rect(Rect2(0, 0, z.x, bar), Color(0.01, 0.01, 0.03))
	board.draw_rect(Rect2(0, z.y - bar, z.x, bar), Color(0.01, 0.01, 0.03))
	var b := a * (1.0 - smoothstep(9.0, 11.0, t))
	if b > 0.0:
		var w := Kit.width(on.says, 27, Kit.TITLE) + 90.0
		var r := Rect2(z.x * 0.5 - w * 0.5, z.y * 0.80, w, 62)
		board.draw_rect(r, Color(0.80, 0.60, 0.28, 0.94 * b))
		board.draw_rect(r.grow(-4), Color(0.36, 0.24, 0.10, 0.55 * b), false, 1.6)
		for s in [Vector2(12, 12), Vector2(w - 12, 12), Vector2(12, 50), Vector2(w - 12, 50)]:
			board.draw_circle(r.position + s, 2.6, Color(0.36, 0.24, 0.10, 0.9 * b))
		Kit.text(board, r.position + Vector2(0, 40), on.says, 27, Color(0.20, 0.12, 0.05, b), HORIZONTAL_ALIGNMENT_CENTER, w, Kit.TITLE)
	Kit.text(board, Vector2(0, z.y - 12), "any button to get up", 15, Color(1, 1, 1, 0.45 * a), HORIZONTAL_ALIGNMENT_RIGHT, z.x - 26.0, Kit.PLAIN)


func pack() -> Dictionary:
	return {"sat": sat}


func unpack(d: Dictionary) -> void:
	sat = []
	var list: Variant = d.get("sat", [])
	if typeof(list) == TYPE_ARRAY:
		for v in list:
			if LIST.any(func(q): return q[0] == str(v)) and not sat.has(str(v)):
				sat.append(str(v))
