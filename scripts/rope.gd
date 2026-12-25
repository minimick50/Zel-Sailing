extends Node3D
## The rope. X throws one end at whatever you're looking at; X again ties the other end to something
## else. A man and a post. A man and another man. A post and a post, for people to fall over, or for
## you to go along. A gun and a boat. If you've only thrown the one end then the other's in your hand,
## and you can swing on it. Fire goes along it, so mind what's at the far end.

const FX = preload("res://scripts/fx.gd")
const RopeShader = preload("res://shaders/rope.gdshader")
const THROW := 62.0
const SLIP := 2.4              # how near the end you've got to be to untie it
const SIDES := 5
const BITS := 16

var main: Node
var points: Array = []         # rings and such that never move: {"pos", "land"}
var lines: Array = []
var held: Line = null          # the one whose other end's in your hand
var flying := {}               # an end on its way: {"to", "tip", "from"}
var going: Line = null         # the one you're on, hand over hand
var along := 0.0
var slide := 0.0
var look := {}                 # what X would do it to
var out := 0.0                 # how much rope there is between you and the other end
var swinging := false
var look_t := 0.0
var lead: MeshInstance3D
var lead_mesh := ImmediateMesh.new()
var mark: Label3D
var clock := 0.0
var wait := 0.0
var told := {}


class Line extends Node3D:
	var a := {}
	var b := {}
	var length := 10.0
	var want := 10.0            # it's shortening to this
	var mesh := ImmediateMesh.new()
	var skin: MeshInstance3D
	var mat: ShaderMaterial
	var burn := -1.0
	var strain := 0.0
	var age := 0.0
	var tripped := {}
	var low: Array = []
	var low_t := 0.0
	var worn := 0.0


func _ready() -> void:
	lead = MeshInstance3D.new()
	lead.mesh = lead_mesh
	lead.material_override = _stuff()
	lead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lead.visible = false
	add_child(lead)
	mark = Label3D.new()
	mark.text = "O"
	mark.font = preload("res://fonts/PirataOne-Regular.ttf")
	mark.font_size = 90
	mark.outline_size = 26
	mark.pixel_size = 0.0052
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.modulate = Color(0.98, 0.84, 0.52)
	mark.outline_modulate = Color(0.20, 0.12, 0.06)
	mark.visible = false
	add_child(mark)


func _stuff() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = RopeShader
	return m


func add_point(at: Vector3, land: Vector3) -> void:
	points.append({"pos": at, "land": land})


func most() -> int:
	return 2 if main.lease.ours("Hookspire") else 1


func reach() -> float:
	return (32.0 if main.lease.ours("Hookspire") else 22.0) + (6.0 if main.has_silk else 0.0) + (6.0 if main.managers.has("highmark") else 0.0)


func busy() -> bool:
	return going != null or swinging


func carried() -> bool:
	## Hanging off something that's going somewhere.
	return going != null or main.falls.wire or main.works.carry


func in_hand() -> bool:
	return held != null or not flying.is_empty()


# ---------------------------------------------------------------- what's an end, and where is it

func at(e: Dictionary) -> Vector3:
	match str(e.get("kind", "")):
		"you": return main.player.global_position + Vector3.UP * (2.05 if swinging else 1.15)
		"boat": return main.boat.global_position - main.boat.forward() * 2.9 + Vector3.UP * 1.0
		"thing":
			if is_instance_valid(e.node):
				return point_of(e.node)
			return e.last
	return e.pos


static func point_of(n: Node3D) -> Vector3:
	if n.has_method("rope_point"):
		return n.rope_point()
	return n.global_position + Vector3.UP * 0.75 * float(n.get("size") if n.get("size") != null else 1.0)


func alive(e: Dictionary) -> bool:
	return e.kind != "thing" or (is_instance_valid(e.node) and e.node.is_inside_tree() and e.node.get("dead") != true)


func is_foe(e: Dictionary) -> bool:
	return e.kind == "thing" and is_instance_valid(e.node) and e.node is CharacterBody3D and not e.node.is_in_group("towables")


func is_fixed(e: Dictionary) -> bool:
	return e.kind == "spot" or (e.kind == "thing" and is_instance_valid(e.node) and e.node.is_in_group("cleats"))


func _same(e: Dictionary, f: Dictionary) -> bool:
	if e.kind != f.kind:
		return false
	return e.kind in ["boat", "you"] or (e.kind == "thing" and e.node == f.node) or (e.kind == "spot" and e.pos.distance_to(f.pos) < 0.8)


# ---------------------------------------------------------------- finding something

