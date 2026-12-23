extends "res://scripts/dungeonkit.gd"
## What each dungeon is made of and who left what in it. Positions are the dungeon's own
## (floor at y = 0); room sizes match the _room and _corridor calls in dungeon.gd, vault.gd
## and hold.gd.

const Beasts = preload("res://scripts/beasts.gd")

const BLOCKS := ["dg_block_a", "dg_block_b", "dg_block_c"]
const ASHLAR := ["dg_ash_a", "dg_ash_a", "dg_ash_b"]
const FLAGS := ["dg_flag_a", "dg_flag_b", "dg_flag_c"]
const SKYLIGHT := Color(0.62, 0.86, 1.0)
const GEM := Color(0.36, 0.72, 1.0)
const SEA := Color(0.36, 0.95, 0.90)
const DROWNED := Color(0.42, 1.0, 0.62)
const LAMPLIGHT := Color(1.0, 0.74, 0.40)

var wet: ShaderMaterial        # algae-dark stone below the vault's tide line
var rippled: ShaderMaterial    # stone near the vault's pit, with water light on it
var rippled_wet: ShaderMaterial


func build() -> void:
	match style:
		"cave": _cave()
		"vault": _vault()
		"hold": _hold()
		"stair": _stair()
		"forge": _forge()
		"mine": _mine()
	finish()


static func _rect(cx: float, cz: float, sx: float, sz: float) -> Rect2:
	return Rect2(cx - sx * 0.5, cz - sz * 0.5, sx, sz)


func _run(a: Vector2, b: Vector2, facing: float) -> Wall:
	## A bare wall from a to b whose room side looks along the given turn.
	var w := Wall.new()
	var c := (a + b) * 0.5
	w.frame = Transform3D(Basis(Vector3.UP, facing), Vector3(c.x, 0, c.y))
	w.length = a.distance_to(b)
	return w


func _face(w: Wall) -> float:
	return w.frame.basis.get_euler().y


func _steps_up(w: Wall, m: ShaderMaterial, tread: String, color: Color) -> void:
	## The way in: a flight of steps climbing away from an arch into daylight.
	for k in 9:
		on_wall(w, tread, 0.0, 0.17 + 0.34 * k, 0.75 + 0.36 * k, Vector3(4.2 / (1.5 if tread.begins_with("dg_ash") else 2.4), 0.46 if tread.begins_with("dg_ash") else 0.80, 1.4), m, 1.0 + 0.03 * k, 0.75 + 0.03 * k)
	var q := QuadMesh.new()
	q.size = Vector2(4.6, 3.0)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = Toon.unshaded(color.lerp(Color.WHITE, 0.45))
	mi.transform = w.frame * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 4.35, 3.9))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(mi)
	for s in [-1.0, 1.0]:
		var side := _run(Vector2(0, 0), Vector2(3.0, 0), 0.0)
		side.frame = w.frame * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * 2.0, 0, 2.5))
		courses(side, BLOCKS if style == "cave" else ASHLAR, Vector2(1.1, 0.6) if style == "cave" else Vector2(1.5, 0.75), 0.0, 4.8, 9.0, m)
	lamp(w.place(0, 3.2, 1.9), color, 1.6, 6.0)
	lamp(w.place(0, 2.4, -1.2), color, 0.9, 7.0)
	shaft(w.place(0, 4.6, 3.4), w.place(0, 0.0, -2.6), 0.9, 1.9, color, 0.26)


# ================================================================== Gale Cave
func _cave() -> void:
	var a := _rect(0, 0, 14, 14)
	var b := _rect(0, -20, 16, 16)
	var c := _rect(-20, -20, 12, 12)
	var d := _rect(0, -42, 20, 20)
	_cave_hall(a)
	_cave_bird_room(b)
	_cave_store(c)
	_cave_den(d)
	_cave_tunnel(Vector2(0, -7.5), Vector2(0, -11.5))
	_cave_tunnel(Vector2(-8.5, -20), Vector2(-13.5, -20))
	_cave_tunnel(Vector2(0, -28.5), Vector2(0, -31.5))


func _stair() -> void:
	## One square room with a hole in its luck: ashlar walls, four pillars, steps down behind a grille.
	var r := _rect(0, 0, 21, 21)
	var w := _cave_shell(r, "n", 1.0)
	for side in w:
		courses(w[side], ASHLAR, Vector2(1.5, 0.75), 0.0, 5.3, 9.5, null, 0.9)
		rock(w[side], 4.6)
	for p in [Vector3(-5, 0, -4.5), Vector3(5, 0, -4.5), Vector3(-5, 0, 4.5), Vector3(5, 0, 4.5)]:
		put("dg_pillar", Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p), null, rng.randf_range(0.92, 1.06), 1.0, true)
	at("dg_windrose", Vector3(0, 0.012, 0), PI * 0.25, Vector3(1.25, 1, 1.25))
	at("dg_grate", Vector3(0, 8.55, 0), 0.0, Vector3(1.0, 1, 1.0), mat({11: Color(0.16, 0.16, 0.2)}))
	shaft(Vector3(0, 8.5, 0), Vector3(0, 0, 0), 1.2, 3.0, Color(0.70, 0.84, 1.0), 0.30, 4.0, 0.0)
	motes(Vector3(0, 4.0, 0), Vector3(12, 7, 12), Color(0.85, 0.90, 1.0, 0.8), 40)
	for p in [Vector3(-9.8, 3, -5), Vector3(9.8, 3, -5), Vector3(-9.8, 3, 5), Vector3(9.8, 3, 5), Vector3(-5.5, 3, 9.8), Vector3(5.5, 3, 9.8)]:
		torch(p)
	for q in [[Vector3(-9.0, 0, -9.0), 1.0], [Vector3(8.9, 0, 9.0), 0.8], [Vector3(-9.1, 0, 8.7), 1.1], [Vector3(9.0, 0, -8.9), 0.9]]:
		at("dg_rubble", q[0], rng.randf() * TAU, Vector3.ONE * q[1])
	at("dg_roots", Vector3(-7.6, 8.4, 6.0), 0.4, Vector3.ONE * 1.3)
	at("dg_roots", Vector3(7.4, 8.4, -7.0), 1.7, Vector3.ONE * 1.2)
	for side in w:
		mist(w[side], Color(0.46, 0.50, 0.70), 0.30, 1.6)
	# The landing, and the first few steps.
	_cave_tunnel(Vector2(0, -11.0), Vector2(0, -16.0))
	for k in 5:
		at("dg_slab_b", Vector3(0, -0.02 - k * 0.3, -13.4 - k * 0.55), 0.0, Vector3(1.9, 1, 0.5), null, 0.95 - k * 0.14)
	at("dg_slab_a", Vector3(1.45, 0.75, -12.2), PI * 0.5, Vector3(1.0, 1.4, 0.5))
	lamp(Vector3(0, 2.6, -13.2), Color(0.55, 0.82, 1.0), 1.4, 6.5)
	for k in 3:
		var dark := Toon.add(zone, Toon.box(Vector3(4.2, 5.2, 0.05)), Color(0.03, 0.035, 0.06), Vector3(0, 1.4, -15.2 - k * 0.3))
		dark.material_override = Toon.unshaded(Color(0.02, 0.025, 0.045, 0.55 if k < 2 else 1.0), k < 2)


func _cave_shell(r: Rect2, doors: String, rocky := 3.55) -> Dictionary:
	## Four walls of coursed stone with living rock breaking out above them.
	open_zone(r)
	var w := {}
	for side in ["n", "s", "w", "e"]:
		w[side] = wall(side, r)
		if side in doors:
			(w[side] as Wall).hole("door", 0.0)
			on_wall(w[side], "dg_arch", 0, 0)
	floor_tiles(r.grow(-0.4), FLAGS, Vector2(2, 2))
	if rocky > 0.0:
		var n := maxi(int(round(r.size.x / 4.1)), 1)
		var m := maxi(int(round(r.size.y / 4.1)), 1)
		for i in n:
			for k in m:
				var p := Vector3(r.position.x + (i + 0.5) * r.size.x / n, 8.95 + rng.randf_range(-0.15, 0.2), r.position.y + (k + 0.5) * r.size.y / m)
				var edge := minf(minf(p.x - r.position.x, r.end.x - p.x), minf(p.z - r.position.y, r.end.y - p.z))
				put("dg_ceil_" + ("b" if rng.randf() < 0.4 else "a"), Transform3D(Basis(Vector3.UP, (rng.randi() % 4) * PI * 0.5), p), null, rng.randf_range(0.75, 0.90), lerpf(0.55, 0.85, smoothstep(1.0, 5.0, edge)))
	return w


func _cave_wall(w: Wall, top := 4.2) -> void:
	courses(w, BLOCKS, Vector2(1.1, 0.6), 0.0, top, 9.5, null, 1.3 if top < 6.0 else 0.0)
	if top < 6.0:
		rock(w, top - 0.75)


# ================================================================== Muckle's Mine
func _mine() -> void:
	var a := _rect(0, 0, 14, 14)
	var b := _rect(0, -166, 22, 22)
	var w := _cave_shell(a, "n")
	for side in w:
		_cave_wall(w[side])
	for p in [Vector3(-6.4, 3, -3), Vector3(6.4, 3, -3), Vector3(-6.4, 3, 4), Vector3(6.4, 3, 4)]:
		torch(p)
	_props(a)
	motes(Vector3(0, 3.5, 0), Vector3(10, 6, 10), Color(1.0, 0.85, 0.6, 0.7), 30)
	for q in [[Vector3(-5.6, 0, 5.4), 1.0], [Vector3(5.8, 0, -5.6), 0.8]]:
		at("dg_rubble", q[0], rng.randf() * TAU, Vector3.ONE * q[1])
	at("dg_crates", Vector3(-5.2, 0, 0.6), 0.4, Vector3.ONE)
	_cave_tunnel(Vector2(0, -7.5), Vector2(0, -11.2))
	_cave_tunnel(Vector2(0, -151.4), Vector2(0, -154.5))
	w = _cave_shell(b, "ns")
	for side in w:
		_cave_wall(w[side])
	_props(b)
	for p in [Vector3(-10.4, 3, -159), Vector3(10.4, 3, -159), Vector3(-10.4, 3, -173), Vector3(10.4, 3, -173), Vector3(-6, 3, -176.4), Vector3(6, 3, -176.4)]:
		torch(p)
	at("dg_kegrack", Vector3(9.4, 0, -157.0), PI, Vector3.ONE)
	at("dg_crates", Vector3(-9.0, 0, -157.2), 1.1, Vector3.ONE)
	motes(Vector3(0, 4.0, -166), Vector3(18, 7, 18), Color(1.0, 0.85, 0.6, 0.7), 40)
	for q in [Vector3(-9.6, 0, -175.4), Vector3(9.4, 0, -175.6)]:
		_gem("dg_crystal_a", q, 1.1, 1.2)
	_cave_tunnel(Vector2(0, -177.5), Vector2(0, -210.0))
	_mine_pit(Vector3(0, 0, -232))


func _props(r: Rect2) -> void:
	## Pit props: two posts and a bar, every few yards, holding up what they can.
	var z := r.position.y + 2.6
	var wood := Color(0.44, 0.31, 0.21)
	while z < r.end.y - 1.5:
		for s in [-1.0, 1.0]:
			var x: float = r.get_center().x + s * (r.size.x * 0.5 - 1.05)
			Toon.add(zone, Toon.box(Vector3(0.42, 5.4, 0.42)), wood, Vector3(x, 2.7, z), Vector3(0, 0, s * 2.0)).material_override = Toon.mat_surface(wood, 4)
			Toon.add(zone, Toon.box(Vector3(0.3, 2.0, 0.3)), wood.darkened(0.1), Vector3(x - s * 0.62, 4.7, z), Vector3(0, 0, s * 42.0)).material_override = Toon.mat_surface(wood.darkened(0.1), 4)
		Toon.add(zone, Toon.box(Vector3(r.size.x - 1.2, 0.46, 0.46)), wood.darkened(0.06), Vector3(r.get_center().x, 5.55, z), Vector3(0, 0, 0.6)).material_override = Toon.mat_surface(wood.darkened(0.06), 4)
		z += 5.6


