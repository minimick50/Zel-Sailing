extends Node
## Dev-only: the daybook. Every page lies on ground you can walk to, reads right, and the
## set gets you boots that jump twice and no more.
var main
var bad := 0
var good := 0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func close() -> String:
	var g := 0
	var said := ""
	while main.state == "dialog" and g < 80:
		main.hud.dialog_chars = 9999.0
		said = str(main.hud.dialog_pages)
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
	return said
func leap(twice: bool) -> float:
	var p = main.player
	p.global_position = Vector3(0, 2.3, 8)
	p.velocity = Vector3.ZERO
	await hold(0.4)
	var floor_: float = p.global_position.y
	var top := 0.0
	Input.action_press("jump")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("jump")
	for i in 80:
		await get_tree().physics_frame
		top = maxf(top, p.global_position.y - floor_)
		if twice and i in [20, 34]:
			Input.action_press("jump")
		elif twice and i in [22, 36]:
			Input.action_release("jump")
	return top

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.6)
	var b = main.daybook
	var p = main.player
	p.invuln = 999.0
	ok("twelve pages, twelve isles", b.PAGES.size() == 12 and b.spots.size() == 12 and b.spots.all(func(s): return s != Vector3.ZERO), str(b.PAGES.map(func(q): return q.isle)))
	var days: Array = b.PAGES.map(func(q): return q.day)
	var sorted_ := days.duplicate()
	sorted_.sort()
	ok("in order", days == sorted_)
	var one: float = await leap(true)
	ok("without the boots you jump once", one < 2.2, "%.1f m" % one)
	for i in b.PAGES.size():
		p.global_position = b.spots[i] + Vector3(0, 0.6, 1.4)
		p.velocity = Vector3.ZERO
		await hold(0.35)
		var stood: bool = p.is_on_floor() and not p.swimming
		var away: float = Vector2(p.global_position.x - b.spots[i].x, p.global_position.z - b.spots[i].z).length()
		p.global_position = b.spots[i] + Vector3(0, 0.3, 0)
		await hold(0.25)
		var said: String = await close()
		ok("%s, day %d" % [b.PAGES[i].isle, b.PAGES[i].day], stood and away < 2.4 and main.pages.has(i) and said.contains("DAY %d." % b.PAGES[i].day), "%s" % str(b.spots[i].round()))
	ok("that's all of them", b.done())
	main._talk_quill()
	var last: String = await close()
	ok("Quill has something for your feet", main.has_boots and last.contains("GALE BOOTS"))
	main._talk_quill()
	last = await close()
	ok("and goes back to charts after", not last.contains("GALE BOOTS"))
	var two: float = await leap(true)
	ok("now you can jump twice", two > one + 0.9, "%.1f m against %.1f" % [two, one])
	ok("but not three times", p.air_jumps <= 1 and two < 4.2)
	var plain: float = await leap(false)
	ok("and once is still once", absf(plain - one) < 0.3, "%.1f" % plain)
	main.save_game()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://seaward_trials_save.json"))
	ok("it's in the save", d.pages.size() == 12 and d.has_boots == true)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
