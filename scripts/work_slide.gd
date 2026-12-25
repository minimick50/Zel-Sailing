extends "res://scripts/work.gd"
## The Tea Tray. A run dug down the hill at Rimehold, from the top to the sea, and something for
## biscuits to sit on. There are biscuits on the way down, for scale. Mind the lumps.

const R := 1.45                # half a pipe of ice, this big
const RIM := 1.22              # how far round it goes, each side, in radians
const PAYS := 160
const MARKS := [12.6, 10.6, 8.9]
const BISCUIT := 0.25          # what each one's worth off your time
const LUMPS := 9
const AFTER := ["Ragna's looking at a sundial.", "Down, and most of you at once.", "That was QUICK. There's a groove in the hill that wasn't there.", "Ragna's mother has asked for the door back. She wants another go."]

var curve: Curve3D
var long := 0.0
var phase := ""
var s := 0.0
var v := 0.0
var turn := 0.0                # how far up the side you are
var turn_v := 0.0
var t := 0.0
var tray: Node3D
var lumps: Array = []          # [along, angle, node]
var snacks: Array = []
var eaten := 0
var bumped := 0.0
var spin := 0.0
var after := 0.0


static func site(works: Node, p: RefCounted) -> Dictionary:
	## The best way down: long, not through anybody's kitchen, and never uphill.
	var land: Dictionary = p.isl.get("land", {})
	if land.is_empty():
		return {}
	var top := Vector2(land.look[0], land.look[1])
	var best := {}
	var least := 1e9
	for k in 36:
		var a := k * TAU / 36.0
		var d := Vector2(cos(a), sin(a))
		# Out till it's wet, and stays wet.
		var far := 20.0
		while far < 110.0 and not (Land.y_at(land, top.x + d.x * far, top.y + d.y * far) < -0.6 and Land.y_at(land, top.x + d.x * (far + 9.0), top.y + d.y * (far + 9.0)) < -0.6):
			far += 2.0
		if far < 42.0 or far >= 110.0:
			continue
		for wide in [9.0, -9.0, 13.0, -13.0, 17.0, -17.0, 6.0, -6.0]:
			var pts := _lay(land, top + d * 3.2, top + d * (far + 1.5), wide)
			var clash := 0.0
			var lift := 0.0
			var length := 0.0
			for i in pts.size():
				var q: Vector3 = pts[i]
				var up: float = q.y - Land.y_at(land, q.x, q.z)
				lift += maxf(up - 1.0, 0.0)
				if i > 0:
					length += q.distance_to(pts[i - 1])
				if up < 3.2:
					for b in p.busy:
						if b[0].distance_to(Vector2(q.x, q.z)) < float(b[1]) * 0.7 + 1.5:
							clash += 1.0
			var score := clash * 6.0 + lift / pts.size() * 9.0 + absf(length - 125.0) * 0.14
			if score < least:
				least = score
				best = {"pts": pts, "clash": clash}
	if best.is_empty():
		return {}
	var world: Array = []
	for q in best.pts:
		world.append(p.here + q)
		if q.y - Land.y_at(land, q.x, q.z) < 3.0:
			p.busy.append([Vector2(q.x, q.z), 1.7])
	var on: Vector3 = (world[2] - world[0]) * Vector3(1, 0, 1)
	return {"at": world[0], "yaw": atan2(-on.x, -on.z), "r": 1.6, "pts": world, "clash": best.clash}


static func _lay(land: Dictionary, a: Vector2, b: Vector2, wide: float) -> Array:
	var side := (b - a).normalized().orthogonal()
	var n := 64
	var out: Array = []
	for i in n + 1:
		var u := float(i) / n
		var p := a.lerp(b, u) + side * wide * sin(u * TAU * 1.75) * smoothstep(0.0, 0.18, u) * smoothstep(1.0, 0.84, u)
		var high := -9.0
		for w in [0.0, -1.5, 1.5]:
			high = maxf(high, Land.y_at(land, p.x + side.x * w, p.y + side.y * w))
		out.append(Vector3(p.x, maxf(high, 0.0) + 0.35, p.y))
	# From the bottom up: every bit's higher than the bit after it.
	out[n].y = 2.0
	for i in range(n - 1, -1, -1):
		out[i].y = maxf(out[i].y, out[i + 1].y + 0.05 * Vector2(out[i].x - out[i + 1].x, out[i].z - out[i + 1].z).length())
	for pass_ in 5:
		for i in range(1, n):
			out[i].y = maxf(out[i].y, (out[i - 1].y + out[i + 1].y) * 0.5)
	return out


