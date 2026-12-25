extends Node3D
## One of the Regional Offices: decking, a rail, eight things to tie a rope to, and somebody waiting.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const Join = preload("res://scripts/join.gd")
const BollardScript = preload("res://scripts/bollard.gd")
const CabinetScript = preload("res://scripts/cabinet.gd")
const Indoors = preload("res://scripts/indoors.gd")
const KINDS := {"stoutly": preload("res://scripts/manager_stoutly.gd"), "highmark": preload("res://scripts/manager_highmark.gd"), "twins": preload("res://scripts/manager_twin.gd"), "approval": preload("res://scripts/manager_stamper.gd")}
const HALF := 12.0
const TOP := 1.45
const RED := Color(0.70, 0.15, 0.14)
const CREAM := Color(0.93, 0.86, 0.70)
const WOOD := Color(0.56, 0.42, 0.29)
const DARK := Color(0.36, 0.26, 0.18)

var main: Node
var managers: Node3D
var spec := {}
var boss: Node3D
var second: Node3D
var on := false                # it's being taken up with them
var off_t := 0.0
var body: StaticBody3D
var asks: Array = []
var over := false


func _ready() -> void:
	over = managers.has(spec.id)
	_deck()
	_furniture()
	if not over:
		_somebody()


func _box(size: Vector3, at: Vector3, tilt := 0.0, yaw := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = at
	cs.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
	body.add_child(cs)


func _deck() -> void:
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	_box(Vector3(HALF * 2.0, 0.5, HALF * 2.0), Vector3(0, TOP - 0.25, 0))
	var boards := SurfaceTool.new()
	boards.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	for i in n:
		var x := -HALF + (i + 0.5) * HALF * 2.0 / n
		for k in 3:
			var z := (k - 1) * HALF * 2.0 / 3.0 + (0.7 * sin(i * 2.3) if k != 1 else 0.0)
			boards.append_from(Toon.box(Vector3(HALF * 2.0 / n - 0.03, 0.12, HALF * 2.0 / 3.0 - 0.04)), 0, Transform3D(Basis(Vector3.UP, 0.003 * sin(i * 5.0)), Vector3(x, TOP - 0.06 + 0.008 * sin(i * 3.1 + k), clampf(z, -HALF * 0.667, HALF * 0.667))))
	_mesh(boards, Toon.mat_surface(WOOD, 4))
	var under := SurfaceTool.new()
	under.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]:
		under.append_from(Toon.box(Vector3(HALF * 2.0 + 0.3, 0.5, 0.3)), 0, Transform3D(Basis(), Vector3(0, TOP - 0.36, s * HALF)))
		under.append_from(Toon.box(Vector3(0.3, 0.5, HALF * 2.0 + 0.3)), 0, Transform3D(Basis(), Vector3(s * HALF, TOP - 0.36, 0)))
	for i in 5:
		for k in 5:
			if i in [0, 4] or k in [0, 4]:
				under.append_from(Toon.cyl(0.62, 0.62, 1.7, 12), 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3((i - 2) * HALF * 0.47, 0.45, (k - 2) * HALF * 0.47)))
	# Two ways up out of the water.
	for s in [-1.0, 1.0]:
		var ramp := Transform3D(Basis(Vector3.RIGHT, 0.55 * s), Vector3(0, TOP - 1.32, s * (HALF + 2.15)))
		under.append_from(Toon.box(Vector3(2.6, 0.14, 5.2)), 0, ramp)
		_box(Vector3(2.6, 0.2, 5.2), ramp.origin, 0.55 * s)
	_mesh(under, Toon.mat_surface(DARK, 4))
	# A rail, with gaps at the ramps.
	var rail := SurfaceTool.new()
	rail.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		var gap := side % 2 == 0
		for i in 9:
			var x := -HALF + 0.2 + i * (HALF * 2.0 - 0.4) / 8.0
			if gap and absf(x) < 1.0:
				continue
			rail.append_from(Toon.cyl(0.07, 0.09, 1.05, 7), 0, Transform3D(turn, turn * Vector3(x, TOP + 0.5, HALF - 0.15)))
		for q in ([[-1.0, HALF - 1.6], [1.0, HALF - 1.6]] if gap else [[0.0, HALF * 2.0]]):
			var mid: float = q[0] * (HALF + 1.6) * 0.5
			var long: float = q[1]
			for y in [0.55, 0.98]:
				rail.append_from(Toon.box(Vector3(long, 0.07, 0.07)), 0, Transform3D(turn, turn * Vector3(mid, TOP + y, HALF - 0.15)))
			var at := turn * Vector3(mid, TOP + 0.5, HALF - 0.15)
			_box(Vector3(long, 1.0, 0.14), at, 0.0, side * PI * 0.5)
	_mesh(rail, Toon.mat_surface(Color(0.62, 0.20, 0.17), 4))
	var hull := StaticBody3D.new()
	hull.collision_layer = 2
	hull.collision_mask = 0
	add_child(hull)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(HALF * 2.0 + 0.6, 5.0, HALF * 2.0 + 0.6)
	cs.shape = b
	hull.add_child(cs)