func seek() -> Dictionary:
	## Whatever's under your nose that would take a rope.
	var cam := get_viewport().get_camera_3d()
	var p: Node3D = main.player
	if cam == null:
		return {}
	var aboard: bool = p.in_boat
	var eye: Vector3 = p.global_position + Vector3.UP * 1.35
	var fwd := -cam.global_basis.z
	var far := reach()
	if held != null:
		far = minf(far, reach() + 0.5)
	var best := {}
	var score := 1e9
	var list: Array = []
	# Most of the world's a long way off. Ask that first.
	var most_ := (far + 4.0) * (far + 4.0)
	for q in points:
		if eye.distance_squared_to(q.pos) < most_:
			list.append([q.pos, {"kind": "spot", "pos": q.pos, "land": q.land}, 15.0])
	for n in get_tree().get_nodes_in_group("cleats"):
		if eye.distance_squared_to(n.global_position) < most_ * 1.6 and not (n.has_method("can_rope") and not n.can_rope()):
			list.append([point_of(n), {"kind": "thing", "node": n}, 17.0])
	for n in get_tree().get_nodes_in_group("towables"):
		if eye.distance_squared_to(n.global_position) < most_ * 1.6 and n.can_rope():
			list.append([point_of(n), {"kind": "thing", "node": n}, 19.0])
	if not aboard:
		for n in get_tree().get_nodes_in_group("enemies") + get_tree().get_nodes_in_group("loose"):
			if n is Node3D and eye.distance_squared_to(n.global_position) < most_ and n.get("dead") != true and not n.is_in_group("cleats"):
				list.append([point_of(n), {"kind": "thing", "node": n}, 11.0])
		if p.global_position.distance_to(main.boat.global_position) < far:
			list.append([main.boat.global_position + Vector3.UP * 1.2, {"kind": "boat"}, 13.0])
	for q in list:
		var to: Vector3 = q[0] - eye
		var d := to.length()
		if d > far or d < 1.6:
			continue
		var off := rad_to_deg(fwd.angle_to((q[0] as Vector3) - cam.global_position))
		if not p.aiming:
			# You can't look straight up without a gun in your hand, so near enough underneath will do.
			var level := Vector2(to.x, to.z)
			var ahead := Vector2(fwd.x, fwd.z).normalized()
			off = minf(off, rad_to_deg(absf(ahead.angle_to(level))) + 0.10 * absf(rad_to_deg(atan2(to.y, level.length())))) if level.length() > 0.8 else minf(off, 6.0)
		if off > q[2] * (1.0 + 2.2 / d):
			continue
		if held != null and _same(held.a, q[1]):
			continue
		if q[1].kind != "boat" and not _clear(eye, q[0], q[1].get("node")):
			continue
		var s := off + d * 0.12 - (3.0 if q[1].has("land") else 0.0)
		if s < score:
			score = s
			best = q[1]
	if not best.is_empty() and score < 12.0:
		return best
	# Failing that, a wall, a tree, a rock: anything that's stood up on its own.
	var from: Vector3 = cam.global_position + fwd * maxf((eye - cam.global_position).dot(fwd), 0.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + fwd * (far + 2.0), 1))
	if not hit.is_empty() and hit.normal.y < 0.62 and eye.distance_to(hit.position) < far and eye.distance_to(hit.position) > 1.4 and hit.position.y > 0.2:
		var spot := {"kind": "spot", "pos": hit.position + hit.normal * 0.06, "face": hit.normal}
		if held == null or not _same(held.a, spot):
			return spot
	return best


func _clear(from: Vector3, to: Vector3, node: Variant) -> bool:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	return hit.is_empty() or hit.position.distance_to(to) < 1.7 or (node != null and hit.collider != null and (hit.collider == node or (node as Node).is_ancestor_of(hit.collider)))


func can_use() -> bool:
	var p: Node3D = main.player
	return main.state == "play" and not main.falls.wire and not main.works.carry and p.controls_enabled and not p.swimming and not p.diving and p.cart == null and not p.riding and p.health > 0 and flying.is_empty() and wait <= 0.0 and going == null and main.indoors.inside == ""


func press() -> void:
	## X.
	if not can_use():
		return
	look = seek()
	if held != null and not swinging:
		if look.is_empty():
			coil()
			return
		if at(held.a).distance_to(_where(look)) > reach() + 1.0:
			main.hud.show_message("It won't reach. There's %d metres of it." % int(reach()), 1.8)
			return
	elif look.is_empty():
		main.hud.show_message("Nothing to throw it at.", 1.4)
		return
	flying = {"to": look, "tip": at({"kind": "boat"} if main.player.in_boat else {"kind": "you"}), "swap": swinging}
	main.play_sfx("whirr")


