extends Node3D
## Fishing: cast, wait for a bite, press E in time. The dock at home has the four common
## kinds; the other isles have a spot each, and something that only lives there.

const Toon = preload("res://scripts/toon.gd")

const FISH := {
	"sardine": {"name": "Sardine", "glass": 3, "color": Color(0.62, 0.72, 0.85), "size": 0.7},
	"snapper": {"name": "Red Snapper", "glass": 8, "color": Color(0.92, 0.35, 0.3), "size": 1.0},
	"moonfish": {"name": "Moonfish", "glass": 20, "color": Color(0.8, 0.75, 1.0), "size": 1.1},
	"galefish": {"name": "Golden Galefish", "glass": 50, "color": Color(1.0, 0.8, 0.2), "size": 1.3},
	"slatefin": {"name": "Slatefin", "glass": 12, "color": Color(0.46, 0.50, 0.58), "size": 1.0, "say": "Flat as a tile. Somebody's roofed with these."},
	"kitefish": {"name": "Kitefish", "glass": 14, "color": Color(0.98, 0.62, 0.42), "size": 1.1, "say": "It was trying to leave upwards."},
	"perch": {"name": "Pillar Perch", "glass": 14, "color": Color(0.72, 0.70, 0.58), "size": 1.0, "say": "Older than the ruins, going by the look it gave you."},
	"wrasse": {"name": "Thieving Wrasse", "glass": 16, "color": Color(0.36, 0.66, 0.50), "size": 0.9, "say": "It had a button in its mouth. It isn't one of yours. Yet."},
	"hookjaw": {"name": "Hookjaw", "glass": 20, "color": Color(0.70, 0.34, 0.40), "size": 1.2, "say": "It caught you, if you look at it one way."},
	"emberjack": {"name": "Emberjack", "glass": 24, "color": Color(1.0, 0.44, 0.16), "size": 1.1, "say": "Comes out ready cooked down one side."},
	"lampfish": {"name": "Lampfish", "glass": 26, "color": Color(0.62, 1.0, 0.80), "size": 1.0, "say": "You could read by it. It would rather you didn't."},
	"icepike": {"name": "Icicle Pike", "glass": 28, "color": Color(0.70, 0.90, 1.0), "size": 1.3, "say": "Mind the point. Mind the other point."},
	"glasseel": {"name": "Glass Eel", "glass": 32, "color": Color(0.84, 0.94, 1.0), "size": 1.4, "say": "You can see straight through it. It's had soup."},
	"trout": {"name": "Burn Trout", "glass": 30, "color": Color(0.74, 0.52, 0.26), "size": 1.1, "say": "Came down off the tor by the waterfall. Would like to speak to somebody."},
}
const ORDER := ["sardine", "snapper", "moonfish", "galefish", "slatefin", "kitefish", "perch", "wrasse", "hookjaw", "emberjack", "lampfish", "icepike", "glasseel", "trout"]
const DOCK := ["sardine", "snapper", "moonfish", "galefish"]     # what Pell wants to see
# isle: what lives there and nowhere else, and roughly which way round the shore to stand
const SPOTS := {"Stone Isle": ["slatefin", 60.0], "Breezy Isle": ["kitefish", 100.0], "Ruin Isle": ["perch", 200.0], "Gull Rock": ["wrasse", 70.0], "Hookspire": ["hookjaw", 150.0], "Emberwick Isle": ["emberjack", 80.0], "Lanternmire": ["lampfish", 60.0], "Rimehold": ["icepike", 60.0], "Lenswick": ["glasseel", 170.0], "The Mainland": ["trout", 16.0]}
const LOCAL := 0.36

var main: Node
var phase := "idle"
var timer := 0.0
var nibble_timer := 0.0
var dunk := 0.0
var bobber_pos := Vector3.ZERO
var rod_pivot: Node3D
var bobber: Node3D
var line: MeshInstance3D
var line_mesh := ImmediateMesh.new()
var fish_node: Node3D
var fish_t := 0.0
var fish_from := Vector3.ZERO
var fish_kind := ""
var cast_t := 0.0
var aim := Vector3(0, 0, -1)   # out to sea
var local := ""                # the fish that lives here
var places := {}               # isle: where its spot turned out to be