func _mine_pit(c: Vector3) -> void:
	open_zone(_rect(c.x, c.z, 46, 46))
	# A round floor with a round hole.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 48
	var rings := [5.6, 6.4, 11.0, 23.5]
	for k in 3:
		for i in n:
			for v in [[k, i], [k + 1, i + 1], [k + 1, i], [k, i], [k, i + 1], [k + 1, i + 1]]:
				var a: float = v[1] * TAU / n
				var r: float = rings[v[0]] + (0.25 * sin(a * 7.0) if v[0] == 0 else 0.0)
				st.set_normal(Vector3.UP)
				st.add_vertex(c + Vector3(sin(a) * r, -0.02 if v[0] > 0 else -0.35, cos(a) * r))
	for i in n:
		# And down it goes.
		for v in [[0, i], [0, i + 1], [1, i + 1], [0, i], [1, i + 1], [1, i]]:
			var a: float = v[1] * TAU / n
			var r := 5.6 + 0.25 * sin(a * 7.0)
			st.set_normal(-Vector3(sin(a), 0, cos(a)))
			st.add_vertex(c + Vector3(sin(a) * r, -0.35 if v[0] == 0 else -34.0, cos(a) * r))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := Toon.mat_surface(Color(0.42, 0.37, 0.38), 3).duplicate() as Material
	mi.material_override = m
	zone.add_child(mi)
	for i in 30:
		var a := i * TAU / 30.0
		var b := (i + 1) * TAU / 30.0
		var open := absf(wrapf((a + b) * 0.5, -PI, PI)) < 0.12
		var w := _run(Vector2(c.x + sin(a) * 22.4, c.z + cos(a) * 22.4), Vector2(c.x + sin(b) * 22.4, c.z + cos(b) * 22.4), (a + b) * 0.5)
		for y in ([4.6, 7.8, 11.0] if open else [0.6, 3.4, 6.4, 9.6]):
			rock(w, y, -0.03 * y)
	for s in [-1.0, 1.0]:
		# Either side of the way in.
		var w := _run(Vector2(c.x + s * 4.7 - 2.5, c.z + 22.3), Vector2(c.x + s * 4.7 + 2.5, c.z + 22.3), 0.0)
		for y in [0.6, 3.0]:
			rock(w, y, -0.03 * y)
	for i in 6:
		var a := i * TAU / 6.0 + PI / 6.0
		var p := c + Vector3(sin(a) * 19.0, 0, cos(a) * 19.0)
		_gem("dg_crystal_" + ("a" if i % 2 else "b"), p, 1.9, 1.6)
	lamp(c + Vector3(0, -3.0, 0), Color(1.0, 0.56, 0.24), 5.0, 17.0, null, 0.1)
	halo(zone, c + Vector3(0, -2.0, 0), Color(1.0, 0.55, 0.25, 0.7), 16.0)
	for k in 4:
		var a := k * PI * 0.5 + PI * 0.25
		lamp(c + Vector3(sin(a) * 13.0, 6.5, cos(a) * 13.0), Color(1.0, 0.80, 0.52), 1.5, 13.0)
	motes(c + Vector3(0, 5, 0), Vector3(34, 10, 34), Color(1.0, 0.80, 0.55, 0.8), 70)


func _cave_tunnel(a: Vector2, b: Vector2) -> void:
	var along_x := absf(a.x - b.x) > 0.1
	var c := (a + b) * 0.5
	var l := a.distance_to(b)
	open_zone(Rect2(minf(a.x, b.x) - (0.0 if along_x else 2.0), minf(a.y, b.y) - (2.0 if along_x else 0.0), l if along_x else 4.0, 4.0 if along_x else l))
	for s in [-1.0, 1.0]:
		var off := Vector2(0, 2.0 * s) if along_x else Vector2(2.0 * s, 0)
		var w := _run(a + off, b + off, (0.0 if s > 0 else PI) if along_x else (PI * 0.5 * s))
		w.length = l + 1.2
		courses(w, BLOCKS if style != "vault" else ASHLAR, Vector2(1.1, 0.6) if style != "vault" else Vector2(1.5, 0.75), 0.0, 3.0, 7.0, null if style != "vault" else wet)
	var n := int(ceil(l))
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		put("dg_ring", Transform3D(Basis(Vector3.UP, (PI * 0.5 if along_x else 0.0) + (PI if i % 2 else 0.0)) * Basis.from_scale(Vector3(1, 1, l / n * 1.02)), Vector3(p.x, 0, p.y)), null, rng.randf_range(0.84, 1.0), 0.72)
	floor_tiles(Rect2(c.x - (l + 1.0 if along_x else 4.0) * 0.5, c.y - (4.0 if along_x else l + 1.0) * 0.5, l + 1.0 if along_x else 4.0, 4.0 if along_x else l + 1.0), FLAGS if style != "vault" else ["dg_slab_b"], Vector2(2, 2))


func _wind_fan(w: Wall, x: float, y: float, s: float, speed: float, glow := 1.0) -> void:
	## An air duct with a brass fan still turning in it, and the sky somewhere behind.
	on_wall(w, "dg_fanframe", x, y, 0, Vector3.ONE * s)
	var disc := MeshInstance3D.new()
	disc.mesh = Toon.cyl(1.5 * s, 1.5 * s, 0.04, 32)
	disc.material_override = Toon.unshaded(Color(0.36, 0.60, 0.80).lerp(SKYLIGHT, 0.4 * glow))
	disc.transform = w.frame * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y, 0.72 * s))
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(disc)
	var fan := MeshInstance3D.new()
	fan.mesh = Toon.model("dg_fan")
	fan.material_override = mat()
	fan.transform = w.frame * Transform3D(Basis().scaled(Vector3.ONE * s), Vector3(x, y, 0.22 * s))
	fan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(fan)
	spinners.append([fan, Vector3.BACK, speed])
	shaft(w.place(x, y, -0.05), w.place(x, maxf(y - 2.6, 0.0), -5.2 * s), 1.35 * s, 1.9 * s, SKYLIGHT, 0.26 * glow, 5.0, speed)
	lamp(w.place(x, y, -1.3 * s), SKYLIGHT, 1.25 * glow, 6.5 * maxf(s, 0.9))


func _pipe_run(w: Wall, x0: float, x1: float, y: float, z := -0.24) -> void:
	var n := maxi(int(round((x1 - x0) / 2.0)), 1)
	for i in n:
		on_wall(w, "dg_pipe", lerpf(x0, x1, (i + 0.5) / n), y, z, Vector3((x1 - x0) / n / 2.0, 1, 1), null, rng.randf_range(0.92, 1.08), 0.9)


func _pipe_drop(w: Wall, x: float, y0: float, y1: float, z := -0.24) -> void:
	var n := maxi(int(round((y1 - y0) / 2.0)), 1)
	for i in n:
		put("dg_pipe", w.frame * Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3((y1 - y0) / n / 2.0, 1, 1)), Vector3(x, lerpf(y0, y1, (i + 0.5) / n), z)), null, rng.randf_range(0.92, 1.08), 0.9)


func _gem(model: String, p: Vector3, s: float, lit := 0.0) -> void:
	at(model, p, rng.randf() * TAU, Vector3.ONE * s, mat({5: Color(0.30, 0.62, 1.0, 2.1), 1: PALS.cave[1]}))
	if lit > 0.0:
		lamp(p + Vector3(0, 1.1 * s, 0), GEM, lit, 6.5)


func _cave_hall(r: Rect2) -> void:
	var w := _cave_shell(r, "ns")
	(w.w as Wall).hole("square", 1.6, 3.15, 1.36)
	for x in [-4.75, 4.75]:
		(w.n as Wall).hole("round", x, 2.35, 0.80)
	for side in w:
		_cave_wall(w[side])
	_steps_up(w.s, null, "dg_ash_b", Color(0.80, 0.93, 1.0))
	for x in [-4.75, 4.75]:
		_wind_fan(w.n, x, 2.35, 0.80, 1.5 if x < 0 else -1.2)
	# The hearth, its flue, and the anvil.
	on_wall(w.w, "dg_forge", 1.6, 0, 0.12)
	lamp((w.w as Wall).place(1.6, 1.35, -0.7), Color(1.0, 0.45, 0.16), 1.5, 5.5, null, 0.08)
	_pipe_drop(w.w, 1.6, 3.2, 7.4, 0.10)
	on_wall(w.w, "dg_anvil", 3.9, 0, -0.75, Vector3.ONE * 1.1)
	on_wall(w.w, "dg_kegrack", 5.3, 0, -0.2, Vector3(0.42, 0.42, 0.5))
	# The bench where the boomerangs were made.
	on_wall(w.e, "dg_bench", -1.7, 0, -0.42)
	on_wall(w.e, "dg_pegboard", -1.7, 2.05, -0.10)
	_pipe_run(w.e, -6.4, 1.4, 3.55)
	on_wall(w.e, "dg_valve", -4.4, 3.55, -0.24)
	_pipe_drop(w.e, 1.55, 0.0, 3.4)
	on_wall(w.e, "dg_elbow", 1.55, 3.55, -0.24)
	on_wall(w.e, "dg_pipe", 4.9, 0.17, -0.5, Vector3(0.9, 1.1, 1.1), null, 0.9)
	on_wall(w.e, "dg_pipe", 4.7, 0.17, -0.85, Vector3(0.9, 1.1, 1.1), null, 1.05)
	on_wall(w.e, "dg_pipe", 4.8, 0.44, -0.67, Vector3(0.9, 1.1, 1.1), null, 1.0)
	_chime(Vector3(-3.6, 8.3, 1.2), 1.0)
	_chime(Vector3(3.9, 8.5, -3.2), 0.85)
	at("dg_roots", Vector3(5.3, 8.4, 5.2), 0.7)
	at("dg_roots", Vector3(-5.6, 8.3, -5.4), 2.4)
	at("dg_rubble", Vector3(-5.9, 0, 5.8), 0.8, Vector3.ONE * 0.8)
	_gem("dg_crystal_b", Vector3(6.0, 0, 5.9), 0.8, 0.7)
	for side in ["n", "w", "e"]:
		mist(w[side], Color(0.42, 0.55, 0.74), 0.30)


func _chime(p: Vector3, s: float) -> void:
	var mi := prop("dg_chime", p, rng.randf() * TAU, s)
	swingers.append([mi, rng.randf() * 9.0, 0.05, mi.rotation])


