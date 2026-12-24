extends Node3D
## The small things that move, round what people have put up: weathercocks that know which way the wind
## is, swallows that live in the barns, a marker on the water wherever a trial comes up, and ladders on
## the lookouts for anybody who'd like to look out.

const Toon = preload("res://scripts/toon.gd")
const NEAR := 95.0
const PURSE := 25
# What there is to be seen, once you're up it.
const VIEWS := {
	"Gull Rock": ["You can see every gull on the rock from here. They can all see you. They stop talking.", "There's a notebook on a string. \"Tuesday. Gulls: 900. Wednesday. Gulls: 900. Thursday. Gulls: 901!!\""],
	"Brawler's Ring": ["You can see right into the ring. There's a chair, a cushion, and a chart of who's going to win. It's got tonight's on it already.", "Somebody's carved EVENS into the rail. Somebody else has carved it again, underneath, for more."],
	"Redsail Fort": ["You can see straight into the fort. You can see the gate, and the powder, and a man having his dinner on a drum.", "There's a flag to run up if you see anything. It's been used as a tablecloth. It's seen something."],
	"Hookspire": ["Out. As described.", "Every rope up here's got a label. The label's got a rope. That rope's got a label."],
}
const COCKS := [Color(0.22, 0.20, 0.23), Color(0.62, 0.42, 0.20), Color(0.30, 0.42, 0.40)]

var main: Node
var climbed: Array = []
var vanes: Array = []          # {"n", "at", "k"}
var flocks: Array = []         # {"at", "birds", "r"}
var floats: Array = []         # {"id", "n", "at", "flag"}
var t := 0.0
var look_t := 0.0


func build() -> void:
	if not main.places.done:
		await main.places.finished
	for isle in main.places.built:
		for b in main.places.built[isle]:
			match b.model:
				"pl_watchtower": _lookout(isle, b)
				"pl_barn":
					_vane(b, Vector3(0, 4.54, -2.2))
					_swallows(b)
				"pl_croft":
					if hash(b.at.round()) % 3 != 0:
						_vane(b, Vector3(0, 4.08, -1.7))
	for q in main.TrialsScript.LIST:
		if q.has("sea") and main.trials.stones.has(q.id):
			_buoy(q)


# ---------------------------------------------------------------- up the ladder

func _lookout(isle: String, b: Dictionary) -> void:
	var turn := Basis(Vector3.UP, b.yaw)
	var foot: Vector3 = b.at + turn * Vector3(0, 0, -2.25) * b.s
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 2.0, foot + Vector3.DOWN * 3.0, 1))
	if not hit.is_empty():
		foot.y = hit.position.y
	var top: Vector3 = b.at + turn * Vector3(0, 4.42, -0.35) * b.s
	var free := func(): return main.trials.on == "" and not main.player.in_boat and not main.player.riding
	main.add_interactable(foot + Vector3.UP * 0.4, 1.3, "E  Climb the lookout", _up.bind(isle, top, b.yaw), free)
	main.add_interactable(top + turn * Vector3(0, 0.2, -0.75) * b.s, 0.85, "E  Climb down", _down.bind(foot, b.yaw), free)


func _up(isle: String, top: Vector3, yaw: float) -> void:
	main.sounds.at("creak%d" % (randi() % 3), top, 4.0)
	main._teleport(top + Vector3.UP * 0.12, yaw + PI)
	main.player.facing = Vector3(sin(yaw), 0, cos(yaw))
	var says: Array = VIEWS.get(isle, ["Quite a long way down."])
	if not climbed.has(isle):
		climbed.append(isle)
		main.glass += PURSE
		main.play_sfx("chime")
		main.hud.show_message(says[0], 4.2)
		main.hud.toast("There's a purse under the loose board. There's always a loose board. +%d doubloons" % PURSE, "coin", 5.0)
		main.save_game()
	else:
		main.hud.show_message(says[randi() % says.size()], 3.6)


func _down(foot: Vector3, yaw: float) -> void:
	main.sounds.at("creak%d" % (randi() % 3), foot, 2.0)
	main._teleport(foot + Vector3.UP * 0.4, yaw + PI)


# ---------------------------------------------------------------- which way the wind is

