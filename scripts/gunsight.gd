extends Node3D
## The swivel gun's aim: works out where a shot will land and marks it on the
## sea with a ring of dashes and a few dots along the arc. Grey while the gun
## reloads, gold when ready, red when something is under it.

const BarrelScript = preload("res://scripts/barrel.gd")
const SCENERY := ["tuft", "dummy", "bramble", "brazier", "crystal", "frostseal", "crackrock", "wisp"]
const SPEED := 36.0
const FALL := 11.0      # the cannonball's own gravity
const UP_NEAR := 1.5
const UP_FAR := 7.0
const SIGHT := 70.0
const DASHES := 20
const DOTS := 11
const GREY := Color(0.72, 0.74, 0.76)
const GOLD := Color(1.0, 0.80, 0.25)
const RED := Color(1.0, 0.22, 0.14)

var main: Node
var near: Array = []
var scan_t := 0.0
var show_t := 0.0
var alpha := 0.0
var turn := 0.0
var tint := GOLD
var shot := {}
var ring: MultiMesh
var arc: MultiMesh
var mat: StandardMaterial3D


func _ready() -> void:
	mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	mat.render_priority = 3
	var dash := PlaneMesh.new()
	dash.size = Vector2(1, 1)
	ring = _batch(dash, DASHES * 2)
	var dot := SphereMesh.new()
	dot.radius = 0.5
	dot.height = 1.0
	dot.radial_segments = 8
	dot.rings = 4
	arc = _batch(dot, DOTS)
	visible = false


func _batch(mesh: Mesh, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-900, -20, -900), Vector3(1800, 80, 1800))
	mi.top_level = true
	add_child(mi)
	return mm


func out_of_arc() -> bool:
	return absf(wrapf(main.cam_rig.yaw - main.boat.heading, -PI, PI)) > main.boat.GUN_ARC + 0.2


func solve() -> Dictionary:
	## Where the gun points now: {dir, up, muzzle, land, time, hit}. `hit` is what the shot will strike, or null.
	var b: Node3D = main.boat
	var rel := wrapf(main.cam_rig.yaw - b.heading, -PI, PI)
	var yaw: float = b.heading + clampf(rel, -b.GUN_ARC, b.GUN_ARC)
	# Looking further out lobs the ball further.
	var up: float = clampf(3.5 + (main.cam_rig.pitch + 0.35) * 11.3, UP_NEAR, UP_FAR)
	var muzzle: Vector3 = b.cannon.global_position + Vector3.UP * 0.35
	var drift := Vector3(b.velocity.x, 0, b.velocity.z)
	var rise: float = b.velocity.y
	var best_off := deg_to_rad(6.0)
	var pull := 0.0
	var best_up := up
	for n in near:
		if not is_instance_valid(n.node) or not n.node.is_inside_tree():
			continue
		var to: Vector3 = n.node.global_position - muzzle
		var t := 0.0
		var q := Vector3.ZERO
		for i in 3:
			t = Vector2(to.x, to.z).length() / SPEED if i == 0 else q.length() / SPEED
			q = to + (n.vel - drift) * t
			q.y = 0.0
		var off := wrapf(atan2(-q.x, -q.z) - yaw, -PI, PI)
		if absf(off) >= best_off:
			continue
		var want: float = (to.y + 1.0 + 0.5 * FALL * t * t) / maxf(t, 0.05) - rise
		var need_up := clampf(up, want - 0.6 / maxf(t, 0.05), want + 1.6 / maxf(t, 0.05))
		if absf(need_up - up) > 2.0 or need_up > UP_FAR + 0.5:
			continue
		best_off = absf(off)
		pull = off
		best_up = need_up
	yaw += pull * 0.5
	up = lerpf(up, best_up, 0.5)
	var dir := Vector3(-sin(yaw), 0, -cos(yaw))
	var out := {"dir": dir, "up": up, "muzzle": muzzle + dir * 0.9, "hit": null}
	_trace(out, dir * SPEED + drift, up + rise)
	return out


func _trace(out: Dictionary, flat: Vector3, up: float) -> void:
	var from: Vector3 = out.muzzle
	var t := 1.0
	var sea := 0.0
	for i in 3:
		t = (up + sqrt(maxf(up * up + 2.0 * FALL * (from.y - sea), 0.0))) / FALL
		var p := from + flat * t
		sea = _sea_at(p, t)
	var land := from + flat * t
	land.y = main.wave_height(land.x, land.z)
	# An island in the way stops the ball sooner.
	var space := get_world_3d().direct_space_state
	var a := from
	for i in 5:
		var u := t * (i + 1) / 5.0
		var c := from + flat * u + Vector3.UP * (up * u - 0.5 * FALL * u * u)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(a, c, 1))
		if not hit.is_empty():
			land = hit.position
			t = Vector2(land.x - from.x, land.z - from.z).length() / maxf(flat.length(), 1.0)
			break
		a = c
	out["land"] = land
	out["time"] = t
	out["flat"] = flat
	out["rise"] = up
	var first := t + 0.05
	for n in near:
		if not is_instance_valid(n.node) or not n.node.is_inside_tree():
			continue
		var r: Vector3 = n.node.global_position - from
		var v: Vector3 = flat - n.vel
		var speed2 := v.x * v.x + v.z * v.z
		var mid := (r.x * v.x + r.z * v.z) / maxf(speed2, 1.0)
		var miss := Vector2(r.x - v.x * mid, r.z - v.z * mid).length()
		var reach: float = 1.6 + n.node.size * 0.6
		if miss >= reach:
			continue
		var half := sqrt((reach * reach - miss * miss) / maxf(speed2, 1.0)) * 0.9
		for u in [mid - half, mid, mid + half]:
			if u < 0.0 or u > first:
				continue
			var dy: float = r.y - (up * u - 0.5 * FALL * u * u)
			if dy > -3.5 and dy < 1.0:
				out["hit"] = n.node
				first = u
				break


