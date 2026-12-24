extends Node
## Dev-only: what grows under things. There's plenty, it's on the ground, it isn't in the way of anything,
## it can be cut, it comes back, and it goes when the graphics are turned down.
var main
var p
var u
var bad := 0
var good := 0
func ok(what: String, yes: bool, note = "") -> void:
	print("[%s] %s  %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.8)
	p = main.player
	u = main.undergrowth
	var all := 0
	var kinds := {}
	for isl in u.isles:
		all += isl.items.size()
		for it in isl.items: kinds[it[0]] = kinds.get(it[0], 0) + 1
	ok("plenty of it", all > 1500 and u.isles.size() >= 14, "%d on %d isles" % [all, u.isles.size()])
	ok("some of everything", u.KINDS.keys().all(func(k): return kinds.get(k, 0) > 20), str(kinds))
	var space = main.get_world_3d().direct_space_state
	var up := 0
	var near := 0
	for isl in u.isles:
		for it in isl.items:
			if it[0] == "ivy": continue
			var o: Vector3 = it[1].origin
			var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(o + Vector3.UP * 0.6, o - Vector3.UP * 0.5, 1))
			if hit.is_empty() or absf(hit.position.y - o.y) > 0.15: up += 1
			for q in main.interactables:
				if Vector2(q.pos.x - o.x, q.pos.z - o.z).length() < 1.2 and absf(q.pos.y - o.y) < 2.0: near += 1
	ok("all of it stood on the ground", up <= all / 200, "%d not" % up)
	ok("none of it stood where you'd stand", near <= 4, "%d" % near)
	# Cut some.
	var home = u.isles.filter(func(i): return Vector2(i.pos.x, i.pos.z).length() < 1.0)[0]
	var it: Array = home.items.filter(func(i): return i[0] == "bush")[0]
	p.global_position = it[1].origin + Vector3(0, 0.2, 1.3)
	p.facing = Vector3(0, 0, -1)
	await hold(0.1)
	ok("a swing takes it", u.cut(p.global_position, p.facing, 2.5, 0.25) and it[2] == 1)
	ok("not twice", it[2] == 1 and not home.items.filter(func(i): return i[2] == 1).is_empty() and home.cut.size() == home.items.filter(func(i): return i[2] == 1).size())
	p.facing = Vector3(0, 0, 1)
	var had: int = home.cut.size()
	u.cut(p.global_position + Vector3(0, 60, 0), p.facing, 2.5, 0.25)
	ok("not from up there", home.cut.size() == had)
	p.global_position = Vector3(400, 3, 0)
	await hold(1.8)
	ok("back by the time you are", it[2] == 0 and home.cut.is_empty())
	main.settings.gfx = 0.0
	await hold(1.8)
	ok("gone with the graphics down", not u.visible)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