func _cave_bird_room(r: Rect2) -> void:
	var w := _cave_shell(r, "nsw")
	(w.e as Wall).hole("round", -0.8, 2.75, 1.0)
	for side in w:
		_cave_wall(w[side])
	_wind_fan(w.e, -0.8, 2.75, 1.0, 0.9)
	at("dg_windrose", Vector3(0, 0.012, -20))
	# Brackets that carry the two wind-eyes out from the corners.
	for q in [[Vector3(-7.4, 4.55, -12.6), Vector3(-6.0, 4.55, -14.0)], [Vector3(7.4, 4.55, -27.4), Vector3(6.0, 4.55, -26.0)]]:
		var d: Vector3 = q[1] - q[0]
		var yaw := atan2(-d.z, d.x)
		put("dg_beam", Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(0.72, 0.9, 0.9)), (q[0] + q[1]) * 0.5 + d * 0.08))
		put("dg_knee", Transform3D(Basis(Vector3.UP, yaw - PI * 0.5) * Basis.from_scale(Vector3(0.9, 0.9, 0.9)), q[0] + Vector3(0, -0.16, 0)))
	# Pipes up the south wall, feeding something that no longer cares.
	for x in [-6.2, -5.75, -5.3]:
		_pipe_drop(w.s, x, 0.0, 6.4 - absf(x + 5.75) * 2.0)
	on_wall(w.s, "dg_valve", -5.75, 1.5, -0.24, Vector3.ONE, null, 1.0, 1.0, PI * 0.5)
	_pipe_run(w.s, 3.4, 7.2, 3.6)
	on_wall(w.s, "dg_bench", 5.2, 0, -0.42, Vector3(0.95, 1, 1))
	_pipe_run(w.n, 3.3, 7.3, 1.0)
	on_wall(w.n, "dg_valve", 5.2, 1.0, -0.24)
	# The birds nest where the ducts are warm.
	for n in [Vector3(-6.7, 3.95, -26.6), Vector3(6.7, 3.9, -13.4), Vector3(6.9, 3.85, -22.6)]:
		Beasts._scenery(zone, "dg", {0: PALS.cave[0], 1: PALS.cave[1], 2: PALS.cave[2], 3: PALS.cave[3], 4: PALS.cave[4], 5: PALS.cave[5], 6: PALS.cave[2], 7: PALS.cave[7], 8: PALS.cave[8], 9: PALS.cave[9], 10: PALS.cave[10], 11: PALS.cave[11], 12: Color(0.94, 0.88, 0.76), 13: Color(0.80, 0.66, 0.40), 14: PALS.cave[14], 15: PALS.cave[15]}, "gull_nest", n, rng.randf() * TAU, 1.5, {})
		at("dg_rubble", n - Vector3(0, 0.55, 0), rng.randf() * TAU, Vector3(0.85, 0.75, 0.95), mat({0: PALS.cave[1]}))
	at("dg_roots", Vector3(-3.5, 8.4, -26.2), 0.3)
	at("dg_roots", Vector3(6.4, 8.2, -16.5), 1.9)
	_chime(Vector3(3.2, 8.4, -23.4), 1.0)
	at("dg_rubble", Vector3(-6.6, 0, -13.4), 0.3)
	_gem("dg_crystal_b", Vector3(-6.7, 0, -26.8), 1.0, 0.9)
	for side in ["n", "e", "w"]:
		mist(w[side], Color(0.42, 0.55, 0.74), 0.30)


func _cave_store(r: Rect2) -> void:
	var w := _cave_shell(r, "e")
	(w.n as Wall).hole("round", -1.6, 2.4, 0.72)
	for side in w:
		_cave_wall(w[side])
	_wind_fan(w.n, -1.6, 2.4, 0.72, 2.2, 0.9)
	on_wall(w.n, "dg_kegrack", 2.7, 0, -0.85, Vector3(0.95, 0.95, 0.85))
	on_wall(w.s, "dg_bench", 1.6, 0, -0.42)
	on_wall(w.s, "dg_pegboard", 1.6, 2.05, -0.10)
	_pipe_run(w.w, -5.4, -1.4, 3.4)
	_pipe_drop(w.w, -1.25, 0.0, 3.25)
	on_wall(w.w, "dg_elbow", -1.25, 3.4, -0.24)
	on_wall(w.w, "dg_valve", -3.4, 3.4, -0.24)
	at("dg_anvil", Vector3(-24.4, 0, -16.6), 0.6)
	at("dg_rubble", Vector3(-24.6, 0, -24.6), 1.1, Vector3.ONE * 1.25)
	at("dg_rubble", Vector3(-15.4, 0, -24.9), 0.2, Vector3.ONE * 0.8)
	at("dg_roots", Vector3(-23.6, 8.3, -24.2), 0.8, Vector3.ONE * 1.2)
	_gem("dg_crystal_a", Vector3(-24.9, 0.25, -23.4), 0.8, 1.1)
	_gem("dg_crystal_b", Vector3(-23.2, 0.0, -25.0), 0.9)
	_gem("dg_crystal_b", Vector3(-15.2, 0.0, -15.2), 0.7, 0.6)
	_chime(Vector3(-17.4, 8.4, -22.0), 0.9)
	mist(w.s, Color(0.42, 0.55, 0.74), 0.34)
	mist(w.w, Color(0.42, 0.55, 0.74), 0.34)


func _cave_den(r: Rect2) -> void:
	var w := _cave_shell(r, "s")
	var n: Wall = w.n
	n.hole("round", 0.0, 4.75, 1.62)
	courses(n, BLOCKS, Vector2(1.1, 0.6), 0.0, 8.8, 11.0)
	for side in ["s", "w", "e"]:
		_cave_wall(w[side])
	# The master fan, still going round for nobody.
	_wind_fan(n, 0.0, 4.75, 1.62, 0.35, 1.15)
	for x in [-6.6, 6.6]:
		_pipe_drop(n, x, 0.0, 8.0)
		on_wall(n, "dg_valve", x, 1.5, -0.24, Vector3.ONE, null, 1.0, 1.0, PI * 0.5)
		_pipe_run(n, minf(x, x - signf(x) * 3.0), maxf(x, x - signf(x) * 3.0), 1.1 if x < 0 else 7.3, -0.45)
	for p in [Vector3(-5, 0, -38), Vector3(5, 0, -38), Vector3(-5, 0, -46), Vector3(5, 0, -46)]:
		put("dg_pillar", Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p), null, rng.randf_range(0.92, 1.06), 1.0, true)
	at("dg_windrose", Vector3(0, 0.012, -42), PI * 0.25, Vector3(1.45, 1, 1.45))
	# Daylight falling through a vent in the roof, chopped up by its fan.
	at("dg_grate", Vector3(0, 8.55, -42), 0.0, Vector3(1.25, 1, 1.25), mat({11: Color(0, 0, 0, 0)}))
	var vent := prop("dg_fan", Vector3(0, 8.35, -42), 0.0, 1.42, {}, true)
	vent.rotation = Vector3(PI * 0.5, 0, 0)
	spinners.append([vent, Vector3.BACK, 0.5])
	var sky := MeshInstance3D.new()
	sky.mesh = Toon.cyl(2.1, 2.1, 0.04, 32)
	sky.material_override = Toon.unshaded(Color(0.86, 0.96, 1.0))
	sky.position = Vector3(0, 8.95, -42)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(sky)
	_spot(Vector3(0, 10.4, -42), Color(0.80, 0.93, 1.0), 4.2, 15.0, 30.0)
	shaft(Vector3(0, 8.5, -42), Vector3(0, 0, -42), 1.8, 4.2, SKYLIGHT, 0.42, 5.0, 0.5)
	motes(Vector3(0, 4.0, -42), Vector3(5, 7, 5), Color(0.8, 0.94, 1.0, 0.9), 46)
	# Her nest, under the crystals she likes the hum of.
	at("dg_nest", Vector3(0, 0, -50.0), 0.0, Vector3(1.05, 1.0, 0.95), mat({5: Color(0.62, 1.0, 0.42, 1.9), 4: Color(0.34, 0.28, 0.22), 6: Color(0.62, 0.62, 0.34)}))
	lamp(Vector3(0, 1.3, -49.6), Color(0.62, 1.0, 0.42), 0.9, 5.0)
	_gem("dg_crystal_a", Vector3(-3.3, 0, -50.6), 1.15, 1.2)
	_gem("dg_crystal_a", Vector3(3.6, 0, -50.4), 0.95, 1.2)
	_gem("dg_crystal_b", Vector3(-2.3, 0, -51.0), 1.2)
	_gem("dg_crystal_b", Vector3(2.5, 0, -51.0), 1.0)
	_gem("dg_crystal_b", Vector3(-8.6, 0, -50.6), 1.3)
	_gem("dg_crystal_a", Vector3(8.7, 0, -42.2), 0.8)
	_gem("dg_crystal_b", Vector3(-8.9, 0, -41.4), 1.0)
	at("dg_rubble", Vector3(8.4, 0, -50.4), 0.4, Vector3.ONE * 1.3)
	at("dg_rubble", Vector3(-8.5, 0, -33.6), 1.2)
	at("dg_roots", Vector3(-7.6, 8.4, -44.0), 0.4, Vector3.ONE * 1.3)
	at("dg_roots", Vector3(7.4, 8.4, -37.0), 1.7, Vector3.ONE * 1.2)
	at("dg_roots", Vector3(6.2, 8.4, -50.2), 2.9, Vector3.ONE * 1.2)
	for side in w:
		mist(w[side], Color(0.40, 0.56, 0.78), 0.34, 1.8)


func _spot(p: Vector3, color: Color, energy: float, reach: float, angle: float) -> SpotLight3D:
	var s := SpotLight3D.new()
	s.light_color = color
	s.light_energy = energy
	s.spot_range = reach
	s.spot_angle = angle
	s.spot_angle_attenuation = 0.7
	s.spot_attenuation = 0.5
	s.shadow_enabled = true
	s.shadow_blur = 1.2
	s.position = p
	s.rotation_degrees = Vector3(-90, 0, 0)
	zone.add_child(s)
	return s


# ================================================================== Tidewell Vault
func _vault() -> void:
	wet = mat({0: Color(0.26, 0.44, 0.42), 12: Color(0.42, 0.56, 0.48), 1: Color(0.18, 0.30, 0.32)})
	var pit := {"tint": SEA, "strength": 0.42, "spot": Vector4(700, 300 - 5.0, 1000 - 44, 17.0)}
	rippled = mat().duplicate()
	rippled.next_pass = fx_mat("dg_caustic", pit)
	rippled_wet = wet.duplicate()
	rippled_wet.next_pass = rippled.next_pass
	_vault_entry(_rect(0, 0, 14, 14))
	_vault_guard(_rect(0, -20, 18, 16))
	_vault_pit(_rect(0, -44, 20, 24))
	_vault_drowned(_rect(-22, -52, 12, 12))
	_vault_den(_rect(0, -74, 24, 24))
	_cave_tunnel(Vector2(0, -7.5), Vector2(0, -11.5))
	_cave_tunnel(Vector2(0, -28.5), Vector2(0, -31.5))
	_cave_tunnel(Vector2(-10.5, -52), Vector2(-15.5, -52))
	_cave_tunnel(Vector2(0, -56.5), Vector2(0, -61.5))


func _vault_shell(r: Rect2, doors: String, rise: float, ribs: Array, dry_floor := true) -> Dictionary:
	open_zone(r)
	var w := {}
	for side in ["n", "s", "w", "e"]:
		w[side] = wall(side, r)
		if side in doors:
			(w[side] as Wall).hole("door", 0.0)
			on_wall(w[side], "dg_arch_v", 0, 0)
	if dry_floor:
		floor_tiles(r.grow(-0.4), ["dg_slab_a", "dg_slab_b", "dg_slab_a"], Vector2(2, 2))
	_barrel(r, rise, ribs)
	return w