func _ready() -> void:
	rod_pivot = Node3D.new()
	add_child(rod_pivot)
	Toon.add(rod_pivot, Toon.cyl(0.03, 0.06, 2.4, 6), Color(0.55, 0.36, 0.18), Vector3(0, 1.2, 0))
	Toon.add(rod_pivot, Toon.cyl(0.09, 0.09, 0.2, 8), Color(0.3, 0.3, 0.35), Vector3(0, 0.35, 0), Vector3(0, 0, 90))
	bobber = Node3D.new()
	add_child(bobber)
	Toon.add(bobber, Toon.sphere(0.16), Color(0.95, 0.25, 0.2), Vector3(0, 0.05, 0))
	Toon.add(bobber, Toon.sphere(0.12), Color(0.98, 0.97, 0.94), Vector3(0, 0.2, 0))
	line = MeshInstance3D.new()
	line.mesh = line_mesh
	line.material_override = Toon.unshaded(Color(0.95, 0.95, 0.95, 0.8), true)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
	visible = false
	_place_spots.call_deferred()


func _place_spots() -> void:
	## Each spot is found by feeling along the shore for a bit of open beach at the water's edge.
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	for isl in main.islands:
		if not SPOTS.has(isl.name):
			continue
		var spot: Array = SPOTS[isl.name]
		for turn in 30:
			var a := deg_to_rad(float(spot[1]) + (12.0 * ((turn + 1) / 2)) * (1.0 if turn % 2 == 0 else -1.0))
			var out := Vector3(cos(a), 0, sin(a))
			var stand := Vector3.ZERO
			var last := 99.0
			for k in 40:
				var p: Vector3 = isl.pos + out * (float(isl.r) * 0.80 + 0.25 * k)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 14.0, p + Vector3.DOWN * 3.0, 1))
				if hit.is_empty():
					break
				var y: float = hit.position.y
				if last < 90.0 and absf(y - last) > 0.45:
					stand = Vector3.ZERO
					break
				last = y
				if y > 0.55 and y < 1.25 and hit.normal.y > 0.8:
					stand = hit.position
			if stand == Vector3.ZERO:
				continue
			# Nothing overhead or in the way, and open water in front.
			var sea := stand + out * 6.5
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(sea + Vector3.UP * 8.0, sea + Vector3.DOWN * 0.3, 1)).is_empty() or not space.intersect_ray(PhysicsRayQueryParameters3D.create(stand + Vector3.UP * 0.6, stand + Vector3.UP * 0.6 + out * 5.0, 1)).is_empty():
				continue
			_spot(isl.name, stand, out, spot[0])
			break


func _spot(isle: String, at: Vector3, out: Vector3, fish: String) -> void:
	places[isle] = at
	var n := Node3D.new()
	n.position = at - out * 0.2 + out.cross(Vector3.UP) * 0.75
	n.rotation.y = atan2(-out.x, -out.z)
	main.add_child(n)
	# A forked stick with a spare rod in it, and a bucket.
	var wood := Color(0.46, 0.32, 0.20)
	Toon.add(n, Toon.cyl(0.035, 0.05, 0.9, 6), wood, Vector3(0, 0.4, -0.2), Vector3(-12, 0, 0))
	for s in [-1.0, 1.0]:
		Toon.add(n, Toon.cyl(0.02, 0.028, 0.26, 5), wood, Vector3(0.06 * s, 0.93, -0.30), Vector3(-12, 0, -26 * s))
	Toon.add(n, Toon.cyl(0.014, 0.034, 2.7, 6), Color(0.62, 0.44, 0.24), Vector3(0, 1.0, -0.75), Vector3(-62, 0, 0))
	Toon.add(n, Toon.cyl(0.20, 0.15, 0.30, 12), Color(0.54, 0.38, 0.24), Vector3(0.45, 0.13, 0.25))
	for y in [0.06, 0.22]:
		Toon.add(n, Toon.cyl(0.196 - 0.02 * (0.22 - y) * 5.0, 0.190 - 0.02 * (0.22 - y) * 5.0, 0.03, 12), Color(0.30, 0.30, 0.34), Vector3(0.45, y, 0.25))
	main.add_interactable(at + Vector3(0, 0.4, 0), 1.9, "E  Cast a line", func(): start(out, fish), func(): return not main.player.in_boat)