func _vane(b: Dictionary, at: Vector3) -> void:
	var k := absi(hash(b.at.round()))
	var n := Node3D.new()
	add_child(n)
	n.global_position = b.at + Basis(Vector3.UP, b.yaw) * at * b.s
	var c: Color = COCKS[k % COCKS.size()]
	Toon.add(n, Toon.cyl(0.022, 0.03, 0.95, 6), c, Vector3(0, 0.35, 0))
	Toon.add(n, Toon.sphere(0.05, 10, 6), Color(0.92, 0.72, 0.32), Vector3(0, 0.84, 0))
	for q in [Vector3(0.36, 0.03, 0.03), Vector3(0.03, 0.03, 0.36)]:
		Toon.add(n, Toon.box(q), c, Vector3(0, 0.48, 0))
	var arm := Node3D.new()
	arm.position.y = 0.92
	n.add_child(arm)
	Toon.add(arm, Toon.box(Vector3(0.025, 0.03, 0.95)), c)
	Toon.add(arm, Toon.cyl(0.0, 0.085, 0.20, 4), c, Vector3(0, 0, -0.55), Vector3(-90, 0, 0), Vector3(1, 1, 0.3))
	Toon.add(arm, Toon.box(Vector3(0.02, 0.20, 0.22)), c, Vector3(0, 0.03, 0.44))
	match k % 3:
		0:      # a cockerel, or it was going to be
			Toon.add(arm, Toon.sphere(0.15, 12, 8), c, Vector3(0, 0.20, 0.02), Vector3.ZERO, Vector3(0.22, 1.0, 1.25))
			Toon.add(arm, Toon.sphere(0.08, 10, 6), c, Vector3(0, 0.38, -0.16), Vector3.ZERO, Vector3(0.3, 1.1, 0.9))
			Toon.add(arm, Toon.sphere(0.13, 10, 6), c, Vector3(0, 0.33, 0.22), Vector3(-35, 0, 0), Vector3(0.18, 1.3, 0.6))
		1:      # a fish
			Toon.add(arm, Toon.sphere(0.14, 12, 8), c, Vector3(0, 0.17, 0), Vector3.ZERO, Vector3(0.22, 0.8, 2.0))
			Toon.add(arm, Toon.cyl(0.0, 0.14, 0.18, 3), c, Vector3(0, 0.17, 0.30), Vector3(-90, 0, 0), Vector3(0.25, 1, 1))
		2:      # a boat
			Toon.add(arm, Toon.box(Vector3(0.03, 0.09, 0.42)), c, Vector3(0, 0.10, 0))
			Toon.add(arm, Toon.box(Vector3(0.02, 0.34, 0.02)), c, Vector3(0, 0.30, 0))
			Toon.add(arm, Toon.cyl(0.0, 0.17, 0.30, 3), c, Vector3(0, 0.30, 0.09), Vector3.ZERO, Vector3(0.12, 1, 1))
	vanes.append({"n": n, "arm": arm, "k": float(k % 100)})


# ---------------------------------------------------------------- who's in the barn

func _swallows(b: Dictionary) -> void:
	var birds: Array = []
	for i in 5:
		var n := Node3D.new()
		add_child(n)
		var dark := Color(0.13, 0.16, 0.27)
		Toon.add(n, Toon.sphere(0.075, 10, 6), dark, Vector3.ZERO, Vector3.ZERO, Vector3(0.75, 0.7, 2.0))
		Toon.add(n, Toon.sphere(0.055, 8, 5), Color(0.94, 0.88, 0.78), Vector3(0, -0.02, -0.03), Vector3.ZERO, Vector3(0.75, 0.6, 1.9))
		var wings: Array = []
		for s in [-1.0, 1.0]:
			var w := Node3D.new()
			w.position = Vector3(0.03 * s, 0.02, -0.02)
			n.add_child(w)
			Toon.add(w, Toon.cyl(0.0, 0.10, 0.40, 3), dark, Vector3(0.19 * s, 0, 0.05), Vector3(0, 24 * s, -90 * s), Vector3(1, 1, 0.10))
			Toon.add(n, Toon.cyl(0.0, 0.03, 0.24, 3), dark, Vector3(0.035 * s, 0, 0.24), Vector3(90, 8 * s, 0), Vector3(1, 1, 0.3))
			wings.append(w)
		n.visible = false
		birds.append({"n": n, "w": wings, "a": i * 1.3, "r": 5.0 + 1.4 * i, "h": 5.0 + 0.9 * ((i * 3) % 5), "v": 1.15 - 0.09 * i, "k": i * 2.1})
	flocks.append({"at": b.at, "birds": birds, "on": false})


# ---------------------------------------------------------------- mind out, there's a floor coming up