func _vault_wall(w: Wall, m: ShaderMaterial, m_wet: ShaderMaterial, top: float, curve := 0.0) -> void:
	courses(w, ASHLAR, Vector2(1.5, 0.75), 0.0, 1.5, 12.0, m_wet)
	courses(w, ASHLAR, Vector2(1.5, 0.75), 1.5, top, 12.0, m, 0.0, curve)
	# The last high water left a line, and things living along it.
	var x := -w.length * 0.5 + 0.7
	while x < w.length * 0.5 - 0.6:
		if not w.spans(1.2, 1.8, x - 0.5, x + 0.5).is_empty() and rng.randf() < 0.75:
			var s := rng.randf_range(0.7, 1.15)
			on_wall(w, "dg_crust", x, 1.46 + rng.randf_range(-0.12, 0.10), -0.03, Vector3(s, s, 1.0), m_wet, rng.randf_range(0.85, 1.05), 0.9)
		if rng.randf() < 0.45:
			on_wall(w, "dg_weed", x + 0.5, 1.42, -0.02, Vector3(0.8, rng.randf_range(0.6, 1.0), 1.0), null, rng.randf_range(0.8, 1.1), 0.85)
		x += rng.randf_range(1.2, 2.2)


func _barrel(r: Rect2, rise: float, ribs: Array) -> void:
	## A brick vault along z, springing from the west and east walls, with stone ribs.
	var half := r.size.x * 0.5 - 0.5
	var c := r.get_center().x
	var n := int(round(PI * 0.5 * (half + rise) / 1.35))
	var rows := int(round(r.size.y / 0.95))
	for i in n:
		var a := PI * (i + 0.5) / n
		var p := Vector2(-cos(a) * half, sin(a) * rise)
		var t := Vector2(sin(a) * half, cos(a) * rise)
		var tan := t.normalized()
		# Bricks lie with their long side round the curve and their face to the room.
		var x := Vector3(tan.x, tan.y, 0)
		var out := Vector3(-tan.y, tan.x, 0)
		var b := Basis(x, Vector3(0, 0, 1), x.cross(Vector3(0, 0, 1)))
		if b.z.dot(out) < 0.0:
			b = Basis(-x, Vector3(0, 0, 1), (-x).cross(Vector3(0, 0, 1)))
		var wide := t.length() * PI / n / 1.5
		for k in rows:
			var z := r.position.y + (k + 0.5) * r.size.y / rows
			put("dg_brick", Transform3D(b * Basis.from_scale(Vector3(wide * 1.03, r.size.y / rows / 0.75, 1.0)), Vector3(c + p.x, SPRING + p.y, z)), null, rng.randf_range(0.66, 0.86), lerpf(0.85, 0.55, sin(a)))
	for z in ribs:
		var mi := MeshInstance3D.new()
		mi.mesh = _rib_mesh(half, rise)
		mi.material_override = mat()
		mi.position = Vector3(c, SPRING, z)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		zone.add_child(mi)


func _rib_mesh(half: float, rise: float) -> ArrayMesh:
	## A moulded rib following the vault: pale stone with a coral bead under it.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof := [Vector2(0.34, 0.05), Vector2(0.34, -0.16), Vector2(0.20, -0.30), Vector2(0.12, -0.32), Vector2(0.09, -0.42), Vector2(-0.09, -0.42), Vector2(-0.12, -0.32), Vector2(-0.20, -0.30), Vector2(-0.34, -0.16), Vector2(-0.34, 0.05)]
	var n := 22
	for i in n:
		for j in prof.size() - 1:
			var slot := 14 if j >= 3 and j <= 5 else 12
			var q: Array = []
			for c in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var a: float = PI * (i + c[0] * 0.965 + 0.0175) / n
				var p: Vector2 = prof[j + c[1]]
				q.append(Vector3(-cos(a) * (half + p.y), sin(a) * (rise + p.y), p.x))
			var d: Vector2 = prof[j + 1] - prof[j]
			var am := PI * (i + 0.5) / n
			var inward := Vector3(cos(am), -sin(am), 0)
			var nrm := (inward * absf(d.x) + Vector3(0, 0, signf(prof[j].x + prof[j + 1].x) * absf(d.y))).normalized()
			var col := Color((slot * 16.0 + 8.0) / 255.0, 0.85, 0.46 + 0.05 * ((i * 7) % 3 - 1))
			var tris := [0, 1, 2, 0, 2, 3]
			if ((q[1] - q[0]) as Vector3).cross(q[2] - q[0]).dot(nrm) > 0.0:
				tris = [0, 2, 1, 0, 3, 2]
			for t in tris:
				st.set_color(col)
				st.set_normal(nrm)
				st.add_vertex(q[t])
	return st.commit()


func _alcove(w: Wall, x: float, what: String) -> void:
	on_wall(w, "dg_niche_v", x, 0)
	match what:
		"kegs":
			on_wall(w, "dg_kegrack", x, 0, 0.10, Vector3(0.92, 0.95, 0.95))
		"sacks":
			on_wall(w, "dg_sacks", x, 0, 0.42, Vector3.ONE * 1.05)
			on_wall(w, "dg_keg", x + 0.62, 0.0, 0.86)
			on_wall(w, "dg_keg", x - 0.55, 0.0, 0.92, Vector3.ONE * 1.1)
		"coral":
			on_wall(w, "dg_coral_a", x - 0.2, 0, 0.45, Vector3.ONE * 1.15)
			on_wall(w, "dg_coral_b", x + 0.55, 0, 0.30, Vector3.ONE)


func _pilasters(w: Dictionary, ribs: Array, skip := []) -> void:
	for z in ribs:
		for side in ["w", "e"]:
			if [side, z] in skip:
				continue
			var wl: Wall = w[side]
			var l: Vector3 = wl.frame.affine_inverse() * Vector3(0, 0, z)
			on_wall(wl, "dg_pilaster", l.x, 0)


func _vault_entry(r: Rect2) -> void:
	var ribs := [2.33, -2.33]
	var w := _vault_shell(r, "ns", 3.3, ribs)
	(w.w as Wall).hole("niche", 4.67).hole("niche", 0.0)
	(w.e as Wall).hole("niche", -4.67).hole("niche", 0.0)
	_vault_wall(w.w, null, wet, 6.0)
	_vault_wall(w.e, null, wet, 6.0)
	_vault_wall(w.n, null, wet, 9.6, 3.3)
	_vault_wall(w.s, null, wet, 9.6, 3.3)
	_pilasters(w, ribs)
	_steps_up(w.s, null, "dg_ash_b", Color(0.72, 0.96, 1.0))
	_alcove(w.w, 4.67, "kegs")
	_alcove(w.w, 0.0, "sacks")
	_alcove(w.e, -4.67, "kegs")
	_alcove(w.e, 0.0, "kegs")
	on_wall(w.n, "dg_plaque", 4.3, 2.5, -0.10, Vector3.ONE * 1.35)
	on_wall(w.n, "dg_plaque", -4.3, 2.5, -0.10, Vector3.ONE * 1.35)
	at("dg_keg", Vector3(5.7, 0, -5.8), 0.4, Vector3.ONE * 1.1)
	at("dg_keg", Vector3(4.9, 0, -6.0), 2.0, Vector3.ONE)
	at("dg_coral_b", Vector3(-5.8, 0, -5.9), 0.6, Vector3.ONE * 1.1)
	pool(r.grow(-0.5), 0.035, "dg_puddle", {"wet": 0.36})
	for x in [-4.6, 4.6]:
		lamp(Vector3(x, 1.7, 0.0), LAMPLIGHT, 0.55, 4.0)


func _vault_guard(r: Rect2) -> void:
	var ribs := [-17.33, -22.67]
	var w := _vault_shell(r, "ns", 3.5, ribs)
	(w.w as Wall).hole("niche", 0.0).hole("niche", 5.33)
	(w.e as Wall).hole("niche", 0.0).hole("niche", 5.33)
	_vault_wall(w.w, null, wet, 6.0)
	_vault_wall(w.e, null, wet, 6.0)
	_vault_wall(w.n, null, wet, 9.8, 3.5)
	_vault_wall(w.s, null, wet, 9.8, 3.5)
	_pilasters(w, ribs)
	_alcove(w.w, 0.0, "kegs")
	_alcove(w.w, 5.33, "coral")
	_alcove(w.e, 0.0, "sacks")
	_alcove(w.e, 5.33, "kegs")
	for p in [Vector3(-7.9, 0, -13.2), Vector3(-7.1, 0, -13.0), Vector3(-7.6, 0.93, -13.1), Vector3(7.8, 0, -26.9)]:
		at("dg_keg", p, rng.randf() * TAU, Vector3.ONE * 1.05)
	at("dg_sacks", Vector3(5.6, 0, -13.1), 0.2)
	at("dg_coral_a", Vector3(7.7, 0, -13.3), -0.6, Vector3.ONE * 1.1)
	at("dg_coral_b", Vector3(-7.7, 0, -26.9), 0.6, Vector3.ONE * 1.2)
	on_wall(w.n, "dg_plaque", 4.6, 2.5, -0.10, Vector3.ONE * 1.35)
	_light_well(Vector3(0, 9.0, -20), 1.0, 2.6)
	pool(r.grow(-0.5), 0.035, "dg_puddle", {"wet": 0.44})
	lamp(Vector3(-7.4, 1.7, -20.0), LAMPLIGHT, 0.6, 4.2)
	lamp(Vector3(7.4, 1.7, -17.4), LAMPLIGHT, 0.6, 4.5)


func _light_well(p: Vector3, s: float, energy: float, shadow := false) -> void:
	## A grating in the roof with green daylight and a slow drip coming down it.
	at("dg_grate", p, 0.0, Vector3.ONE * s)
	var disc := MeshInstance3D.new()
	disc.mesh = Toon.cyl(1.7 * s, 1.7 * s, 0.04, 28)
	disc.material_override = Toon.unshaded(Color(0.62, 1.0, 0.95))
	disc.position = p + Vector3(0, 0.30, 0)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(disc)
	var spot := _spot(p + Vector3(0, 1.6, 0), Color(0.66, 1.0, 0.95), energy, 15.0, 26.0)
	spot.shadow_enabled = shadow
	shaft(p, Vector3(p.x, 0, p.z), 1.4 * s, 2.9 * s, SEA, 0.34)
	motes(Vector3(p.x, 4.0, p.z), Vector3(3.6, 7, 3.6), Color(0.7, 1.0, 0.95, 0.8), 26)


