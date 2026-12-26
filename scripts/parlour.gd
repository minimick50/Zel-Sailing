extends CanvasLayer
## Games people play indoors: three darts each, watching somebody else's oven, and arm wrestling.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Kit = preload("res://scripts/hud_kit.gd")

const THROWS := 3
const FAR := 2.75              # from the line to the board
const BAKES := [1.0, 1.35, 1.75]
const READY := 3.0             # when they're done, and when they're done for
const SPOILT := 4.3
const PULL := [0.17, 0.22, 0.27]
const TABLE := Vector3(-4.58, 0.89, 0.35)

var main: Node
var r: Node3D
var board: Control
var cam: Camera3D
var game := ""
var t := 0.0
var done := Callable()
var props: Array = []
# darts
var aim := Vector2.ZERO
var off := Vector2.ZERO
var mine: Array = []
var his: Array = []
var turn := "you"
var flying: Node3D
var from := Vector3.ZERO
var to := Vector3.ZERO
var flown := 0.0
var rest := 0.0
var stake := 0
var say := ""
# the oven
var tray: MeshInstance3D
var batch := 0
var good := 0
var burnt := 0
var heat := 0.0
var out_t := -1.0
# the arm
var arm := 0.5
var level := 0
var pull := 0.2
var surge := 0.0
var held := 0.0
var fists: Node3D              # where they are
var inga: Node3D
var inga_at := Vector3.ZERO


func _ready() -> void:
	layer = 6
	process_priority = 40          # after everybody's been posed, so there's two people who can be posed again
	board = Control.new()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.draw.connect(_draw_board)
	add_child(board)
	visible = false


func _start(what: String, then: Callable) -> void:
	game = what
	done = then
	t = 0.0
	rest = 0.0
	say = ""
	visible = true
	r.busy = true
	main.player.controls_enabled = false
	main.player.clear_buffers()
	main.player.velocity = Vector3.ZERO
	main.hud.set_prompt("")
	main.hud.visible = false


func stop() -> void:
	if game == "":
		return
	if game == "wrestle":
		# Off the bench, whoever won.
		main.player.sat_down = false
		if is_instance_valid(inga): inga.position = inga_at
		inga = null
		if r.inside == "hall":
			main.player.global_position = r.ORIGIN + Vector3(-6.3, 0.1, 1.2)
	game = ""
	visible = false
	r.busy = false
	main.player.controls_enabled = true
	main.player.input_lock = 0.25
	main.player.clear_buffers()
	for p in props:
		if is_instance_valid(p):
			p.queue_free()
	props.clear()
	if is_instance_valid(cam):
		cam.queue_free()
		main.cam_rig.cam.make_current()
	cam = null
	main.hud.visible = true


func _look_from(at: Vector3, look: Vector3, fov: float) -> void:
	cam = Camera3D.new()
	cam.fov = fov
	r.add_child(cam)
	cam.look_at_from_position(r.ORIGIN + at, r.ORIGIN + look)
	cam.make_current()


func _finish(args: Array) -> void:
	var then := done
	stop()
	if then.is_valid():
		then.callv(args)


func _input(event: InputEvent) -> void:
	if game == "darts" and event is InputEventMouseMotion:
		aim += Vector2(event.relative.x, -event.relative.y) * 0.0011


func _process(delta: float) -> void:
	if game == "":
		return
	if main.state != "play" or main.player.health <= 0:
		stop()
		return
	t += delta
	board.queue_redraw()
	if t > 0.4 and Input.is_action_just_pressed("roll"):
		# Changed your mind.
		if game == "darts" and stake > 0:
			main.glass += stake
		stop()
		return
	call("_play_" + game, delta)


func _go() -> bool:
	return Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("jump")


# ---------------------------------------------------------------- darts

func darts(bet: int, then: Callable) -> void:
	_start("darts", then)
	stake = bet
	main.glass -= bet
	mine = []
	his = []
	turn = "you"
	aim = Vector2(0.12, -0.16)
	var b: Vector3 = _board()
	_look_from(b + Vector3(-FAR + 0.35, 0.06, 0.14), b, 26.0)
	main.player.global_position = r.ORIGIN + Vector3(b.x - FAR - 0.2, 0.05, b.z + 0.9)
	main.player.facing = Vector3.RIGHT