func _where(e: Dictionary) -> Vector3:
	return at(e)


# ---------------------------------------------------------------- tying, untying

func _landed(e: Dictionary) -> void:
	main.play_sfx("clang" if is_fixed(e) else "hit")
	main.spawn_burst(at(e), Color(0.90, 0.78, 0.52), 7, 0.07)
	if held != null and not flying.get("swap", false):
		held.b = _keep(e)
		_tied(held)
		held = null
		swinging = false
		return
	if held != null:
		_drop(held)
	while lines.size() >= most():
		_drop(lines[0])
	var l := Line.new()
	l.a = _keep(e)
	l.b = {"kind": "boat"} if main.player.in_boat else {"kind": "you"}
	l.skin = MeshInstance3D.new()
	l.skin.mesh = l.mesh
	l.mat = _stuff()
	l.skin.material_override = l.mat
	l.skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.add_child(l.skin)
	add_child(l)
	lines.append(l)
	var d := at(l.a).distance_to(at(l.b))
	l.length = maxf(d, 2.0)
	l.want = l.length
	out = l.length
	if main.player.in_boat:
		l.length = reach()
		l.want = l.length
		_tied(l)
	else:
		held = l
		_teach("held", "One end's on. X again ties your end to something else. Or jump off something, and swing.")


func _keep(e: Dictionary) -> Dictionary:
	var k := e.duplicate()
	if k.kind == "thing":
		k["last"] = point_of(k.node)
		if k.node.has_method("roped"):
			k.node.roped(self)
	return k


func _tied(l: Line) -> void:
	main.play_sfx("tick")
	var d := at(l.a).distance_to(at(l.b))
	l.length = maxf(d + 0.2, 1.2)
	l.want = l.length
	l.low = []
	var foes := int(is_foe(l.a)) + int(is_foe(l.b))
	if l.a.kind == "boat" or l.b.kind == "boat":
		l.length = maxf(reach() - 2.0, d)
		l.want = l.length
		_teach("boat", "That's tied to your boat now. Sail away from it, and don't look back.")
	elif foes == 2:
		l.want = 1.3
		main.renown.count("tied")
		main.hitmarks.shout(["TIED TOGETHER", "NOW YOU'RE FRIENDS", "THREE-LEGGED RACE"][randi() % 3], at(l.a) + Vector3.UP * 1.6)
	elif foes == 1:
		l.want = minf(l.length, 2.8)
		main.renown.count("tied")
	elif is_fixed(l.a) and is_fixed(l.b):
		_teach("line", "Tied at both ends. Anybody running into that is going over. Or stand by it, and press E to go along it.")
	_catch_fire(l)


func _teach(id: String, what: String) -> void:
	if not told.has(id) and main.might.told("rope_" + id):
		told[id] = true
		main.hud.toast(what, "quest", 7.0)


func _drop(l: Line) -> void:
	lines.erase(l)
	if held == l:
		held = null
		swinging = false
	if going == l:
		_let_go()
	for e in [l.a, l.b]:
		if e.get("kind", "") == "thing" and is_instance_valid(e.node) and e.node.has_method("unroped"):
			e.node.unroped()
	l.queue_free()


func coil() -> void:
	## Back over your shoulder with it.
	if held != null:
		_drop(held)
		main.play_sfx("tick")


func cancel() -> void:
	## Going indoors, or under, or home on a plank.
	flying = {}
	for l in lines.duplicate():
		_drop(l)
	swinging = false
	going = null


func untie_near() -> Line:
	## A knot of yours, within reach.
	var p: Vector3 = main.player.global_position + Vector3.UP
	for l in lines:
		if l != held and (at(l.a).distance_to(p) < SLIP or at(l.b).distance_to(p) < SLIP):
			return l
	return null


# ---------------------------------------------------------------- all the time

func _physics_process(delta: float) -> void:
	if main.player == null or main.state == "title":
		return
	clock += delta
	wait = maxf(wait - delta, 0.0)
	var p: CharacterBody3D = main.player
	if not flying.is_empty():
		var to := at(flying.to) if alive(flying.to) else Vector3.INF
		if to == Vector3.INF or p.swimming:
			flying = {}
		else:
			flying.tip = (flying.tip as Vector3).move_toward(to, THROW * delta)
			if flying.tip.distance_to(to) < 0.05:
				var e: Dictionary = flying.to
				_landed(e)
				flying = {}
	for l in lines.duplicate():
		if is_instance_valid(l):
			_pull(l, delta)
	if held != null:
		_hold(p, delta)
	if going != null:
		_go_along(p, delta)


