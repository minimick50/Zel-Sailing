extends Node3D
## The Society for Falling Off Things. (Members: one. They'd like that to change.) There's a board
## at the top of eight of the hills, and a way down from each that doesn't involve the path: a wire,
## held up by balloons, and a wheel to hang off. Swing out for the rings on the way, and let go in
## time for the quoit at the bottom.

const Toon = preload("res://scripts/toon.gd")
const Join = preload("res://scripts/join.gd")
const Land = preload("res://scripts/land.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")

# tools/make_falls.py worked these out: [x, y, z] from the middle of the isle, and a 1 for a ring that's hung a long
# way out. The last is where you're meant to end up.
const WAYS := {
	"breezy": [[-2.6, 8.6, -19.0], [-9.7, 6.6, -14.4, 1], [-20.9, 6.4, -11.3], [-28.8, 4.0, -5.2], [-35.5, 0.5, -1.9]],
	"stone": [[3.3, 10.4, 22.3], [10.5, 7.7, 15.7], [15.7, 5.3, 8.9], [22.9, 3.2, 4.3, 1], [28.6, 3.3, -5.5], [32.4, 0.5, -8.7]],
	"gull": [[-22.4, 10.6, -18.3], [-13.5, 8.1, -21.9], [-2.8, 5.4, -20.7, 1], [7.2, 5.7, -16.1, 1], [17.4, 5.4, -18.3], [26.0, 3.1, -22.8], [28.1, 0.5, -26.4]],
	"hookspire": [[21.7, 11.9, -4.9], [13.4, 9.5, -10.3, 1], [9.0, 9.6, -18.8], [1.1, 7.4, -22.7, 1], [-5.7, 6.8, -31.3], [-9.4, 4.3, -41.0], [-15.7, 0.5, -46.7]],
	"ember": [[-20.5, 9.3, -18.5], [-17.7, 5.9, -6.8, 1], [-20.7, 6.6, 1.5], [-19.7, 4.1, 11.5, 1], [-23.6, 4.3, 19.3, 1], [-23.6, 3.7, 29.2], [-20.2, 0.5, 34.7]],
	"fort": [[31.2, 9.9, -12.6], [29.4, 7.2, -3.9, 1], [21.3, 7.1, 3.7], [13.5, 4.4, 7.2, 1], [9.8, 4.6, 15.4, 1], [2.3, 4.3, 20.2, 1], [-9.2, 4.0, 20.2], [-15.7, 0.5, 23.9]],
	"rimehold": [[-26.9, 20.0, -34.9], [-30.8, 16.4, -23.9], [-26.6, 14.1, -14.5], [-29.9, 10.8, -3.2, 1], [-24.7, 10.6, 7.7, 1], [-14.8, 9.9, 13.8], [-7.5, 6.1, 25.4, 1], [-10.0, 5.3, 36.2], [-19.4, 0.5, 44.0]],
	"mainland": [[-62.2, 34.2, -24.9], [-57.8, 31.2, -13.5], [-64.6, 27.6, -0.6], [-62.8, 24.3, 13.6], [-49.8, 20.7, 22.2, 1], [-43.6, 19.8, 35.9], [-48.4, 16.2, 47.1, 1], [-46.8, 15.8, 59.2], [-54.3, 11.6, 70.6, 1], [-49.7, 9.5, 83.1], [-34.7, 5.0, 88.1], [-27.0, 0.5, 96.1]],
}
# hill: what it's called, what each medal pays (the best only), whether it's for members
const HILLS := [
	{"id": "breezy", "name": "The Beginner's Regret", "pays": 40, "say": "Four rings. Everybody's first. Nobody's last, so far."},
	{"id": "stone", "name": "Off the Lid", "pays": 45, "say": "Straight out over the water. The toads watch."},
	{"id": "gull", "name": "What the Gulls Do", "pays": 55, "say": "They do it without the wire. They would."},
	{"id": "hookspire", "name": "One String", "pays": 65, "say": "It's a very good string."},
	{"id": "ember", "name": "Hot Air", "pays": 70, "say": "The hill breathes out half way down. Keep your feet up."},
	{"id": "fort", "name": "Unannounced Visit", "pays": 80, "say": "Right over head office. Don't wave. You'll need both hands."},
	{"id": "rimehold", "name": "Cold Feet", "pays": 110, "member": true, "say": "Eight rings, and it's blowing. Second thoughts, too late."},
	{"id": "mainland", "name": "The Long Goodbye", "pays": 150, "member": true, "say": "Eleven rings, and most of the Mainland. Our founder set the record. We never found him to tell him."},
]
const MEDALS := ["", "Bronze", "Silver", "Gold"]
const TINTS := [Color(0.5, 0.42, 0.34), Color(0.80, 0.50, 0.28), Color(0.82, 0.86, 0.90), Color(1.0, 0.80, 0.30)]
const WHEEL_AT := 3            # golds before they give you your own wheel
const NEAR := 1.35             # how close to the middle of a ring counts as having it
const HANG := 2.15             # from the wire to your hands, and the rest of you
const RAFT := 3.7
const BULL := 1.55
const CABLE_UP := 3.4          # the wire goes over the top of everything by this much