func start(out := Vector3(0, 0, -1), fish := "") -> void:
	var p: CharacterBody3D = main.player
	aim = out
	local = fish
	main.state = "fish"
	p.controls_enabled = false
	p.velocity = Vector3.ZERO
	p.facing = aim
	visible = true
	phase = "cast"
	cast_t = 0.0
	bobber_pos = _throw_to()
	main.play_sfx("swing")


func _throw_to() -> Vector3:
	var to: Vector3 = main.player.global_position + aim * randf_range(5.5, 7.5) + aim.cross(Vector3.UP) * randf_range(-1.5, 1.5)
	return Vector3(to.x, 0.0, to.z)


func stop() -> void:
	phase = "idle"
	visible = false
	if fish_node:
		fish_node.queue_free()
		fish_node = null
	main.state = "play"
	main.player.controls_enabled = true
	main.player.input_lock = 0.2
	main.dialog_closed_frame = Engine.get_process_frames()
	main.hud.set_prompt("")


func _process(delta: float) -> void:
	if phase == "idle":
		return
	var p: CharacterBody3D = main.player
	var yaw := atan2(-aim.x, -aim.z)
	rod_pivot.global_position = p.global_position + Vector3(0.35, 0.95, -0.25).rotated(Vector3.UP, yaw)
	var tilt := -0.9
	if phase == "cast":
		cast_t += delta
		tilt = lerpf(0.6, -0.9, clampf(cast_t / 0.45, 0.0, 1.0))
	elif phase == "reel":
		tilt = -0.2
	rod_pivot.rotation = Vector3(tilt, yaw, 0)
	var tip := rod_pivot.to_global(Vector3(0, 2.4, 0))
	var sea: float = main.wave_height(bobber_pos.x, bobber_pos.z)
	dunk = move_toward(dunk, 0.0, delta * 1.5)
	var bob_target := Vector3(bobber_pos.x, sea - dunk, bobber_pos.z)
	if phase == "cast":
		var k := clampf(cast_t / 0.7, 0.0, 1.0)
		bobber.global_position = tip.lerp(bob_target, k) + Vector3.UP * sin(k * PI) * 2.5
		if k >= 1.0:
			phase = "wait"
			timer = randf_range(2.5, 7.0)
			nibble_timer = randf_range(0.8, 2.0)
			main.spawn_burst(bob_target, Color(0.9, 0.97, 1.0), 8, 0.12)
			main.play_sfx("splash")
	else:
		bobber.global_position = bob_target
	_draw_line(tip, bobber.global_position + Vector3.UP * 0.2)

	var stop_pressed := Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("move_back")
	match phase:
		"cast":
			main.hud.set_prompt("")
		"wait":
			main.hud.set_prompt("Wait for a bite...      Space  Stop fishing")
			timer -= delta
			nibble_timer -= delta
			if nibble_timer <= 0.0:
				nibble_timer = randf_range(1.0, 2.5)
				dunk = 0.12
				main.play_sfx("tick")
			if Input.is_action_just_pressed("interact"):
				main.hud.show_message("Too early! Wait for the bobber to dive.", 2.0)
				_recast()
			elif stop_pressed:
				stop()
			elif timer <= 0.0:
				phase = "bite"
				timer = 0.85
				dunk = 0.6
				main.spawn_burst(bob_target, Color(0.9, 0.97, 1.0), 14, 0.18)
				main.play_sfx("splash")
				main.hud.flash(Color(1, 1, 1, 0.12), 0.1)
		"bite":
			main.hud.set_prompt("!!  E  Reel in!  !!")
			dunk = maxf(dunk, 0.45)
			timer -= delta
			if Input.is_action_just_pressed("interact"):
				_catch()
			elif timer <= 0.0:
				main.hud.show_message("It got away...", 2.0)
				_recast()
		"reel":
			main.hud.set_prompt("")
			fish_t += delta / 0.7
			if fish_node:
				var to := p.global_position + Vector3(0, 1.6, 0)
				fish_node.global_position = fish_from.lerp(to, fish_t) + Vector3.UP * sin(fish_t * PI) * 3.0
				fish_node.rotation.z += delta * 14.0
			if fish_t >= 1.0:
				_land_fish()