func _vault_pit(r: Rect2) -> void:
	var ribs := [-36.8, -41.6, -46.4, -51.2]
	var w := _vault_shell(r, "ns", 3.7, ribs, false)
	(w.w as Wall).hole("door", 8.0)
	on_wall(w.w, "dg_arch_v", 8.0, 0)
	for side in ["w", "e"]:
		_vault_wall(w[side], rippled, rippled_wet, 6.0)
	for side in ["n", "s"]:
		_vault_wall(w[side], rippled, rippled_wet, 10.0, 3.7)
	_pilasters(w, ribs, [["w", -51.2]])
	floor_tiles(Rect2(-9.6, -40.3, 19.2, 7.9), ["dg_slab_a", "dg_slab_b"], Vector2(2, 2), rippled)
	floor_tiles(Rect2(-9.6, -55.6, 19.2, 7.9), ["dg_slab_a", "dg_slab_b"], Vector2(2, 2), rippled)
	# The pit: its sides, a painted kerb so the drop reads, and the sea at the bottom.
	var deep: ShaderMaterial = wet.duplicate()
	deep.next_pass = fx_mat("dg_caustic", {"tint": SEA, "strength": 0.75, "spot": Vector4(700, 300 - 9.0, 1000 - 44, 15.0)})
	for q in [_run(Vector2(-9.5, -40.5), Vector2(9.5, -40.5), 0.0), _run(Vector2(-9.5, -47.5), Vector2(9.5, -47.5), PI), _run(Vector2(-9.5, -47.5), Vector2(-9.5, -40.5), -PI * 0.5), _run(Vector2(9.5, -47.5), Vector2(9.5, -40.5), PI * 0.5)]:
		_pit_side(q, ASHLAR, Vector2(1.5, 0.75), -9.75, -0.15, deep, 4.5)
	var kerb := mat({0: PALS.vault[14]})
	for z in [-40.38, -47.62]:
		for i in 13:
			put("dg_brick", Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, 0.62, 0.5)), Vector3(-9.0 + 1.5 * i, 0.03, z)), kerb, 0.94 + 0.10 * (i % 2), 1.0)
	pool(Rect2(-9.5, -47.5, 19, 7), -9.0, "dg_water", {"falls": Vector4(-8.3, 0, 8.3, 0), "glow_at": Vector4(0, 0, 9, 0.18)})
	lamp(Vector3(-5.0, -5.8, -44), SEA, 2.2, 11.0)
	lamp(Vector3(5.0, -5.8, -44), SEA, 2.2, 11.0)
	for s in [-1.0, 1.0]:
		var side: Wall = w.w if s < 0 else w.e
		on_wall(side, "dg_spout", 0.0, 4.55, -0.05, Vector3.ONE * 1.35)
		_fall(Vector3(9.5 * s, 4.45, -44), s)
	_light_well(Vector3(0, 9.2, -44), 1.1, 2.2)
	# A ring of coral round the wind-eye that works the bridge, and odds and ends.
	on_wall(w.n, "dg_plaque", -4.6, 2.4, -0.10, Vector3.ONE * 1.3)
	at("dg_sacks", Vector3(-6.4, 0, -33.3), 0.1)
	at("dg_keg", Vector3(-8.6, 0, -33.4), 0.6, Vector3.ONE * 1.1)
	at("dg_keg", Vector3(-7.8, 0, -33.2), 2.2)
	at("dg_coral_a", Vector3(8.6, 0, -33.3), -0.7, Vector3.ONE * 1.2)
	at("dg_coral_b", Vector3(8.7, 0, -38.9), 1.2, Vector3.ONE * 1.1)
	at("dg_coral_b", Vector3(8.5, 0, -54.6), -0.8, Vector3.ONE * 1.3)
	at("dg_coral_a", Vector3(7.2, 0, -54.9), 0.1, Vector3.ONE * 1.1)
	at("dg_coral_a", Vector3(-8.8, 0, -48.8), 1.2, Vector3.ONE * 0.9)
	pool(Rect2(-9.4, -40.2, 18.8, 7.7), 0.035, "dg_puddle", {"wet": 0.40})
	pool(Rect2(-9.4, -55.5, 18.8, 7.7), 0.035, "dg_puddle", {"wet": 0.40})


func _pit_side(w: Wall, kinds: Array, unit: Vector2, y0: float, y1: float, m: ShaderMaterial, fade: float) -> void:
	## The inside of a drop, darker with depth.
	var rows := int(round((y1 - y0) / unit.y))
	var n := maxi(int(round(w.length / unit.x)), 1)
	for r in rows:
		var y := y1 - (r + 0.5) * (y1 - y0) / rows
		for i in n + 1:
			var x := -w.length * 0.5 + (i + (0.0 if r % 2 else 0.5)) * w.length / n
			if absf(x) > w.length * 0.5 + 0.01:
				continue
			on_wall(w, kinds[rng.randi() % kinds.size()], x, y, rng.randf_range(-0.03, 0.05), Vector3(w.length / n / unit.x, (y1 - y0) / rows / unit.y, 1.0), m, rng.randf_range(0.86, 1.08), lerpf(0.35, 1.0, smoothstep(-fade * 1.7, 0.5, y)))


func _fall(p: Vector3, s: float) -> void:
	## A sheet of water thrown out of a spout and down into the pit.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 16
	for layer in 2:
		for i in n:
			var q: Array = []
			for c in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var k: float = float(i + c[1]) / n
				var t := k * 1.0
				var y := -t * t * 13.5
				var x: float = -s * (0.95 + 0.65 * sqrt(t) + 0.10 * layer)
				var half := 0.30 + 0.62 * smoothstep(0.0, 0.5, t)
				q.append([Vector3(x, y, (c[0] - 0.5) * 2.0 * half * (1.0 - 0.25 * layer)), Vector2(c[0], (-y) / 13.5)])
			for j in [0, 1, 2, 0, 2, 3]:
				st.set_uv(q[j][1])
				st.add_vertex(q[j][0])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = fx_mat("dg_fall", {"len": 13.5})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = p
	zone.add_child(mi)
	var spray := CPUParticles3D.new()
	spray.amount = 22
	spray.lifetime = 1.3
	spray.preprocess = 1.3
	spray.direction = Vector3.UP
	spray.spread = 50.0
	spray.initial_velocity_min = 1.0
	spray.initial_velocity_max = 3.0
	spray.gravity = Vector3(0, -3.0, 0)
	spray.scale_amount_min = 0.7
	spray.scale_amount_max = 1.8
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	q.material = Toon.soft(Color(0.80, 0.98, 1.0, 0.22))
	spray.mesh = q
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.position = p + Vector3(-1.7 * s, -13.4, 0)
	zone.add_child(spray)


func _vault_drowned(r: Rect2) -> void:
	var ribs := [-50.0, -54.0]
	var w := _vault_shell(r, "e", 3.0, ribs)
	(w.n as Wall).hole("niche", 1.6)
	(w.s as Wall).hole("niche", 1.2)
	_vault_wall(w.w, null, wet, 6.0)
	_vault_wall(w.e, null, wet, 6.0)
	_vault_wall(w.n, null, wet, 9.2, 3.0)
	_vault_wall(w.s, null, wet, 9.2, 3.0)
	_pilasters(w, ribs, [["e", -50.0], ["e", -54.0]])
	_alcove(w.n, 1.6, "coral")
	_alcove(w.s, 1.2, "sacks")
	at("dg_coral_a", Vector3(-26.6, 0, -47.4), 0.7, Vector3.ONE * 1.4)
	at("dg_coral_b", Vector3(-25.2, 0, -47.0), 0.2, Vector3.ONE * 1.3)
	at("dg_coral_b", Vector3(-26.7, 0, -56.7), 0.9, Vector3.ONE * 1.4)
	at("dg_coral_a", Vector3(-17.3, 0, -56.8), -0.7, Vector3.ONE * 1.2)
	for p in [Vector3(-17.2, 0, -47.3), Vector3(-18.0, 0, -47.0), Vector3(-17.4, 0, -48.2)]:
		at("dg_keg", p, rng.randf() * TAU, Vector3.ONE * 1.05)
	_light_well(Vector3(-22, 8.7, -52), 0.8, 2.4)
	pool(r.grow(-0.5), 0.045, "dg_puddle", {"wet": 0.72, "shine": 0.5})


func _vault_den(r: Rect2) -> void:
	var ribs := [-68.0, -74.0, -80.0]
	var w := _vault_shell(r, "s", 3.7, ribs)
	for x in [3.0, -3.0]:
		(w.w as Wall).hole("niche", x)
		(w.e as Wall).hole("niche", x)
	(w.n as Wall).hole("niche", -5.2).hole("niche", 5.2)
	_vault_wall(w.w, null, wet, 6.0)
	_vault_wall(w.e, null, wet, 6.0)
	_vault_wall(w.n, null, wet, 10.0, 3.7)
	_vault_wall(w.s, null, wet, 10.0, 3.7)
	_pilasters(w, ribs)
	_alcove(w.w, 3.0, "kegs")
	_alcove(w.w, -3.0, "coral")
	_alcove(w.e, 3.0, "sacks")
	_alcove(w.e, -3.0, "kegs")
	_alcove(w.n, -5.2, "kegs")
	_alcove(w.n, 5.2, "kegs")
	for p in [Vector3(-6, 0, -68), Vector3(6, 0, -68), Vector3(-6, 0, -80), Vector3(6, 0, -80)]:
		put("dg_pillar_v", Transform3D(Basis(), p), null, rng.randf_range(0.95, 1.05), 1.0, true)
	# Its lair: a throne of coral against the back wall and the shells of rivals.
	on_wall(w.n, "dg_spout", 0.0, 4.9, -0.05, Vector3.ONE * 1.5)
	for q in [[-2.6, 1.7, 0.4], [2.6, 1.6, -0.4], [-1.5, 1.2, 0.0], [1.4, 1.3, 0.2]]:
		on_wall(w.n, "dg_coral_a", q[0], 0, -0.5, Vector3.ONE * q[1])
	on_wall(w.n, "dg_coral_b", -3.4, 0, -0.7, Vector3.ONE * 1.5)
	on_wall(w.n, "dg_coral_b", 3.5, 0, -0.7, Vector3.ONE * 1.4)
	for p in [Vector3(-10.4, 0, -63.4), Vector3(10.4, 0, -63.4), Vector3(10.5, 0, -84.6), Vector3(-10.5, 0, -84.6)]:
		at("dg_coral_b" if p.x * p.z > 0 else "dg_coral_a", p, atan2(p.x, p.z + 74), Vector3.ONE * 1.5)
	at("dg_keg", Vector3(-9.3, 0, -63.2), 0.3, Vector3.ONE * 1.1)
	at("dg_keg", Vector3(9.2, 0, -63.1), 0.3, Vector3.ONE * 1.1)
	_light_well(Vector3(0, 9.3, -74), 1.5, 4.0, true)
	pool(r.grow(-0.5), 0.035, "dg_puddle", {"wet": 0.46, "shine": 0.45})
	lamp(Vector3(0, 2.0, -84.0), Color(1.0, 0.55, 0.45), 1.0, 6.0)


# ================================================================== Rigger's Hold
const PAINT := [
	{}, {3: Color(0.52, 0.34, 0.22)}, {3: Color(0.62, 0.24, 0.19)}, {3: Color(0.22, 0.40, 0.50)}, {3: Color(0.82, 0.74, 0.58)}, {3: Color(0.30, 0.42, 0.32)}, {3: Color(0.40, 0.30, 0.26)},
]


func _hold() -> void:
	_hold_entry(_rect(0, 0, 14, 14))
	_hold_chasm(_rect(0, -26, 18, 28))
	_hold_stern(_rect(0, -54, 20, 20))
	_hold_den(_rect(0, -80, 24, 24))
	_gangway(Vector2(0, -7.5), Vector2(0, -11.5))
	_gangway(Vector2(0, -40.5), Vector2(0, -43.5))
	_gangway(Vector2(0, -64.5), Vector2(0, -67.5))


static func _hull_z(y: float) -> float:
	# Matches hull_z in make_dungeon.py.
	return -0.20 * smoothstep(1.5, 0.0, y) - 1.05 * pow(smoothstep(5.4, 9.6, y), 1.35)