func _process(delta: float) -> void:
	if main.player == null or main.state == "title":
		return
	for l in lines:
		_draw(l, delta)
	lead.visible = not flying.is_empty()
	if lead.visible:
		_tube(lead_mesh, _hang(at({"kind": "boat"} if main.player.in_boat else {"kind": "you"}), flying.tip, 0.5, []), 0.035)
	# Only say so when it's likely to be what you want.
	var show_it := false
	look_t -= delta
	if not can_use():
		look = {}
		look_t = 0.0
	elif look_t <= 0.0:
		look_t = 0.05 if held != null or main.player.aiming else 0.12
		look = seek()
	if not look.is_empty() and alive(look):
		show_it = held != null or main.player.aiming or look.has("land") or (look.kind == "thing" and is_instance_valid(look.node) and (look.node.is_in_group("cleats") or look.node.is_in_group("towables")))
	mark.visible = show_it and main.state == "play"
	if mark.visible:
		mark.global_position = at(look)
		mark.scale = Vector3.ONE * (1.0 + 0.10 * sin(clock * 7.0)) * clampf(main.cam_rig.global_position.distance_to(mark.global_position) / 9.0, 0.7, 2.4)


func prompt() -> String:
	if going != null:
		return "W / S  Along the rope      Space  Let go"
	if swinging:
		return "E  Climb      Shift  Let some out      Space  Let go"
	if held != null:
		return ("E  Climb it      " if _up() else "") + ("X  Tie it to that" if not look.is_empty() else "X  Coil it up")
	if main.player.in_boat:
		for l in lines:
			if l.b.kind == "boat" or l.a.kind == "boat":
				return "X  Cast off the rope"
		return "X  Throw a rope" if not look.is_empty() and mark.visible else ""
	if near_line() != null:
		return "E  Take hold of the rope"
	if untie_near() != null:
		return "E  Untie the rope"
	# Nobody's mentioned rope till Brine has.
	return "X  Throw a rope" if mark.visible and (main.brine_heard >= 0 or main.lease.count() > 0) else ""


func interact() -> bool:
	## E, when there's nothing better to do with it.
	if held != null or going != null:
		return swinging or going != null or _up()
	var l := near_line()
	if l != null:
		_take_hold(l)
		return true
	l = untie_near()
	if l != null:
		_drop(l)
		main.play_sfx("tick")
		return true
	return false


func _up() -> bool:
	## Whatever it's tied to is over your head, and isn't going anywhere.
	return held != null and is_fixed(held.a) and at(held.a).y > main.player.global_position.y + 1.9 and not main.player.in_boat


func cast_off() -> bool:
	for l in lines.duplicate():
		if l.b.kind == "boat" or l.a.kind == "boat":
			_drop(l)
			main.play_sfx("splash")
			return true
	return false


# ---------------------------------------------------------------- pulling

func _pull(l: Line, delta: float) -> void:
	l.age += delta
	if not alive(l.a) or not alive(l.b):
		_drop(l)
		return
	for e in [l.a, l.b]:
		if e.kind == "thing":
			e.last = point_of(e.node)
	var pa := at(l.a)
	var pb := at(l.b)
	var d := pa.distance_to(pb)
	if l.burn >= 0.0:
		_burning(l, delta, d)
		return
	if fmod(l.age, 0.4) < delta:
		_catch_fire(l)
	if l != held and main.player.global_position.distance_to(pa.lerp(pb, 0.5)) > 130.0:
		_drop(l)
		return
	if l.want < l.length:
		l.length = maxf(l.want, minf(l.length, d + 0.2) - 9.0 * delta)
	var over := d - l.length
	l.strain = move_toward(l.strain, 0.0, delta * 0.6)
	if over > 0.0 and d > 0.05 and l != held:
		var dir := (pb - pa) / d
		_tug(l, l.a, l.b, dir, over, delta)
		_tug(l, l.b, l.a, -dir, over, delta)
		if l.worn > (9.0 if is_foe(l.a) or is_foe(l.b) else 1e9):
			main.hitmarks.shout("SNAP", pa.lerp(pb, 0.5) + Vector3.UP)
			main.play_sfx("tick")
			_drop(l)
			return
	if l != held:
		_trip_over(l, pa, pb, delta)