var main: Node
var best := {}                 # hill: 1 bronze, 2 silver, 3 gold
var wheel := false             # your own, and it's better than theirs
var told := false
var on := ""                   # the hill you're coming off
var top := Vector3.ZERO
var hoops: Array = []          # {node, mat, at, lift, done}
var raft: StaticBody3D
var got := 0
var next := 0
var aloft := 0.0
var t := 0.0
var boards := {}
var wires := {}                # hill: [the line, its length, points along it]
var wire := false              # you're on it
var s := 0.0
var v := 0.0
var lean := 0.0
var lean_v := 0.0
var pulley: Node3D


func build() -> void:
	for h in HILLS:
		var isl := _isle(h.id)
		if not isl.is_empty():
			_board(h, isl)
			_string_up(h, isl)


func _isle(key: String) -> Dictionary:
	for isl in main.islands:
		if isl.get("land", {}).get("key", "") == key:
			return isl
	return {}


static func info(id: String) -> Dictionary:
	for h in HILLS:
		if h.id == id:
			return h
	return {}


func golds() -> int:
	return best.values().filter(func(v): return int(v) >= 3).size()


func _start_of(isl: Dictionary) -> Vector3:
	## Beside the cairn, on the side you leave from.
	var w: Array = WAYS[isl.land.key][0]
	var look := Vector2(isl.land.look[0], isl.land.look[1])
	var out := (Vector2(w[0], w[2]) - look).normalized()
	var least := 99.0
	var pick := look + out
	for k in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5, 2.2, -2.2, 3.1]:
		for d in [1.7, 1.35]:
			var p: Vector2 = look + out.rotated(k) * d
			var steep := 0.12 * absf(k)
			for q in [Vector2(0.8, 0), Vector2(-0.8, 0), Vector2(0, 0.8), Vector2(0, -0.8)]:
				steep += absf(Land.y_at(isl.land, p.x + q.x, p.y + q.y) - Land.y_at(isl.land, p.x, p.y))
			if steep < least:
				least = steep
				pick = p
	return isl.pos + Vector3(pick.x, Land.y_at(isl.land, pick.x, pick.y), pick.y)


