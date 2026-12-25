extends "res://scripts/work.gd"
## Heave. You're on the pier and they're on a raft, and there's one rope. Pull when the mark's in the
## green. When they all take a breath at once, dig in, or you'll be coming with it.

const TEAMS := [
	{"name": "The Choir", "who": ["wren", "mags", "ollie"], "beat": 1.15, "drag": 0.040, "surge": 0.0, "pays": 40, "say": "\"They're lovely singers. They've got the arms of lovely singers.\"", "won": "They went in on a high note."},
	{"name": "Three Bakers", "who": ["pell", "tamsin", "marlo"], "beat": 1.02, "drag": 0.052, "surge": 0.30, "pays": 60, "say": "\"Up since three, the lot of them. They've been kneading. Watch the forearms.\"", "won": "There's flour all over the sea. It's nearly a sauce."},
	{"name": "The Night Shift", "who": ["redsail", "redsail", "redsail"], "beat": 0.92, "drag": 0.062, "surge": 0.40, "pays": 80, "say": "\"They used to be Redsails. They've got a lot to pull against.\"", "won": "They all came up laughing. One of them's never done that before."},
	{"name": "The Undercard", "who": ["pudding", "wrecker", "pudding", "wrecker"], "beat": 0.82, "drag": 0.100, "surge": 0.46, "pays": 120, "say": "\"Four wrestlers. They'd like you to know it's nothing personal. They'd like you to know that quite close up.\"", "won": "The splash knocked a gull down on Gull Rock."},
	{"name": "A Cow", "who": ["cow"], "beat": 0.74, "drag": 0.125, "surge": 0.52, "pays": 200, "say": "\"That's Susan. Nobody's ever beaten Susan. Nobody's ever told her it's a competition.\"", "won": "Susan's in the sea. She's having a lovely time. She's not even wet, somehow."},
]
const GOOD := Vector2(0.72, 0.92)
const GAP := 13.5              # from the end of the pier to the raft

var raft: Node3D
var crew_: Array = []
var ours: Array = []
var team := 0
var x := 0.0                   # -1, you're in. 1, they are.
var phase := ""
var t := 0.0
var beat := 0.0
var pulled := false            # already had a go this time round
var surge := 0.0
var until := 3.0
var heave := 0.0
var line_: MeshInstance3D
var mesh_: ImmediateMesh


func build() -> void:
	deck(3.6, 6.6)
	raft = Node3D.new()
	add_child(raft)
	raft.position = Vector3(0, -position.y, -5.2 - GAP)
	piece("wk_raft", Vector3.ZERO, 0.0, 1.0, {}, raft)
	mesh_ = ImmediateMesh.new()
	line_ = MeshInstance3D.new()
	line_.mesh = mesh_
	line_.top_level = true
	line_.visibility_range_end = 160.0
	add_child(line_)
	who("marlo", "wave", Vector3(-1.4, 0, 0.6), 0.3)
	Toon.add(self, Toon.cyl(0.05, 0.06, 2.2, 6), DARK, Vector3(1.5, 1.0, 0.24))
	Toon.add(self, Toon.box(Vector3(1.4, 0.55, 0.06)), DARK, Vector3(1.5, 1.95, 0.2))
	label("HEAVE", Vector3(1.5, 1.95, 0.25), 0.0085, PARCH, 0.0)
	spot(Vector3(0, 0.6, -0.4), 1.9, "E  Pick up the rope", ask)
	_field(clampi(int(works.note(id).get("won", 0)), 0, 4))


func _field(n: int) -> void:
	team = n
	for f in crew_:
		f.queue_free()
	crew_ = []
	var q: Dictionary = TEAMS[n]
	for i in q.who.size():
		var at := Vector3(0.24 * (1 if i % 2 else -1), 0.48, -0.9 + i * 0.95 * -1.0 + 0.5)
		var f: Node3D
		if q.who[i] == "cow":
			f = Beasts.make(raft, "cow")
			f.scale = Vector3.ONE * 1.15
			at = Vector3(0, 0.48, -0.3)
		else:
			f = Fighter.crew(raft, q.who[i], "idle", at, 0.0, 0.95, Fighter.raider(i * 7 + 3) if q.who[i] == "redsail" else {})
		f.position = at
		f.rotation.y = PI
		crew_.append(f)