func _tug(l: Line, e: Dictionary, other: Dictionary, way: Vector3, over: float, delta: float) -> void:
	## Bring this end that way, as far as it'll come.
	if e.kind in ["spot", "you"]:
		return
	var share := 1.0 if is_fixed(other) or other.kind == "boat" else 0.5
	if e.kind == "boat":
		if is_fixed(other):
			_heave(l, other, -way, over, delta)
			if not is_instance_valid(l) or not l in lines:
				return
			main.boat.global_position += way * Vector3(1, 0, 1) * minf(over, 14.0 * delta)
			main.boat.speed = move_toward(main.boat.speed, 1.0, 26.0 * delta)
		return
	var n: Node3D = e.node
	if n.is_in_group("cleats"):
		return
	if n.has_method("towed"):
		n.towed(way, over, delta)
		return
	if n.has_method("snag"):
		if over > 0.12:
			n.snag(way)
			_drop(l)
		return
	var sharp := over > 0.35 or l.want < l.length - 0.2
	if n is CharacterBody3D:
		var big: float = maxf(float(n.get("size") if n.get("size") != null else 1.0), 0.6)
		var heavy := 0.10 if n.has_node("Guard") and big > 1.4 else 1.0 / big
		var step: Vector3 = way * minf(over * share, 16.0 * delta * heavy)
		step.y = clampf(step.y, 0.0, 0.12)
		shift(n, step)
		var v: Vector3 = n.velocity
		var away := -v.dot(way)
		if away > 0.0:
			n.velocity = v + way * away
		l.worn += delta * (1.0 + (big - 1.0) * 1.5)
		if sharp or other.kind == "boat":
			_trip(l, n)
		if other.kind == "boat" and n.global_position.y < 0.3 and n.has_method("_die") and big < 1.6:
			main.hitmarks.shout("OVER YOU GO", n.global_position + Vector3.UP * 2.0)
			main.renown.count("overboard")
			n._die(false)
	else:
		_drag(n, way * minf(over * share, 9.0 * delta))


static func shift(n: CharacterBody3D, step: Vector3) -> KinematicCollision3D:
	## That way, and round whatever's in it. Says what stopped it, if something did.
	var hit := n.move_and_collide(step)
	if hit == null:
		return null
	var norm := hit.get_normal()
	if norm.y > 0.4:
		n.move_and_collide(hit.get_remainder().slide(norm) + Vector3.UP * 0.02)
		return null
	n.move_and_collide(hit.get_remainder().slide(norm))
	return hit


