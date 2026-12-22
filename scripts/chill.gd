extends Node3D
## Freezes an enemy solid for a few seconds. The next blow shatters the ice and
## hurts more. Big foes only slow for a moment.

const Beasts = preload("res://scripts/beasts.gd")

var main: Node
var foe: Node3D
var left := 2.6
var start_hp := 0
var ice: Node3D
var big := false


static func put(game: Node, target: Node3D, seconds: float) -> void:
	if target == null or not is_instance_valid(target) or not target.is_in_group("enemies") or target.get("dead") == true:
		return
	var old: Node = target.get_node_or_null("Chill")
	if old:
		old.left = maxf(old.left, seconds)
		return
	var c := new()
	c.name = "Chill"
	c.main = game
	c.foe = target
	c.big = float(target.get("size") if target.get("size") != null else 1.0) >= 1.9
	c.left = seconds if not c.big else minf(seconds, 0.9)
	target.add_child(c)


func _ready() -> void:
	start_hp = int(foe.get("health") if foe.get("health") != null else 1)
	foe.set_physics_process(false)
	foe.set_process(false)
	var s := clampf(float(foe.get("size") if foe.get("size") != null else 1.0), 0.7, 2.2)
	ice = Node3D.new()
	add_child(ice)
	Beasts.frost(ice, "seal_ice", Vector3.ZERO, randf() * TAU, 0.95 * s)
	ice.scale = Vector3(1, 0.05, 1)
	var tw := create_tween()
	tw.tween_property(ice, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.play_sfx("chime")


func _process(delta: float) -> void:
	left -= delta
	for k in ["hurt", "hurt_timer"]:
		if foe.get(k) != null:
			foe.set(k, maxf(float(foe.get(k)) - delta, 0.0))
	var body = foe.get("rig") if foe.get("rig") != null else foe.get("body")
	if body != null:
		var m: ShaderMaterial = body.mat if "mat" in body else body.rig.mat
		m.set_shader_parameter("flash", Color(0.55, 0.88, 1.0, 0.55))
	if foe.get("dead") == true:
		_thaw(false)
	elif foe.get("health") != null and int(foe.health) < start_hp and left < 90.0:
		if int(foe.health) > 1 and not big:
			foe.health -= 1
		_thaw(true)
	elif left <= 0.0:
		_thaw(false)
	elif left < 0.5:
		ice.position.x = sin(left * 90.0) * 0.03


func _thaw(smashed: bool) -> void:
	if is_queued_for_deletion():
		return
	foe.set_physics_process(true)
	foe.set_process(true)
	main.spawn_burst(global_position + Vector3.UP * 0.8, Color(0.72, 0.93, 1.0), 26 if smashed else 12, 0.18)
	main.play_sfx("clang" if smashed else "pop")
	queue_free()

