extends Node
## Dev-only: a voyage from before there was a lease to read. The save's put in place beforehand.
var main
func _ready():
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await get_tree().create_timer(2.5).timeout
	var m = main.might
	print("[old] doubloons %d, great foes %d, blade good for %d, coat good for %d, isles %d, crew %s, plot %s, guns %s" % [main.glass, m.beaten(), m.grade("blade") + 1, m.grade("coat") + 1, main.lease.count(), main.crew.hired, main.homestead.built, main.weapons.owned])
	var said: String = str(main.hud.dialog_pages) if main.state == "dialog" else ""
	print("[old] a letter: ", said)
	var paid: int = main.glass
	var fine: bool = main.lease.count() == 0 and said.contains("TABLES") and paid >= 1234 + 450 and m.grade("blade") == 3 and main.crew.hired == ["mags", "bex"] and main.homestead.built == ["cottage"] and main.weapons.owned.has("Crossbow") and main.boss_defeated and not main.lease.beaten and not main.credits_shown
	while main.state == "dialog":
		main.hud.dialog_chars = 9999.0
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
	main.save_game()
	main.queue_free()
	await get_tree().create_timer(0.5).timeout
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await get_tree().create_timer(2.5).timeout
	print("[old] and again: doubloons %d, state %s" % [main.glass, main.state])
	fine = fine and absi(main.glass - paid) <= 6 and main.state == "play"
	print("[old] ", "ok" if fine else "FAIL")
	get_tree().quit(0 if fine else 1)
