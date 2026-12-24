extends Node
## This game used to have another name, and another folder. A voyage from back then turns up here the first time
## it's run, once, and starting afresh stays fresh.
var bad := 0


func ok(what: String, good: bool) -> void:
	print("[move] ", "ok    " if good else "FAIL  ", what)
	if not good:
		bad += 1


func boot() -> Node:
	var main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	await get_tree().process_frame
	return main


func shut(main: Node) -> void:
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _ready() -> void:
	var here := ProjectSettings.globalize_path("user://")
	var old := here.path_join("../Gale Isles").simplify_path()
	for f in ["seaward_trials_save.json", "moved_in"]:
		DirAccess.remove_absolute(here.path_join(f))
	DirAccess.make_dir_recursive_absolute(old)
	var f := FileAccess.open(old.path_join("gale_isles_save.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"glass": 777, "pearls": ["east"], "chests": ["islet_0"], "settings": {"music": 0.3}}))
	f.close()
	ok("this game's folder has the new name (%s)" % here, here.contains("Seaward Trials") or ProjectSettings.get_setting("application/config/name") != "Seaward Trials")
	var main = await boot()
	ok("the old voyage is there: %d doubloons, %d lodestone" % [main.glass, main.pearls], main.has_save and main.glass == 777 and main.pearls == 1)
	ok("and the old copy's been left alone", FileAccess.file_exists(old.path_join("gale_isles_save.json")))
	main.start_game()
	main.glass = 900
	main.save_game()
	await shut(main)
	main = await boot()
	ok("carrying on uses the new one (%d)" % main.glass, main.glass == 900)
	await shut(main)
	DirAccess.remove_absolute(here.path_join("seaward_trials_save.json"))
	main = await boot()
	ok("starting afresh doesn't bring it back", not main.has_save and main.glass == 0)
	await shut(main)
	DirAccess.remove_absolute(here.path_join("moved_in"))
	DirAccess.remove_absolute(old.path_join("gale_isles_save.json"))
	main = await boot()
	ok("and somebody new gets nothing of anybody's", not main.has_save)
	print("[move] ", "ALL OK" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(bad)