func _ship_side(w: Wall, spacing := 2.35) -> Array:
	## Planking on ribs, each stretch taken from a different unlucky ship. Returns rib places.
	var n := maxi(int(round(w.length / spacing)), 2)
	var ribs: Array = []
	for i in n + 1:
		ribs.append(-w.length * 0.5 + i * w.length / n)
	var bay := 0
	while bay < n:
		var long := mini(1 + rng.randi() % 2, n - bay)
		var body: Dictionary = PAINT[[0, 1, 6, 0, 1][rng.randi() % 5]]
		var trim: Dictionary = PAINT[2 + rng.randi() % 4]
		var band := rng.randi_range(4, 8)
		var x0: float = ribs[bay]
		var x1: float = ribs[bay + long]
		for r in 21:
			var y := 0.21 + 0.43 * r
			var z := _hull_z(y)
			var tilt := (_hull_z(y + 0.1) - _hull_z(y - 0.1)) / 0.2
			var over: Dictionary = trim if r == band or r == band + 1 or r == band + 4 else body
			for s in w.spans(y - 0.19, y + 0.19, x0, x1):
				if s[1] - s[0] < 0.08:
					continue
				var parts := maxi(int(round((s[1] - s[0]) / 2.6)), 1)
				for k in parts:
					var a := lerpf(s[0], s[1], float(k) / parts)
					var b := lerpf(s[0], s[1], float(k + 1) / parts)
					put("dg_strake_" + ("a" if rng.randf() < 0.5 else "b"), w.frame * Transform3D(Basis(Vector3.RIGHT, atan(tilt)) * Basis.from_scale(Vector3((b - a) / 2.40, 1.0, 1.0)), Vector3((a + b) * 0.5, y, z + rng.randf_range(-0.012, 0.012))),
							mat(over), rng.randf_range(0.82, 1.12), _corner_ao(w, (a + b) * 0.5, y, 11.0))
		bay += long
	for i in ribs.size():
		var x: float = clampf(ribs[i], -w.length * 0.5 + 0.12, w.length * 0.5 - 0.12)
		ribs[i] = x
		if w.spans(0.5, 4.0, x - 0.2, x + 0.2).size() == 1 and w.spans(0.5, 4.0, x - 0.2, x + 0.2)[0][1] - w.spans(0.5, 4.0, x - 0.2, x + 0.2)[0][0] > 0.38:
			on_wall(w, "dg_frame", x, 0, 0, Vector3.ONE, null, rng.randf_range(0.9, 1.1), 0.95)
	return ribs


func _hold_shell(r: Rect2, doors: String, dry := true) -> Dictionary:
	open_zone(r)
	var w := {}
	for side in ["n", "s", "w", "e"]:
		w[side] = wall(side, r)
		if side in doors:
			(w[side] as Wall).hole("portal", 0.0)
			on_wall(w[side], "dg_portal", 0, 0)
	if dry:
		_deck(r.grow(-0.4))
	return w


func _deck(r: Rect2, y := 0.0) -> void:
	floor_tiles(r, ["dg_deck_a", "dg_deck_b"], Vector2(4, 2), null, false, y)


func _deckhead(w: Dictionary, r: Rect2, zs: Array, y := 7.25) -> void:
	## Beams with their knees, and the underside of the deck above.
	for z in zs:
		put("dg_beam", Transform3D(Basis().scaled(Vector3(r.size.x / 4.0, 1.2, 1.2)), Vector3(r.get_center().x, y, z)), null, rng.randf_range(0.9, 1.1), 0.9, true)
		for side in ["w", "e"]:
			var wl: Wall = w[side]
			var l: Vector3 = wl.frame.affine_inverse() * Vector3(0, 0, z)
			on_wall(wl, "dg_knee", l.x, y - 0.18, -0.10, Vector3(1.1, 1.0, 1.0), null, 1.0, 0.9)
	var nx := int(round(r.size.x / 4.0))
	var nz := int(round(r.size.y / 2.0))
	for i in nx:
		for k in nz:
			var p := Vector3(r.position.x + (i + 0.5) * r.size.x / nx, 8.75, r.position.y + (k + 0.5) * r.size.y / nz)
			put("dg_deck_a" if rng.randf() < 0.5 else "dg_deck_b", Transform3D(Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(r.size.x / nx / 4.0, 1, r.size.y / nz / 2.0)), p), mat(PAINT[6]), rng.randf_range(0.70, 0.95), 0.6)


func _gangway(a: Vector2, b: Vector2) -> void:
	var l := a.distance_to(b)
	open_zone(Rect2(-2, minf(a.y, b.y), 4, l))
	for s in [-1.0, 1.0]:
		var w := _run(a + Vector2(2.0 * s, 0), b + Vector2(2.0 * s, 0), PI * 0.5 * s)
		w.length = l + 1.0
		for r in 10:
			on_wall(w, "dg_strake_a", 0, 0.21 + 0.43 * r, 0, Vector3(w.length / 2.4, 1, 1), mat(PAINT[[1, 6, 0][r % 3]]), rng.randf_range(0.80, 1.05), 0.8)
		for k in 2:
			on_wall(w, "dg_beam", -l * 0.5 + l * (k + 0.5) / 2.0, 2.1, 0.04, Vector3(4.2 / 4.0, 0.8, 1), null, 1.0, 0.9, PI * 0.5)
	for k in 2:
		put("dg_beam", Transform3D(Basis().scaled(Vector3(1.0, 1.0, 1.0)), Vector3(a.x, 4.05, lerpf(a.y, b.y, (k + 0.5) / 2.0))), null, 1.0, 0.85)
	put("dg_deck_a", Transform3D(Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(1.1, 1, (l + 1.0) / 2.0)), Vector3(a.x, 4.28, (a.y + b.y) * 0.5)), mat(PAINT[6]), 0.8, 0.7)
	_deck(Rect2(-2, minf(a.y, b.y) - 0.6, 4, l + 1.2))


func _board(w: Wall, x: float, y: float, z: float, text: String, over := {}, s := 1.0) -> void:
	## A nameboard off somebody's ship.
	on_wall(w, "dg_nameboard", x, y, z, Vector3.ONE * s, mat(over))
	var l := Label3D.new()
	l.text = text
	l.font = preload("res://fonts/PirataOne-Regular.ttf")
	l.font_size = 72
	l.pixel_size = 0.0040 * s
	l.outline_size = 10
	l.modulate = Color(0.98, 0.84, 0.48)
	l.outline_modulate = Color(0.10, 0.07, 0.06)
	l.shaded = false
	l.transform = w.frame * Transform3D(Basis(Vector3.UP, PI), Vector3(x, y, z - 0.09 * s))
	zone.add_child(l)


func _swing(p: Vector3, energy := 1.5, reach := 8.0) -> void:
	var hook := Node3D.new()
	hook.position = p
	zone.add_child(hook)
	hang_lantern(hook, energy, reach)


func _hang(model: String, p: Vector3, yaw := 0.0, s := 1.0, reach := 0.03) -> void:
	var mi := prop(model, p, yaw, s)
	swingers.append([mi, rng.randf() * 9.0, reach, mi.rotation])


func _hold_entry(r: Rect2) -> void:
	var w := _hold_shell(r, "ns")
	(w.e as Wall).hole("pane", -1.2, 1.9, 0.52).hole("pane", 1.15, 1.9, 0.52)
	for side in w:
		_ship_side(w[side])
	_deckhead(w, r, [-4.6, 0.0, 4.6])
	_steps_up(w.s, null, "dg_strake_a", Color(1.0, 0.93, 0.76))
	_board(w.n, 0, 4.82, -0.24, "NO REFUNDS")
	for x in [-1.2, 1.15]:
		_gunport(w.e, x, 1.9)
	at("dg_coil", Vector3(-5, 0, -4), 0.6, Vector3.ONE * 1.35)
	at("dg_coil", Vector3(-5.6, 0, -2.4), 2.6, Vector3.ONE * 0.95)
	at("dg_crates", Vector3(5.2, 0, -5.4), 0.3, Vector3.ONE * 1.1)
	at("dg_crates", Vector3(-5.5, 0, 5.6), 1.2, Vector3.ONE * 0.95)
	at("dg_keg", Vector3(-5.8, 0, 1.2), 1.0, Vector3.ONE * 1.15)
	at("dg_keg", Vector3(-5.7, 0, 0.2), 2.0, Vector3.ONE * 1.0)
	_hang("dg_net", Vector3(-4.6, 7.0, -4.6), 0.15, 1.0)
	_hang("dg_tackle", Vector3(3.6, 7.0, 0.0), 0.8, 1.0, 0.05)
	_hang("dg_tackle", Vector3(-3.0, 7.0, 0.0), 2.3, 0.8, 0.05)
	_swing(Vector3(0, 7.0, 0), 1.3, 8.0)
	rope(Vector3(-6.2, 7.0, 4.6), Vector3(6.2, 7.0, 0.0), 0.03, 0.35)
	rope(Vector3(-6.2, 6.8, 0.0), Vector3(6.2, 6.9, -4.6), 0.03, 0.45)


func _gunport(w: Wall, x: float, y: float) -> void:
	on_wall(w, "dg_gunport", x, y, 0.0, Vector3.ONE, mat({5: Color(0.36, 0.86, 0.72, 1.7)}))
	lamp(w.place(x, y, -0.7), Color(0.40, 0.95, 0.80), 0.55, 3.6)
	shaft(w.place(x, y, -0.1), w.place(x, 0.2, -2.6), 0.44, 0.70, Color(0.45, 1.0, 0.85), 0.24)


func _hold_chasm(r: Rect2) -> void:
	var w := _hold_shell(r, "ns", false)
	for side in w:
		_ship_side(w[side])
	_deckhead(w, r, [-14.6, -20.0, -26.0, -32.0])
	_deck(Rect2(-8.6, -18.5, 17.2, 6.0))
	_deck(Rect2(-8.6, -39.5, 17.2, 6.0))
	put("dg_beam", Transform3D(Basis().scaled(Vector3(4.4, 1.4, 1.6)), Vector3(0, 7.0, -37.5)))
	# The drop, going down through a stack of other people's hulls.
	for q in [[_run(Vector2(-8.5, -18.55), Vector2(8.5, -18.55), 0.0), 1], [_run(Vector2(-8.5, -33.45), Vector2(8.5, -33.45), PI), 6], [_run(Vector2(-8.5, -33.4), Vector2(-8.5, -18.6), -PI * 0.5), 0], [_run(Vector2(8.5, -33.4), Vector2(8.5, -18.6), PI * 0.5), 1]]:
		_pit_side(q[0], ["dg_strake_a", "dg_strake_b"], Vector2(2.4, 0.43), -11.6, -0.12, mat(PAINT[q[1]]), 5.2)
		var side: Wall = q[0]
		var n := int(round(side.length / 3.0))
		for i in n + 1:
			on_wall(side, "dg_beam", -side.length * 0.5 + i * side.length / n, -5.9, -0.02, Vector3(11.6 / 4.0, 1.1, 1.1), null, 0.75, 0.55, PI * 0.5)
	var edge := mat({4: Color(0.90, 0.70, 0.30)})
	for z in [-18.42, -33.58]:
		put("dg_beam", Transform3D(Basis().scaled(Vector3(4.28, 0.5, 0.9)), Vector3(0, -0.03, z)), edge)
	pool(Rect2(-8.5, -33.5, 17, 15), -11.0, "dg_water", {"deep": Color(0.01, 0.07, 0.07), "lit": Color(0.10, 0.62, 0.40), "foam": Color(0.55, 0.95, 0.75), "glow_at": Vector4(2.6, 0.5, 7.5, 0.55)})
	lamp(Vector3(3.0, -8.4, -25.0), DROWNED, 3.0, 12.0, null, 0.10)
	lamp(Vector3(-4.5, -8.8, -29.0), DROWNED, 1.6, 9.0)
	# What the hold is sitting on: a mast you can stand on, and the ship it came from.
	put("dg_masttop", Transform3D(Basis(), Vector3(-2.5, 0, -26)), null, 1.0, 1.0, true)
	at("dg_mast", Vector3(-2.5, -13.8, -26))
	at("dg_shipbow", Vector3(4.2, -12.6, -24.0), 0.7, Vector3.ONE * 1.25)
	put("dg_beam", Transform3D(Basis.from_euler(Vector3(0.2, 0.6, 0.9)) * Basis.from_scale(Vector3(1.6, 1, 1)), Vector3(-6.4, -9.8, -21.5)))
	put("dg_beam", Transform3D(Basis.from_euler(Vector3(-0.3, -0.8, 0.5)) * Basis.from_scale(Vector3(1.4, 1, 1)), Vector3(1.0, -10.6, -31.0)))
	for q in [[Vector3(-4.1, -0.1, -24.4), Vector3(-8.4, 5.6, -20.2)], [Vector3(-4.1, -0.1, -27.6), Vector3(-8.4, 5.6, -31.6)], [Vector3(-0.9, -0.1, -27.6), Vector3(8.4, 5.4, -31.6)], [Vector3(-0.9, -0.1, -24.4), Vector3(8.4, -3.4, -20.0)]]:
		rope(q[0], q[1], 0.045)
	_swing(Vector3(5.4, 6.95, -26.0), 1.5, 9.0)
	_swing(Vector3(-5.6, 6.95, -20.0), 1.2, 8.0)
	_hang("dg_net", Vector3(6.2, 6.9, -20.0), 0.1, 1.15)
	_hang("dg_tackle", Vector3(-6.0, 6.9, -32.0), 0.4, 1.1, 0.05)
	_hang("dg_tackle", Vector3(3.4, 6.9, -32.0), 1.4, 0.9, 0.05)
	_board(w.n, 0, 4.82, -0.24, "PATIENCE II", {9: PALS.hold[7]})
	_board(w.e, 0.0, 3.4, -0.36, "DAUNTLESS (MOSTLY)", {9: Color(0.16, 0.30, 0.26)}, 1.35)
	at("dg_coil", Vector3(-7.4, 0, -13.6), 0.4, Vector3.ONE * 1.2)
	at("dg_crates", Vector3(7.2, 0, -13.7), -0.2)
	at("dg_coil", Vector3(7.3, 0, -38.5), 1.4, Vector3.ONE * 1.2)
	at("dg_keg", Vector3(-7.7, 0, -38.7), 0.0, Vector3.ONE * 1.1)
	at("dg_keg", Vector3(-6.9, 0, -38.9), 1.2)


