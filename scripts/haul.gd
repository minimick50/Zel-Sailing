extends StaticBody3D
## Something that's staying where it is, as far as you're concerned. It's got a ring on it. Put a rope
## on the ring, put the other end on the boat, and see who's right.

var main: Node
var size := 1.4
var box := Vector3(3, 3, 3)
var mid := Vector3.INF         # the middle of the box, if it isn't just above the ground
var ring := Vector3(0, 3, 0)
var holds := 1.6               # seconds of a boat leaning on it
var by_hand := false           # or of you
var splinter := false          # goes to bits instead of out to sea
var off := false
var on_off := Callable()


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("cleats")
	add_to_group("haulable")
	add_to_group("hittable")
	if splinter:
		add_to_group("bombable")
	if box.length() > 0.1:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = box
		cs.shape = b
		cs.position = mid if mid != Vector3.INF else Vector3(0, box.y * 0.5, 0)
		add_child(cs)


func rope_point() -> Vector3:
	return to_global(ring)


func can_rope() -> bool:
	return not off


func hit(_dir: Vector3, _dmg: int) -> void:
	if off:
		return
	main.play_sfx("clang")
	if main.might.told("haul"):
		main.hud.show_message("That's not going anywhere for a sword.%s" % (" It's got a ring on, though. And there's always powder." if splinter else " It's got a ring on, though. You want a rope, and something heavier than you."), 3.4)


func blast() -> void:
	hauled(Vector3.FORWARD)


func hauled(way: Vector3) -> void:
	## Off it comes, in whichever direction the argument was going.
	if off:
		return
	off = true
	remove_from_group("cleats")
	for g in ["haulable", "hittable", "bombable"]:
		remove_from_group(g)
	for c in get_children():
		if c is CollisionShape3D:
			c.set_deferred("disabled", true)
	var flat := (way * Vector3(1, 0, 1)).normalized()
	main.spawn_burst(global_position + Vector3.UP, Color(0.80, 0.74, 0.62), 34, 0.3)
	if on_off.is_valid():
		on_off.call()
	if splinter:
		main.spawn_burst(global_position + Vector3.UP * 1.6, Color(0.56, 0.42, 0.27), 40, 0.34)
		queue_free()
		return
	var side := flat.cross(Vector3.UP)
	var tw := create_tween()
	tw.tween_property(self, "global_position", global_position + flat * 9.0 + Vector3.UP * 1.4, 0.7).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "quaternion", Quaternion(-side, 1.1) * quaternion, 0.7)
	tw.tween_property(self, "global_position", global_position + flat * 26.0 + Vector3.DOWN * 9.0, 1.3).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(self, "quaternion", Quaternion(-side, 2.6) * quaternion, 1.3)
	tw.tween_callback(func(): main.play_sfx("splash"))
	tw.tween_callback(queue_free)
