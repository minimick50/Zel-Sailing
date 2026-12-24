extends Node3D
## One go at one of the Seaward Trials. scripts/trials.gd does the asking, the counting in and the
## medals; what actually happens in between is one of the trial_*.gd files that start from this one.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Bolt = preload("res://scripts/bolt.gd")
const FX = preload("res://scripts/fx.gd")
const Land = preload("res://scripts/land.gd")
const DressScript = preload("res://scripts/dress.gd")
const EDGE := 7.5              # how far out you can stand on the Trial Ground and still be on it

var main: Node
var trials: Node3D
var q: Dictionary              # what it is, out of trials.gd
var isl: Dictionary
var t := 0.0                   # since you were told to go
var score := 0.0
var over := false
var out := false               # no medal for that, however it went
var g := RandomNumberGenerator.new()


func set_up() -> void:
	## Everything that's there while they count you in.
	pass


func start() -> void:
	pass


func play(_delta: float) -> void:
	pass


func line() -> String:
	return ""


func from() -> Vector3:
	## Where you stand to begin with. On the Trial Ground that's the edge, looking in.
	return global_position + Vector3(0, 0.05, EDGE - 0.9)


func facing() -> Vector3:
	## Which way you're facing when it starts, if it isn't straight at the middle.
	return Vector3.ZERO


func wet() -> void:
	## Off the edge. That's generally that.
	over = true


# ---------------------------------------------------------------- things they all want

func you() -> Vector3:
	return main.player.global_position


func flat(to: Vector3) -> Vector3:
	return (to - you()) * Vector3(1, 0, 1)


func prop(model: String, at := Vector3.ZERO, yaw := 0.0, s := 1.0, over_ := {}, under: Node3D = null) -> MeshInstance3D:
	return Beasts._scenery(under if under != null else self, "isle", DressScript.BASE, model, at, yaw, s, over_)


func shove(way: Vector3, hard: float, up := 4.0) -> void:
	## Being knocked about. It doesn't hurt; it's only undignified.
	var p: CharacterBody3D = main.player
	p.knock = (way * Vector3(1, 0, 1)).normalized() * hard
	p.velocity.y = maxf(p.velocity.y, up)
	p.hop_t = 0.0
	p.hurt_t = 0.35
	main.play_sfx("hurt")
	main.shake_camera(0.3)


func say(what: String, at := Vector3.INF) -> void:
	main.hitmarks.shout(what, at if at != Vector3.INF else you() + Vector3.UP * 2.3)


func clock(secs: float) -> String:
	return "%.1f s" % maxf(secs, 0.0)


func ground(at: Vector3, up := 8.0, down := 12.0) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * up, at + Vector3.DOWN * down, 1))


func clear(at: Vector3, r: float, high := 1.6) -> bool:
	## Nothing standing there.
	var ask := PhysicsShapeQueryParameters3D.new()
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = high
	ask.shape = c
	ask.collision_mask = 1
	ask.transform = Transform3D(Basis(), at + Vector3.UP * (high * 0.5 + 0.45))
	return get_world_3d().direct_space_state.intersect_shape(ask, 1).is_empty()


func beam(at: Vector3, tint: Color, high := 9.0) -> MeshInstance3D:
	## So you can see where it is from the other end of the isle.
	var b := Toon.add(self, Toon.cyl(0.10, 0.22, high, 10), tint)
	b.global_position = at + Vector3.UP * (high * 0.5 + 0.4)
	var m := Toon.unshaded(Color(tint, 0.42), true)
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	b.material_override = m
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return b