func ask() -> void:
	var won := int(works.note(id).get("won", 0))
	var rows: Array = []
	for i in mini(won + 1, TEAMS.size()):
		rows.append("%s%s" % [TEAMS[i].name, "  (beaten)" if i < won else ""])
	rows.append("Put it down")
	main.open_dialog("Bettina Odds", [TEAMS[mini(won, 4)].say, "\"PULL when it's in the green: that's Space. When they go red they're about to give it everything, so hold S and dig in.\""], rows, func(c: int):
		if c < rows.size() - 1:
			begin(c))


func begin(n: int) -> void:
	_field(n)
	works.begin(self, "lean")
	x = 0.0
	phase = "ready"
	t = 0.0
	beat = 0.0
	pulled = false
	surge = 0.0
	until = randf_range(3.5, 5.5)
	ours = []
	var with: Array = main.crew.aboard.slice(0, 2)
	for i in with.size():
		var f := Fighter.crew(self, with[i], "lean", Vector3(0.25 * (1 if i % 2 else -1), 0, -2.8 + 0.95 * i), 0.0, 0.92)
		ours.append(f)
	main.hud.show_message(TEAMS[n].name, 1.6)


func play(delta: float) -> void:
	t += delta
	heave = move_toward(heave, 0.0, delta * 3.0)
	var p: CharacterBody3D = main.player
	var q: Dictionary = TEAMS[team]
	var fwd := (global_transform.basis * Vector3(0, 0, -1)).normalized()
	p.facing = fwd
	match phase:
		"ready":
			if t > 1.6:
				phase = "pull"
				t = 0.0
				main.play_sfx("horn")
				main.hud.show_message("HEAVE", 0.8)
		"pull":
			_pull_(delta, q)
		"won", "lost":
			if t > 2.4:
				_done()
				return
	var z := -3.7 - 2.1 * clampf(-x, 0.0, 1.0) + 0.14 * heave
	if phase == "lost":
		var u := clampf(t * 1.6, 0.0, 1.0)
		z = lerpf(-5.8, -8.6, u)
		p.global_position = to_global(Vector3(0, 1.4 * u * (1.0 - u) * 4.0 * 0.5 - (position.y + 1.2) * u * u, z))
		p.tumble = -3.4 * u
		if t - delta < 0.62 and t >= 0.62:
			main.play_sfx("splash")
			main.spawn_burst(p.global_position, Color(0.9, 0.97, 1.0), 40, 0.35)
	else:
		p.global_position = to_global(Vector3(0, 0.02, z))
	for i in ours.size():
		ours[i].position.z = z + 0.95 * (i + 1)
	raft.position.z = -5.2 - GAP + 6.0 * clampf(x, 0.0, 1.0) - 0.8 * clampf(-x, 0.0, 1.0)
	var side := fwd.cross(Vector3.UP)
	works.view(to_global(Vector3(0, 2.4, -5.0)) + side * 10.5 + Vector3.UP * 1.4 - fwd * 3.0, to_global(Vector3(0, 0.6, -9.5)), delta, 58.0, 3.0)


func _pull_(delta: float, q: Dictionary) -> void:
	var was := beat
	beat += delta / float(q.beat)
	if beat >= 1.0:
		beat -= 1.0
		pulled = false
	var dug := Input.is_action_pressed("move_back") or Input.is_action_pressed("shield")
	x -= float(q.drag) * delta * (0.35 if dug else 1.0)
	until -= delta
	if until <= 0.0 and float(q.surge) > 0.0:
		if surge <= 0.0:
			surge = 2.0
			main.play_sfx("snarl" if main.sfx.has("snarl") else "tick")
			main.hitmarks.shout("HUUUUP", raft.to_global(Vector3(0, 2.6, 0)))
	if surge > 0.0:
		surge -= delta
		if surge < 1.15 and surge + delta >= 1.15:
			heave = -1.0
			main.shake_camera(0.25)
			main.play_sfx("whip")
		if surge < 1.15:
			x -= float(q.surge) * delta * (0.10 if dug else 1.0) / 1.15
		if surge <= 0.0:
			until = randf_range(3.2, 6.0)
			if dug:
				main.hitmarks.shout("STILL HERE", main.player.global_position + Vector3.UP * 2.2)
	if Input.is_action_just_pressed("jump") and not pulled and not dug:
		pulled = true
		if beat >= GOOD.x and beat <= GOOD.y:
			var close := 1.0 - absf(beat - (GOOD.x + GOOD.y) * 0.5) / ((GOOD.y - GOOD.x) * 0.5)
			x += 0.095 + 0.055 * close + 0.012 * ours.size()
			heave = 1.0
			main.play_sfx("whip" if close > 0.6 else "swing")
			main.shake_camera(0.12)
			if close > 0.6:
				main.hitmarks.shout("HEAVE", main.player.global_position + Vector3.UP * 2.2)
		else:
			x -= 0.05
			main.play_sfx("tick")
	if x >= 1.0:
		phase = "won"
		t = 0.0
		_all_in()
	elif x <= -1.0:
		phase = "lost"
		t = 0.0
		main.play_sfx("hurt")
	if was > beat:
		main.play_sfx("tick")


