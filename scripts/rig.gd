extends Node3D
## A sculpted figure that bends. joint("arm_l") is a Node3D you can turn or hang
## things on; every frame the skeleton copies the joints, so elbows, knees and
## coat tails flex smoothly while the rest of the code just turns nodes.

const Toon = preload("res://scripts/toon.gd")
const Msh = preload("res://scripts/msh.gd")

var skel: Skeleton3D
var mesh: MeshInstance3D
var mat: ShaderMaterial
var joints := {}
var _nodes: Array[Node3D] = []

static var _skins := {}
static var heads := 1.0         # how big everybody's is, by law


static func make(parent: Node3D, model_name: String, colors: Array, face := {}) -> Node3D:
	var r := new()
	r.skel = Skeleton3D.new()
	r.add_child(r.skel)
	for b in Msh.bones(model_name):
		var k: int = r.skel.add_bone(b[0])
		if b[1] >= 0:
			r.skel.set_bone_parent(k, int(b[1]))
		r.skel.set_bone_rest(k, Transform3D(Basis(), Vector3(b[2][0], b[2][1], b[2][2])))
	r.skel.reset_bone_poses()
	r.mesh = MeshInstance3D.new()
	r.mesh.mesh = Msh.mesh(model_name)
	if not _skins.has(model_name):
		_skins[model_name] = r.skel.create_skin_from_rest_transforms()
	r.mesh.skin = _skins[model_name]
	r.skel.add_child(r.mesh)
	r.mesh.skeleton = NodePath("..")
	r.mat = Toon.mat_pal(colors, face)
	r.mesh.material_override = r.mat
	r.mesh.extra_cull_margin = 0.7
	for i in r.skel.get_bone_count():
		var j := Node3D.new()
		j.name = r.skel.get_bone_name(i)
		j.position = r.skel.get_bone_rest(i).origin
		var p: int = r.skel.get_bone_parent(i)
		if p < 0:
			r.add_child(j)
		else:
			r._nodes[p].add_child(j)
		r._nodes.append(j)
		r.joints[String(j.name)] = j
	parent.add_child(r)
	r.pose()
	return r


func joint(joint_name: String) -> Node3D:
	return joints[joint_name]


func height_of(joint_name: String) -> float:
	## How high it is when they're stood up straight.
	var y := 0.0
	var b := skel.find_bone(joint_name)
	while b >= 0:
		y += skel.get_bone_rest(b).origin.y
		b = skel.get_bone_parent(b)
	return y


func reach(side: String, target: Vector3, pole := Vector3(0.7, -1.0, 0.25)) -> Array:
	## Two-bone reach: how to turn the arm and forearm so the hand joint lands on
	## `target`, given in the space of the arm's parent (the chest). `pole` is where
	## the elbow likes to point (written for the right arm). Returns [arm, forearm].
	var arm: Node3D = joints["arm_" + side]
	var u: Vector3 = joints["fore_" + side].position
	var v: Vector3 = joints["hand_" + side].position
	if side == "l":
		pole.x = -pole.x
	var a := u.length()
	var b := v.length()
	var d := target - arm.position
	var dist := clampf(d.length(), absf(a - b) + 0.01, (a + b) * 0.998)
	var dir := d.normalized()
	var along := clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0)
	var out := (pole - dir * pole.dot(dir)).normalized()
	var elbow := dir * a * along + out * a * sqrt(1.0 - along * along)
	var hinge := out.cross(dir).normalized()
	var upper := _frame(hinge, elbow.normalized()) * _frame(Vector3.RIGHT, u.normalized()).transposed()
	var lower := _frame(hinge, (dir * dist - elbow).normalized()) * _frame(Vector3.RIGHT, v.normalized()).transposed()
	return [upper.get_rotation_quaternion(), (upper.transposed() * lower).get_rotation_quaternion()]


static func _frame(hinge: Vector3, along: Vector3) -> Basis:
	var h := (hinge - along * hinge.dot(along)).normalized()
	return Basis(h, along, h.cross(along))


func to_parent(joint_name: String, world: Vector3) -> Vector3:
	## A world position in the space a joint moves in.
	return (joints[joint_name].get_parent() as Node3D).global_transform.affine_inverse() * world


func pose() -> void:
	for i in _nodes.size():
		var n := _nodes[i]
		skel.set_bone_pose_position(i, n.position)
		skel.set_bone_pose_rotation(i, n.quaternion)
		skel.set_bone_pose_scale(i, n.scale * heads if heads != 1.0 and n == joints.get("head") else n.scale)


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		pose()