func build() -> void:
	curve = Curve3D.new()
	curve.bake_interval = 0.5
	var pts: Array = site_.pts
	for i in pts.size():
		var a: Vector3 = pts[maxi(i - 1, 0)]
		var b: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		curve.add_point(pts[i], (a - b) / 6.0, (b - a) / 6.0)
	long = curve.get_baked_length()
	_dig()
	tray = Node3D.new()
	tray.top_level = true
	add_child(tray)
	piece("wk_tray", Vector3.ZERO, 0.0, 1.0, {}, tray)
	_park()
	var g := RandomNumberGenerator.new()
	g.seed = 77
	var lazy := _nobody()
	for k in LUMPS:
		var n := Node3D.new()
		n.top_level = true
		add_child(n)
		# Exactly where you'll go, if you don't do anything about it.
		var d := 17.0 + k * (long - 28.0) / LUMPS + g.randf_range(-1.0, 1.0)
		var a: float = clampf(lazy[mini(int(d), lazy.size() - 1)], -0.95, 0.95) if k % 4 != 3 else g.randf_range(-0.7, 0.7)
		if k % 3 == 2:
			var m := Beasts.frost(n, "snowman", Vector3.ZERO, 0.0, 0.62)
			m.visibility_range_end = 120.0
		else:
			var b := Toon.add(n, Toon.sphere(0.42, 12, 8), Color(0.93, 0.96, 1.0), Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(1.1, 0.8, 1.0))
			b.visibility_range_end = 120.0
		n.global_transform = _at(d, a)
		lumps.append([d, a, n])
	for k in 12:
		var n := Node3D.new()
		n.top_level = true
		add_child(n)
		var d := 14.0 + k * (long - 22.0) / 12.0
		var a := 0.85 * sin(k * 1.7)
		if lumps.any(func(l): return absf(l[0] - d) < 2.4 and absf(l[1] - a) < 0.6):
			a = -a
		var b := Toon.add(n, Toon.cyl(0.26, 0.26, 0.09, 14), Color(0.80, 0.56, 0.30), Vector3(0, 0.55, 0), Vector3(78, 0, 0))
		b.visibility_range_end = 120.0
		for j in 4:
			Toon.add(n, Toon.sphere(0.035, 6, 4), Color(0.30, 0.17, 0.10), Vector3(0.12 * cos(j * 1.6), 0.55 + 0.12 * sin(j * 1.6), 0.05))
		n.global_transform = _at(d, a)
		snacks.append([d, a, n])
	# The top: two posts, some bunting, and Ragna.
	for sx in [-1.0, 1.0]:
		var foot := Vector3(1.9 * sx, 0, 0.8)
		foot.y = works._ground(to_global(foot)) - global_position.y
		Toon.add(self, Toon.cyl(0.08, 0.11, 3.4, 7), WOOD, foot + Vector3(0, 1.7, 0))
	Toon.add(self, Toon.box(Vector3(3.9, 0.5, 0.08)), DARK, Vector3(0, 2.9, 0.8))
	label("ONE AT A TIME", Vector3(0, 2.9, 0.86), 0.0065, PARCH, 0.0)
	var by := Vector3(-2.5, 0, 1.6)
	by.y = works._ground(to_global(by)) - global_position.y
	who("halla", "lookout", by, 0.5)
	spot(Vector3(0, 0.6, 1.7), 2.6, "E  Get on the tray", ask)


func _nobody() -> Array:
	## How far up the side you'd be at each metre, with your hands in your lap.
	var out: Array = [0.0]
	var d := 1.2
	var q := [0.0, 0.0, 4.0]
	while d < long - 0.6:
		q = _next(d, q[0], q[1], q[2], 0.0, 1.0 / 60.0)
		d += q[2] / 60.0
		while out.size() < int(d) + 1:
			out.append(q[0])
	return out