func _hold_stern(r: Rect2) -> void:
	var w := _hold_shell(r, "ns")
	for side in w:
		_ship_side(w[side])
	_deckhead(w, r, [-46.6, -51.4, -56.6, -61.4])
	# The high ledge is the quarterdeck of a ship that came through the wall.
	var side := _run(Vector2(-4.0, -60), Vector2(-4.0, -48), -PI * 0.5)
	for x in [-4.0, 0.0, 4.0]:
		side.hole("square", x, 3.45, 0.68)
	var south := _run(Vector2(-10, -48), Vector2(-4, -48), PI)
	var north := _run(Vector2(-10, -60), Vector2(-4, -60), 0.0)
	south.hole("square", 0.0, 3.45, 0.68)
	for q in [side, south, north]:
		_planked(q, 0.0, 4.0, [2, 2, 0, 0, 0, 0, 0, 4, 2])
	for x in [-4.0, 0.0, 4.0]:
		on_wall(side, "dg_sternlight", x, 1.35, -0.02)
		lamp(side.place(x, 1.9, -1.0), Color(1.0, 0.70, 0.34), 1.0, 5.0)
	on_wall(south, "dg_sternlight", 0.0, 1.35, -0.02)
	lamp(south.place(0, 1.9, -1.0), Color(1.0, 0.70, 0.34), 1.0, 5.0)
	for x in [-6.0, -2.0, 2.0, 6.0]:
		on_wall(side, "dg_beam", x, 2.0, 0.02, Vector3(1.0, 0.9, 1.1), mat({4: PALS.hold[8]}), 0.85, 1.0, PI * 0.5)
	var gilt := mat({4: PALS.hold[8]})
	put("dg_beam", Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(3.05, 0.6, 1.0)), Vector3(-4.06, 3.92, -54)), gilt)
	put("dg_beam", Transform3D(Basis().scaled(Vector3(1.52, 0.6, 1.0)), Vector3(-7.0, 3.92, -47.94)), gilt)
	put("dg_beam", Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(3.05, 0.45, 0.8)), Vector3(-4.04, 1.05, -54)), gilt)
	_deck(Rect2(-9.6, -59.95, 5.6, 11.9), 4.0)
	_board(side, 0.0, 0.62, -0.20, "SECOND WIND", {9: PALS.hold[7]}, 1.25)
	_board(w.n, 0, 4.82, -0.24, "THE UNSINKABLE")
	_gunroom(w.e)
	at("dg_crates", Vector3(8.0, 0, -62.0), 0.4, Vector3.ONE * 1.15)
	at("dg_crates", Vector3(-8.6, 0, -46.2), -0.3, Vector3.ONE * 1.0)
	at("dg_coil", Vector3(-7.6, 0, -61.8), 0.7, Vector3.ONE * 1.4)
	at("dg_coil", Vector3(8.4, 0, -45.6), 1.9, Vector3.ONE * 1.1)
	at("dg_coil", Vector3(-8.6, 4.0, -58.6), 0.3, Vector3.ONE * 1.1)
	at("dg_keg", Vector3(-8.9, 4.0, -49.2), 0.3, Vector3.ONE * 1.1)
	at("dg_keg", Vector3(-8.1, 4.0, -49.0), 1.3)
	_hang("dg_net", Vector3(6.6, 7.0, -46.6), 0.0, 1.2)
	_hang("dg_net", Vector3(5.6, 7.0, -61.4), 0.0, 1.2)
	_hang("dg_tackle", Vector3(2.2, 7.0, -51.4), 0.5, 1.0, 0.05)
	_hang("dg_tackle", Vector3(-2.2, 7.0, -56.6), 1.9, 1.15, 0.05)
	_swing(Vector3(2.0, 7.0, -56.6), 1.4, 9.0)
	rope(Vector3(-4.6, 6.6, -51.4), Vector3(9.2, 6.8, -46.6), 0.03, 0.5)
	rope(Vector3(-4.0, 6.8, -61.4), Vector3(9.2, 6.8, -56.6), 0.03, 0.4)


func _gunroom(w: Wall) -> void:
	for x in [-1.4, 1.4]:
		_gunport_dark(w, x)


func _gunport_dark(w: Wall, x: float) -> void:
	on_wall(w, "dg_gunport", x, 1.9, -0.10, Vector3.ONE, mat({5: Color(0.36, 0.86, 0.72, 1.7)}))
	shaft(w.place(x, 1.9, -0.2), w.place(x, 0.2, -2.6), 0.44, 0.70, Color(0.45, 1.0, 0.85), 0.20)


func _planked(w: Wall, y0: float, y1: float, paints: Array) -> void:
	var rows := int(round((y1 - y0) / 0.43))
	for r in rows:
		var y := y0 + (r + 0.5) * (y1 - y0) / rows
		for s in w.spans(y - 0.18, y + 0.18, -w.length * 0.5, w.length * 0.5):
			var parts := maxi(int(round((s[1] - s[0]) / 2.6)), 1)
			for k in parts:
				var a := lerpf(s[0], s[1], float(k) / parts)
				var b := lerpf(s[0], s[1], float(k + 1) / parts)
				on_wall(w, "dg_strake_a" if rng.randf() < 0.5 else "dg_strake_b", (a + b) * 0.5, y, -0.03, Vector3((b - a) / 2.4, 1.02, 1), mat(PAINT[paints[r % paints.size()]]), rng.randf_range(0.86, 1.12), lerpf(0.55, 1.0, smoothstep(0.0, 1.0, y - y0)))


func _hold_den(r: Rect2) -> void:
	var w := _hold_shell(r, "s")
	for side in w:
		_ship_side(w[side], 2.6)
	_deckhead(w, r, [-70.6, -76.0, -84.0, -89.4])
	# A cargo hatch, sprung open, with the moon in it.
	for q in [[Vector3(0, 7.25, -78.3), 0.0], [Vector3(0, 7.25, -81.7), 0.0], [Vector3(-2.2, 7.25, -80), PI * 0.5], [Vector3(2.2, 7.25, -80), PI * 0.5]]:
		put("dg_beam", Transform3D(Basis(Vector3.UP, q[1]) * Basis.from_scale(Vector3(1.15 if q[1] == 0.0 else 0.95, 1.2, 1.2)), q[0]), null, 1.05, 1.0, true)
	var sky := MeshInstance3D.new()
	sky.mesh = Toon.box(Vector3(4.0, 0.04, 3.2))
	sky.material_override = Toon.unshaded(Color(0.78, 0.92, 1.0))
	sky.position = Vector3(0, 8.55, -80)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(sky)
	_spot(Vector3(0, 9.6, -80), Color(0.74, 0.88, 1.0), 4.0, 15.0, 32.0)
	shaft(Vector3(0, 8.4, -80), Vector3(0, 0, -80), 1.9, 4.4, Color(0.66, 0.84, 1.0), 0.40)
	motes(Vector3(0, 4.0, -80), Vector3(6, 7, 6), Color(0.86, 0.94, 1.0, 0.9), 44)
	# His Majesty's bedchamber: a stolen figurehead, an anchor, and barnacles on everything.
	var n: Wall = w.n
	var fig := Beasts.drift(zone, "fig_dragon", n.place(0, 4.3, -0.9), PI, 3.0)
	fig.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_board(n, 0, 2.6, -0.42, "HIS NIBS", {9: PALS.hold[7]}, 1.5)
	lamp(n.place(0, 3.2, -2.6), Color(1.0, 0.62, 0.30), 1.3, 7.0)
	for x in [-6.6, 6.6]:
		var an := MeshInstance3D.new()
		an.mesh = Toon.model("anchor_iron")
		an.material_override = Toon.mat(PALS.hold[11])
		an.transform = n.frame * Transform3D(Basis.from_euler(Vector3(-0.16, PI * 0.5 if x > 0 else -PI * 0.5, 0)).scaled(Vector3.ONE * 3.0), Vector3(x, 1.9, -0.75))
		an.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		zone.add_child(an)
	for side in w:
		var wl: Wall = w[side]
		for k in 9:
			var x := rng.randf_range(-wl.length * 0.5 + 0.8, wl.length * 0.5 - 0.8)
			var y := rng.randf_range(0.3, 4.4) * rng.randf_range(0.4, 1.0)
			if wl.spans(y - 0.4, y + 0.4, x - 0.7, x + 0.7).size() == 1 and absf(x) > 2.9:
				var s := rng.randf_range(0.9, 1.7)
				on_wall(wl, "dg_crust", x, y, _hull_z(y) - 0.05, Vector3(s, s, s * 1.1), null, rng.randf_range(0.8, 1.0), 1.0, rng.randf() * TAU)
	at("dg_crates", Vector3(-10.2, 0, -90.2), 0.3, Vector3.ONE * 1.3)
	at("dg_crates", Vector3(10.2, 0, -69.8), 0.2, Vector3.ONE * 1.2)
	at("dg_coil", Vector3(10.2, 0, -90.4), 0.7, Vector3.ONE * 1.5)
	at("dg_coil", Vector3(-10.3, 0, -69.8), 2.7, Vector3.ONE * 1.4)
	at("dg_keg", Vector3(-10.6, 0, -78.2), 0.3, Vector3.ONE * 1.2)
	at("dg_keg", Vector3(-10.5, 0, -77.2), 0.3, Vector3.ONE * 1.1)
	at("dg_keg", Vector3(10.6, 0, -82.4), 1.3, Vector3.ONE * 1.2)
	_hang("dg_net", Vector3(-7.8, 7.0, -70.6), 0.0, 1.35)
	_hang("dg_net", Vector3(7.8, 7.0, -76.0), 0.0, 1.35)
	_hang("dg_net", Vector3(-7.4, 7.0, -89.4), 0.0, 1.35)
	_hang("dg_tackle", Vector3(6.4, 7.0, -84.0), 0.6, 1.25, 0.06)
	_hang("dg_tackle", Vector3(-6.0, 7.0, -84.0), 1.6, 1.1, 0.06)
	rope(Vector3(-11.2, 6.8, -76.0), Vector3(-2.2, 7.0, -78.3), 0.035, 0.5)
	rope(Vector3(11.2, 6.8, -84.0), Vector3(2.2, 7.0, -81.7), 0.035, 0.5)


