extends Node3D
## Everybody's front door, and what's on the other side of it. This is the builder's half: floors,
## walls, windows, light. Who lives where, and what they say about it, is in houses.gd.
## A room is only there while you're in it, and whichever wall you'd be looking through isn't.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const FX = preload("res://scripts/fx.gd")
const Fighter = preload("res://scripts/fighter.gd")
const HousesScript = preload("res://scripts/houses.gd")
const ParlourScript = preload("res://scripts/parlour.gd")
const PaneShader = preload("res://shaders/pane.gdshader")
const ShaftShader = preload("res://shaders/shaft.gdshader")
const ToonShader = preload("res://shaders/toon.gdshader")

const ORIGIN := Vector3(700, 300, 5200)      # past the last of the caves, so nobody in one thinks you've come to see them
const PAINT := {0: Color(0.62, 0.43, 0.27), 1: Color(0.36, 0.24, 0.17), 2: Color(0.24, 0.42, 0.52), 3: Color(0.86, 0.62, 0.30), 4: Color(0.92, 0.88, 0.78),
	5: Color(0.60, 0.57, 0.54), 6: Color(0.24, 0.24, 0.28), 7: Color(0.90, 0.68, 0.30), 8: Color(0.28, 0.48, 0.66), 9: Color(0.72, 0.26, 0.20), 10: Color(0.32, 0.50, 0.32),
	11: Color(0.42, 0.66, 0.60), 12: Color(0.92, 0.84, 0.66), 13: Color(1.0, 0.68, 0.28, 2.1), 14: Color(0.36, 0.56, 0.26), 15: Color(0.10, 0.09, 0.10)}
# what it's covered in: how wide each piece is, how long, whether they stand up, the gap, the bevel, what the paint makes of it, how much they differ
const FINISH := {
	"boards": {"w": 0.27, "l": 2.3, "up": false, "gap": 0.010, "bevel": 0.010, "surf": 4, "vary": 0.13},
	"upright": {"w": 0.25, "l": 9.0, "up": true, "gap": 0.012, "bevel": 0.012, "surf": 4, "vary": 0.12},
	"hull": {"w": 0.34, "l": 3.1, "up": false, "gap": 0.012, "bevel": 0.016, "surf": 4, "vary": 0.12},
	"log": {"w": 0.30, "l": 99.0, "up": false, "gap": 0.0, "bevel": 0.0, "round": 0.085, "surf": 4, "vary": 0.10},
	"stone": {"w": 0.36, "l": 0.62, "up": false, "gap": 0.014, "bevel": 0.030, "surf": 0, "vary": 0.13, "joint": 0.34},
	"flag": {"w": 0.74, "l": 0.86, "up": false, "gap": 0.014, "bevel": 0.018, "surf": 0, "vary": 0.13, "joint": 0.42},
	"plaster": {"w": 9.0, "l": 99.0, "up": false, "gap": 0.0, "bevel": 0.0, "surf": 0, "vary": 0.0},
}

var main: Node
var houses: RefCounted
var parlour: CanvasLayer
var inside := ""               # whose house you're in
var room: Node3D               # it
var spec := {}                 # how it's put together
var walls: Array = []          # {n: its node, mid, inward, len}
var lid: Node3D                # the ceiling
var high := 3.0
var panes: Array = []
var shafts: Array = []         # [mesh, where the window is, which way it looks]
var fires: Array = []          # [light, how bright, when, flames]
var lamps: Array = []          # [light, how bright by day, by night]
var turning: Array = []        # [node, axis, how fast, goes with the wind]
var swinging: Array = []       # [node, how far, how fast]
var folk: Array = []
var asks: Array = []           # our lines in main.interactables
var floor_of := "wood"
var beds := {}                 # what it sounds like in here
var ticks: Array = []          # clocks: [node, which one's next, when]
var out := {}                  # the doorstep
var kept := {}
var rng := RandomNumberGenerator.new()
var t := 0.0
var look_t := 0.0
var told_off := 0.0
var busy := false              # playing at something
var seated := false
var filming := false           # nobody's in here; it's for a scene
var crossed := -9999          # when you last came or went
var sat_t := 0.0
var mend := 0.0
var doors: Array = []          # what's outside


func _ready() -> void:
	houses = HousesScript.new()
	houses.main = main
	houses.r = self
	parlour = ParlourScript.new()
	parlour.main = main
	parlour.r = self
	add_child(parlour)


# ---------------------------------------------------------------- outside

func door(id: String, at: Vector3, away: Vector3, says: String, near := 1.7, open := Callable()) -> void:
	## at: where you'd stand to knock. away: which way's out.
	doors.append({"id": id, "at": at, "away": away})
	main.add_interactable(at, near, says, _knock.bind(id), func(): return main.state == "play" and not hush() and (not open.is_valid() or open.call()))


func _knock(id: String) -> void:
	if Time.get_ticks_msec() - crossed > 500:
		enter(id)


func go_out() -> void:
	# Not on the same breath you came in on.
	if Time.get_ticks_msec() - crossed > 500:
		leave()


func hush() -> bool:
	## Not a good moment to be visiting.
	return main.lease.here() != "" or main.race_state != "" or main.hud.boss_name != "" or main.mainland.rent.on or main.regatta.on() or main.theatre.on or main.falls.on != "" or main.trials.on != "" or main.player.riding


func enter(id: String) -> void:
	if inside != "" or main.in_cave or main.player.in_boat:
		return
	for d in doors:
		if d.id == id:
			out = d
	inside = id
	crossed = Time.get_ticks_msec()
	main.in_cave = true
	if is_instance_valid(main.phantom):
		main.phantom.leaving = true
	main.hud.flash(Color(0, 0, 0, 1), 0.9)
	main.set_lock(null)
	_air(true)
	_build(id)
	main._teleport(ORIGIN + (spec.get("start", Vector3(0, 0.1, float(spec.get("d", 6.0)) * 0.5 - 1.1)) as Vector3), float(spec.get("yaw", 0.0)))
	main.player.facing = Vector3(-sin(float(spec.get("yaw", 0.0))), 0, -cos(float(spec.get("yaw", 0.0))))
	main.sounds.at("door_open", ORIGIN + Vector3(0, 1.2, 0), 2.0)
	if not houses.been.has(id):
		houses.been.append(id)
		main.hud.show_card(spec.title, spec.get("line", ""), "")
	else:
		main.hud.show_message(spec.title, 2.0)
	houses.arrive(id)
	_process(0.0)
	main.save_game()