func _board(h: Dictionary, isl: Dictionary) -> void:
	var look := Vector2(isl.land.look[0], isl.land.look[1])
	var w: Array = WAYS[h.id][0]
	var out := (Vector2(w[0], w[2]) - look).normalized()
	var best_p := look
	var least := 99.0
	# Off to one side of the cairn, wherever it's flattest.
	for k in 12:
		var a := k * TAU / 12.0
		var p := look + Vector2(cos(a), sin(a)) * 2.3
		var steep := absf(Land.y_at(isl.land, p.x, p.y) - Land.y_at(isl.land, look.x, look.y)) + 0.35 * maxf(Vector2(cos(a), sin(a)).dot(out), 0.0) * 3.0
		if steep < least:
			least = steep
			best_p = p
	var at: Vector3 = isl.pos + Vector3(best_p.x, Land.y_at(isl.land, best_p.x, best_p.y) - 0.05, best_p.y)
	var n := Node3D.new()
	n.position = at
	add_child(n)
	n.rotation.y = atan2(look.x - best_p.x, look.y - best_p.y) + 0.5
	var wood := Color(0.42, 0.30, 0.21)
	Toon.add(n, Toon.model("sign_post"), wood, Vector3.ZERO).material_override = Toon.mat_surface(wood, 4)
	var face := Node3D.new()
	face.position = Vector3(0, 1.62, 0.13)
	n.add_child(face)
	Toon.add(face, Toon.box(Vector3(1.15, 0.92, 0.09)), Color(0.20, 0.36, 0.42), Vector3.ZERO)
	Toon.add(face, Toon.box(Vector3(1.27, 0.10, 0.12)), wood.lightened(0.1), Vector3(0, 0.49, 0))
	Toon.add(face, Toon.box(Vector3(1.27, 0.10, 0.12)), wood.lightened(0.1), Vector3(0, -0.49, 0))
	# The Society's arms: somebody, falling, looking pleased.
	var pale := Color(0.95, 0.90, 0.78)
	Toon.add(face, Toon.sphere(0.085, 14, 8), pale, Vector3(0.10, 0.19, 0.06), Vector3.ZERO, Vector3(1, 1, 0.3))
	for q in [[Vector3(0.0, 0.02, 0.06), 38.0, 0.30], [Vector3(-0.17, 0.10, 0.06), 100.0, 0.22], [Vector3(0.13, -0.06, 0.06), 160.0, 0.22], [Vector3(-0.17, -0.18, 0.06), 20.0, 0.24], [Vector3(-0.07, -0.22, 0.06), 62.0, 0.24]]:
		Toon.add(face, Toon.box(Vector3(0.055, q[2], 0.02)), pale, q[0], Vector3(0, 0, -q[1]))
	var pips: Array = []
	for i in 3:
		pips.append(Toon.add(face, Toon.sphere(0.055, 14, 8), TINTS[0], Vector3(0.40, 0.24 - i * 0.22, 0.05), Vector3.ZERO, Vector3(1, 1, 0.4)))
	boards[h.id] = pips
	_paint(h.id)
	main._collider(isl.body, at - isl.pos + Vector3(0, 0.8, 0), main._box_shape(Vector3(0.3, 1.6, 0.3)))
	main.add_interactable(at, 2.0, "E  Fall off this", ask.bind(h.id), func(): return on == "" and not main.player.in_boat and not main.player.riding)


func _paint(id: String) -> void:
	for i in 3:
		var has: bool = int(best.get(id, 0)) > i
		boards[id][i].material_override = Toon.unshaded(TINTS[i + 1]) if has else Toon.mat(TINTS[0])


# ---------------------------------------------------------------- the board

func ask(id: String) -> void:
	var h := info(id)
	var had := int(best.get(id, 0))
	if h.get("member", false) and not wheel:
		main.open_dialog("", ["THE SOCIETY FOR FALLING OFF THINGS\n\"%s\"" % h.name, "\"MEMBERS IN GOOD STANDING ONLY. After what happened to the last one.\"\n(Get gold on %d of the other hills first. You've %d.)" % [WHEEL_AT, golds()]])
		return
	var way: Array = WAYS[id]
	var pages := ["THE SOCIETY FOR FALLING OFF THINGS\n\"%s\"\n%s" % [h.name, h.say]]
	if not told:
		pages.append("RULES. One: hold on. Two: A and D swing you out, for the rings. W tucks your feet up, S drags them. Three: SPACE lets go. Four: do that over the quoit, not before. Five: there is no five, nobody's asked.")
	pages.append("%d rings, then the quoit.\nEvery ring and the middle of the quoit: gold.  Every ring, and on it at all: silver.  Most of either: bronze.%s" % [way.size() - 1, "" if had == 0 else "\n(You've had %s off this one.)" % MEDALS[had].to_lower()])
	main.open_dialog("", pages, ["Fall off", "Take the path"], func(c: int):
		if c == 0:
			told = true
			begin(id))