func _next(d: float, a: float, av: float, fast: float, push: float, delta: float) -> Array:
	## Down's quick; the bends throw you up the side; you can lean on it.
	var here := _at(d, 0.0)
	var ahead := _at(minf(d + 2.0, long), 0.0)
	fast = clampf(fast + (here.basis.z.y * 11.0 - 0.020 * fast * fast - 0.35) * delta, 3.0, 24.0)
	var bend := here.basis.z.signed_angle_to(ahead.basis.z, Vector3.UP) / 2.0
	av += (-9.0 * sin(a) + bend * fast * fast * 0.85 * cos(a) + push * 8.5 - av * 1.9) * delta
	a += av * delta
	if absf(a) > RIM - 0.08:
		a = clampf(a, -RIM + 0.08, RIM - 0.08)
		av *= -0.3
		fast *= 1.0 - 0.8 * delta
	return [a, av, fast]


func _at(d: float, a: float) -> Transform3D:
	## Along it, and that far up the side.
	var here := curve.sample_baked(clampf(d, 0.0, long))
	var way := (curve.sample_baked(minf(d + 0.6, long)) - curve.sample_baked(maxf(d - 0.6, 0.0))).normalized()
	var side := way.cross(Vector3.UP).normalized()
	var up := side.cross(way).normalized()
	var mid := here + up * R
	var out := (-up * cos(a) + side * sin(a))
	return Transform3D(Basis((side * cos(a) + up * sin(a)), -out, -way), mid + out * R)


