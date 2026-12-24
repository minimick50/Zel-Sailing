extends Node3D
## The Society for Falling Off Things. (Members: one. They'd like that to change.) There's a board
## at the top of eight of the hills, and a way down from each that doesn't involve the path: off
## the edge under the Feather Cape, through the hoops, and on to the quoit at the bottom.

const Toon = preload("res://scripts/toon.gd")
const Land = preload("res://scripts/land.gd")

# tools/make_falls.py worked these out: [x, y, z] from the middle of the isle, and a 1 if that hoop throws you upward.
# The last is where you're meant to end up.
const WAYS := {
	"breezy": [[-2.6, 8.6, -19.0], [-9.7, 6.6, -14.4, 1], [-20.9, 6.4, -11.3], [-28.8, 4.0, -5.2], [-35.5, 0.5, -1.9]],
	"stone": [[3.3, 10.4, 22.3], [10.5, 7.7, 15.7], [15.7, 5.3, 8.9], [22.9, 3.2, 4.3, 1], [28.6, 3.3, -5.5], [32.4, 0.5, -8.7]],
	"gull": [[-22.4, 10.6, -18.3], [-13.5, 8.1, -21.9], [-2.8, 5.4, -20.7, 1], [7.2, 5.7, -16.1, 1], [17.4, 5.4, -18.3], [26.0, 3.1, -22.8], [28.1, 0.5, -26.4]],
	"hookspire": [[21.7, 11.9, -4.9], [13.4, 9.5, -10.3, 1], [9.0, 9.6, -18.8], [1.1, 7.4, -22.7, 1], [-8.3, 7.0, -30.7], [-13.0, 4.3, -39.7], [-14.6, 0.5, -48.2]],
	"ember": [[-20.5, 9.3, -18.5], [-17.7, 5.9, -6.8, 1], [-20.7, 6.6, 1.5], [-19.7, 4.1, 11.5, 1], [-23.6, 4.3, 19.3, 1], [-23.6, 3.7, 29.2], [-20.2, 0.5, 34.7]],
	"fort": [[28.0, 9.2, -9.7], [20.4, 6.8, -2.3], [10.7, 4.2, -0.9, 1], [2.2, 4.5, -7.0, 1], [-6.4, 4.3, -9.5, 1], [-14.7, 4.8, -6.1, 1], [-21.9, 4.3, 1.6], [-30.7, 0.5, 2.5]],
	"rimehold": [[-23.8, 19.7, -31.6], [-26.9, 16.8, -20.7, 1], [-19.1, 16.0, -8.3, 1], [-23.0, 15.0, 4.5], [-33.3, 11.6, 12.7], [-33.7, 8.5, 23.8, 1], [-41.6, 7.4, 30.8], [-54.0, 4.3, 29.0], [-61.8, 0.5, 33.0]],
	"mainland": [[-62.2, 34.2, -24.9], [-57.8, 31.2, -13.5], [-64.6, 27.6, -0.6], [-62.8, 24.3, 13.6], [-49.8, 20.7, 22.2, 1], [-43.6, 19.8, 35.9], [-48.4, 16.2, 47.1, 1], [-46.8, 15.8, 59.2], [-54.3, 11.6, 70.6, 1], [-49.7, 9.5, 83.1], [-34.7, 5.0, 88.1], [-27.0, 0.5, 96.1]],
}
# hill: what it's called, what each medal pays (the best only), whether it's for members
const HILLS := [
	{"id": "breezy", "name": "The Beginner's Regret", "pays": 40, "say": "Four hoops. Everybody's first. Nobody's last, so far."},
	{"id": "stone", "name": "Off the Lid", "pays": 45, "say": "Straight out over the water. The toads watch."},
	{"id": "gull", "name": "What the Gulls Do", "pays": 55, "say": "They make it look easy. They've had practice, and they're gulls."},
	{"id": "hookspire", "name": "No Strings", "pays": 65, "say": "Everybody else gets off this hill with a hook and a rope. Imagine."},
	{"id": "ember", "name": "Hot Air", "pays": 70, "say": "The hill breathes out. Three of these hoops know about it."},
	{"id": "fort", "name": "Unannounced Visit", "pays": 80, "say": "Right over the pirates' heads. Don't wave. You'll need both hands."},
	{"id": "rimehold", "name": "Cold Feet", "pays": 110, "member": true, "say": "Eight hoops, and it's blowing. Second Wind recommended. Second thoughts, too late."},
	{"id": "mainland", "name": "The Long Goodbye", "pays": 150, "member": true, "say": "Eleven hoops, and most of the Mainland. Our founder set the record. We never found him to tell him."},
]
const MEDALS := ["", "Bronze", "Silver", "Gold"]
const TINTS := [Color(0.5, 0.42, 0.34), Color(0.80, 0.50, 0.28), Color(0.82, 0.86, 0.90), Color(1.0, 0.80, 0.30)]
const WIND_AT := 3             # golds before they show you the trick
const LIFT := 13.4
const NEAR := 2.55             # how close to the middle of a hoop counts as through it
const RAFT := 3.7
const BULL := 1.55

