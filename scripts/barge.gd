extends "res://scripts/tow.gd"
## Somebody's rent. It goes along behind the tug, or behind the barge in front, until somebody with a
## better offer gets a rope on it.

const LINK := 6.8

var follow: Node3D = null      # whatever it's on the end of
var behind: Node3D = null
var strain := 0.0
var worth := 60
var string: MeshInstance3D
var mesh: ImmediateMesh


func build() -> void:
	mass = 1.1
	wide = 2.4
	ring = Vector3(0, 0.75, -2.95)
	bob = 0.5
	piece("tw_barge", Vector3(0, 0.05, 0), 0.0, 1.0, {7: Color(0.70, 0.16, 0.14)})
	Toon.flag(visual, Vector2(1.1, 0.6), Color(0.70, 0.15, 0.14), Vector3(1.30, 2.25, -2.35), -90.0, Color(0.93, 0.86, 0.70))
	mesh = ImmediateMesh.new()
	string = MeshInstance3D.new()
	string.mesh = mesh
	string.top_level = true
	string.material_override = main.rope._stuff()
	add_child(string)


func _back(n: Node3D) -> Vector3:
	return n.to_global(Vector3(0, 0.8, 3.0 if n.has_method("_back") else 3.75))


func towed(way: Vector3, over: float, delta: float) -> void:
	super.towed(way, over, delta)
	if follow != null and over > 0.2:
		# Theirs against yours.
		strain += delta * clampf(over * 0.6, 0.3, 1.2)
		if fmod(t, 0.3) < delta:
			main.play_sfx("tick")
			main.shake_camera(0.08)
		if strain >= 1.3:
			cut()


func cut() -> void:
	if follow == null:
		return
	if follow.get("behind") == self:
		follow.behind = null
	follow = null
	string.visible = false
	main.play_sfx("whip")
	shout("SNAP", 2.4)
	main.renown.count("rents")
	main.hud.toast("That's theirs parted. It's on yours now. Get it to any isle that's its own again.", "quest", 7.0)


func carry_on(delta: float) -> void:
	if follow == null:
		return
	if not is_instance_valid(follow) or follow.get("dead") == true:
		follow = null
		string.visible = false
		return
	strain = maxf(strain - delta * 0.25, 0.0)
	var to := (_back(follow) - rope_point()) * Vector3(1, 0, 1)
	if to.length() > LINK * 0.62:
		vel = vel.lerp(to.normalized() * minf((to.length() - LINK * 0.60) * 3.2, 9.0), clampf(delta * 3.0, 0.0, 1.0))
	string.global_transform = Transform3D.IDENTITY
	if main.cam_rig.global_position.distance_to(global_position) < 130.0:
		mesh.clear_surfaces()
		main.rope._tube(mesh, main.rope._hang(_back(follow), rope_point(), 0.6 * (1.0 - clampf(strain, 0.0, 1.0)), []), 0.045)


func how() -> String:
	return "The rent: take it to any isle that's its own"
