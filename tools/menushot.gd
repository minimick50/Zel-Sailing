extends Node
## Dev-only: the longest shop menus, to check they fit.
var main
func snap(n):
	for k in 3: await get_tree().process_frame
	main.hud.dialog_chars = 9999.0
	for k in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/menu_%s.png" % n)
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(0.8).timeout
	main.hats_owned = ["Straw Hat", "Sailor Cap", "Ember Circlet", "Horned Helm", "Wolf Hood"]
	main.flagship_beaten = true
	main.golden = true
	main.hat = "Wolf Hood"
	main._hat_menu()
	await get_tree().create_timer(3.0).timeout
	await snap("hats")
	get_tree().quit()