func _drag(n: Node3D, step: Vector3) -> void:
	## Along the ground, with a bump at every bump.
	var to := n.global_position + step * Vector3(1, 0, 1)
	var q := PhysicsRayQueryParameters3D.create(to + Vector3.UP * 1.6, to + Vector3.DOWN * 3.0, 1)
	if n is CollisionObject3D:
		q.exclude = [n.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	to.y = hit.position.y if not hit.is_empty() else maxf(to.y - 0.2, -0.6)
	n.global_position = to
	n.rotation.y += step.length() * 0.4


func _heave(l: Line, e: Dictionary, way: Vector3, over: float, delta: float) -> void:
	## Boat on one end, something that's staying put on the other. One of them's wrong.
	if e.kind != "thing" or not e.node.has_method("hauled"):
		return
	var pull: float = clampf(main.boat.speed / 6.0, 0.2, 1.4) if over > 0.0 else 0.0
	l.strain = minf(l.strain + delta * (pull / float(e.node.get("holds") if e.node.get("holds") != null else 1.6) + 0.6), 1.0)
	if fmod(clock, 0.24) < delta:
		main.play_sfx("tick")
	main.shake_camera(0.05 + 0.12 * l.strain)
	if l.strain >= 1.0:
		var n: Node3D = e.node
		main.play_sfx("boom")
		main.shake_camera(0.6)
		main.renown.count("hauled")
		_drop(l)
		n.hauled(-way)


func _trip(l: Line, n: Node3D) -> void:
	var id := n.get_instance_id()
	if clock - float(l.tripped.get(id, -9.0)) < 2.6:
		return
	l.tripped[id] = clock
	if n.has_method("tripped"):
		n.tripped()
	elif "hurt_timer" in n:
		n.hurt_timer = 1.2
	else:
		return
	main.renown.count("trips")
	main.play_sfx("hit")
	main.spawn_burst(n.global_position + Vector3.UP * 0.4, Color(0.90, 0.84, 0.66), 10, 0.1)
	main.hitmarks.shout(["WHOOPS", "MIND THE ROPE", "DOWN HE GOES", "OOF"][randi() % 4], n.global_position + Vector3.UP * 2.3)


func _trip_over(l: Line, pa: Vector3, pb: Vector3, _delta: float) -> void:
	## Anybody who's in a hurry, and hasn't looked down.
	for n in get_tree().get_nodes_in_group("enemies"):
		if not n is CharacterBody3D or n.get("dead") == true or (l.a.get("node") == n) or (l.b.get("node") == n):
			continue
		var v: Vector3 = n.velocity
		if Vector2(v.x, v.z).length() < 1.6 or n.global_position.distance_squared_to(pa) > 900.0:
			continue
		var q := Geometry3D.get_closest_point_to_segment(n.global_position + Vector3.UP * 0.4, pa, pb)
		var off: Vector3 = n.global_position + Vector3.UP * 0.4 - q
		if Vector2(off.x, off.z).length() < 0.45 and absf(off.y) < 0.85:
			_trip(l, n)
			n.velocity.x *= 0.15
			n.velocity.z *= 0.15


# ---------------------------------------------------------------- fire

func _hot(e: Dictionary) -> bool:
	return e.kind == "thing" and is_instance_valid(e.node) and e.node.has_method("alight") and e.node.alight()


func _catch_fire(l: Line) -> void:
	if l == held or l.burn >= 0.0:
		return
	if _hot(l.b) and not _hot(l.a):
		var e := l.a
		l.a = l.b
		l.b = e
	if _hot(l.a) and not _hot(l.b):
		l.burn = 0.0
		main.play_sfx("whirr")
		_teach("fire", "It's caught. Whatever's on the other end of that has got a few seconds.")


func _burning(l: Line, delta: float, d: float) -> void:
	l.burn += delta * 5.5
	l.mat.set_shader_parameter("burn", l.burn)
	var tip := at(l.a).lerp(at(l.b), clampf(l.burn / maxf(d, 0.1), 0.0, 1.0))
	if fmod(clock, 0.05) < delta:
		main.spawn_burst(tip, Color(1.0, 0.66, 0.24), 4, 0.07)
	if l.burn < d:
		return
	var e := l.b
	_drop(l)
	wait = 0.4
	if e.kind == "thing" and is_instance_valid(e.node):
		main.spawn_burst(at(e), Color(1.0, 0.6, 0.2), 20, 0.16)
		if e.node.has_method("light_up"):
			e.node.light_up()
		elif e.node.is_in_group("enemies"):
			main.might.strike(e.node, Vector3.UP, 3.0, "bomb")


# ---------------------------------------------------------------- you, on one end of it

func _hold(p: CharacterBody3D, delta: float) -> void:
	var from := at(held.a)
	var hand := p.global_position + Vector3.UP * 1.4
	var r := hand - from
	var d := r.length()
	if p.in_boat or p.swimming or p.cart != null or p.riding or p.health <= 0 or d > reach() + 3.0:
		coil()
		return
	var above := from.y > p.global_position.y + 1.9
	if above and is_fixed(held.a) and not swinging and Input.is_action_pressed("interact"):
		# Straight up it, from wherever you are.
		swinging = true
		p.move_and_collide(Vector3.UP * 0.45)
		p.velocity = Vector3(p.velocity.x, 4.0, p.velocity.z)
		out = clampf(d - 0.3, 2.0, reach())
		main.play_sfx("whirr")
		_teach("swing", "E climbs, Shift lets some out, Space lets go. Lean the way you're going.")
	if p.is_on_floor() and not (above and swinging and Input.is_action_pressed("interact")):
		swinging = false
		out = clampf(maxf(out, d), 2.0, reach())
		if d > out:
			# That's all the rope there is, unless whatever's on the end would like to come along.
			if is_foe(held.a) or (held.a.kind == "thing" and not held.a.node.is_in_group("cleats")):
				_tug(held, held.a, {"kind": "spot", "pos": hand}, r / d, d - out, delta)
				if held == null:
					return
			elif held.a.kind == "thing" and held.a.node.has_method("hauled") and held.a.node.get("by_hand") == true:
				held.strain = minf(held.strain + delta * 0.8, 1.0)
				if held.strain >= 1.0:
					var n: Node3D = held.a.node
					_drop(held)
					n.hauled(r / d)
					return
			_reel(p, from, r, d)
		held.length = maxf(d, out)
		return
	if not above:
		swinging = false
		held.length = maxf(d, out)
		return
	if not swinging and d >= out - 0.25 and p.velocity.y < 1.0:
		swinging = true
		out = clampf(d, 2.0, reach())
		main.play_sfx("whirr")
		_teach("swing", "E climbs, Shift lets some out, Space lets go. Lean the way you're going.")
	if not swinging:
		out = minf(out, maxf(d, 2.0))
		return
	if Input.is_action_pressed("interact"):
		out = maxf(out - 5.2 * main.heights.grip() * delta, 0.9)
	elif Input.is_action_pressed("roll"):
		out = minf(out + 5.5 * delta, reach())
	if d > out:
		_reel(p, from, r, d)
	held.length = out
	if out < 1.25:
		_over_the_top(p, from)
	elif Input.is_action_just_pressed("jump"):
		swinging = false
		p.velocity += Vector3.UP * 5.0 + Vector3(p.velocity.x, 0, p.velocity.z).limit_length(5.0) * 0.35
		coil()


func _reel(p: CharacterBody3D, _from: Vector3, r: Vector3, d: float) -> void:
	var n := r / d
	# Round the edge of things, if there's an edge in the way.
	var hit := p.move_and_collide(-n * (d - out))
	if hit != null:
		var off := hit.get_normal()
		p.move_and_collide(hit.get_remainder().slide(off) + off * 0.05)
	var outward := p.velocity.dot(n)
	if outward > 0.0:
		p.velocity -= n * outward


func _over_the_top(p: CharacterBody3D, from: Vector3) -> void:
	## There's generally somewhere to put your feet, if you feel about for it.
	var spot: Variant = held.a.get("land")
	if spot == null:
		spot = _ledge(from, held.a.get("face", (p.global_position - from) * Vector3(1, 0, 1)))
	if spot is Vector3:
		p.global_position = spot + Vector3.UP * 0.1
		p.velocity = Vector3.ZERO
		swinging = false
		coil()
		main.play_sfx("tick")


func _ledge(from: Vector3, face: Vector3) -> Variant:
	face.y = 0.0
	var into := -face.normalized() if face.length() > 0.05 else Vector3.ZERO
	var space := get_world_3d().direct_space_state
	for k in [0.5, 0.9, 1.4, 2.0, 0.0]:
		var top: Vector3 = from + into * k + Vector3.UP * 3.0
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 3.4, 1))
		if not hit.is_empty() and hit.normal.y > 0.65 and hit.position.y > from.y - 0.4 and space.intersect_ray(PhysicsRayQueryParameters3D.create(hit.position + Vector3.UP * 0.1, hit.position + Vector3.UP * 1.8, 1)).is_empty():
			return hit.position
	return null