var main: Node
var best := {}                 # hill: 1 bronze, 2 silver, 3 gold
var second_wind := false       # one more beat of the cape, once a flight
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


func build() -> void:
	for h in HILLS:
		var isl := _isle(h.id)
		if not isl.is_empty():
			_board(h, isl)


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
	if not main.has_glider:
		main.open_dialog("", ["THE SOCIETY FOR FALLING OFF THINGS\n\"%s\"\nMembers: 1." % h.name, "Smaller, underneath: \"It has been pointed out that you want something to hold on to. See the old lady about FEATHERS.\"\n(You need the Feather Cape for this.)"])
		return
	if h.get("member", false) and not second_wind:
		main.open_dialog("", ["THE SOCIETY FOR FALLING OFF THINGS\n\"%s\"" % h.name, "\"MEMBERS IN GOOD STANDING ONLY. After what happened to the last one.\"\n(Get gold on %d of the other hills first. You've %d.)" % [WIND_AT, golds()]])
		return
	var way: Array = WAYS[id]
	var pages := ["THE SOCIETY FOR FALLING OFF THINGS\n\"%s\"\n%s" % [h.name, h.say]]
	if not told:
		pages.append("RULES. One: leap. Two: hold JUMP to glide, let go to drop. Three: go through the hoops. The BLUE ones throw you up. Four: land on the quoit in the water. Five: there is no five, nobody's asked.")
	pages.append("%d hoops, then the quoit.\nEvery hoop and the middle of the quoit: gold.  Every hoop, and on it at all: silver.  Most of either: bronze.%s" % [way.size() - 1, "" if had == 0 else "\n(You've had %s off this one.)" % MEDALS[had].to_lower()])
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
	for i in way.size() - 1:
		var at: Vector3 = isl.pos + Vector3(way[i][0], way[i][1], way[i][2])
		var from: Vector3 = top + Vector3.UP if i == 0 else isl.pos + Vector3(way[i - 1][0], way[i - 1][1], way[i - 1][2])
		var to: Vector3 = isl.pos + Vector3(way[i + 1][0], way[i + 1][1], way[i + 1][2])
		_hoop(at, ((at - from).normalized() + (to - at).normalized()).normalized(), way[i].size() > 3)
	var last: Array = way[-1]
	_quoit(isl.pos + Vector3(last[0], 0, last[2]))
	got = 0
	next = 0
	aloft = 0.0
	var d: Vector3 = hoops[0].at - top
	main._teleport(top + Vector3.UP * 0.2, atan2(-d.x, -d.z))
	main.player.facing = Vector3(d.x, 0, d.z).normalized()
	main.hud.show_message("Off you go, then.  LEAP, and hold JUMP to glide.", 3.0)
	_light()