func _all_in() -> void:
	main.play_sfx("win")
	main.sounds.at("cheer", global_position, 5.0, 90.0)
	for i in crew_.size():
		var f: Node3D = crew_[i]
		var tw := f.create_tween()
		tw.tween_interval(0.12 * i)
		tw.tween_property(f, "position", f.position + Vector3(0, 0.9, 2.4), 0.30).set_ease(Tween.EASE_OUT)
		tw.tween_property(f, "position", f.position + Vector3(0, -1.6, 4.6), 0.40).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			main.play_sfx("splash")
			main.spawn_burst(f.global_position * Vector3(1, 0, 1), Color(0.9, 0.97, 1.0), 40 if TEAMS[team].name != "A Cow" else 120, 0.4))


func _done() -> void:
	var n := team
	var won := phase == "won"
	var had := int(works.note(id).get("won", 0))
	stop()
	works.finish(to_global(Vector3(0, 0.2, -1.2)), rotation.y)
	if not won:
		main.hud.show_message("In you go. %s would like it known that they weren't really trying." % TEAMS[n].name, 3.4)
		return
	if n >= had:
		works.note(id)["won"] = n + 1
		main.glass += int(TEAMS[n].pays)
		works.best[id] = maxi(int(works.best.get(id, 0)), 3 if n == 4 else 2 if n >= 2 else 1)
		main.hud.show_card(TEAMS[n].name, TEAMS[n].won, "+%d doubloons      Beaten  %d of %d" % [TEAMS[n].pays, n + 1, TEAMS.size()])
	else:
		main.glass += 10
		main.hud.show_message(TEAMS[n].won + "  +10 doubloons", 3.0)
	_field(mini(n + 1, 4))
	main.save_game()


func stop() -> void:
	phase = ""
	for f in ours:
		f.queue_free()
	ours = []
	raft.position.z = -5.2 - GAP


func idle(_delta: float) -> void:
	raft.position.y = main.wave_height(raft.global_position.x, raft.global_position.z) * 0.6 - position.y
	if near > 90.0:
		return
	var them := raft.to_global(Vector3(0, 1.35, 0.6))
	var us := to_global(Vector3(0, 0.12, -5.6))
	if works.game == self and phase in ["ready", "pull", "won"]:
		us = main.player.global_position + Vector3.UP * 1.05 + (global_transform.basis * Vector3(0, 0, -0.4))
	mesh_.clear_surfaces()
	line_.global_transform = Transform3D.IDENTITY
	main.rope._tube(mesh_, main.rope._hang(us, them, 0.05 if works.game == self else 1.0, []), 0.05)
	line_.material_override = main.rope._stuff()
	var red: bool = works.game == self and surge > 0.0
	for f in crew_:
		if f.has_method("flash"):
			f.flash(Color(1.0, 0.25, 0.15, 0.45) if red else Color(0, 0, 0, 0))
			f.rotation.x = lerpf(f.rotation.x, -0.30 if works.game == self else 0.0, 0.1)


func paint(ci: Control) -> void:
	if phase != "pull":
		return
	var w := 420.0
	var c := Vector2((ci.size.x - w) * 0.5, 96.0)
	Kit.panel(ci, "frame", Rect2(c - Vector2(6, 6), Vector2(w + 12, 26)))
	ci.draw_rect(Rect2(c, Vector2(w, 14)), Color(0.10, 0.08, 0.07))
	ci.draw_rect(Rect2(c, Vector2(w * (x + 1.0) * 0.5, 14)), Color(0.22, 0.56, 0.62))
	ci.draw_rect(Rect2(c + Vector2(w * (x + 1.0) * 0.5, 0), Vector2(w * (1.0 - x) * 0.5, 14)), Color(0.72, 0.18, 0.16))
	ci.draw_rect(Rect2(c + Vector2(w * 0.5 - 1.5, -5), Vector2(3, 24)), PARCH)
	if surge > 0.0:
		gauge(ci, beat, Vector2(0, 0), "DIG IN!")
		says(ci, "S  Hold on")
	else:
		gauge(ci, beat, GOOD, "")
		says(ci, "Space  Pull")


func line() -> String:
	return TEAMS[team].name