# ---------------------------------------------------------------- hand over hand

func near_line() -> Line:
	var p: Vector3 = main.player.global_position
	for l in lines:
		if l == held or l.burn >= 0.0 or not is_fixed(l.a) or not is_fixed(l.b) or at(l.a).distance_to(at(l.b)) < 4.0:
			continue
		var q := Geometry3D.get_closest_point_to_segment(p + Vector3.UP * 1.6, at(l.a), at(l.b))
		if q.distance_to(p + Vector3.UP * 1.7) < 2.3 and q.y > p.y + 0.5:
			return l
	return null


func _take_hold(l: Line) -> void:
	var pa := at(l.a)
	var pb := at(l.b)
	var q := Geometry3D.get_closest_point_to_segment(main.player.global_position + Vector3.UP * 1.6, pa, pb)
	going = l
	along = clampf(pa.distance_to(q) / pa.distance_to(pb), 0.02, 0.98)
	slide = 0.0
	main.player.velocity = Vector3.ZERO
	main.play_sfx("tick")


func _go_along(p: CharacterBody3D, delta: float) -> void:
	if not going in lines or going.burn >= 0.0 or p.health <= 0 or main.state != "play":
		_let_go()
		return
	var pa := at(going.a)
	var pb := at(going.b)
	var way := (pb - pa)
	var d := way.length()
	way /= d
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if p.controls_enabled else Vector2.ZERO
	var dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, main.cam_rig.yaw)
	var flat := (way * Vector3(1, 0, 1)).normalized()
	var push := dir.dot(flat)
	var fall := -way.y * 13.0
	# Downhill it does it for you. Uphill you do it.
	if absf(push) > 0.25 and signf(push) != signf(fall) or absf(way.y) < 0.09:
		slide = move_toward(slide, push * 4.6, 18.0 * delta)
	elif absf(push) > 0.25:
		slide = move_toward(slide, signf(fall) * minf(4.6 + absf(fall) * 1.6, 13.0), 16.0 * delta)
	else:
		slide = move_toward(slide, 0.0, 14.0 * delta)
	along += slide * (1.5 if main.falls.wheel else 1.0) * delta / d
	var sag := 0.35 * sin(clampf(along, 0.0, 1.0) * PI) + 0.05
	var to := pa + way * d * clampf(along, 0.0, 1.0) + Vector3.DOWN * (sag + 1.95)
	p.velocity = Vector3.ZERO
	p.global_position = p.global_position.lerp(to, clampf(16.0 * delta, 0.0, 1.0))
	if absf(slide) > 0.4:
		p.facing = (flat * signf(slide)).normalized()
	if along <= 0.03 and slide < 0.0 or along >= 0.97 and slide > 0.0:
		var e: Dictionary = going.a if along < 0.5 else going.b
		var spot: Variant = e.get("land")
		if spot == null:
			spot = _ledge(at(e), e.get("face", -flat * signf(slide)))
		_let_go()
		if spot is Vector3:
			p.global_position = spot + Vector3.UP * 0.1
		return
	if Input.is_action_just_pressed("jump"):
		_let_go()
		p.velocity = flat * slide * 0.8 + Vector3.UP * 4.0