func ring_post(base: Vector3, toward: Vector3) -> void:
	for z in zones:
		if (z.rect as Rect2).has_point(Vector2(base.x, base.z)):
			zone = z.node
	var d := toward - base
	var mi := prop("dg_ringpost", base, atan2(d.x, d.z), 1.0, {}, true)
	mi.set_meta("ring", true)
	halo(zone, base + Vector3(0, 3.15, 0), Color(1.0, 0.76, 0.30, 0.30), 2.2)


# ---------------------------------------------------------------- the Underforge

func _forge() -> void:
	var hall := _rect(0, 0, 14, 14)
	var w := _forge_shell(hall, "n")
	_steps_up(w.s, null, "dg_ash_b", Color(1.0, 0.72, 0.48))
	on_wall(w.w, "dg_bench", -1.6, 0, -0.42)
	on_wall(w.w, "dg_pegboard", -1.6, 2.05, -0.10)
	on_wall(w.e, "dg_kegrack", 1.4, 0, -0.75, Vector3(0.9, 0.9, 0.85))
	at("dg_rubble", Vector3(-5.6, 0, -5.4), 0.6, Vector3.ONE * 1.1, mat({0: Color(0.13, 0.12, 0.14), 1: Color(0.08, 0.08, 0.10)}))
	_cog(w.n, -4.9, 5.2, 1.25, 0.5)
	_cog(w.n, -3.05, 6.55, 0.80, -0.78)
	_cog(w.n, 4.9, 5.0, 1.10, -0.6)
	motes(Vector3(0, 4, 0), Vector3(12, 7, 12), Color(1.0, 0.62, 0.28, 0.9), 34)
	_cave_tunnel(Vector2(0, -7.0), Vector2(0, -12.0))
	_hammer_hall(_rect(0, -26, 14, 28))
	_cave_tunnel(Vector2(0, -40.0), Vector2(0, -44.0))
	_cast_hall(_rect(0, -56, 22, 24))
	_cave_tunnel(Vector2(0, -68.0), Vector2(0, -73.0))
	_foreman_hall(_rect(0, -86, 26, 26))


func _forge_shell(r: Rect2, doors: String, floored := true) -> Dictionary:
	## Soot-dark brick to the roof, iron pipes, rock where the brick gives out.
	open_zone(r)
	var w := {}
	for side in ["n", "s", "w", "e"]:
		w[side] = wall(side, r)
		if side in doors or side == "s" and r.position.y < -7.5:
			(w[side] as Wall).hole("door", 0.0)
			on_wall(w[side], "dg_arch", 0, 0)
	if floored:
		floor_tiles(r.grow(-0.4), ["dg_slab_b", "dg_flag_a", "dg_slab_b"], Vector2(2, 2))
	var n := maxi(int(round(r.size.x / 4.1)), 1)
	var m := maxi(int(round(r.size.y / 4.1)), 1)
	for i in n:
		for k in m:
			var p := Vector3(r.position.x + (i + 0.5) * r.size.x / n, 8.95 + rng.randf_range(-0.15, 0.2), r.position.y + (k + 0.5) * r.size.y / m)
			put("dg_ceil_a", Transform3D(Basis(Vector3.UP, (rng.randi() % 4) * PI * 0.5), p), null, rng.randf_range(0.62, 0.78), 0.7)
	for side in w:
		courses(w[side], ASHLAR, Vector2(1.5, 0.75), 0.0, 5.6, 9.5, null, 0.7)
		rock(w[side], 5.0)
		_pipe_run(w[side], -(w[side] as Wall).length * 0.5 + 0.6, (w[side] as Wall).length * 0.5 - 0.6, 5.35, -0.32)
	return w


func _cog(w: Wall, x: float, y: float, s: float, speed: float) -> void:
	var g := MeshInstance3D.new()
	g.mesh = Toon.model("fg_gear")
	g.material_override = mat({8: Color(0.62, 0.42, 0.22), 2: Color(0.20, 0.19, 0.22)})
	g.transform = w.frame * Transform3D(Basis().scaled(Vector3.ONE * s), Vector3(x, y, -0.34))
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(g)
	spinners.append([g, Vector3.BACK, speed])


func _melt(r: Rect2, y: float) -> void:
	pool(r, y, "dg_water", {"deep": Color(0.42, 0.06, 0.01), "lit": Color(1.0, 0.42, 0.06), "foam": Color(1.0, 0.86, 0.42), "glow_at": Vector4(0, 0, 9, 0.35)})


func _hammer_hall(r: Rect2) -> void:
	var w := _forge_shell(r, "n")
	for z in [-18.5, -26.0, -33.5]:
		for x in [-6.2, -2.15, 2.15, 6.2]:
			put("dg_pillar", Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(1.12, 1.0, 1.12)), Vector3(x, 0, z)), null, rng.randf_range(0.80, 0.95), 1.0, true)
		for x in [-4.3, 0.0, 4.3]:
			at("dg_grate", Vector3(x, -0.165, z), 0.0, Vector3(0.62, 0.5, 0.62), mat({11: Color(0.14, 0.13, 0.15)}))
			lamp(Vector3(x, 0.4, z), Color(1.0, 0.42, 0.14), 0.55, 3.2, null, 0.14)
	_cog(w.w, -9.0, 5.4, 1.2, 0.7)
	_cog(w.w, -7.2, 6.7, 0.78, -1.05)
	_cog(w.e, 2.0, 5.6, 1.35, -0.55)
	_cog(w.e, 4.1, 6.9, 0.85, 0.88)
	_pipe_drop(w.w, 3.0, 0.0, 5.2)
	_pipe_drop(w.e, -6.5, 0.0, 5.2)
	on_wall(w.e, "dg_valve", -6.5, 1.5, -0.30, Vector3.ONE, null, 1.0, 1.0, PI * 0.5)
	motes(Vector3(0, 4, -26), Vector3(12, 7, 26), Color(1.0, 0.60, 0.26, 0.9), 50)
	for side in ["w", "e"]:
		mist(w[side], Color(0.80, 0.42, 0.30), 0.26, 1.6)


func _cast_hall(r: Rect2) -> void:
	var w := _forge_shell(r, "n", false)
	for z in [-47.7, -64.3]:
		floor_tiles(Rect2(-10.8, z - 3.9, 21.6, 7.8), ["dg_slab_b", "dg_flag_a", "dg_slab_b"], Vector2(2, 2))
	_melt(Rect2(-11, -60.4, 22, 8.8), -1.5)
	for i in 5:
		lamp(Vector3(-8.4 + i * 4.2, 0.2, -56.0), Color(1.0, 0.44, 0.12), 1.5, 7.5, null, 0.10)
	# The lips of the channel, and the ladles that feed it.
	for z in [-51.6, -60.4]:
		var turn := 0.0 if z > -56.0 else PI
		for i in 14:
			at("dg_ash_a", Vector3(-9.8 + i * 1.5, -0.32, z), turn, Vector3(1.0, 0.86, 1.0), null, rng.randf_range(0.72, 0.95), 0.9)
			at("dg_ash_a", Vector3(-9.8 + i * 1.5, -1.02, z), turn, Vector3(1.0, 0.95, 1.0), null, 1.1, 0.8)
	for x in [-6.0, 0.0, 6.0]:
		var hook := Node3D.new()
		hook.position = Vector3(x, 8.7, -56.0)
		zone.add_child(hook)
		var l := MeshInstance3D.new()
		l.mesh = Toon.model("fg_ladle")
		l.material_override = mat()
		l.scale = Vector3.ONE * 1.15
		hook.add_child(l)
		swingers.append([hook, rng.randf() * 9.0, 0.035, hook.rotation])
		at("dg_beam", Vector3(x, 8.5, -56.0), 0.0, Vector3(1, 1, 1))
	for q in [[Vector3(-4.4, 0, -46.2), 0.2], [Vector3(6.0, 0, -62.8), 1.4], [Vector3(-3.6, 0, -66.4), 0.1], [Vector3(8.8, 0, -66.0), 0.6]]:
		at("fg_mould", q[0], q[1], Vector3.ONE, mat({5: Color(0, 0, 0, 0)}) if rng.randf() < 0.5 else null)
	_cog(w.w, 0.0, 5.6, 1.5, 0.45)
	_cog(w.w, 2.3, 7.0, 0.85, -0.8)
	_cog(w.e, 0.0, 5.4, 1.4, -0.45)
	motes(Vector3(0, 3, -56), Vector3(20, 7, 10), Color(1.0, 0.58, 0.20, 1.0), 80)
	for side in ["w", "e"]:
		mist(w[side], Color(0.95, 0.42, 0.22), 0.34, 2.0)


func _foreman_hall(r: Rect2) -> void:
	var w := _forge_shell(r, "")
	at("dg_windrose", Vector3(0, 0.012, -86), PI * 0.25, Vector3(1.7, 1, 1.7), mat({8: Color(0.72, 0.46, 0.22), 9: Color(0.60, 0.22, 0.16)}))
	for x in [-6.4, 0.0, 6.4]:
		on_wall(w.n, "dg_forge", x, 0, 0.12, Vector3(1.05, 1.05, 1.0))
		lamp((w.n as Wall).place(x, 1.4, -0.9), Color(1.0, 0.44, 0.14), 1.8, 7.0, null, 0.10)
		_pipe_drop(w.n, x, 3.4, 8.4, 0.10)
	for q in [[w.w, -5.5, 5.4, 1.5, 0.4], [w.w, -3.2, 6.8, 0.86, -0.7], [w.w, 6.0, 5.2, 1.2, -0.5], [w.e, 5.0, 5.4, 1.5, -0.4], [w.e, 2.7, 6.8, 0.86, 0.7], [w.e, -6.4, 5.2, 1.2, 0.5]]:
		_cog(q[0], q[1], q[2], q[3], q[4])
	for s in ["w", "e"]:
		_pipe_drop(w[s], 0.0, 0.0, 5.2)
		on_wall(w[s], "dg_valve", 0.0, 1.5, -0.30, Vector3.ONE, null, 1.0, 1.0, PI * 0.5)
	# Grates that light when it's cross.
	for x in [-6.6, 0.0, 6.6]:
		for z in [-80.0, -92.0]:
			at("dg_grate", Vector3(x, -0.165, z), 0.0, Vector3(0.7, 0.5, 0.7), mat({11: Color(0.16, 0.14, 0.16)}))
			lamp(Vector3(x, 0.4, z), Color(1.0, 0.40, 0.12), 0.45, 3.4, null, 0.16)
	_spot(Vector3(0, 10.4, -86), Color(1.0, 0.82, 0.66), 3.0, 15.0, 36.0)
	shaft(Vector3(0, 8.6, -86), Vector3(0, 0, -86), 1.6, 4.4, Color(1.0, 0.66, 0.40), 0.26, 4.0, 0.2)
	motes(Vector3(0, 4, -86), Vector3(24, 7, 24), Color(1.0, 0.60, 0.24, 0.9), 70)
	for side in w:
		mist(w[side], Color(0.84, 0.40, 0.26), 0.26, 1.7)