func begin(id: String) -> void:
	_clear()
	on = id
	var isl := _isle(id)
	top = _start_of(isl)
	var way: Array = WAYS[id]
	var line: Curve3D = wires[id][0]
	var long: float = wires[id][1]
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(id)
	var side := 1.0
	for i in way.size() - 1:
		# Hung out to one side, and then the other, and some of them a long way.
		var k: float = lerpf(0.14, 0.80, float(i) / maxf(way.size() - 2, 1))
		var far: float = 1.0 if way[i].size() > 3 else dice.randf_range(0.35, 0.72)
		if i == 0:
			far = 0.0
		side = -side
		var q := _on_wire(line, long * k, far * side)
		_hoop(q[0], q[1], far > 0.9)
	var last: Array = way[-1]
	_quoit(isl.pos + Vector3(last[0], 0, last[2]))
	got = 0
	next = 0
	aloft = 0.0
	var d: Vector3 = wires[id][0].sample_baked(6.0) - wires[id][0].sample_baked(0.0)
	main._teleport(top + Vector3.UP * 0.2, atan2(-d.x, -d.z))
	main.player.facing = Vector3(d.x, 0, d.z).normalized()
	wire = true
	s = 1.6
	v = 3.0
	lean = 0.0
	lean_v = 0.0
	if not is_instance_valid(pulley):
		pulley = Node3D.new()
		add_child(pulley)
		Beasts._scenery(pulley, "isle", DressScript.BASE, "ls_pulley", Vector3.ZERO, 0.0, 1.25, {})
	pulley.visible = true
	main.play_sfx("whirr")
	main.hud.show_message("A / D  Swing      W  Feet up      S  Drag them      SPACE  Let go", 3.4)
	_light()


func _hoop(at: Vector3, way: Vector3, lift: bool) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = at
	n.rotation.y = atan2(-way.x, -way.z)
	var tint := Color(0.45, 0.86, 1.0) if lift else Color(1.0, 0.78, 0.28)
	var mat := Toon.mat_unique(tint)
	Toon.add(n, Toon.torus(0.92, 1.12, 32, 8), tint, Vector3.ZERO, Vector3(90, 0, 0)).material_override = mat
	hoops.append({"node": n, "mat": mat, "tint": tint, "at": at, "lift": lift, "done": false})


func _quoit(at: Vector3) -> void:
	raft = StaticBody3D.new()
	raft.collision_layer = 1
	raft.collision_mask = 0
	add_child(raft)
	raft.global_position = at + Vector3(0, 0.30, 0)
	var cs := CollisionShape3D.new()
	cs.shape = main._cyl_shape(RAFT, 0.5)
	raft.add_child(cs)
	Toon.add(raft, Toon.cyl(RAFT, RAFT - 0.2, 0.5, 40), Color(0.52, 0.37, 0.24), Vector3.ZERO)
	var y := 0.255
	for q in [[RAFT - 0.15, Color(0.94, 0.89, 0.77)], [2.65, Color(0.80, 0.27, 0.22)], [BULL + 0.12, Color(0.94, 0.89, 0.77)], [0.62, Color(1.0, 0.78, 0.28)]]:
		Toon.add(raft, Toon.cyl(q[0], q[0], 0.02, 40), q[1], Vector3(0, y, 0))
		y += 0.012
	for k in 8:
		var a := k * TAU / 8.0
		Toon.add(raft, Toon.sphere(0.34, 14, 8), Color(0.86, 0.42, 0.24), Vector3(cos(a), 0, sin(a)) * (RAFT + 0.05) + Vector3(0, -0.08, 0))
	var pole := Toon.add(raft, Toon.cyl(0.04, 0.05, 3.4, 6), Color(0.45, 0.31, 0.20), Vector3(RAFT - 0.4, 1.7, 0))
	Toon.flag(pole, Vector2(1.2, 0.7), Color(0.20, 0.42, 0.48), Vector3(0, 1.3, 0), 0.0)


