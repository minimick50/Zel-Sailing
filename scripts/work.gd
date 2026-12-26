extends Node3D
## One of the things an isle's built itself. It stands at 0 and faces -z, which is either whoever's
## coming or the sea. The rest of them start from this.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Bird = preload("res://scripts/divebird.gd")
const DressScript = preload("res://scripts/dress.gd")
const Fighter = preload("res://scripts/fighter.gd")
const Kit = preload("res://scripts/hud_kit.gd")
const Keys = preload("res://scripts/key_names.gd")
const Controls = preload("res://scripts/controls_list.gd")
const FX = preload("res://scripts/fx.gd")
const Land = preload("res://scripts/land.gd")
const TEAL := Color(0.16, 0.42, 0.50)
const WOOD := Color(0.56, 0.41, 0.27)
const DARK := Color(0.36, 0.26, 0.18)
const PARCH := Color(0.96, 0.90, 0.76)

var main: Node
var works: Node
var id := ""
var spec := {}
var site_ := {}
var near := 999.0
var is_open := true
var body: StaticBody3D
var hull: StaticBody3D
var tape: Node3D


func build() -> void:
	pass


func play(_delta: float) -> void:
	## Every step, while you're on it.
	pass


func idle(_delta: float) -> void:
	## Every frame, if you're anywhere about.
	pass


func stop() -> void:
	## Whatever you were doing, you aren't.
	pass


func morning() -> void:
	pass


func line() -> String:
	return ""


func paint(_ci: Control) -> void:
	pass


func opened(yes: bool) -> void:
	if yes == is_open and (yes or tape != null):
		return
	is_open = yes
	if tape != null:
		tape.queue_free()
		tape = null
	if not yes:
		_shut()


func _shut() -> void:
	## They've been round. There's a notice.
	tape = Node3D.new()
	add_child(tape)
	var z: float = -float(site_.r) - 0.3 if spec.on != "shore" else 0.6
	var red := Color(0.72, 0.16, 0.14)
	for k in 2:
		var bar := Toon.add(tape, Toon.box(Vector3(float(site_.r) * 1.7, 0.16, 0.03)), red if k == 0 else Color(0.94, 0.88, 0.74), Vector3(0, 0.75 + 0.32 * k, z), Vector3(0, 0, 4.0 - 8.0 * k))
		bar.visibility_range_end = 90.0
	var say := Label3D.new()
	say.text = "CLOSED\nFOR INSPECTION"
	say.font_size = 44
	say.pixel_size = 0.0055
	say.outline_size = 10
	say.modulate = Color(1.0, 0.94, 0.82)
	say.position = Vector3(0, 1.45, z - 0.04)
	say.rotation.y = PI if spec.on != "shore" else 0.0
	tape.add_child(say)


func grow() -> void:
	## It goes up quite quickly. They'd already cut the wood.
	scale = Vector3(1, 0.05, 1)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func can() -> bool:
	return is_open and works.game == null and main.state == "play" and not main.player.in_boat and not main.player.riding and not main.sea_fight()


# ---------------------------------------------------------------- bits to build with

func piece(model: String, at := Vector3.ZERO, yaw := 0.0, s := 1.0, over := {}, under: Node3D = null) -> MeshInstance3D:
	var mi := Beasts._scenery(under if under != null else self, "isle", DressScript.BASE, model, at, yaw, s, over)
	mi.visibility_range_end = 240.0
	return mi


func solid(size: Vector3, at: Vector3, yaw := 0.0, tilt := 0.0) -> CollisionShape3D:
	if body == null:
		body = StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		add_child(body)
	var b := BoxShape3D.new()
	b.size = size
	var cs := CollisionShape3D.new()
	cs.shape = b
	cs.position = at
	cs.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
	body.add_child(cs)
	return cs


func round_(r: float, h: float, at: Vector3) -> void:
	solid(Vector3.ONE, at).shape = main._cyl_shape(r, h)


