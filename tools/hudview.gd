extends Node
## Dev-only: photographs the screens of the on-screen display.
## Usage: hudview -- <folder> <shot> <shot> ...   (no shots: all of them)
const ALL := ["title", "titleset", "foot", "boat", "irons", "chart", "chart2", "pause", "isles", "pause2", "settings", "controls", "shop", "talk", "card", "boss", "pad"]
var main
var dir := ""

func snap(n: String) -> void:
	for k in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])
	print("shot ", n)

func wait(s: float) -> void:
	await get_tree().create_timer(s, true).timeout

func rich() -> void:
	main.lease.mine = {"Home Isle": "fought", "Breezy Isle": "bought", "Stone Isle": "starved", "Gull Rock": "locals"}; main.lease.paid = 34; main.glass = 412; main.has_bombs = true; main.bombs = 7; main.bottles = ["a", "b"]
	main.fort_freed = true; main.has_harpoon = true; main.has_broadside = true; main.tonics = 2; main.chain_shot = 5; main.player.max_health = 12; main.player.health = 9
	main.visited = ["Home Isle", "Breezy Isle", "Stone Isle", "Gull Rock", "Hookspire", "Redsail Fort", "Rimehold"]
	main.rumours = ["Driftmarket", "Lanternmire", "Coilwater"]
	main.letters_known = true; main.sloops_sunk = 3; main.fort_towers = [1, 2, 3]; main.bounty_claimed = true; main.voyages_done = 2; main.cave_cleared = true
	main.fish_log = {"a": 1}; main.game_best = {"m": 1}; main.race_best = 48.2; main.playtime = 9200.0; main.opened_chests = ["a", "b", "c", "d", "e", "f"]; main.stacks_broken = ["s"]; main.gallery_best = 14

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	dir = args[0]
	var want: Array = Array(args.slice(1)) if args.size() > 1 else ALL
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await wait(0.8)
	if "title" in want:
		await snap("title")
	if "titleset" in want:
		main.hud._open_title_page("settings")
		await wait(0.8)
		await snap("titleset")
		main.hud.close_title_page()
	main.start_game()
	main.tod = 0.42
	await wait(1.6)
	if "foot" in want:
		main.hud.show_message("Welcome to Seaward Trials!\nTalk to Captain Brine by the dock (walk up and press E).", 60.0)
		await wait(0.6)
		await snap("foot")
	main.hud.banner_time = 0.0
	if "talk" in want:
		main._talk_captain()
		main.hud.dialog_chars = 999.0
		await wait(0.2)
		await snap("talk")
		main.hud.dialog_page = main.hud.dialog_pages.size() - 1
		main.hud._refresh_dialog(); main.hud.dialog_chars = 999.0
		await wait(0.2)
		await snap("talk2")
		main.hud.dialog_choice = 2; main.hud.dialog_input(true, 0)
	if "shop" in want:
		main.glass = 65
		main._talk_shop()
		main.hud.dialog_chars = 999.0
		main.hud.dialog_choice = 2
		await wait(0.2)
		await snap("shop")
		main.hud.dialog_choice = main.hud.dialog_options.size() - 1; main.hud.dialog_input(true, 0); main.hud.dialog_input(true, 0)
		main.glass = 0
	if "chart" in want:
		main.hud.map_open = true
		await wait(0.2)
		await snap("chart")
		main.hud.map_open = false
	if "pause" in want:
		main.set_paused(true)
		await wait(0.8)
		await snap("pause")
		main.set_paused(false)
	rich()
	if "foot" in want:
		await wait(0.3)
		await snap("foot2")
	if "card" in want:
		main.hud.show_card("Wreckers' Reach", "Every ship here meant to go somewhere else.", "Isles charted  8 / 15")
		main.hud.toast("Marked on your chart: Driftmarket")
		main.hud.toast("Something glints under the water. Marked on your chart.", "c_wreck")
		await wait(1.6)
		await snap("card")
	if "keys" in want:
		main.set_paused(true)
		main.hud.menu._pick("controls")
		await wait(0.8)
		load("res://scripts/key_names.gd").move("E", KEY_F)
		main.hud.menu.slots.pick(main.hud.menu.slots.get_child(4))
		await wait(0.2)
		await snap("keys")
		main.hud.menu.slots.stop()
		load("res://scripts/key_names.gd").put_back()
		main.set_paused(false)
	for p in ["pause2", "settings", "controls"]:
		if p in want:
			main.set_paused(true)
			if p != "pause2": main.hud.menu.show_page(p); main.hud.menu.buttons[p].grab_focus()
			await wait(0.8)
			if p == "settings": main.hud.menu.rows.get_child(4).grab_focus()
			await snap(p)
			main.set_paused(false)
	if "chart2" in want:
		main.hud.map_open = true
		main.hud.mark_fresh("Driftmarket")
		await wait(0.3)
		await snap("chart2")
		main.hud.map_open = false
	if "boat" in want or "irons" in want or "boss" in want or "pad" in want:
		main.hud.controls_label.modulate.a = 0.0
		main._board_boat()
		var b = main.boat
		b.global_position = Vector3(60, 0, 40)
		b.anchored = false
		b.heading = atan2(-main.wind_dir.x, -main.wind_dir.z) + 1.4
		main.cam_rig.yaw = b.heading
		main.cam_rig.snap()
		b.set_sail_level(2)
		b.water = 0.2; b.punch_hole(Vector3(1, 0, 0))
		if "boat" in want:
			await wait(3.0)
			await snap("boat")
			main.hud.controls_label.modulate.a = 1.0
			await wait(0.4)
			await snap("boat2")
			main.hud.controls_label.modulate.a = 0.0
		if "irons" in want:
			b.heading = atan2(main.wind_dir.x, main.wind_dir.z) + 0.3
			main.cam_rig.yaw = b.heading + 0.5
			main.cam_rig.snap()
			await wait(0.8)
			await snap("irons")
		if "boss" in want:
			main.hud.set_boss("The Red Widow  -  Captain Vey", 0.62)
			main.hud.show_message("Sails on the horizon: the Red Widow!\nCaptain Vey is aboard.", 9.0)
			await wait(0.8)
			await snap("boss")
			main.hud.set_boss("", 0.0)
		if "pad" in want:
			var ev := InputEventJoypadButton.new()
			ev.button_index = JOY_BUTTON_A
			main.hud.Keys.note(ev)
			main.hud._toggle_controls()
			main.hud._prompt_age = 0.0
			b.anchored = true; b.sail_level = 0
			main.hud.show_message("Holed! Hold H to nail a plank over it. Press B to load chain shot (B to switch).", 9.0)
			await wait(0.6)
			await snap("pad")
	get_tree().quit()