func _sea_at(p: Vector3, ahead: float) -> float:
	## How high the sea will be there a moment from now.
	var now: float = main.time
	main.time = now + ahead
	var h: float = main.wave_height(p.x, p.z)
	main.time = now
	return h


func fired() -> void:
	show_t = 3.0


func _scan(step: float) -> void:
	var before := {}
	for n in near:
		if is_instance_valid(n.node):
			before[n.node.get_instance_id()] = n
	near.clear()
	var at: Vector3 = main.boat.global_position
	for e in get_tree().get_nodes_in_group("hittable"):
		var d: Vector3 = e.global_position - at
		var far := Vector2(d.x, d.z).length()
		if far > SIGHT or absf(d.y) > 16.0:
			continue
		# Foes ashore only matter close in, or every beach would light the ring.
		var ashore: bool = d.y > 1.6 and e.is_in_group("enemies")
		if ashore and far > 38.0:
			continue
		if SCENERY.has(e.get_script().resource_path.get_file().get_basename()):
			continue
		if e is BarrelScript and not e.floating:
			continue
		var vel := Vector3.ZERO
		var old = before.get(e.get_instance_id())
		if old != null and step > 0.0:
			vel = (e.global_position - old.pos) / step
			vel.y = 0.0
			vel = old.vel.lerp(vel.limit_length(25.0), 0.5)
		near.append({"node": e, "pos": e.global_position, "vel": vel})


func _process(delta: float) -> void:
	show_t = maxf(show_t - delta, 0.0)
	var on: bool = main.player.in_boat and main.state == "play" and main.player.health > 0 \
		and not main.hud.map_open and main.cam_rig.zoom < 0.2
	if on:
		scan_t += delta
		if scan_t >= 0.15:
			_scan(scan_t)
			scan_t = 0.0
	elif not near.is_empty():
		near.clear()
	var want: bool = on and (show_t > 0.0 or (not near.is_empty() and not main.boat.anchored)) and not out_of_arc()
	alpha = move_toward(alpha, 1.0 if want else 0.0, delta * 3.5)
	visible = alpha > 0.01
	if not main.player.in_boat:
		alpha = 0.0
		visible = false
		return
	var tilt := 0.0
	if on:
		shot = solve()
		tilt = atan2(shot.up, SPEED) * 1.4
	main.boat.cannon.rotation.x = lerpf(main.boat.cannon.rotation.x, tilt, clampf(8.0 * delta, 0.0, 1.0))
	if visible and not shot.is_empty():
		_draw_marks(delta)


func _draw_marks(delta: float) -> void:
	var ready: bool = main.cannon_cooldown <= 0.0
	var on_target: bool = shot.hit != null
	var want := GREY if not ready else (RED if on_target else GOLD)
	tint = tint.lerp(want, clampf(14.0 * delta, 0.0, 1.0))
	turn += delta * (1.4 if on_target else 0.35)
	var land: Vector3 = shot.land
	var dry: bool = land.y > main.wave_height(land.x, land.z) + 0.3
	var eye: Vector3 = main.cam_rig.cam.global_position
	var fat := clampf(eye.distance_to(land) / 42.0, 0.75, 1.5)
	var radius := 1.6 if not on_target else 1.6 + 0.12 * sin(Time.get_ticks_msec() * 0.012)
	var ink := Color(0.05, 0.05, 0.08, 0.55 * alpha)
	var col := Color(tint.r, tint.g, tint.b, 0.95 * alpha)
	for i in DASHES:
		var a := turn + TAU * i / DASHES
		var out_dir := Vector3(sin(a), 0, cos(a))
		var p := land + out_dir * radius
		p.y = land.y + 0.12 if dry else main.wave_height(p.x, p.z) + 0.12
		var along := Vector3(out_dir.z, 0, -out_dir.x)
		var l := TAU * radius / DASHES * 0.62
		var w := 0.17 * fat
		ring.set_instance_transform(i, Transform3D(Basis(out_dir * (w + 0.12), Vector3.UP, along * (l + 0.12)), p))
		ring.set_instance_color(i, ink)
		ring.set_instance_transform(i + DASHES, Transform3D(Basis(out_dir * w, Vector3.UP, along * l), p + Vector3.UP * 0.03))
		ring.set_instance_color(i + DASHES, col)
	var from: Vector3 = shot.muzzle
	for i in DOTS:
		var f := (i + 1.6) / (DOTS + 1.6)
		var t: float = shot.time * f
		var p: Vector3 = from + shot.flat * t + Vector3.UP * (shot.rise * t - 0.5 * FALL * t * t)
		var s := clampf(eye.distance_to(p) * 0.0052, 0.09, 0.3)
		arc.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * s), p))
		arc.set_instance_color(i, Color(tint.r, tint.g, tint.b, alpha * 0.75 * smoothstep(0.0, 0.25, f)))
