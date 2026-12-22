extends Node
## Dev-only: records what the engine really plays of each theme, across its loop.
func _ready():
	var cap := AudioEffectCapture.new()
	cap.buffer_length = 4.0
	AudioServer.add_bus_effect(0, cap)
	for n in ["boss", "sky"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://audio/%s_theme.wav" % n)
		add_child(p)
		cap.clear_buffer()
		var len_: float = p.stream.get_length()
		p.play(len_ - 3.0)
		var out := PackedFloat32Array()
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 7000:
			await get_tree().process_frame
			var k := cap.get_frames_available()
			if k > 0:
				for v in cap.get_buffer(k): out.append(v.x)
		p.stop()
		var f := FileAccess.open("/tmp/claude-0/s/611976034616/scratchpad/cap_%s.raw" % n, FileAccess.WRITE)
		f.store_buffer(out.to_byte_array())
		print("[cap] ", n, " len ", len_, " frames ", out.size(), " rate ", AudioServer.get_mix_rate(), " loop ", p.stream.loop_mode, " fmt ", p.stream.format)
	get_tree().quit()