func _recast() -> void:
	phase = "cast"
	cast_t = 0.0
	bobber_pos = _throw_to()
	main.play_sfx("swing")


func _pick_fish() -> String:
	if local != "" and randf() < LOCAL:
		return local
	var r := randf()
	if r < 0.05:
		return "galefish"
	if main.night > 0.5 and r < 0.35:
		return "moonfish"
	if r < 0.45:
		return "snapper"
	return "sardine"


func _catch() -> void:
	fish_kind = _pick_fish()
	var f: Dictionary = FISH[fish_kind]
	phase = "reel"
	fish_t = 0.0
	fish_from = bobber.global_position
	fish_node = Node3D.new()
	add_child(fish_node)
	var s: float = f.size
	Toon.add(fish_node, Toon.sphere(0.35), f.color, Vector3.ZERO, Vector3.ZERO, Vector3(1.6, 0.8, 0.55) * s)
	var tail := PrismMesh.new()
	tail.size = Vector3(0.5, 0.45, 0.12)
	Toon.add(fish_node, tail, f.color.darkened(0.2), Vector3(-0.65 * s, 0, 0), Vector3(0, 0, 90), Vector3.ONE * s)
	Toon.add(fish_node, Toon.sphere(0.06), Color(0.1, 0.1, 0.12), Vector3(0.38 * s, 0.08 * s, 0.17 * s))
	fish_node.global_position = fish_from
	main.spawn_burst(fish_from, Color(0.9, 0.97, 1.0), 20, 0.22)
	main.play_sfx("splash")


func _land_fish() -> void:
	var f: Dictionary = FISH[fish_kind]
	var first: bool = not main.fish_log.has(fish_kind)
	main.fish_log[fish_kind] = int(main.fish_log.get(fish_kind, 0)) + 1
	main.glass += int(f.glass)
	main.galley.put_by(fish_kind if fish_kind in DOCK else "fine")
	main.spawn_burst(main.player.global_position + Vector3(0, 1.6, 0), Color(1, 0.95, 0.6), 16, 0.2)
	if fish_node:
		fish_node.queue_free()
		fish_node = null
	var msg := "Caught a %s!  +%d doubloons" % [f.name, f.glass]
	if first:
		msg += ("\n" + str(f.say) if f.has("say") else "") + "\nNew entry in your fish log (%d/%d)" % [main.fish_log.size(), ORDER.size()]
		main.play_sfx("chime")
	else:
		main.play_sfx("pop")
	main.hud.show_message(msg, 3.0)
	main.save_game()
	_recast()


func dock_done() -> bool:
	return DOCK.all(func(k): return main.fish_log.has(k))


func _draw_line(a: Vector3, b: Vector3) -> void:
	line_mesh.clear_surfaces()
	line_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	var steps := 10
	for i in steps + 1:
		var k := float(i) / steps
		var pt := a.lerp(b, k) + Vector3.DOWN * sin(k * PI) * 0.6
		line_mesh.surface_add_vertex(line.to_local(pt))
	line_mesh.surface_end()