func film(id: String) -> void:
	## Put somebody's house up to point a camera at, without anybody going in.
	if inside != "":
		return
	filming = true
	inside = id
	main.in_cave = true
	main.night = clampf(inverse_lerp(0.28, 0.36, absf(float(main.tod) - 0.5)), 0.0, 1.0)
	_air(true)
	_build(id)
	_process(0.0)


func strike() -> void:
	if not filming:
		return
	_clear_out()
	main.in_cave = false


func leave() -> void:
	if inside == "":
		return
	var where := out
	_clear_out()
	crossed = Time.get_ticks_msec()
	main.in_cave = false
	main._teleport(where.at + Vector3.UP * 0.15, atan2(where.away.x, where.away.z) + PI)
	main.player.facing = where.away
	main.hud.flash(Color(0, 0, 0, 1), 0.7)
	main.sounds.at("door_shut", main.player.global_position + Vector3.UP, 1.0)
	main.save_game()


func redo() -> void:
	## The same room, with a coat of paint.
	var id := inside
	for a in asks:
		main.interactables.erase(a)
	_forget()
	_build(id)
	_process(0.0)


func _forget() -> void:
	asks.clear()
	if is_instance_valid(room):
		room.visible = false
		room.queue_free()
	room = null
	lid = null
	beds = {}
	for l in [walls, panes, shafts, fires, lamps, turning, swinging, folk, ticks]:
		l.clear()


func settle(at: Vector3, yaw: float) -> void:
	## Take the weight off. The day gets on with it.
	busy = true
	seated = true
	sat_t = 0.0
	var p: Node3D = main.player
	p.velocity = Vector3.ZERO
	p.clear_buffers()
	p.controls_enabled = false
	p.global_position = ORIGIN + at + Vector3(-sin(yaw), 0, -cos(yaw)) * 0.04
	p.facing = Vector3(-sin(yaw), 0, -cos(yaw))
	p.sat_down = true
	main.haste = 14.0
	main.sounds.at("wood1", p.global_position, -4.0)


func _get_up() -> void:
	seated = false
	busy = false
	main.haste = 1.0
	var p: Node3D = main.player
	p.sat_down = false
	p.controls_enabled = true
	p.input_lock = 0.2
	p.clear_buffers()
	p.global_position += p.facing * 0.85 + Vector3.UP * 0.1


func _sit(delta: float) -> void:
	sat_t += delta
	mend += delta
	var p: Node3D = main.player
	p.velocity = Vector3.ZERO
	if mend > 2.0:
		mend = 0.0
		if p.health < p.max_health:
			p.heal(1)
	if sat_t > 0.4 and ["move_forward", "move_back", "move_left", "move_right", "jump", "interact", "roll", "attack"].any(func(a): return InputMap.has_action(a) and Input.is_action_just_pressed(a)):
		_get_up()


func _clear_out() -> void:
	parlour.stop()
	if seated:
		_get_up()
	houses.gone(inside)
	inside = ""
	filming = false
	for a in asks:
		main.interactables.erase(a)
	_forget()
	busy = false
	_air(false)


func _air(on: bool) -> void:
	var env: Environment = main.env
	if on:
		kept = {"fog_d": env.fog_density, "bg": env.background_mode, "col": env.background_color, "far": main.cam_rig.distance, "pitch": main.cam_rig.pitch}
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.020, 0.016, 0.022)
	elif not kept.is_empty():
		env.fog_density = kept.fog_d
		env.background_mode = kept.bg
		env.background_color = kept.col
		main.cam_rig.distance = kept.far
		main.cam_rig.pitch = kept.pitch
		kept = {}


func rowdy() -> bool:
	return inside == "pub" or inside == "own" and houses.bits.has("party")


func under_ground() -> bool:
	return inside == "cellar"


# ---------------------------------------------------------------- putting up a room

func _build(id: String) -> void:
	room = Node3D.new()
	room.position = ORIGIN
	add_child(room)
	rng.seed = id.hash()
	floor_of = "wood"
	spec = houses.spec(id)
	high = float(spec.get("h", 2.9))
	if spec.has("round"):
		_round(float(spec.round), int(spec.get("sides", 14)))
	else:
		_square(float(spec.w), float(spec.d))
	houses.build(id)
	main.cam_rig.distance = float(spec.get("cam", 5.9))
	main.cam_rig.pitch = float(spec.get("tilt", -0.46))


func _square(w: float, d: float) -> void:
	_ground([Vector2(-w, d) * 0.5, Vector2(w, d) * 0.5, Vector2(w, -d) * 0.5, Vector2(-w, -d) * 0.5], Rect2(-w * 0.5, -d * 0.5, w, d))
	# 0 is the front, with the door in it; then the right, the back and the left, as you come in.
	var ends := [[Vector3(0, 0, d * 0.5), Vector3(0, 0, -1), w], [Vector3(w * 0.5, 0, 0), Vector3(-1, 0, 0), d], [Vector3(0, 0, -d * 0.5), Vector3(0, 0, 1), w], [Vector3(-w * 0.5, 0, 0), Vector3(1, 0, 0), d]]
	for e in ends:
		_wall(e[0], e[1], e[2])
	_ceiling(Rect2(-w * 0.5, -d * 0.5, w, d))
	if spec.get("door", true):
		way_out(0, float(spec.get("door_at", 0.0)))


func _round(r: float, n: int) -> void:
	## Wall 0's the one with the door in it, and they go round to the right.
	var pts: Array = []
	for i in n:
		var a := (float(i) - 0.5) * TAU / n
		pts.append(Vector2(sin(a), cos(a)) * r)
	_ground(pts, Rect2(-r, -r, r * 2.0, r * 2.0))
	for i in n:
		var a := float(i) * TAU / n
		var out_ := Vector3(sin(a), 0, cos(a))
		_wall(out_ * r * cos(PI / n), -out_, 2.0 * r * sin(PI / n) + 0.004)
	_ceiling(Rect2(-r, -r, r * 2.0, r * 2.0), pts)
	if spec.get("door", true):
		way_out(0, 0.0)


