extends Node
## Dev-only: the title warm-up tidies up after itself, even if the player rushes off.
var bad := 0
func ok(what: String, yes: bool):
	print(("ok    " if yes else "FAIL  ") + what)
	if not yes: bad += 1
func hidden(main) -> bool:
	return not main.dungeon.kit.visible and not main.vault.kit.visible and not main.stair.kit.visible and not main.quiet.bed.visible and not main.dungeon.kit.hero_lamp.visible
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	main.warmup.patience = 999.0
	ok("runs at the title", is_instance_valid(main.warmup))
	var frames := 0
	while is_instance_valid(main.warmup) and frames < 600:
		await get_tree().process_frame
		frames += 1
	ok("finishes by itself", not is_instance_valid(main.warmup))
	print("      in %d frames" % frames)
	ok("leaves every place hidden", hidden(main))
	ok("leaves nothing on its stage", main.get_children().filter(func(n): return n is Node3D and n.global_position.distance_to(Vector3(700, 340, 2600)) < 50.0).is_empty())
	ok("shows one lot of the Stair's furniture", main.stair.sets.filter(func(n): return n.visible).size() == 1)
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.warmup.patience = 999.0
	for i in 9: await get_tree().process_frame
	main.start_game()
	main.enter_cave()
	for i in 20:
		await get_tree().process_frame
	ok("a rush into the cave still shows the cave", main.dungeon.visible and main.dungeon.kit.visible and main.dungeon.kit.hero_lamp.visible)
	while is_instance_valid(main.warmup): await get_tree().process_frame
	ok("and still does when the warm-up ends", main.dungeon.kit.visible and main.dungeon.kit.hero_lamp.visible)
	main.exit_cave()
	for i in 20: await get_tree().process_frame
	ok("and the cave goes dark on leaving", not main.dungeon.kit.visible)
	print("RESULT ", "ALL OK" if bad == 0 else "%d FAIL" % bad)
	get_tree().quit()
