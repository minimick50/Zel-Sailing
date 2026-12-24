extends Node
## Dev-only: the grass knows where it is. On each green isle: it's planted, it sits on the ground, it
## keeps off paths, water and houses; there's none where there shouldn't be; it goes with "Fast" graphics.
const Land = preload("res://scripts/land.gd")
var main
var p
var md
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
	await hold(0.6)
	p = main.player
	p.max_health = 99
	p.health = 99
	md = main.meadow
	var worst := 0
	for isl in main.islands:
		var land: Dictionary = isl.get("land", {})
		if land.is_empty(): continue
		p.global_position = isl.pos + Vector3(4, 6, 4)
		p.velocity = Vector3.ZERO
		main.cam_rig.snap()
		var n := 0
		if land.key in md.BARE:
			await hold(0.6)
			ok("%s: bare" % land.key, not md.patch.visible or md.doing != land.key)
			continue
		var began := Time.get_ticks_msec()
		while not (md.patch.visible and md.doing == land.key) and n < 600:
			await get_tree().process_frame
			p.global_position = isl.pos + Vector3(4, 6, 4)
			n += 1
		if not md.maps.has(land.key) or not md.maps[land.key].has("tex"):
			ok("%s: planted" % land.key, false, "never")
			continue
		worst = maxi(worst, Time.get_ticks_msec() - began)
		var m: Dictionary = md.maps[land.key]
		var free := 0
		var off := 0
		var in_way := 0
		var space = main.get_world_3d().direct_space_state
		var w := int(m.size.x)
		for o in m.all:
			var c: Color = m.img.get_pixel(o % w, o / w)
			if c.g < 0.8 or c.r < 1.6: continue
			free += 1
			if free % 7 != 0: continue
			var at := Vector3(m.at.x + o % w, c.r, m.at.y + o / w)
			var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.5, at + Vector3.DOWN * 1.5, 1))
			if hit.is_empty() or absf(hit.position.y - c.r) > 0.4:
				off += 1
				if off < 8: print("      adrift ", at.snapped(Vector3.ONE * 0.1), " ", hit.get("position", Vector3.ZERO).snapped(Vector3.ONE * 0.1), " ", hit.get("collider"), " shape ", (hit.collider.shape_owner_get_owner(hit.collider.shape_find_owner(hit.shape)).position.snapped(Vector3.ONE * 0.1) if not hit.is_empty() else ""), " ", (hit.collider.shape_owner_get_shape(hit.collider.shape_find_owner(hit.shape), 0).get("size") if not hit.is_empty() else ""), " by ", hit.collider.get_parent().name if not hit.is_empty() else "")
		ok("%s: planted, and on the ground" % land.key, free > 25 and off <= free / 7 / 30 + 1, "%d m of it, %d adrift" % [free, off])
		for line in land.get("path", []):
			var at := Vector3(line[3], line[5], line[4]) if line.size() > 5 else Vector3.ZERO
			if at.y < 1.6: continue
			var c: Color = m.img.get_pixel(clampi(int(round(isl.pos.x + at.x - m.at.x)), 0, w - 1), clampi(int(round(isl.pos.z + at.z - m.at.y)), 0, int(m.size.y) - 1))
			if absf(c.r - at.y) < 1.0 and c.g > 0.6: in_way += 1
		ok("%s: off the paths" % land.key, in_way == 0, str(in_way))
	print("      slowest to come up: %d ms" % worst)
	var beach := {}
	for key in md.maps:
		if md.maps[key].has("strand"): beach[key] = md.maps[key].strand
	print("      on the beaches (cream shells, pink, stars, pebbles, sticks): ", beach)
	ok("there's something on the beach", beach.get("home", [0])[0] > 3 and beach.get("mainland", [0])[0] > 20)
	p.global_position = Vector3(4, 6, 4)
	await hold(0.8)
	ok("home again, it's already there", md.patch.visible and md.doing == "home")
	main.settings["gfx"] = 0.0
	await hold(0.6)
	ok("none on the low setting", not md.patch.visible)
	main.settings["gfx"] = 1.0
	await hold(0.6)
	main.in_cave = true
	await hold(0.6)
	ok("none underground", not md.patch.visible)
	main.in_cave = false
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