func _board() -> Vector3:
	return r.on(1, r.houses.BOARD.x, r.houses.BOARD.y, 0.0)


static func worth(at: Vector2) -> Array:
	## [points, what to say about it]
	var d := at.length()
	if d <= 0.036:
		return [50, "BULL!"]
	if d <= 0.080:
		return [25, "Twenty-five."]
	if d > 0.297:
		return [0, "The wall." if d < 0.55 else "That's somebody's pint."]
	var white := int(floor(atan2(at.x, at.y) / TAU * 12.0 + 0.5)) % 2 == 0
	var n := 10 if white else 5
	if d >= 0.148 and d <= 0.174:
		return [n * 3, "Treble!"]
	if d >= 0.268:
		return [n * 2, "Double."]
	return [n, str(n) + "."]


func wander(at: float) -> Vector2:
	## Your hand. It's got its own ideas.
	var k := 1.0 + 0.25 * mine.size()
	return Vector2(0.105 * sin(at * 1.9) + 0.045 * sin(at * 3.3 + 1.0), 0.095 * cos(at * 1.5) + 0.050 * sin(at * 2.7)) * k


func _play_darts(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down") + Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	aim += Vector2(stick.x, -stick.y) * 0.45 * delta
	aim = aim.limit_length(0.5)
	off = aim + wander(t)
	if flying != null:
		flown += delta / 0.24
		flying.global_position = r.ORIGIN + from.lerp(to, minf(flown, 1.0)) + Vector3.UP * 0.10 * sin(minf(flown, 1.0) * PI)
		if flown >= 1.0:
			_landed()
		return
	rest -= delta
	if rest > 0.0:
		return
	if mine.size() >= THROWS and his.size() >= THROWS:
		_finish([_sum(mine), _sum(his), stake])
		return
	if turn == "you":
		if t > 0.5 and _go():
			_throw(off + Vector2(randfn(0.0, 0.010), randfn(0.0, 0.010)))
	else:
		# He's good. He isn't as good as he says.
		_throw(Vector2(randfn(0.0, 0.105), randfn(0.0, 0.105)))


func _throw(at: Vector2) -> void:
	var b: Vector3 = _board()
	flying = Node3D.new()
	r.room.add_child(flying)
	props.append(flying)
	Beasts._scenery(flying, "room", r.PAINT, "rm_dart", Vector3.ZERO, 0.0, 1.15, {9: Color(0.24, 0.46, 0.62)} if turn == "you" else {})
	# Its point goes first, which is most of the skill.
	flying.rotation.y = -PI * 0.5
	flown = 0.0
	to = b + Vector3(-0.055, at.y, at.x)
	from = b + Vector3(-FAR + 0.6, -0.12, at.x * 0.4 + (0.10 if turn == "you" else -0.5))
	flying.set_meta("at", at)
	main.sounds.at("whip", r.ORIGIN + from, -4.0)


func _landed() -> void:
	var q := worth(flying.get_meta("at"))
	say = q[1]
	flying.global_position = r.ORIGIN + to
	flying.rotation.z = randf_range(-0.2, 0.2)
	flying = null
	main.sounds.at("dart" if q[0] > 0 else "wood0", r.ORIGIN + to, 3.0)
	if q[0] >= 25:
		main.play_sfx("chime")
	rest = 0.75
	if turn == "you":
		mine.append(q[0])
		if mine.size() >= THROWS:
			turn = "him"
			rest = 1.3
	else:
		his.append(q[0])
		rest = 1.0 if his.size() < THROWS else 1.7


static func _sum(a: Array) -> int:
	return a.reduce(func(x, y): return x + y, 0)


# ---------------------------------------------------------------- the oven

func buns(then: Callable) -> void:
	_start("buns", then)
	batch = 0
	good = 0
	burnt = 0
	_in()
	var m: Transform3D = r.houses.bits.mouth
	_look_from(m * Vector3(-0.30, 1.42, -2.95), m * Vector3(0.0, 1.06, -1.05), 34.0)
	main.player.global_position = r.ORIGIN + (m * Vector3(1.15, 0.05, -1.75))
	main.player.facing = -(m.basis * Vector3(0, 0, -1))


func _in() -> void:
	heat = 0.0
	out_t = -1.0
	say = ["In they go. Take them out when they're GOLD. Not before. Not much after.", "Second lot. It's hotter in there now.", "Last lot. It's very hot in there now. It's sort of singing."][batch]
	var m: Transform3D = r.houses.bits.mouth
	tray = r.put("rm_buns", m * Vector3(0.0, 0.955, -1.12), m.basis.get_euler().y, 0.80, {0: Color(0.96, 0.90, 0.74)})
	tray.material_override = tray.material_override.duplicate()
	props.append(tray)
	main.sounds.at("tray", r.ORIGIN + tray.position, 0.0)


static func bake(h: float) -> Color:
	var raw := Color(0.90, 0.85, 0.72)
	var gold := Color(0.74, 0.44, 0.17)
	var c := raw.lerp(Color(0.88, 0.72, 0.46), smoothstep(0.8, READY - 0.3, h)).lerp(gold, smoothstep(READY - 0.3, READY + 0.1, h))
	return c.lerp(Color(0.11, 0.08, 0.08), smoothstep(SPOILT - 0.35, SPOILT + 0.5, h))


func _play_buns(delta: float) -> void:
	if out_t >= 0.0:
		out_t += delta
		tray.position = tray.position.lerp(r.houses.bits.mouth * Vector3(0.0, 1.02, -1.60), clampf(delta * 7.0, 0.0, 1.0))
		if out_t > 1.7:
			tray.visible = false
			batch += 1
			if batch >= BAKES.size():
				_finish([good, burnt])
			else:
				_in()
		return
	heat += delta * BAKES[batch]
	var cols: Array = tray.material_override.get_shader_parameter("pal")
	cols = cols.duplicate()
	cols[0] = bake(heat)
	tray.material_override.set_shader_parameter("pal", cols)
	if heat > SPOILT and fmod(t, 0.16) < delta:
		main.spawn_burst(r.ORIGIN + tray.position + Vector3.UP * 0.15, Color(0.25, 0.23, 0.24), 3, 0.12)
	if t > 0.5 and _go() or heat > SPOILT + 1.6:
		out_t = 0.0
		main.sounds.at("tray", r.ORIGIN + tray.position, 2.0)
		if heat < READY:
			say = "Dough. Warm dough. It looks at you."
		elif heat <= SPOILT:
			good += 1
			say = ["Gold! Listen to them crackle.", "GOLD. That's a fiddle, that is.", "Gold! Hobb's put his hand over his mouth."][batch]
			main.play_sfx("chime")
		else:
			burnt += 1
			say = "That's not gold. That's what's left when you've burnt gold."


# ---------------------------------------------------------------- the arm

func wrestle(how_hard: int, then: Callable, lost := 0) -> void:
	_start("wrestle", then)
	level = clampi(how_hard, 0, PULL.size() - 1)
	pull = PULL[level] * maxf(pow(0.88, lost), 0.45)
	arm = 0.5
	surge = 0.0
	held = 0.0
	say = ["\"Ready? Go. I've started.\"", "\"I'm going to breathe IN this time.\"", "\"Right.\""][level]
	_look_from(Vector3(-4.42, 2.10, 2.75), Vector3(-4.58, 1.04, 0.25), 38.0)
	main.player.global_position = r.ORIGIN + TABLE * Vector3(1, 0, 1) + Vector3(-0.70, 0.10, 0)
	main.player.facing = Vector3.RIGHT
	main.player.sat_down = true
	fists = Node3D.new()
	fists.position = TABLE
	r.room.add_child(fists)
	props.append(fists)
	for one in r.folk:
		if one.name == "Big Inga":
			inga = one.f
			inga_at = inga.position
			inga.position.x = TABLE.x + 0.70         # she pulls her bench in
	_lock()


func _lock() -> void:
	## Elbows on the table, and hold hands. It leans the way it's going, and so do they.
	var p: Node3D = main.player
	var mid: Vector3 = r.ORIGIN + TABLE
	var over := lerpf(1.10, -1.10, arm)           # which way it's gone over: away from the camera's yours
	var hands := mid + Vector3(0, 0.045 + 0.20 * cos(over), 0.215 * sin(over))
	var shake := 0.006 * sin(t * 31.0) + 0.004 * sin(t * 47.0)
	hands.z += shake
	var losing := 1.0 - arm
	# (The table won't let you any nearer than your elbows, so it's only what you see that leans over it.)
	p.body_root.position = Vector3(0, -0.20, -(TABLE.x - 0.60 + r.ORIGIN.x - p.global_position.x))
	_brace(p.rig, 0.52 + 0.05 * sin(t * 1.3), -0.30 * (arm - 0.5), hands + Vector3(-0.045, 0, 0.020), mid + Vector3(-0.22, 0.045, -0.24), 0.20 + 0.25 * losing)
	if is_instance_valid(inga):
		_brace(inga.rig, 0.46 + 0.05 * sin(t * 1.1 + 1.0), 0.24 * (arm - 0.5), hands + Vector3(0.050, 0.004, -0.020), mid + Vector3(0.24, 0.045, 0.26), 0.10 + 0.20 * arm)


func _brace(rig: Node3D, lean: float, twist: float, right: Vector3, left: Vector3, strain: float) -> void:
	var j: Dictionary = rig.joints
	j["hips"].quaternion = Quaternion.from_euler(Vector3(-lean, 0, 0))
	for q in [["leg_l", -0.12], ["leg_r", 0.12]]:
		j[q[0]].quaternion = Quaternion.from_euler(Vector3(1.40 + lean, 0, q[1]))
	j["chest"].quaternion = Quaternion.from_euler(Vector3(-lean * 0.55, twist * 0.6, twist))
	j["head"].quaternion = Quaternion.from_euler(Vector3(lean * 1.15 - strain * 0.4, -twist * 0.5, -twist * 0.6 + 0.03 * sin(t * 23.0) * strain))
	for q in [["r", right, Vector3(0.35, -1.0, 0.10)], ["l", left, Vector3(1.0, -0.35, 0.25)]]:
		var to: Array = rig.reach(q[0], rig.to_parent("arm_" + q[0], q[1]), q[2])
		j["arm_" + q[0]].quaternion = to[0]
		j["fore_" + q[0]].quaternion = to[1]
	j["hand_r"].quaternion = Quaternion.from_euler(Vector3(0.55, 0, 0.0))
	j["hand_l"].quaternion = Quaternion.from_euler(Vector3(-0.35, 0, 0))
	rig.pose()


func _play_wrestle(delta: float) -> void:
	surge = 0.5 + 0.5 * sin(t * 1.7) * sin(t * 0.63 + 1.0)
	arm -= pull * (0.55 + 0.9 * surge) * delta
	var push := 0.0
	if t > 0.3 and _go():
		push += 0.052
	if Input.is_action_pressed("interact") or Input.is_action_pressed("attack"):
		# Holding on counts for something. It's about as good as four a second.
		held += delta
		if held > 0.25:
			held -= 0.25
			push += 0.050
	else:
		held = 0.0
	if push > 0.0:
		arm += push
		if randf() < 0.3:
			main.sounds.at("creak%d" % (randi() % 3), r.ORIGIN + fists.position, -8.0)
	arm = clampf(arm, 0.0, 1.0)
	_lock()
	if t > 2.5:
		say = "\"Hff.\"" if arm > 0.72 else ("\"Is that all of it? Is there more arm?\"" if arm < 0.30 else "")
	if arm <= 0.0 or arm >= 1.0:
		main.sounds.at("wood2", r.ORIGIN + fists.position, 6.0)
		main.play_sfx("clang")
		_finish([arm >= 1.0])


# ---------------------------------------------------------------- what's on the glass

func _draw_board() -> void:
	if game == "":
		return
	var z := board.get_viewport_rect().size
	if say != "":
		var w := Kit.width(say, 26, Kit.TITLE) + 60.0
		Kit.panel(board, "card", Rect2(z.x * 0.5 - w * 0.5, z.y - 118.0, w, 54.0))
		_put(Vector2(z.x * 0.5, z.y - 82.0), say, 26, Kit.PARCH, 0.5, Kit.TITLE)
	match game:
		"darts":
			_tally(Vector2(34, 40), "You", mine)
			_tally(Vector2(z.x - 234, 40), "Jem", his)
			if turn == "you" and flying == null and rest <= 0.0:
				var b: Vector3 = _board()
				var at := cam.unproject_position(r.ORIGIN + b + Vector3(-0.06, off.y, off.x))
				board.draw_arc(at, 17.0, 0, TAU, 32, Color(0.10, 0.06, 0.04, 0.75), 6.0, true)
				board.draw_arc(at, 17.0, 0, TAU, 32, Color(1.0, 0.86, 0.48), 2.6, true)
				for k in 4:
					var d := Vector2.RIGHT.rotated(k * PI * 0.5)
					board.draw_line(at + d * 11.0, at + d * 25.0, Color(1.0, 0.86, 0.48), 2.4, true)
			_hint("Throw", z)
		"buns":
			for k in BAKES.size():
				var c := Vector2(z.x * 0.5 + (k - 1) * 46.0, 52.0)
				board.draw_circle(c, 17.0, Color(0.10, 0.06, 0.04, 0.8))
				board.draw_circle(c, 13.0, Color(0.90, 0.58, 0.20) if k < good else Color(0.34, 0.26, 0.20))
			_hint("Take them out", z)
		"wrestle":
			var bar := Rect2(z.x * 0.5 - 230.0, 58.0, 460.0, 26.0)
			Kit.panel(board, "card", bar.grow(12.0))
			board.draw_rect(bar, Color(0.62, 0.20, 0.16))
			board.draw_rect(Rect2(bar.position, Vector2(bar.size.x * arm, bar.size.y)), Color(0.24, 0.56, 0.62))
			board.draw_rect(Rect2(bar.position.x + bar.size.x * arm - 4.0, bar.position.y - 6.0, 8.0, bar.size.y + 12.0), Color(1.0, 0.90, 0.60))
			_put(Vector2(bar.position.x, 44.0), "You", 24, Kit.PARCH, 0.0, Kit.TITLE)
			_put(Vector2(bar.end.x, 44.0), "Big Inga", 24, Kit.PARCH, 1.0, Kit.TITLE)
			_hint("Push!", z)


func _tally(at: Vector2, who: String, got: Array) -> void:
	Kit.panel(board, "card", Rect2(at, Vector2(200, 96)))
	_put(at + Vector2(16, 32), who, 25, Kit.PARCH, 0.0, Kit.TITLE)
	_put(at + Vector2(184, 34), str(_sum(got)), 30, Color(1.0, 0.86, 0.48), 1.0, Kit.TITLE)
	for k in THROWS:
		_put(at + Vector2(38 + 62 * k, 74), str(got[k]) if k < got.size() else "-", 24, Kit.PARCH if k < got.size() else Color(0.6, 0.55, 0.5), 0.5)


func _put(at: Vector2, s: String, size: int, c: Color, side := 0.5, font: Font = Kit.BODY) -> void:
	## side: how much of it goes to the left of where you said.
	Kit.text(board, at - Vector2(Kit.width(s, size, font) * side, 0), s, size, c, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font)


func _hint(what: String, z: Vector2) -> void:
	var bits := [[main.KeyNames.one("E", false), what], [main.KeyNames.one("Shift", false), "Give up"]]
	var w := -30.0
	for b in bits: w += Kit.key_width(b[0]) + 9.0 + Kit.width(b[1], 21) + 30.0
	var at := Vector2((z.x - w) * 0.5, z.y - 52.0)
	Kit.strip(board, Rect2(at.x - 56, at.y - 6.5, w + 112, 40))
	for b in bits:
		Kit.key(board, at, b[0], Color.WHITE, main.KeyNames.pad)
		Kit.key_text(board, at, b[0])
		at.x += Kit.key_width(b[0]) + 9.0
		Kit.text(board, at + Vector2(0, 20.5), b[1], 21, Kit.PARCH)
		at.x += Kit.width(b[1], 21) + 30.0