func _buoy(q: Dictionary) -> void:
	var isl: Dictionary = main.trials._isle(q.id)
	var n := Node3D.new()
	add_child(n)
	n.global_position = Vector3(isl.pos.x + q.sea[0], 0, isl.pos.z + q.sea[1])
	Toon.add(n, Toon.cyl(0.52, 0.62, 0.62, 18), Color(0.80, 0.26, 0.20), Vector3(0, 0.12, 0))
	Toon.add(n, Toon.cyl(0.535, 0.545, 0.20, 18), Color(0.95, 0.92, 0.84), Vector3(0, 0.22, 0))
	Toon.add(n, Toon.cyl(0.10, 0.44, 0.60, 14), Color(0.80, 0.26, 0.20), Vector3(0, 0.72, 0))
	var pole := Toon.add(n, Toon.cyl(0.03, 0.04, 2.3, 7), Color(0.40, 0.30, 0.22), Vector3(0, 1.9, 0))
	Toon.add(n, Toon.torus(0.13, 0.19, 18, 6), Color(0.92, 0.72, 0.32), Vector3(0, 3.12, 0), Vector3(90, 0, 0))
	var f := Toon.flag(pole, Vector2(1.05, 0.52), Color.WHITE, Vector3(0, 0.80, 0), 0.0)
	floats.append({"id": q.id, "n": n, "flag": f, "had": -1, "k": float(absi(hash(q.id)) % 60)})


func _process(delta: float) -> void:
	t += delta
	var eye: Vector3 = main.cam_rig.global_position if main.cam_rig else Vector3.ZERO
	look_t -= delta
	var think := look_t <= 0.0
	if think:
		look_t = 0.5
	var yaw := atan2(main.wind_dir.x, main.wind_dir.z)
	for v in vanes:
		if think:
			v.n.visible = v.n.global_position.distance_squared_to(eye) < NEAR * NEAR
		if v.n.visible:
			# It points where the wind's from, and it can't leave it alone.
			var go: float = yaw + (0.16 * sin(t * 1.7 + v.k) + 0.07 * sin(t * 4.3 + v.k)) * (0.5 + float(main.wind_strength))
			v.arm.rotation.y = lerp_angle(v.arm.rotation.y, go, clampf(delta * 2.4, 0.0, 1.0))
	for f in flocks:
		if think:
			f.on = main.night < 0.45 and f.at.distance_squared_to(eye) < 80.0 * 80.0
			for b in f.birds:
				b.n.visible = f.on
		if f.on:
			for b in f.birds:
				b.a += delta * b.v * (1.0 + 0.35 * sin(t * 0.7 + b.k))
				var r: float = b.r * (1.0 + 0.30 * sin(t * 0.43 + b.k))
				var at: Vector3 = f.at + Vector3(cos(b.a) * r, b.h + 1.5 * sin(t * 0.9 + b.k), sin(b.a * 1.0) * r * 0.8)
				var way: Vector3 = at - b.n.global_position
				b.n.global_position = at
				if way.length_squared() > 0.00001:
					b.n.rotation = Vector3(clampf(way.y / maxf(way.length(), 0.001), -0.8, 0.8), atan2(-way.x, -way.z), 0.55)
				# Three beats and a glide.
				var beat := sin(t * 26.0 + b.k) * (1.0 if fmod(t * 0.8 + b.k, 1.6) < 0.9 else 0.12)
				b.w[0].rotation.z = -0.15 - 0.75 * beat
				b.w[1].rotation.z = 0.15 + 0.75 * beat
	for q in floats:
		if think:
			q.n.visible = q.n.global_position.distance_squared_to(eye) < 190.0 * 190.0 and main.trials.on != q.id
			var m := int(main.trials.best.get(q.id, 0))
			if m != q.had:
				q.had = m
				q.flag.material_override.set_shader_parameter("albedo", main.trials.TINTS[m] if m > 0 else Color(0.20, 0.46, 0.50))
		if q.n.visible:
			var at: Vector3 = q.n.global_position
			q.n.position.y = main.wave_height(at.x, at.z) - 0.05
			q.n.rotation = Vector3(0.12 * sin(t * 1.1 + q.k), q.k, 0.14 * sin(t * 0.83 + q.k * 2.0))


func pack() -> Dictionary:
	return {"climbed": climbed}


func unpack(d: Dictionary) -> void:
	climbed = Array(d.get("climbed", []))