func way_out(wall: int, x: float) -> void:
	hang(wall, "rm_door", x, 0.0, spec.get("door_paint", {}))
	var w: Dictionary = walls[wall]
	ask(w.n.transform * Vector3(-x, 0.9, -0.7), 1.35, "E  Go out", go_out)


func _ground(pts: Array, box: Rect2) -> void:
	var f: Array = spec.get("floor", ["boards", Color(0.55, 0.40, 0.27)])
	var mi := _cover(Vector3.ZERO, Vector3.RIGHT, Vector3.FORWARD, Vector3.UP, Rect2(box.position.x, -box.end.y, box.size.x, box.size.y), f[0], f[1], [], pts)
	room.add_child(mi)
	floor_of = "stone" if f[0] in ["flag", "stone"] else "wood"
	# And the edge of the cut, so it sits on something.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size():
		var a := pts[i] as Vector2
		var b := pts[(i + 1) % pts.size()] as Vector2
		var mid := (a + b) * 0.5
		var n := mid.normalized()
		for q in [[a, 0.0], [b, 0.0], [b, -0.34], [a, 0.0], [b, -0.34], [a, -0.34]]:
			st.set_normal(Vector3(n.x, 0, n.y))
			st.add_vertex(Vector3((q[0] as Vector2).x + n.x * 0.12, q[1] + 0.02, (q[0] as Vector2).y + n.y * 0.12))
		for q in [[a, 0.0], [a, 0.12], [b, 0.12], [a, 0.0], [b, 0.12], [b, 0.0]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3((q[0] as Vector2).x + n.x * q[1], 0.02, (q[0] as Vector2).y + n.y * q[1]))
	var rim := MeshInstance3D.new()
	rim.mesh = st.commit()
	var m := Toon.mat_double(Color(0.17, 0.12, 0.10))
	rim.material_override = m
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(rim)
	block(Vector3(0, -0.5, 0), Vector3(box.size.x + 2.0, 1.0, box.size.y + 2.0))


func _wall(mid: Vector3, inward: Vector3, long: float) -> void:
	var n := Node3D.new()
	n.position = mid
	# Its own -z looks into the room, the same as everything that hangs on it.
	n.basis = Basis(Vector3.UP.cross(-inward), Vector3.UP, -inward)
	room.add_child(n)
	var w := {"n": n, "mid": mid, "inward": inward, "len": long, "holes": []}
	walls.append(w)
	var i := walls.size() - 1
	for q in spec.get("windows", []):
		if q[0] == i:
			w.holes.append(Rect2(q[1] - 0.55 * _pane(q), q[2] - 0.62 * _pane(q), 1.10 * _pane(q), 1.24 * _pane(q)))
			_window(i, q[1], q[2], _pane(q))
	var skin: Array = spec.get("wall", ["plaster", Color(0.86, 0.79, 0.66)])
	n.add_child(_cover(Vector3.ZERO, Vector3.LEFT, Vector3.UP, Vector3.FORWARD, Rect2(-long * 0.5, 0, long, high), skin[0], skin[1], w.holes))
	if spec.has("wainscot"):
		var c: Color = spec.wainscot
		n.add_child(_cover(Vector3(0, 0, -0.035), Vector3.LEFT, Vector3.UP, Vector3.FORWARD, Rect2(-long * 0.5, 0, long, 0.98), "upright", c, []))
		_bar(n, Vector3(long, 0.075, 0.085), c.darkened(0.25), Vector3(0, 1.0, -0.045))
	var trim: Color = spec.get("trim", Color(0.36, 0.25, 0.17))
	_bar(n, Vector3(long, 0.16, 0.07), trim, Vector3(0, 0.08, -0.035))
	if not spec.has("round"):
		_bar(n, Vector3(long, 0.17, 0.10), trim, Vector3(0, high - 0.085, -0.05))
		for s in [-1.0, 1.0]:
			_bar(n, Vector3(0.17, high, 0.17), trim.lightened(0.04), Vector3(s * (long * 0.5 - 0.085), high * 0.5, -0.085))
	# What the sun has to get past. You never see it; it's what the light comes round.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in _less(Rect2(-long * 0.5 - 0.15, 0, long + 0.3, high + 0.2), w.holes):
		_quad(st, Vector3(0, 0, 0.16), Vector3.LEFT, Vector3.UP, q, Vector3.FORWARD)
	var dark := MeshInstance3D.new()
	dark.mesh = st.commit()
	dark.transform = n.transform
	dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	dark.material_override = Toon.mat_double(Color.WHITE)
	room.add_child(dark)
	block(mid - inward * 0.35 + Vector3.UP * (high * 0.5 + 0.5), Vector3(long + 0.8, high + 1.0, 0.7), atan2(inward.x, inward.z))


static func _pane(q: Array) -> float:
	return float(q[3]) if q.size() > 3 else 1.0


func _bar(parent: Node3D, size: Vector3, c: Color, at: Vector3) -> MeshInstance3D:
	var b := Toon.add(parent, Toon.box(size), c, at)
	b.material_override = Toon.mat_surface(c, 4)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return b


