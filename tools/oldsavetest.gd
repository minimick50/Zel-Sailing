extends Node
## Dev-only: what a voyage from before danger and gear existed is credited with.
## The save is put in place beforehand; pass "mid" or "done" to say which it is.
var main
func _ready():
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await get_tree().create_timer(2.5).timeout
	var m = main.might
	var done: bool = "done" in OS.get_cmdline_user_args()
	print("[old] pearls %d, great foes %d, iron %d, blade good for %d, coat good for %d, storm %s, arena rematches %d" % [main.pearls, m.beaten(), m.iron, m.grade("blade") + 1, m.grade("coat") + 1, main.storm_spawned, main.arena.owed().size()])
	print("[old] objective: ", main.objective_text())
	var fine: bool = m.beaten() == (6 if done else 3) and m.iron > 0 and main.storm_spawned == done and m.grade("blade") == 1
	main.save_game()
	print("[old] ", "ok" if fine else "FAIL")
	get_tree().quit(0 if fine else 1)