func spot(at: Vector3, r: float, says: String, does: Callable, when := Callable()) -> void:
	## when: as well as being open, and nobody being on it.
	var here := global_transform.orthonormalized() * at
	main.add_interactable(here, r, says, does, func(): return can() and (not when.is_valid() or when.call()))
	works.asks.append(main.interactables[-1])


func deck(wide: float, long: float, from := -1.2) -> void:
	## Planks out over the water, on legs, with a slope up on to them.
	var n := int(long / 0.42)
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var z := -from - (i + 0.5) * long / n
		var b := Toon.box(Vector3(wide, 0.10, long / n - 0.03))
		made.append_from(b, 0, Transform3D(Basis(Vector3.UP, 0.012 * sin(i * 7.0)), Vector3(0.03 * sin(i * 3.7), -0.05 + 0.008 * sin(i * 5.1), z)))
	var top := MeshInstance3D.new()
	top.mesh = made.commit()
	top.material_override = Toon.mat_surface(WOOD, 4)
	top.visibility_range_end = 260.0
	add_child(top)
	var legs := SurfaceTool.new()
	legs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := maxi(int(long / 3.0), 1)
	for i in rows + 1:
		var z := -from - 0.3 - i * (long - 0.6) / rows
		for s in [-1.0, 1.0]:
			legs.append_from(Toon.cyl(0.11, 0.13, 3.6, 8), 0, Transform3D(Basis(Vector3.BACK, 0.04 * s), Vector3(s * (wide * 0.5 - 0.16), -1.75, z)))
		legs.append_from(Toon.box(Vector3(wide, 0.14, 0.16)), 0, Transform3D(Basis(), Vector3(0, -0.17, z)))
	for s in [-1.0, 1.0]:
		legs.append_from(Toon.box(Vector3(0.12, 0.16, long)), 0, Transform3D(Basis(), Vector3(s * (wide * 0.5 - 0.2), -0.18, -from - long * 0.5)))
	var under := MeshInstance3D.new()
	under.mesh = legs.commit()
	under.material_override = Toon.mat_surface(DARK, 4)
	under.visibility_range_end = 220.0
	add_child(under)
	solid(Vector3(wide, 0.4, long), Vector3(0, -0.2, -from - long * 0.5))
	solid(Vector3(wide, 0.16, 2.4), Vector3(0, -0.28, -from + 0.9), 0.0, 0.24)
	# And something for a hull to find.
	hull = StaticBody3D.new()
	hull.collision_layer = 2
	hull.collision_mask = 0
	add_child(hull)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(wide + 0.3, 5.0, long)
	cs.shape = b
	cs.position = Vector3(0, 0, -from - long * 0.5)
	hull.add_child(cs)


func footing(deep: float) -> void:
	## Where the ground wasn't as flat as all that.
	var w: float = float(site_.r) * 1.45
	var b := Toon.add(self, Toon.box(Vector3(w, deep + 0.5, w * 0.86)), Color(0.55, 0.53, 0.49), Vector3(0, -0.27 - deep * 0.5, 0))
	b.material_override = Toon.mat_surface(Color(0.55, 0.53, 0.49), 3)
	solid(Vector3(w, deep + 0.5, w * 0.86), Vector3(0, -0.27 - deep * 0.5, 0))


func label(words: String, at: Vector3, big := 0.006, col := PARCH, yaw := PI) -> Label3D:
	var l := Label3D.new()
	l.text = words
	l.font_size = 48
	l.pixel_size = big
	l.outline_size = 10
	l.outline_modulate = Color(0.10, 0.07, 0.05)
	l.modulate = col
	l.position = at
	l.rotation.y = yaw
	l.visibility_range_end = 46.0
	add_child(l)
	return l


func who(person: String, act: String, at: Vector3, yaw := 0.0, over := {}) -> Node3D:
	return Fighter.crew(self, person, act, at, yaw, 0.95, over)