func _let_go() -> void:
	going = null
	slide = 0.0
	main.player.velocity = Vector3.ZERO
	main.player.clear_buffers()


# ---------------------------------------------------------------- what it looks like

func _hang(a: Vector3, b: Vector3, slack: float, low: Array) -> Array:
	var pts: Array = []
	var d := a.distance_to(b)
	var sag := minf(sqrt(maxf(slack, 0.0) * d * 0.375), 2.6) + 0.02 * d
	var side := (b - a).cross(Vector3.UP).normalized()
	for i in BITS + 1:
		var f := float(i) / BITS
		var q := a.lerp(b, f) + Vector3.DOWN * sag * 4.0 * f * (1.0 - f) + side * sin(clock * 1.7 + f * 4.0) * 0.05 * sin(f * PI) * minf(sag, 1.0)
		if not low.is_empty():
			q.y = maxf(q.y, lerpf(low[int(f * (low.size() - 1))], low[mini(int(f * (low.size() - 1)) + 1, low.size() - 1)], fmod(f * (low.size() - 1), 1.0)) + 0.05)
		pts.append(q)
	return pts


func _draw(l: Line, delta: float) -> void:
	var a := at(l.a)
	var b := at(l.b)
	if going == l:
		var hands: Vector3 = main.player.global_position + Vector3.UP * 1.98
		var pts := _hang(a, hands, 0.0, [])
		var rest := _hang(hands, b, 0.0, [])
		_tube(l.mesh, pts + rest.slice(1), 0.032)
		return
	l.low_t -= delta
	if l.low_t <= 0.0:
		l.low_t = 0.25
		l.low = []
		for i in 7:
			var q := a.lerp(b, i / 6.0)
			var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.4, q + Vector3.DOWN * 6.0, 1))
			l.low.append(hit.position.y if not hit.is_empty() else -0.2)
	l.mat.set_shader_parameter("strain", l.strain)
	var slack: float = 0.0 if swinging and l == held else maxf(l.length - a.distance_to(b), 0.0)
	var pts := _hang(a, b, slack, l.low)
	if l.strain > 0.1:
		for i in range(1, BITS):
			pts[i] += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.02 * l.strain
	_tube(l.mesh, pts, 0.032)


func _tube(m: ImmediateMesh, pts: Array, r: float) -> void:
	m.clear_surfaces()
	if pts.size() < 2 or pts[0].distance_to(pts[-1]) < 0.05:
		return
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := 0.0
	var prev: Array = []
	var was := 0.0
	for i in pts.size():
		var t: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var u := t.cross(Vector3.UP if absf(t.y) < 0.95 else Vector3.RIGHT).normalized()
		var v := t.cross(u)
		if i > 0:
			was = run
			run += pts[i].distance_to(pts[i - 1])
		var ring: Array = []
		for k in SIDES:
			var n := u * cos(k * TAU / SIDES) + v * sin(k * TAU / SIDES)
			ring.append([pts[i] + n * r, n])
		if i > 0:
			for k in SIDES:
				var k2 := (k + 1) % SIDES
				for q in [[prev[k], k, was], [prev[k2], k + 1, was], [ring[k2], k + 1, run], [prev[k], k, was], [ring[k2], k + 1, run], [ring[k], k, run]]:
					m.surface_set_normal(q[0][1])
					m.surface_set_uv(Vector2(float(q[1]) / SIDES, q[2]))
					m.surface_add_vertex(q[0][0])
		prev = ring
	m.surface_end()
