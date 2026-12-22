extends Node
## Dev-only: what is still drawn piece by piece under some places. Args: isle names, or "boat".
func _ready():
	var main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	await get_tree().create_timer(0.6).timeout
	for want in OS.get_cmdline_user_args():
		var root: Node = main.boat if want == "boat" else null
		for isl in main.islands:
			if isl.name == want: root = isl.body
		var by := {}
		var stack: Array = root.get_children()
		while not stack.is_empty():
			var c: Node = stack.pop_back()
			stack.append_array(c.get_children())
			if c is GeometryInstance3D and c.is_visible_in_tree():
				var k := c.get_class()
				if c is MeshInstance3D and c.mesh:
					var tri: int = c.mesh.surface_get_array_index_len(0) / 3 if c.mesh is ArrayMesh else 0
					var m = c.material_override
					k = "%s tri<%d shadow%d %s in %s %s" % [c.mesh.get_class(), [300, 1000, 3000, 99999].filter(func(x): return tri < x)[0], c.cast_shadow, (m.shader.resource_path.get_file() + (" pal" if m.get_shader_parameter("use_pal") else "") + (" sway" if m.get_shader_parameter("sway") else "")) if m is ShaderMaterial else str(m).left(14), "root" if c.get_parent() == root else c.get_parent().get_class() + ("*" if c.get_parent().get_script() else ""), "fixed" if c.get_parent().has_meta("fixed") else ""]
				by[k] = by.get(k, 0) + 1
		print("== ", want)
		var ks := by.keys()
		ks.sort_custom(func(a, b): return by[a] > by[b])
		for k in ks.slice(0, 22): print("  %3d %s" % [by[k], k])
	get_tree().quit()
