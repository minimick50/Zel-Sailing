extends "res://tools/hudview.gd"
## Dev-only: every paper in the pause menu, a long way into a voyage. Args: folder, then pages (or none for all).
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	dir = args[0]
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	rich()
	for n in main.lease.sites:
		if main.lease.mine.size() < 12: main.lease.mine[n] = "fought"
	for w in main.works.LIST.slice(0, 9): main.works.up[w.id] = 1
	main.works.best = {"skim": 3, "skittles": 2, "claw": 1}
	main.towage.done = {"piano": 3, "berg": 2, "house": 1}
	main.managers.met = ["stoutly", "twins", "highmark", "approval"]
	main.managers.done = ["stoutly", "twins"]
	main.renown.medals = main.renown.MEDALS.slice(0, 40).map(func(m): return m[0])
	main.renown.points = 5200
	get_viewport().scaling_3d_scale = 0.25      # it's the paper that's wanted
	if OS.get_environment("LARDER") != "": main.galley.larder = {"sardine": 4, "egg": 3, "claw": 2, "toadleg": 5, "hardtack": 2, "snapper": 1}; main.galley.bag = ["bun"]
	await wait(0.4)
	main.set_paused(true)
	for q in (args.slice(1) if args.size() > 1 else PackedStringArray(["isles", "log", "gear", "errands", "trials", "renown", "medals", "settings", "controls"])):
		main.hud.menu.show_page(q)
		await wait(0.15)
		await snap("page_" + q)
	get_tree().quit()