func _window(i: int, x: float, y: float, s: float) -> void:
	var n: Node3D = walls[i].n
	var paint: Dictionary = {0: spec.get("frame", Color(0.90, 0.85, 0.72))}
	var f := Beasts._scenery(n, "room", PAINT, "rm_window", Vector3(-x, y, 0), 0.0, s, paint)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if spec.has("curtains"):
		Beasts._scenery(n, "room", PAINT, "rm_curtains", Vector3(-x, y, 0), 0.0, s, {2: spec.curtains, 3: (spec.curtains as Color).darkened(0.3)}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# How thick the wall is, and what's beyond it.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := 0.56 * s
	var hh := 0.63 * s
	for q in [[Vector3(-hw, -hh, 0), Vector3(hw, -hh, 0), Vector3.UP], [Vector3(hw, hh, 0), Vector3(-hw, hh, 0), Vector3.DOWN], [Vector3(-hw, hh, 0), Vector3(-hw, -hh, 0), Vector3.RIGHT], [Vector3(hw, -hh, 0), Vector3(hw, hh, 0), Vector3.LEFT]]:
		var deep := Vector3(0, 0, 0.17)
		for v in [q[0], q[1], q[1] + deep, q[0], q[1] + deep, q[0] + deep]:
			st.set_normal(q[2])
			st.add_vertex(v)
	var side := MeshInstance3D.new()
	side.mesh = st.commit()
	side.material_override = Toon.mat_double((spec.get("frame", Color(0.90, 0.85, 0.72)) as Color).darkened(0.12))
	side.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	side.position = Vector3(-x, y, 0)
	n.add_child(side)
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(hw, hh) * 2.0
	glass.mesh = quad
	var m := ShaderMaterial.new()
	m.shader = PaneShader
	m.set_shader_parameter("outlook", int(spec.get("outlook", 0)))
	glass.material_override = m
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.position = Vector3(-x, y, 0.165)
	glass.rotation.y = PI
	n.add_child(glass)
	panes.append(m)
	if int(spec.get("outlook", 0)) == 3:
		return
	var beam := MeshInstance3D.new()
	beam.mesh = _slats()
	var sm := ShaderMaterial.new()
	sm.shader = ShaftShader
	beam.material_override = sm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(beam)
	shafts.append([beam, n.transform * Vector3(-x, y, 0.0), walls[i].inward, s])


static var _slat_mesh: ArrayMesh

static func _slats() -> ArrayMesh:
	## Four sheets of light one way and three the other, in a box one each way.
	if _slat_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sheets: Array = []
		for x in [-0.375, -0.125, 0.125, 0.375]:
			sheets.append([Vector3(x, -0.5, 0), Vector3(0, 1, 0)])
		for y in [-0.33, 0.0, 0.33]:
			sheets.append([Vector3(-0.5, y, 0), Vector3(1, 0, 0)])
		for s in sheets:
			for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.set_uv(q)
				st.add_vertex(s[0] + s[1] * q.x + Vector3(0, 0, q.y))
		_slat_mesh = st.commit()
	return _slat_mesh


func _ceiling(box: Rect2, pts := []) -> void:
	lid = Node3D.new()
	lid.position.y = high
	room.add_child(lid)
	var c: Array = spec.get("ceiling", ["boards", Color(0.42, 0.31, 0.22)])
	if c[0] != "":
		lid.add_child(_cover(Vector3.ZERO, Vector3.RIGHT, Vector3.BACK, Vector3.DOWN, Rect2(box.position.x, box.position.y, box.size.x, box.size.y), c[0], c[1], [], pts))
	var beam: Color = spec.get("beam", Color(0.33, 0.23, 0.16))
	var gap := float(spec.get("beams", 1.7))
	if gap > 0.0:
		var k := int(box.size.x / gap)
		for i in k + 1:
			var x := box.position.x + (box.size.x - k * gap) * 0.5 + i * gap
			var half := box.size.y * 0.5
			if not pts.is_empty():
				half = sqrt(maxf(pow(box.size.x * 0.5, 2.0) - x * x, 0.0))
			if half > 0.5:
				_bar(lid, Vector3(0.20, 0.22, half * 2.0), beam.lightened(0.05 * float(i % 2)), Vector3(x, -0.11, 0))
	block(Vector3(0, high + 0.3, 0), Vector3(box.size.x + 2.0, 0.5, box.size.y + 2.0))
	var top := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(box.size.x + 0.8, 0.1, box.size.y + 0.8)
	top.mesh = bm
	top.position.y = high + 0.12
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	room.add_child(top)


# ------------------------------------------------------------- boards, stones and logs

static func _less(whole: Rect2, holes: Array) -> Array:
	## What's left of it once the holes have been cut.
	var left: Array = [whole]
	for h in holes:
		var next: Array = []
		for q in left:
			var c: Rect2 = (q as Rect2).intersection(h)
			if c.size.x <= 0.001 or c.size.y <= 0.001:
				next.append(q)
				continue
			for b in [Rect2(q.position.x, q.position.y, q.size.x, c.position.y - q.position.y), Rect2(q.position.x, c.end.y, q.size.x, q.end.y - c.end.y),
					Rect2(q.position.x, c.position.y, c.position.x - q.position.x, c.size.y), Rect2(c.end.x, c.position.y, q.end.x - c.end.x, c.size.y)]:
				if b.size.x > 0.004 and b.size.y > 0.004:
					next.append(b)
		left = next
	return left


static func _quad(st: SurfaceTool, o: Vector3, u: Vector3, v: Vector3, q: Rect2, n: Vector3) -> void:
	var a := o + u * q.position.x + v * q.position.y
	var b := o + u * q.position.x + v * q.end.y
	var c := o + u * q.end.x + v * q.end.y
	var d := o + u * q.end.x + v * q.position.y
	for p in [a, b, c, a, c, d]:
		st.set_normal(n)
		st.add_vertex(p)


func _cover(o: Vector3, u: Vector3, v: Vector3, n: Vector3, whole: Rect2, finish: String, paint: Color, holes: Array, within := []) -> MeshInstance3D:
	## A flat place covered in something: u across, v up, n towards you, and u x v = n or it's inside out.
	var f: Dictionary = FINISH[finish]
	if finish == "plaster":
		# Pale walls catch everything going.
		paint = Color(paint.r * 0.84, paint.g * 0.84, paint.b * 0.84)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shape := PackedVector2Array(within)
	if not shape.is_empty() and v.z < 0.0:
		for i in shape.size():
			shape[i] = Vector2(shape[i].x, -shape[i].y)
	if f.gap > 0.0:
		st.set_color(paint.darkened(float(f.get("joint", 0.55))))
		if shape.is_empty():
			for q in _less(whole, holes):
				_quad(st, o - n * 0.012, u, v, q, n)
		else:
			_fan(st, o - n * 0.012, u, v, n, shape)
	var across := whole.size.x if f.up else whole.size.y
	var along := whole.size.y if f.up else whole.size.x
	var rows := maxi(roundi(across / f.w), 1)
	var w := across / rows
	for i in rows:
		var x: float = -rng.randf() * float(f.l) if f.l < 50.0 else 0.0
		if f.l < 1.0:
			x = -f.l * (0.5 if i % 2 == 1 else 0.0) - 0.001
		while x < along - 0.02:
			var l: float = minf(f.l * (rng.randf_range(0.86, 1.14) if f.l < 50.0 else 1.0), along * 2.0)
			var a := maxf(x, 0.0)
			var b := minf(x + l, along)
			x += l
			if b - a < 0.05:
				continue
			var tile := Rect2(whole.position.x + i * w, whole.position.y + a, w, b - a) if f.up else Rect2(whole.position.x + a, whole.position.y + i * w, b - a, w)
			st.set_color(paint * (1.0 + rng.randf_range(-1.0, 1.0) * float(f.vary)))
			if f.has("round"):
				for q in _less(tile, holes):
					_bulge(st, o, u, v, n, q, tile, f.round)
				continue
			for q in _less(tile.grow(-f.gap * 0.5), holes):
				if shape.is_empty():
					_tile(st, o, u, v, n, q, f.bevel)
				else:
					var c := PackedVector2Array([q.position, Vector2(q.position.x, q.end.y), q.end, Vector2(q.end.x, q.position.y)])
					for piece in Geometry2D.intersect_polygons(c, shape):
						_fan(st, o, u, v, n, piece)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _finish_mat(f.surf)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _fan(st: SurfaceTool, o: Vector3, u: Vector3, v: Vector3, n: Vector3, piece: PackedVector2Array) -> void:
	var p := piece
	if not Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	# Which way's clockwise depends on whose clock: up is down, in two dimensions.
	for i in range(1, p.size() - 1):
		var tri := [p[0], p[i], p[i + 1]]
		var a: Vector3 = o + u * tri[0].x + v * tri[0].y
		var b: Vector3 = o + u * tri[1].x + v * tri[1].y
		var c: Vector3 = o + u * tri[2].x + v * tri[2].y
		if (b - a).cross(c - a).dot(n) > 0.0:
			var s := b
			b = c
			c = s
		for q in [a, b, c]:
			st.set_normal(n)
			st.add_vertex(q)


static func _tile(st: SurfaceTool, o: Vector3, u: Vector3, v: Vector3, n: Vector3, q: Rect2, bevel: float) -> void:
	var b := minf(bevel, minf(q.size.x, q.size.y) * 0.3)
	var top := q.grow(-b)
	_quad(st, o, u, v, top, n)
	if b <= 0.0:
		return
	var low := o - n * b * 0.8
	var at := func(base: Vector3, p: Vector2) -> Vector3: return base + u * p.x + v * p.y
	var qs := [[Vector2(q.position.x, q.position.y), Vector2(q.end.x, q.position.y), Vector2(top.end.x, top.position.y), Vector2(top.position.x, top.position.y), -v],
		[Vector2(q.end.x, q.end.y), Vector2(q.position.x, q.end.y), Vector2(top.position.x, top.end.y), Vector2(top.end.x, top.end.y), v],
		[Vector2(q.position.x, q.end.y), Vector2(q.position.x, q.position.y), Vector2(top.position.x, top.position.y), Vector2(top.position.x, top.end.y), -u],
		[Vector2(q.end.x, q.position.y), Vector2(q.end.x, q.end.y), Vector2(top.end.x, top.end.y), Vector2(top.end.x, top.position.y), u]]
	for e in qs:
		var nn: Vector3 = (n + e[4]).normalized()
		var a: Vector3 = at.call(low, e[0])
		var b2: Vector3 = at.call(low, e[1])
		var c: Vector3 = at.call(o, e[2])
		var d: Vector3 = at.call(o, e[3])
		for p in [a, d, c, a, c, b2]:
			st.set_normal(nn)
			st.add_vertex(p)


static func _bulge(st: SurfaceTool, o: Vector3, u: Vector3, v: Vector3, n: Vector3, q: Rect2, log_: Rect2, deep: float) -> void:
	## Half a log.
	var steps := 6
	for k in steps:
		var y0 := lerpf(q.position.y, q.end.y, float(k) / steps)
		var y1 := lerpf(q.position.y, q.end.y, float(k + 1) / steps)
		var a0 := (y0 - log_.position.y) / log_.size.y * 2.0 - 1.0
		var a1 := (y1 - log_.position.y) / log_.size.y * 2.0 - 1.0
		var z0 := deep * sqrt(maxf(1.0 - a0 * a0, 0.0)) - deep * 0.5
		var z1 := deep * sqrt(maxf(1.0 - a1 * a1, 0.0)) - deep * 0.5
		var n0 := (n * 0.8 + v * a0).normalized()
		var n1 := (n * 0.8 + v * a1).normalized()
		var a := o + u * q.position.x + v * y0 + n * z0
		var b := o + u * q.position.x + v * y1 + n * z1
		var c := o + u * q.end.x + v * y1 + n * z1
		var d := o + u * q.end.x + v * y0 + n * z0
		for p in [[a, n0], [b, n1], [c, n1], [a, n0], [c, n1], [d, n0]]:
			st.set_normal(p[1])
			st.add_vertex(p[0])


static var _mats := {}

static func _finish_mat(surf: int) -> ShaderMaterial:
	if not _mats.has(surf):
		var m := ShaderMaterial.new()
		m.shader = ToonShader
		m.set_shader_parameter("tinted", true)
		m.set_shader_parameter("surface", surf)
		m.set_shader_parameter("grain", 0.16)
		m.set_shader_parameter("rim_strength", 0.0)
		_mats[surf] = m
	return _mats[surf]


# ---------------------------------------------------------------- filling it

func put(model: String, at: Vector3, yaw := 0.0, s := 1.0, over := {}, parent: Node3D = null) -> MeshInstance3D:
	return Beasts._scenery(parent if parent != null else room, "room", PAINT, model, at, yaw, s, over)


func stand(model: String, at: Vector3, yaw := 0.0, size := Vector3.ZERO, s := 1.0, over := {}) -> MeshInstance3D:
	## On the floor, and you can't walk through it. size: how much floor it takes up, and how high.
	var mi := put(model, at, yaw, s, over)
	if size != Vector3.ZERO:
		block(at + Vector3(0, size.y * 0.5, 0), size, yaw)
	return mi


func hang(wall: int, model: String, x: float, y: float, over := {}, s := 1.0, off := 0.0) -> MeshInstance3D:
	## On a wall. x is how far along it to the right, as you'd face it.
	return put(model, Vector3(-x, y, -off), 0.0, s, over, walls[wall].n)


func against(wall: int, model: String, x: float, size: Vector3, over := {}, s := 1.0) -> MeshInstance3D:
	## Up against a wall, and solid.
	var mi := hang(wall, model, x, 0.0, over, s)
	var n: Node3D = walls[wall].n
	block(n.transform * Vector3(-x, size.y * 0.5, -size.z * 0.5), size, n.rotation.y)
	return mi


func cling(what: Node3D, wall: int) -> Node3D:
	## It's stood on something that belongs to a wall, so when the wall goes it goes too.
	var n: Node3D = walls[wall].n
	var at := what.transform
	what.get_parent().remove_child(what)
	n.add_child(what)
	what.transform = n.transform.affine_inverse() * at
	return what


func on(wall: int, x: float, y: float, off := 0.0) -> Vector3:
	## Where that is, in the room.
	return walls[wall].n.transform * Vector3(-x, y, -off)


func block(at: Vector3, size: Vector3, yaw := 0.0) -> CollisionShape3D:
	## Only you bump into it. The camera's allowed to float through the furniture.
	var b := StaticBody3D.new()
	b.collision_layer = 64
	b.collision_mask = 0
	b.position = at
	b.rotation.y = yaw
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	room.add_child(b)
	return cs


func drum(at: Vector3, r: float, h: float) -> void:
	var c := block(at + Vector3(0, h * 0.5, 0), Vector3.ONE)
	c.shape = main._cyl_shape(r, h)


func ask(at: Vector3, near: float, says: String, does: Callable, when := Callable()) -> Dictionary:
	# It's measured from your boots.
	at.y = minf(at.y, 0.35) if at.y < 3.0 else at.y - 0.5
	main.add_interactable(ORIGIN + at, near, says, does, func(): return inside != "" and not busy and (not when.is_valid() or when.call()))
	asks.append(main.interactables.back())
	return asks.back()


func look(what: String, at: Vector3, near: float, says: String, pages: Array) -> void:
	## Something to be nosy about.
	ask(at, near, "E  " + says, func():
		houses.nosed(inside + ":" + what)
		main.open_dialog("", [pages[_again(what, pages.size())]]))


var _seen := {}

func _again(what: String, n: int) -> int:
	_seen[what] = int(_seen.get(what, -1)) + 1
	return int(_seen[what]) % n


func person(who: Dictionary) -> Dictionary:
	## person, name, at, yaw, act, look, size, says or talk; from the chin down they're all somebody else's.
	var f = Fighter.make(room, who.person, "", who.get("look", {}))
	f.scale = Vector3.ONE * float(who.get("size", 0.96))
	f.auto = false
	f.position = who.at
	f.rotation.y = float(who.get("yaw", 0.0))
	var one := who.duplicate()
	one["f"] = f
	one["yaw0"] = f.rotation.y
	folk.append(one)
	if who.has("talk") or who.has("says"):
		var does: Callable = who.talk if who.has("talk") else func(): main.open_dialog(who.name, [who.says[_again(who.name, who.says.size())]])
		one["ask"] = ask(who.at + Vector3(0, 0.8, 0), float(who.get("near", 1.7)), "E  Talk to " + str(who.name), func():
			one["said"] = 1.0
			does.call())
	if not who.get("thin", false):
		drum(who.at, 0.34, 1.6)
	return one


func light(at: Vector3, c: Color, by_day: float, by_night: float, reach := 7.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = reach
	l.omni_attenuation = 1.0
	l.position = at
	room.add_child(l)
	lamps.append([l, by_day, by_night])
	return l


func lantern(at: Vector3, drop := 0.4, by_day := 0.25, by_night := 1.0, reach := 6.5) -> void:
	Toon.add(room, Toon.cyl(0.010, 0.010, drop, 5), Color(0.20, 0.19, 0.22), at + Vector3(0, drop * 0.5, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var n := Node3D.new()
	n.position = at + Vector3(0, drop, 0)
	room.add_child(n)
	put("rm_lantern", Vector3(0, -drop + 0.02, 0), 0.6, 1.0, {}, n).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	swinging.append([n, 0.03, 0.9 + rng.randf() * 0.4])
	light(at + Vector3(0, -0.3, 0), Color(1.0, 0.76, 0.44), by_day, by_night, reach)


func candle(at: Vector3, bright := 0.45, wall := -1) -> void:
	var c := put("rm_candle", at, rng.randf() * TAU)
	var g := _glow(at + Vector3(0, 0.22, 0), 0.5)
	if wall >= 0:
		cling(c, wall)
		cling(g, wall)
	var l := light(at + Vector3(0, 0.42, 0), Color(1.0, 0.74, 0.40), bright * 0.35, bright, 3.6)
	fires.append([l, 1.0, rng.randf() * 20.0, null])


func _glow(at: Vector3, s: float) -> MeshInstance3D:
	var g := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * s
	q.material = Toon.soft(Color(1.0, 0.70, 0.32, 0.20))
	g.mesh = q
	g.position = at
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(g)
	return g


func fire(at: Vector3, s := 1.0, bright := 1.1, reach := 7.5, wall := -1) -> void:
	## A real one, more or less.
	var n := Node3D.new()
	n.position = at
	room.add_child(n)
	for k in 4:
		var hold := Node3D.new()
		hold.position = Vector3([-0.16, 0.14, 0.0, -0.02][k], 0.0, [0.02, 0.05, -0.06, 0.09][k]) * s * 1.2
		n.add_child(hold)
		var f := MeshInstance3D.new()
		f.mesh = FX._flame_mesh()
		f.material_override = FX._flame_mat([Color(1.0, 0.52, 0.16), Color(1.0, 0.60, 0.20), Color(1.0, 0.80, 0.36), Color(1.0, 0.46, 0.13)][k])
		f.rotation_degrees = Vector3(90, k * 40.0, 0)
		f.scale = Vector3.ONE * s * [0.42, 0.48, 0.36, 0.60][k]
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hold.add_child(f)
		fires.append([null, 0.0, k * 3.7 + rng.randf(), hold])
	var up := CPUParticles3D.new()
	up.amount = 9
	up.lifetime = 1.1
	up.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	up.emission_sphere_radius = 0.2 * s
	up.direction = Vector3.UP
	up.spread = 16.0
	up.gravity = Vector3(0, 0.9, 0)
	up.initial_velocity_min = 0.3
	up.initial_velocity_max = 0.9
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.022
	q.material = Toon.unshaded(Color(1.0, 0.72, 0.30))
	(q.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	up.mesh = q
	up.position = Vector3(0, 0.25, 0) * s
	n.add_child(up)
	var g := _glow(at + Vector3(0, 0.25 * s, 0), 1.5 * s)
	if wall >= 0:
		cling(n, wall)
		cling(g, wall)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.60, 0.28)
	l.omni_range = reach
	l.omni_attenuation = 1.0
	l.position = at + Vector3(0, 0.55, 0) + (Vector3.ZERO - at * Vector3(1, 0, 1)).normalized() * 0.65
	room.add_child(l)
	fires.append([l, bright, rng.randf() * 20.0, null])
	beds["bed_fire"] = maxf(float(beds.get("bed_fire", 0.0)), minf(0.7 + 0.3 * s, 1.0))


func hearth(wall: int, x: float) -> void:
	against(wall, "rm_hearth", x, Vector3(2.0, 1.5, 0.62), {5: spec.get("stone", PAINT[5])})
	block(on(wall, x, 0.05, 0.75), Vector3(2.0, 0.1, 0.5), walls[wall].n.rotation.y)
	fire(on(wall, x, 0.20, 0.27), 0.85, 1.1, 7.5, wall)


func clock(wall: int, x: float, going := true, over := {}) -> Node3D:
	against(wall, "rm_clock", x, Vector3(0.56, 2.2, 0.40), over)
	var n: Node3D = walls[wall].n
	var p := Node3D.new()
	p.position = Vector3(-x, 1.46, -0.265)
	n.add_child(p)
	put("rm_pendulum", Vector3.ZERO, 0.0, 1.0, {}, p)
	for k in 2:
		var h := Toon.add(n, Toon.box(Vector3(0.016, [0.10, 0.145][k], 0.006)), Color(0.10, 0.09, 0.10), Vector3(-x, 1.89, -0.398 - 0.006 * k))
		(h.mesh as BoxMesh).resource_local_to_scene = true
		h.set_meta("hand", k)
		ticks.append([h, k, -1.0])
	ticks.append([p, 2 if going else 3, 0.0])
	return p


func picture(wall: int, x: float, y: float, words: String, back: Color, ink: Color, size := 60, s := 1.0) -> void:
	hang(wall, "rm_frame", x, y, {}, s)
	var n: Node3D = walls[wall].n
	var q := Toon.add(n, Toon.box(Vector3(0.58, 0.44, 0.012) * s), back, Vector3(-x, y, -0.012))
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if words != "":
		# As big as will go in the frame.
		var f := preload("res://fonts/PirataOne-Regular.ttf")
		var z := f.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, -1, size)
		writing(n, words, Vector3(-x, y, -0.024), ink, size, s * minf(minf(0.49 / (z.x * 0.002), 0.35 / (z.y * 0.002)), 1.5))


func writing(n: Node3D, words: String, at: Vector3, ink: Color, size := 60, s := 1.0) -> Label3D:
	var l := Label3D.new()
	l.text = words
	l.font = preload("res://fonts/PirataOne-Regular.ttf")
	l.font_size = size
	l.pixel_size = 0.002 * s
	l.modulate = ink
	l.outline_size = 0
	l.double_sided = false
	l.position = at
	l.rotation.y = PI
	n.add_child(l)
	return l


func motes(box: Vector3, n := 26) -> void:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box * 0.5
	p.gravity = Vector3.ZERO
	p.spread = 180.0
	p.initial_velocity_min = 0.02
	p.initial_velocity_max = 0.08
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.030
	q.material = Toon.soft(Color(1.0, 0.92, 0.74, 0.42))
	p.mesh = q
	p.position = Vector3(0, box.y * 0.5, 0)
	room.add_child(p)


# ---------------------------------------------------------------- running it

func _process(delta: float) -> void:
	if inside == "":
		return
	if not main.in_cave:
		# Carried off by something. Leave the door on the latch.
		_clear_out()
		return
	if not filming and main.player.global_position.distance_to(ORIGIN) > 80.0:
		# Or blown clean out of the building.
		_clear_out()
		main.in_cave = main.player.global_position.y > 200.0
		return
	t += delta
	_see()
	_light()
	var lp: Vector3 = main.player.global_position - ORIGIN
	for f in fires:
		var k: float = f[2]
		var n := sin(t * 9.0 + k) * 0.5 + sin(t * 14.7 + k * 1.7) * 0.3 + sin(t * 23.0 + k * 2.3) * 0.2
		if f[0] != null and f[1] > 0.0:
			if f[3] == null and _is_lamp(f[0]):
				f[0].light_energy *= 1.0 + n * 0.10
			else:
				f[0].light_energy = f[1] * (1.0 + n * 0.12)
		if f[3] != null:
			f[3].scale = Vector3(1.0 - n * 0.14, 1.0 + n * 0.26, 1.0 - n * 0.14)
			f[3].rotation.z = n * 0.12
	for s in turning:
		s[0].rotate_object_local(s[1], s[2] * delta * (0.35 + 1.1 * float(main.wind_strength if s[3] else 0.6)))
	for s in swinging:
		s[0].rotation.z = s[1] * sin(t * s[2] + s[0].position.x)
		s[0].rotation.x = s[1] * 0.6 * sin(t * s[2] * 0.83 + 1.0)
	_clocks(delta)
	for one in folk:
		_go_about(one, delta)
	houses.live(inside, lp, delta)
	if seated:
		_sit(delta)
	told_off = maxf(told_off - delta, 0.0)
	if main.player.attack_timer > 0.0 and told_off <= 0.0 and main.state == "play" and not busy:
		told_off = 9.0
		houses.tut(inside)


func _is_lamp(l: Variant) -> bool:
	return lamps.any(func(q): return q[0] == l)


func _see() -> void:
	## Take down whatever's between you and the inside.
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye: Vector3 = cam.global_position - ORIGIN
	for w in walls:
		w.n.visible = (eye - w.mid).dot(w.inward) > -0.15
	if lid != null:
		lid.visible = eye.y < high - 0.05


func _light() -> void:
	var pal: Dictionary = main.pal_now
	var env: Environment = main.env
	var night: float = main.night
	var grey: float = main.overcast
	var day := 1.0 - night
	var warm: Color = spec.get("air", Color(1.0, 0.90, 0.78))
	env.fog_density = 0.0
	env.ambient_light_color = Color(0.78, 0.84, 0.96).lerp(warm, 0.55).lerp(Color(0.80, 0.62, 0.52) * warm, night)
	env.ambient_light_energy = lerpf(0.43, 0.34, night) * float(spec.get("dim", 1.0)) * (1.0 - 0.15 * grey)
	env.adjustment_saturation = 1.06
	main.sun.light_energy *= float(spec.get("sun", 0.66)) * (1.0 - 0.5 * night)
	for l in lamps:
		l[0].light_energy = lerpf(l[1], l[2], clampf(maxf(night, grey * 0.6), 0.0, 1.0))
	if pal.has("mid"):
		for m in panes:
			m.set_shader_parameter("high", pal.mid)
			m.set_shader_parameter("low", (pal.hor as Color).darkened(0.12))
			m.set_shader_parameter("sea", (pal.shallow as Color).lerp(pal.deep, 0.5))
			m.set_shader_parameter("land", Color(0.30, 0.42, 0.34).lerp(Color(0.05, 0.07, 0.12), night))
			m.set_shader_parameter("night", night)
			m.set_shader_parameter("rain", main.rain)
			m.set_shader_parameter("warm", night)
	var dir: Vector3 = -(main.sun.global_transform.basis.z as Vector3).normalized()
	for s in shafts:
		var beam: MeshInstance3D = s[0]
		var into := dir.dot(s[2])
		var k := smoothstep(0.06, 0.35, into) * day * (1.0 - grey) * float(main.sun.light_energy)
		beam.visible = k > 0.01
		if not beam.visible:
			continue
		var side: Vector3 = Vector3.UP.cross(s[2]).normalized()
		var l: float = minf(float(s[1].y) / maxf(-dir.y, 0.12), 6.5)
		beam.transform = Transform3D(Basis(side * 1.06 * s[3], Vector3.UP * 1.18 * s[3], dir * l), s[1])
		var m: ShaderMaterial = beam.material_override
		m.set_shader_parameter("tint", main.sun.light_color)
		m.set_shader_parameter("strength", 0.105 * k)


func _clocks(delta: float) -> void:
	for q in ticks:
		match int(q[1]):
			0: q[0].rotation.z = float(main.tod) * TAU * 2.0
			1: q[0].rotation.z = float(main.tod) * TAU * 24.0
			2:
				q[2] += delta
				q[0].rotation.z = 0.16 * sin(q[2] * PI)
				if fmod(q[2], 1.0) < delta:
					main.sounds.at("tick%d" % (int(q[2]) % 2), q[0].global_position, -9.0, 16.0)
		if int(q[1]) < 2:
			# About the pin, not about their own middles.
			var h: MeshInstance3D = q[0]
			var c: Vector3 = h.get_meta("pin", h.position)
			h.set_meta("pin", c)
			h.position = c + Vector3(-sin(h.rotation.z), cos(h.rotation.z), 0) * float((h.mesh as BoxMesh).size.y) * 0.42


func _go_about(one: Dictionary, delta: float) -> void:
	var f: Node3D = one.f
	if not is_instance_valid(f) or not f.visible:
		return
	var p: Vector3 = main.player.global_position - ORIGIN - f.position
	var still: bool = one.get("act", "idle") in ["sit", "sleep", "lie", "knit", "drink", "play", "arm"]
	var want: float = one.yaw0
	if one.has("path"):
		_walk(one, f, delta)
		return
	if not still and Vector2(p.x, p.z).length() < 2.6:
		want = atan2(-p.x, -p.z)
	f.rotation.y = lerp_angle(f.rotation.y, want, clampf(4.0 * delta, 0.0, 1.0))
	var talking: bool = main.state == "dialog" and float(one.get("said", 0.0)) > 0.0
	if main.state != "dialog":
		one["said"] = 0.0
	f.animate(delta, one.get("act", "idle") if not talking or still else "idle", 0.0)
	if one.get("act", "idle") in ["sleep", "lie"]:
		return
	var j: Dictionary = f.rig.joints
	if talking:
		j["head"].rotation += Vector3(0.05 * sin(t * 8.0), 0.09 * sin(t * 2.3), 0.03 * sin(t * 3.7))
		if one.get("act", "idle") in ["idle", "sit"] and j.has("arm_r"):
			j["arm_r"].rotation += Vector3(0.30 + 0.20 * sin(t * 2.6), 0, 0.08)
			j["fore_r"].rotation += Vector3(0.45 + 0.22 * sin(t * 3.1), 0, 0)
		f.rig.pose()
	elif still and Vector2(p.x, p.z).length() < 3.6:
		# Whoever's sat down just looks round at you.
		var a := wrapf(atan2(-p.x, -p.z) - f.rotation.y, -PI, PI)
		one["turn"] = lerpf(float(one.get("turn", 0.0)), clampf(a, -0.95, 0.95) if absf(a) < 2.0 else 0.0, clampf(3.0 * delta, 0.0, 1.0))
		j["head"].rotation.y += one.turn
		f.rig.pose()


func _walk(one: Dictionary, f: Node3D, delta: float) -> void:
	var path: Array = one.path
	var to: Vector3 = path[int(one.get("leg", 0)) % path.size()] - f.position
	to.y = 0.0
	var p: Vector3 = main.player.global_position - ORIGIN - f.position
	var near := Vector2(p.x, p.z).length() < 1.5
	one["wait"] = maxf(float(one.get("wait", 0.0)) - delta, 0.0)
	if to.length() < 0.12:
		one["leg"] = int(one.get("leg", 0)) + 1
		one["wait"] = randf_range(1.0, 4.0)
	var go: bool = one.wait <= 0.0 and not near and main.state == "play" and to.length() >= 0.12
	if go:
		f.position += to.normalized() * minf(float(one.get("pace", 1.1)) * delta, to.length())
	var want: float = atan2(-to.x, -to.z) if go else (atan2(-p.x, -p.z) if near else float(one.yaw0))
	f.rotation.y = lerp_angle(f.rotation.y, want, clampf(6.0 * delta, 0.0, 1.0))
	f.animate(delta, "idle" if go or near else one.get("act", "idle"), float(one.get("pace", 1.1)) if go else 0.0)
	if one.has("ask"):
		one.ask.pos = f.global_position + Vector3(0, 0.8, 0)


func pack() -> Dictionary:
	return houses.pack()


func unpack(d: Dictionary) -> void:
	houses.unpack(d)