func _mesh(st: SurfaceTool, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.visibility_range_end = 420.0
	add_child(mi)


func _furniture() -> void:
	for i in 8:
		var a := (i + 0.5) * TAU / 8.0
		var b := BollardScript.new()
		b.main = main
		b.position = Vector3(cos(a), 0, sin(a)) * 8.6 + Vector3.UP * TOP
		b.rotation.y = atan2(cos(a), sin(a))
		add_child(b)
	if spec.id in ["stoutly", "twins"]:
		for i in 4:
			var c := CabinetScript.new()
			c.main = main
			var a := i * PI * 0.5 + PI * 0.25
			c.position = Vector3(cos(a), 0, sin(a)) * (4.6 if spec.id == "stoutly" else 6.4) + Vector3.UP * TOP
			c.rotation.y = randf() * TAU
			add_child(c)
	else:
		for s in [-1.0, 1.0]:
			var b := BollardScript.new()
			b.main = main
			b.position = Vector3(3.6 * s, TOP, 0)
			add_child(b)
	# Whatever makes a bit of sea feel like an office.
	var red := Color(0.36, 0.09, 0.12) if not over else Color(0.14, 0.30, 0.36)
	for q in [[Vector3(2.4, 0.02, HALF * 2.0 - 0.6), Vector3(0, TOP + 0.012, 0), red], [Vector3(1.9, 0.02, HALF * 2.0 - 0.6), Vector3(0, TOP + 0.020, 0), red.lightened(0.10)], [Vector3(7.0, 0.02, 7.0), Vector3(0, TOP + 0.026, 0), red.darkened(0.12)], [Vector3(6.3, 0.02, 6.3), Vector3(0, TOP + 0.034, 0), CREAM], [Vector3(6.0, 0.02, 6.0), Vector3(0, TOP + 0.042, 0), red]]:
		var rug := Toon.add(self, Toon.box(q[0]), q[2], q[1])
		rug.material_override = Toon.mat_surface(q[2], 2)
		rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rug.visibility_range_end = 200.0
	for q in [["rm_plant", Vector3(10.6, TOP, 10.6), 0.4, 1.7], ["rm_plant", Vector3(-10.6, TOP, 10.6), 2.0, 1.7], ["rm_plant", Vector3(-10.9, TOP, -10.9), 1.0, 1.5], ["rm_form", Vector3(10.7, TOP, 3.6), -PI * 0.5, 1.0], ["rm_form", Vector3(10.7, TOP, 0.4), -PI * 0.5, 1.0], ["rm_clock", Vector3(-10.8, TOP, 3.0), PI * 0.5, 1.0], ["rm_coat", Vector3(-10.8, TOP, 1.4), PI * 0.5, 1.15], ["rm_table", Vector3(-10.2, TOP, -4.2), PI * 0.5, 1.0], ["rm_teaset", Vector3(-10.2, TOP + 0.86, -4.2), 0.3, 1.0]]:
		var mi := Beasts._scenery(self, "room", Indoors.PAINT, q[0], q[1], q[2], q[3], {})
		mi.visibility_range_end = 110.0
	for q in [[Vector3(0.9, 0.6, 2.2), Vector3(10.7, TOP + 0.3, 3.6)], [Vector3(0.9, 0.6, 2.2), Vector3(10.7, TOP + 0.3, 0.4)], [Vector3(0.9, 2.2, 0.9), Vector3(-10.9, TOP + 1.1, 3.0)], [Vector3(1.2, 0.9, 1.4), Vector3(-10.3, TOP + 0.45, -4.2)]]:
		_box(q[0], q[1])
	var desk := Beasts._scenery(self, "isle", DressScript.BASE, "ls_office", Vector3(-8.4, TOP, -9.3), PI, 1.0, {7: RED if not over else Color(0.20, 0.44, 0.52)})
	desk.visibility_range_end = 260.0
	_box(Vector3(2.2, 1.0, 1.1), Vector3(-8.4, TOP + 0.5, -9.1))
	Toon.add(self, Toon.cyl(0.09, 0.13, 8.4, 8), Color(0.86, 0.80, 0.68), Vector3(9.6, TOP + 4.2, -9.6))
	var f := Toon.flag(self, Vector2(3.4, 2.0), RED if not over else Color(0.20, 0.44, 0.52), Vector3(9.6, TOP + 7.2, -9.6), -60.0, CREAM, 1, Color(0.12, 0.1, 0.12), 0.0, 0.25)
	f.visibility_range_end = 420.0
	for s in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = "REGIONAL OFFICE" if not over else "TO LET"
		l.font_size = 90
		l.pixel_size = 0.0095
		l.outline_size = 18
		l.modulate = CREAM
		l.position = Vector3(0, TOP - 0.36, s * (HALF + 0.36))
		l.rotation.y = 0.0 if s > 0.0 else PI
		l.visibility_range_end = 130.0
		add_child(l)


func _somebody() -> void:
	boss = KINDS[spec.id].new()
	_introduce(boss)
	boss.position = Vector3(0, TOP + 0.05, -1.0)
	add_child(boss)
	if spec.id == "twins":
		second = KINDS.twins.new()
		second.lead = false
		_introduce(second)
		second.position = Vector3(1.7, TOP + 0.05, -1.0)
		boss.position.x = -1.7
		add_child(second)
		boss.partner = second
		second.partner = boss
	var it := {"pos": global_position + Vector3(0, TOP + 0.6, -1.0), "r": 4.6, "prompt": "E  Take it up with %s" % ("them" if spec.id == "twins" else "him"), "action": talk, "valid": func(): return is_inside_tree() and not on and not over and main.state == "play"}
	main.interactables.append(it)
	asks.append(it)


func _introduce(b: Node3D) -> void:
	b.main = main
	b.office = self
	b.title = spec.name
	b.set_meta("danger", int(spec.danger))


func talk() -> void:
	main.open_dialog(spec.name, spec.says, ["Take it up with %s" % ("them" if spec.id == "twins" else "him"), "I'll come back"], func(c: int):
		if c == 0:
			start())


func start() -> void:
	if on or over:
		return
	on = true
	off_t = 0.0
	boss.begin()
	if second != null:
		second.begin()
	main.play_sfx("roar")
	main.hud.set_boss(spec.name, 1.0)
	main.hud.toast(boss.advice().get_slice("\n", 1), "quest", 9.0)


func board() -> void:
	## Out of your boat and up the ramp.
	var side := 1.0 if main.boat.global_position.z >= global_position.z else -1.0
	main._leave_boat()
	main.boat.speed = 0.0
	main.player.global_position = global_position + Vector3(0, TOP + 0.3, side * (HALF - 1.4))
	main.player.velocity = Vector3.ZERO
	main.player.facing = Vector3(0, 0, -side)
	main.cam_rig.yaw = 0.0 if side > 0.0 else PI
	main.cam_rig.snap()


func reset(words := "") -> void:
	on = false
	main.hud.set_boss("", 0.0)
	for b in [boss, second]:
		if is_instance_valid(b):
			b.queue_free()
	boss = null
	second = null
	for it in asks:
		main.interactables.erase(it)
	asks = []
	if words != "":
		main.hud.toast(words, "quest", 6.0)
	_somebody()


func won() -> void:
	on = false
	over = true
	for it in asks:
		main.interactables.erase(it)
	asks = []
	var b := boss
	var c := second
	main.sounds.at("cheer", global_position, 4.0, 90.0)
	get_tree().create_timer(1.3).timeout.connect(func():
		if not is_inside_tree():
			return
		main.hud.show_message(spec.after_, 4.0)
		for n in [b, c]:
			if is_instance_valid(n):
				# Over the side, without any fuss.
				var tw: Tween = n.create_tween()
				var out := Vector3(n.position.x + (HALF + 3.0) * (1.0 if n.position.x >= 0.0 else -1.0), -3.5, n.position.z)
				tw.tween_property(n, "position", (n.position + out) * 0.5 + Vector3.UP * 5.0, 0.7).set_ease(Tween.EASE_OUT)
				tw.tween_property(n, "position", out, 0.6).set_ease(Tween.EASE_IN)
				tw.tween_callback(func():
					main.play_sfx("splash")
					main.spawn_burst(n.global_position * Vector3(1, 0, 1), Color(0.9, 0.97, 1.0), 70, 0.5)
					n.queue_free())
		get_tree().create_timer(3.2).timeout.connect(func():
			managers.won(spec.id)))


func _physics_process(delta: float) -> void:
	if not on or main.state != "play":
		return
	var p: CharacterBody3D = main.player
	var d := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z)
	var aboard: bool = maxf(absf(d.x), absf(d.y)) < HALF + 1.0 and p.global_position.y > global_position.y + TOP - 0.8 and not p.in_boat
	off_t = 0.0 if aboard else off_t + delta
	if p.health <= 0 or main.died_timer >= 0.0:
		reset.call_deferred("")
	elif off_t > 9.0 or d.length() > 40.0:
		reset.call_deferred("%s has gone back to %s paperwork. It'll be as if you'd never been." % [spec.name, "their" if spec.id == "twins" else "his"])


func _exit_tree() -> void:
	for it in asks:
		main.interactables.erase(it)
	if on:
		main.hud.set_boss("", 0.0)