func _hoop(at: Vector3, way: Vector3, lift: bool) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = at
	n.rotation.y = atan2(-way.x, -way.z)
	var tint := Color(0.45, 0.86, 1.0) if lift else Color(1.0, 0.78, 0.28)
	var mat := Toon.mat_unique(tint)
	Toon.add(n, Toon.torus(2.12, 2.42, 36, 8), tint, Vector3.ZERO, Vector3(90, 0, 0)).material_override = mat
	if lift:
		# Which way it's going to send you.
		for k in 3:
			for s in [-1.0, 1.0]:
				Toon.add(n, Toon.box(Vector3(0.62, 0.14, 0.06)), tint, Vector3(0.24 * s, -0.7 + k * 0.62, 0), Vector3(0, 0, -38 * s)).material_override = mat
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
	var mid := p.global_position + Vector3.UP * 0.9
	for i in range(next, mini(next + 3, hoops.size())):
		var h: Dictionary = hoops[i]
		if mid.distance_to(h.at) < NEAR:
			_through(i)
			break
	var down: bool = p.is_on_floor() or p.swimming
	aloft = 0.0 if down and aloft < 0.25 else aloft + delta
	if aloft < 0.25:
		# Still up there, thinking about it.
		if p.global_position.distance_to(top) > 16.0:
			_clear()
			main.hud.toast("You take the path. The board doesn't say anything. It doesn't have to.", "quest", 4.0)
		return
	if down and aloft > 0.4:
		_land(p)


func _through(i: int) -> void:
	var h: Dictionary = hoops[i]
	h.done = true
	got += 1
	next = i + 1
	main.play_sfx("chime")
	main.spawn_burst(h.at, h.tint, 18, 0.14)
	main.hitmarks.shout("%d of %d" % [got, hoops.size()], h.at + Vector3.UP * 0.6)
	if h.lift:
		main.player.velocity.y = LIFT
		main.play_sfx("wind")
	main.player.flapped = false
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
	if got == 0 and not hit:
		# That wasn't falling off, that was stepping down.
		if p.global_position.distance_to(top) < 16.0:
			aloft = 0.0
			return
	var had := int(best.get(id, 0))
	var line := "%d of %d hoops, and %s" % [got, hoops.size(), "right in the middle" if off < BULL + 0.15 else "on the quoit" if hit else "in the drink" if p.swimming else "on the ground, which is what you were trying to avoid"]
	if medal > had:
		best[id] = medal
		var pay := 0
		for m in range(had + 1, medal + 1):
			pay += int(h.pays * [0.0, 0.5, 0.7, 1.0][m])
		main.glass += pay
		main.play_sfx("pearl" if medal == 3 else "chime")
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
	if golds() >= WIND_AT and not second_wind:
		second_wind = true
		get_tree().create_timer(3.0).timeout.connect(func():
			main.hud.toast("Members: 2.  The Society shows you a trick: SECOND WIND. Press JUMP once in the middle of a glide to beat the cape and climb. Once a flight, and again after every hoop.", "quest", 11.0))
	if golds() == HILLS.size():
		main.glass += 300
		main.might.earn(8, "the Society for Falling Off Things")
		get_tree().create_timer(3.0).timeout.connect(func():
			main.hud.toast("You're the new president of the Society for Falling Off Things. +300 doubloons. There's a chain of office. It's heavy. They want you to wear it on the way down.", "quest", 9.0))


func pack() -> Dictionary:
	return {"best": best, "wind": second_wind, "told": told}


func unpack(d: Dictionary) -> void:
	best = {}
	var b: Variant = d.get("best", {})
	if typeof(b) == TYPE_DICTIONARY:
		for h in HILLS:
			if b.has(h.id):
				best[h.id] = clampi(int(b[h.id]), 1, 3)
	second_wind = bool(d.get("wind", false)) or golds() >= WIND_AT
	told = bool(d.get("told", false))
	for id in boards:
		_paint(id)