func _light() -> void:
	## The next one's bright. The rest can wait.
	for i in hoops.size():
		var h: Dictionary = hoops[i]
		h.node.visible = i >= next
		var k := 1.5 if i == next else (0.55 if i == next + 1 else 0.22)
		h.mat.set_shader_parameter("emission_color", Color(h.tint, k))


func _clear() -> void:
	on = ""
	if wire:
		wire = false
		main.player.velocity = Vector3.ZERO
	if is_instance_valid(pulley):
		pulley.visible = false
	for h in hoops:
		h.node.queue_free()
	hoops.clear()
	if is_instance_valid(raft):
		raft.queue_free()
	raft = null


# ---------------------------------------------------------------- on the way down

func _physics_process(delta: float) -> void:
	if on == "":
		return
	t += delta
	var p: CharacterBody3D = main.player
	if is_instance_valid(raft):
		raft.global_position.y = 0.30 + 0.06 * sin(t * 1.3)
	if p.in_boat or p.health <= 0 or main.in_cave or main.state == "title":
		_clear()
		return
	if main.state != "play":
		return
	if next < hoops.size():
		var beat := 1.0 + 0.045 * sin(t * 6.0)
		hoops[next].node.scale = Vector3.ONE * beat
	if wire:
		_ride(p, delta)
	var mid := p.global_position + Vector3.UP * 1.0
	for i in range(next, mini(next + 3, hoops.size())):
		var h: Dictionary = hoops[i]
		if mid.distance_to(h.at) < NEAR:
			_through(i)
			break
	if wire:
		aloft += delta
		return
	if (p.is_on_floor() or p.swimming) and on != "down":
		_land(p)


func _ride(p: CharacterBody3D, delta: float) -> void:
	var line: Curve3D = wires[on][0]
	var long: float = wires[on][1]
	var here := line.sample_baked(s)
	var way := (line.sample_baked(minf(s + 0.6, long)) - here).normalized()
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if p.controls_enabled else Vector2.ZERO
	v += (-way.y * 9.5 - 0.020 * v * v - (0.6 if input.y > -0.2 else 0.0) - (11.0 if input.y > 0.4 else 0.0)) * delta
	v = clampf(v, 3.6, 20.0)
	s += v * delta
	lean_v += (-15.0 * sin(lean) - 2.4 * lean_v + input.x * 19.0) * delta
	lean = clampf(lean + lean_v * delta, -1.35, 1.35)
	var q := _on_wire(line, minf(s, long), 0.0, lean)
	p.velocity = Vector3.ZERO
	p.global_position = (q[0] as Vector3) - Vector3.UP * 1.0
	var flat := (way * Vector3(1, 0, 1)).normalized()
	p.facing = flat
	main.cam_rig.yaw = lerp_angle(main.cam_rig.yaw, atan2(-flat.x, -flat.z), clampf(3.0 * delta, 0.0, 1.0))
	pulley.global_position = line.sample_baked(minf(s, long))
	pulley.rotation = Vector3(0, atan2(-flat.x, -flat.z), -lean)
	if fmod(t, 0.16) < delta:
		main.spawn_burst(pulley.global_position, Color(1.0, 0.85, 0.5), 2, 0.04)
	if Input.is_action_just_pressed("jump") and aloft > 0.4 or s >= long - 0.4:
		wire = false
		pulley.visible = false
		p.velocity = way * v * (0.9 if s < long - 0.4 else 0.15)
		p.clear_buffers()
		main.play_sfx("swing")


