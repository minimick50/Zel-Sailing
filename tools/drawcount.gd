extends Node
## Dev-only: what each part of the scene costs in draw calls, by hiding it. AT = dungeon or vault to look there.
func draws() -> int:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	main.tod = 0.42
	main.weather_timer = 999.0
	await get_tree().create_timer(1.0).timeout
	var where := OS.get_environment("AT")
	if where == "dungeon": main.enter_cave()
	if where == "vault": main.enter_vault()
	if where != "": await get_tree().create_timer(1.5).timeout
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	var all := await draws()
	print("[n] everything ", all)
	main.hud.visible = false
	print("[n] screen display ", all - await draws())
	main.hud.visible = true
	main.sun.shadow_enabled = false
	print("[n] sun shadows ", all - await draws())
	main.sun.shadow_enabled = true
	var by := {}
	for c in main.get_children():
		if c is Node3D and c.visible:
			var k: String = c.get_script().resource_path.get_file() if c.get_script() else c.get_class()
			for isl in main.islands:
				if isl.get("body") == c: k = "isle " + isl.name
			if not by.has(k): by[k] = []
			by[k].append(c)
	var out: Array = []
	for k in by:
		for c in by[k]: c.visible = false
		out.append([all - await draws(), k, by[k].size()])
		for c in by[k]: c.visible = true
	if where != "":
		var root: Node = main.dungeon if where == "dungeon" else main.vault
		var kinds := {}
		var stack: Array = [root]
		while not stack.is_empty():
			var c: Node = stack.pop_back()
			stack.append_array(c.get_children())
			if c is GeometryInstance3D and c.is_visible_in_tree():
				var k := "%s shadow%d in %s" % [c.get_class() + ((" " + c.mesh.get_class() + (" pal" if c.material_override is ShaderMaterial and c.material_override.get_shader_parameter("use_pal") else "")) if c is MeshInstance3D and c.mesh else ""), c.cast_shadow, (c.get_parent().get_script().resource_path.get_file() if c.get_parent().get_script() else c.get_parent().get_class())]
				if not kinds.has(k): kinds[k] = []
				kinds[k].append(c)
		for k in kinds:
			for c in kinds[k]: c.visible = false
			var now := await draws()
			if all - now > 8: print("[n]    %4d %s x%d" % [all - now, k, kinds[k].size()])
			for c in kinds[k]: c.visible = true
	out.sort_custom(func(a, b): return a[0] > b[0])
	for o in out.slice(0, 26): print("[n] %4d  %s x%d" % o)
	get_tree().quit()
