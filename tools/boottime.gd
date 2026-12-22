extends Node
## Dev-only: how long the world takes to build, and the memory it holds.
func _ready():
	var t := Time.get_ticks_msec()
	var main = load("res://main.tscn").instantiate()
	var a := Time.get_ticks_msec()
	main.set("warming", false)
	add_child(main)
	var b := Time.get_ticks_msec()
	await get_tree().process_frame
	await get_tree().process_frame
	print("[boot] load %d ms, build %d ms, memory %.0f MB, video %.0f MB, nodes %d" % [a - t, b - a, OS.get_static_memory_usage() / 1e6, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	get_tree().quit()