func _on_wire(line: Curve3D, along: float, out: float, angle := INF) -> Array:
	## Where somebody's middle would be, hanging off it there and swung out by that much. And which way they'd be going.
	var here := line.sample_baked(along)
	var way := (line.sample_baked(minf(along + 0.8, line.get_baked_length())) - line.sample_baked(maxf(along - 0.8, 0.0))).normalized()
	var side := way.cross(Vector3.UP).normalized()
	var a := angle if angle != INF else out * 0.92
	return [here + (Vector3.DOWN * cos(a) + side * sin(a)) * (HANG + 0.1), way]


func _string_up(h: Dictionary, isl: Dictionary) -> void:
	## The wire, and what's holding it up. It was balloons or digging.
	var way: Array = WAYS[h.id]
	var line := Curve3D.new()
	line.bake_interval = 0.5
	var pts: Array = [_start_of(isl) + Vector3.UP * 3.1]
	for i in way.size():
		var q: Vector3 = isl.pos + Vector3(way[i][0], way[i][1] + CABLE_UP, way[i][2])
		q.y = minf(q.y, pts[-1].y - 0.25)
		if i == way.size() - 1:
			q.y = clampf(pts[-1].y - 0.8, 4.4, 5.6)
			var on_: Vector3 = ((q - pts[-1]) * Vector3(1, 0, 1)).normalized()
			pts.append(q)
			q = q + on_ * 7.0 - Vector3.UP * 0.3
		pts.append(q)
	for i in pts.size():
		var a: Vector3 = pts[maxi(i - 1, 0)]
		var b: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		var d: Vector3 = (b - a) * 0.16
		line.add_point(pts[i], -d, d)
	var long := line.get_baked_length()
	wires[h.id] = [line, long]
	var m := ImmediateMesh.new()
	var run: Array = []
	var k := 0.0
	while k < long:
		run.append(line.sample_baked(k))
		k += 1.6
	run.append(line.sample_baked(long))
	main.rope._tube(m, run, 0.045)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = main.rope._stuff()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 260.0
	add_child(mi)
	var up := Node3D.new()      # everything holding it up, to be made into one thing
	add_child(up)
	var tints := [Color(0.84, 0.30, 0.24), Color(0.95, 0.76, 0.34), Color(0.24, 0.50, 0.56), Color(0.93, 0.88, 0.76)]
	for i in range(1, pts.size() - 1):
		var n := Node3D.new()
		n.position = pts[i]
		up.add_child(n)
		n.set_meta("fixed", true)
		for g in 3:
			var off := Vector3(cos(g * TAU / 3.0 + i), 0, sin(g * TAU / 3.0 + i)) * 0.62
			var ball := Toon.add(n, Toon.sphere(0.72, 16, 9), tints[(i + g) % 4], off + Vector3.UP * (2.3 + 0.35 * g), Vector3.ZERO, Vector3(1, 1.22, 1))
			ball.visibility_range_end = 260.0
			Toon.add(n, Toon.cyl(0.012, 0.012, 1.7, 4), Color(0.86, 0.76, 0.52), off * 0.5 + Vector3.UP * 0.85, Vector3(rad_to_deg(off.z * 0.35), 0, -rad_to_deg(off.x * 0.35)))
	var post: Vector3 = pts[0]
	for k2 in [-1.0, 1.0]:
		var wood := Color(0.44, 0.32, 0.22)
		var d0: Vector3 = ((pts[1] - pts[0]) * Vector3(1, 0, 1)).normalized().cross(Vector3.UP)
		Toon.add(up, Toon.cyl(0.07, 0.10, 3.6, 7), wood, post + d0 * 0.75 * k2 - Vector3.UP * 1.6, Vector3(rad_to_deg(d0.z * 0.18 * k2), 0, -rad_to_deg(-d0.x * 0.18 * k2)))
	Join.run(up, [], 400.0, 600)