func _dig() -> void:
	var ice := SurfaceTool.new()
	ice.begin(Mesh.PRIMITIVE_TRIANGLES)
	var snow := SurfaceTool.new()
	snow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(long / 1.0)
	var m := 10
	var rows: Array = []
	for i in n + 1:
		var row: Array = []
		for k in m + 1:
			var a := lerpf(-RIM, RIM, float(k) / m)
			var f := _at(long * i / n, a)
			row.append([f.origin, f.basis.y])
		rows.append(row)
	for i in n:
		for k in m:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var c: Array = rows[i + q[0]][k + q[1]]
				ice.set_normal(c[1])
				ice.set_uv(Vector2(float(k + q[1]) / m, (i + q[0]) * 0.25))
				ice.add_vertex(c[0])
			for q in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				var c: Array = rows[i + q[0]][k + q[1]]
				snow.set_normal(-c[1])
				snow.add_vertex(c[0] - c[1] * (0.22 + 0.05 * sin(i * 1.3 + k)))
	var lay := func(st: SurfaceTool, mat: Material) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.top_level = true
		mi.visibility_range_end = 360.0
		add_child(mi)
		mi.global_transform = Transform3D.IDENTITY
		return mi
	var slick: MeshInstance3D = lay.call(ice, Toon.mat_double(Color(0.66, 0.86, 0.96)))
	lay.call(snow, Toon.mat_double(Color(0.90, 0.94, 0.99)))
	# Lines across it, where it's been raked, so you can see how fast they're going by.
	var rake := SurfaceTool.new()
	rake.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at_ := 3.0
	while at_ < long - 1.0:
		for k in m:
			var a0 := lerpf(-RIM, RIM, float(k) / m)
			var a1 := lerpf(-RIM, RIM, float(k + 1) / m)
			var c := [_at(at_ + 0.5 * absf(a0), a0), _at(at_ + 0.5 * absf(a1), a1), _at(at_ + 0.5 * absf(a1) + 0.30, a1), _at(at_ + 0.5 * absf(a0) + 0.30, a0)]
			for i in [0, 1, 2, 0, 2, 3]:
				rake.set_normal(c[i].basis.y)
				rake.add_vertex(c[i].origin + c[i].basis.y * 0.015)
		at_ += 3.0
	lay.call(rake, Toon.mat_double(Color(0.42, 0.70, 0.90))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for sgn in [-1.0, 1.0]:
		# A bank of snow along each lip.
		var run: Array = []
		for i in n + 1:
			run.append(_at(long * i / n, RIM * sgn).origin)
		var im := ImmediateMesh.new()
		main.rope._tube(im, run, 0.17)
		var mi := MeshInstance3D.new()
		mi.mesh = im
		mi.material_override = Toon.mat_snow(Color(0.94, 0.97, 1.0))
		mi.top_level = true
		mi.visibility_range_end = 360.0
		add_child(mi)
		mi.global_transform = Transform3D.IDENTITY
	var st := StaticBody3D.new()
	st.collision_mask = 0
	st.top_level = true
	add_child(st)
	st.global_transform = Transform3D.IDENTITY
	var cs := CollisionShape3D.new()
	var shape: ConcavePolygonShape3D = slick.mesh.create_trimesh_shape()
	shape.backface_collision = true
	cs.shape = shape
	st.add_child(cs)
	# And whatever's holding it up.
	var legs := SurfaceTool.new()
	legs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	var d := 3.0
	while d < long:
		var f := _at(d, 0.0)
		var y: float = Land.ground(site_.isl, f.origin)
		if f.origin.y - y > 0.9:
			any = true
			for sgn in [-1.0, 1.0]:
				var top: Vector3 = f.origin + f.basis.x * 0.8 * sgn + Vector3.UP * 0.15
				var h: float = top.y - y + 0.6
				legs.append_from(Toon.cyl(0.10, 0.13, h, 7), 0, Transform3D(Basis(), top - Vector3.UP * h * 0.5))
			legs.append_from(Toon.box(Vector3(2.1, 0.14, 0.16)), 0, Transform3D(Basis(f.basis.x, Vector3.UP, f.basis.x.cross(Vector3.UP)), f.origin - Vector3.UP * 0.12))
		d += 5.0
	if any:
		lay.call(legs, Toon.mat_surface(DARK, 4))


func _park() -> void:
	tray.global_transform = _at(1.2, 0.0)


func ask() -> void:
	var b := float(works.marks.get(id, 0.0))
	main.open_dialog("Ragna", ["\"Sit. Hold the edges. A and D to lean. If there's a lump, don't be where it is.\"", "\"Biscuits count: a quarter of a second off for every one you get in your mouth.%s\"" % ("" if b <= 0.0 else " Your best's %.1f." % (100.0 - b))], ["Off we go", "It's quite high"], func(c: int):
		if c == 0:
			begin.call_deferred())


func begin() -> void:
	works.begin(self, "sat")
	phase = "push"
	s = 1.2
	v = 0.0
	turn = 0.0
	turn_v = 0.0
	t = 0.0
	eaten = 0
	bumped = 0.0
	spin = 0.0
	for q in snacks:
		q[2].visible = true
	for q in lumps:
		q[2].visible = true


func play(delta: float) -> void:
	t += delta
	var p: CharacterBody3D = main.player
	match phase:
		"push":
			_sit(p)
			_watch(delta, p)
			if t > 1.1:
				phase = "go"
				t = 0.0
				v = 4.0
				main.play_sfx("horn")
		"go":
			_slide(delta, p)
		"off":
			p.velocity.y -= 20.0 * delta
			p.global_position += p.velocity * delta
			tray.global_position += p.velocity * delta * 0.94
			tray.rotate_object_local(Vector3.RIGHT, delta * 5.0)
			p.tumble += delta * 3.0
			works.view(p.global_position - (p.velocity * Vector3(1, 0, 1)).normalized() * 6.5 + Vector3.UP * 2.6, p.global_position, delta, 62.0, 5.0)
			if p.global_position.y < main.wave_height(p.global_position.x, p.global_position.z) - 0.3 or t > 4.0:
				_end(p)
		"done":
			if t > after:
				_again()


func _sit(p: CharacterBody3D) -> void:
	var f := _at(s, turn)
	tray.global_transform = f.rotated_local(Vector3.UP, spin)
	p.global_position = f.origin + f.basis.y * 0.06 - Vector3.UP * 0.10
	p.facing = (-f.basis.z * Vector3(1, 0, 1)).normalized()
	p.tumble = asin(clampf(-f.basis.z.y, -1.0, 1.0)) * 0.7
	p.visual.rotation.z = -turn * 0.6


func _watch(delta: float, p: CharacterBody3D) -> void:
	var f := _at(s, 0.0)
	works.view(p.global_position + f.basis.z * 4.4 + Vector3.UP * 1.9, _at(minf(s + 7.0, long), 0.0).origin + Vector3.UP * 0.8, delta, 72.0, 8.0)


func _slide(delta: float, p: CharacterBody3D) -> void:
	var here := _at(s, 0.0)
	var q_ := _next(s, turn, turn_v, v, Input.get_axis("move_left", "move_right"), delta)
	turn = q_[0]
	turn_v = q_[1]
	v = q_[2]
	bumped = maxf(bumped - delta, 0.0)
	spin = move_toward(spin, 0.0, delta * 7.0)
	s += v * delta
	for q in lumps:
		if q[2].visible and absf(q[0] - s) < maxf(v * delta, 0.45) and absf(q[1] - turn) < 0.42:
			q[2].visible = false
			v *= 0.58
			bumped = 0.4
			spin = TAU
			main.play_sfx("hit")
			main.shake_camera(0.4)
			main.spawn_burst(q[2].global_position + Vector3.UP * 0.3, Color(0.95, 0.98, 1.0), 40, 0.28)
			main.hitmarks.shout(["DOOF", "LUMP", "SORRY, CARL"][randi() % 3], q[2].global_position + Vector3.UP * 1.4)
	for q in snacks:
		if q[2].visible and absf(q[0] - s) < maxf(v * delta, 0.45) and absf(q[1] - turn) < 0.40:
			q[2].visible = false
			eaten += 1
			main.play_sfx("pop")
			main.spawn_burst(p.global_position + Vector3.UP * 0.9, Color(0.85, 0.62, 0.34), 8, 0.08)
	if fmod(t, 0.55) < delta:
		main.play_sfx("gust" if v > 13.0 else "swing")
	_sit(p)
	_watch(delta, p)
	if s >= long - 0.6:
		phase = "off"
		set_meta("secs", t)
		t = 0.0
		p.velocity = -here.basis.z * v + Vector3.UP * 5.0
		main.play_sfx("whip")
		main.hitmarks.shout("WHEEEE", p.global_position + Vector3.UP * 1.6)


func _end(p: CharacterBody3D) -> void:
	phase = "done"
	t = 0.0
	p.posed = ""
	p.tumble = 0.0
	p.velocity = Vector3.ZERO
	p.global_position.y = main.wave_height(p.global_position.x, p.global_position.z) - 1.15
	main.play_sfx("splash")
	main.spawn_burst(p.global_position + Vector3.UP, Color(0.9, 0.97, 1.0), 50, 0.4)
	var secs := maxf(float(get_meta("secs")) - eaten * BISCUIT, 0.1)
	var m := 0
	for k in 3:
		if secs <= MARKS[k]:
			m = k + 1
	var was := int(works.best.get(id, 0))
	works.record(id, 100.0 - secs)
	after = 3.4 if m > was else 2.2
	works.medal(self, m, AFTER[m], "%.1f seconds, with %d biscuit%s" % [secs, eaten, "" if eaten == 1 else "s"], PAYS)
	_park()


func _again() -> void:
	phase = "ask"
	main.open_dialog("", ["(There's a rope, with a bucket on it, for going back up.)"], ["Again", "That'll do"], func(c: int):
		main.hud.flash(Color(0, 0, 0, 1), 0.4)
		if c == 0 and works.game == self:
			begin()
		else:
			works.finish(to_global(Vector3(0, 0.5, 2.2)), rotation.y))


func stop() -> void:
	phase = ""
	_park()


func paint(ci: Control) -> void:
	if phase == "go":
		Kit.text(ci, Vector2(0, 92), "%.1f" % t, 40, PARCH, HORIZONTAL_ALIGNMENT_CENTER, ci.size.x)
		if t < 3.0:
			says(ci, "A/D  Lean")


func line() -> String:
	return "Biscuits  %d of %d" % [eaten, snacks.size()]