func gull() -> Node3D:
	## Sat down, wings in, waiting to see if you've got chips.
	var g := Node3D.new()
	var rig: Node3D = Beasts.make(g, "divebird", {0: Color(0.60, 0.65, 0.71), 1: Color(0.93, 0.92, 0.88), 2: Color(0.24, 0.26, 0.31), 8: Color(0.95, 0.70, 0.22), 5: Color(0.95, 0.94, 0.90)})
	rig.scale = Vector3.ONE * 0.56
	rig.position.y = 0.20
	Bird.pose_bird(rig, -0.35, 1.0, 1.0, 0.0, randf() * 9.0)
	return g


func smoke(at: Vector3, col := Color(0.90, 0.90, 0.88, 0.40), n := 9, s := 1.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = at
	p.amount = n
	p.lifetime = 3.4
	p.direction = Vector3.UP
	p.spread = 10.0
	p.gravity = Vector3(0.25, 0.35, 0)
	p.initial_velocity_min = 0.4 * s
	p.initial_velocity_max = 0.8 * s
	p.scale_amount_min = 0.5 * s
	p.scale_amount_max = 1.1 * s
	p.mesh = Toon.smoke(Color(col, minf(col.a * 1.7, 0.85)), 1.2)
	var g := Curve.new()
	g.add_point(Vector2(0, 0.25))
	g.add_point(Vector2(0.4, 1.0))
	g.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = g
	p.visibility_range_end = 120.0
	add_child(p)
	return p


func glow(at: Vector3, col := Color(1.0, 0.72, 0.38), far := 7.0, much := 1.4) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = col
	l.omni_range = far
	l.light_energy = much
	l.distance_fade_enabled = true
	l.distance_fade_begin = 40.0
	l.distance_fade_length = 12.0
	add_child(l)
	return l


# ---------------------------------------------------------------- and to draw with

func says(ci: Control, words: String, y := 118.0) -> void:
	## A line of what to press, along the bottom, with the keys drawn as keys.
	var bits: Array = Keys.split_prompt(words).map(func(b): return [Controls.caps(b[0], false), Keys.line(b[1])])
	var w := -30.0
	for b in bits:
		for k in b[0]: w += Kit.key_width(k) + 5.0
		w += Kit.width(b[1], 21) + 30.0 + (4.0 if not b[0].is_empty() else 0.0)
	var x := (ci.size.x - w) * 0.5
	Kit.strip(ci, Rect2(x - 56, ci.size.y - y, w + 112, 40))
	for b in bits:
		for k in b[0]:
			Kit.key(ci, Vector2(x, ci.size.y - y + 6.5), k, Color.WHITE, Keys.pad)
			Kit.key_text(ci, Vector2(x, ci.size.y - y + 6.5), k)
			x += Kit.key_width(k) + 5.0
		if not b[0].is_empty(): x += 4.0
		Kit.text(ci, Vector2(x, ci.size.y - y + 27), b[1], 21, PARCH)
		x += Kit.width(b[1], 21) + 30.0


func gauge(ci: Control, at: float, good: Vector2, words := "", y := 186.0, col := Color(0.45, 0.82, 0.45)) -> void:
	## A strip with a mark going along it, and the bit you want it to be on.
	var w := 360.0
	var c := Vector2((ci.size.x - w) * 0.5, ci.size.y - y)
	Kit.panel(ci, "plaque", Rect2(c - Vector2(26, 34), Vector2(w + 52, 74)))
	Kit.panel(ci, "frame", Rect2(c - Vector2(6, 6), Vector2(w + 12, 28)))
	ci.draw_rect(Rect2(c, Vector2(w, 16)), Color(0.10, 0.08, 0.07))
	ci.draw_rect(Rect2(c + Vector2(w * good.x, 0), Vector2(w * (good.y - good.x), 16)), col)
	ci.draw_rect(Rect2(c + Vector2(w * clampf(at, 0.0, 1.0) - 3, -7), Vector2(6, 30)), Color(1.0, 0.95, 0.80))
	if words != "":
		Kit.text(ci, Vector2(0, c.y - 12), words, 18, PARCH, HORIZONTAL_ALIGNMENT_CENTER, ci.size.x)