func _through(i: int) -> void:
	var h: Dictionary = hoops[i]
	h.done = true
	got += 1
	next = i + 1
	main.play_sfx("chime")
	main.spawn_burst(h.at, h.tint, 18, 0.14)
	main.hitmarks.shout("%d of %d" % [got, hoops.size()], h.at + Vector3.UP * 0.6)
	_light()


func _land(p: CharacterBody3D) -> void:
	var id := on
	var h := info(id)
	var all := got == hoops.size()
	var off := 99.0
	if is_instance_valid(raft) and p.is_on_floor():
		off = Vector2(p.global_position.x - raft.global_position.x, p.global_position.z - raft.global_position.z).length()
	var hit := off < RAFT + 0.4
	var medal := 0
	if all and off < BULL + 0.15:
		medal = 3
	elif all and hit:
		medal = 2
	elif hit or got >= ceili(hoops.size() * 0.6):
		medal = 1
	var had := int(best.get(id, 0))
	var line := "%d of %d rings, and %s" % [got, hoops.size(), "right in the middle" if off < BULL + 0.15 else "on the quoit" if hit else "in the drink" if p.swimming else "on the ground, which is what you were trying to avoid"]
	if medal > had:
		best[id] = medal
		var pay := 0
		for m in range(had + 1, medal + 1):
			pay += int(h.pays * [0.0, 0.5, 0.7, 1.0][m])
		main.glass += pay
		main.play_sfx("win" if medal == 3 else "chime")
		main.hud.show_card("%s: %s" % [h.name, MEDALS[medal]], line.left(1).to_upper() + line.substr(1) + ".", "+%d doubloons      Golds  %d of %d" % [pay, golds(), HILLS.size()])
		_paint(id)
		_standing()
		main.save_game()
	else:
		main.play_sfx("chime" if medal > 0 else "splash")
		main.hud.show_message("%s.%s" % [line.left(1).to_upper() + line.substr(1), "" if medal == 0 else "  %s again." % MEDALS[medal]], 3.0)
	var where := top
	var yaw: float = main.cam_rig.yaw
	next = 0
	on = "down"
	get_tree().create_timer(1.6 if medal <= had else 3.4).timeout.connect(func():
		if on != "down":
			return
		if main.state != "play" or p.in_boat or p.health <= 0:
			_clear()
			return
		main.open_dialog("", ["A bell rings, up at the top, and a basket comes down on a rope."], ["Up again", "Stay down here"], func(c: int):
			_clear()
			if c == 0:
				main._teleport(where + Vector3.UP * 0.3, yaw)
				begin.call_deferred(id)))


func _standing() -> void:
	## What three golds get you, and what all of them do.
	if golds() >= WHEEL_AT and not wheel:
		wheel = true
		get_tree().create_timer(3.0).timeout.connect(func():
			main.hud.toast("Members: 2.  The Society gives you your own WHEEL. It goes on any rope you've tied, and you go along it half as fast again.", "quest", 11.0))
	if golds() == HILLS.size():
		main.glass += 300
		main.might.earn(8, "the Society for Falling Off Things")
		get_tree().create_timer(3.0).timeout.connect(func():
			main.hud.toast("You're the new president of the Society for Falling Off Things. +300 doubloons. There's a chain of office. It's heavy. They want you to wear it on the way down.", "quest", 9.0))


func pack() -> Dictionary:
	return {"best": best, "wind": wheel, "told": told}


func unpack(d: Dictionary) -> void:
	best = {}
	var b: Variant = d.get("best", {})
	if typeof(b) == TYPE_DICTIONARY:
		for h in HILLS:
			if b.has(h.id):
				best[h.id] = clampi(int(b[h.id]), 1, 3)
	wheel = bool(d.get("wind", false)) or golds() >= WHEEL_AT
	told = bool(d.get("told", false))
	for id in boards:
		_paint(id)
