extends Node
## Things move sixty times a second. A screen might show a hundred and forty four, or seventy five, or have a bad moment and
## show forty, and then you'd get the same place twice and a jump, which on your own boat is a shudder that never stops.
## So what's drawn is somewhere between where a thing was and where it is, going by how far off the next move is.
## Everything's put back where it really is before anything thinks, and nothing that goes by its own clock is touched.

const NEAR := 15.0             # everything this close, whatever the screen's like
const FAR := 75.0              # and this close, on a fast one
const JUMP := 2.6              # further than that in one go isn't moving, it's being somewhere else

class One:
	var n: Node3D
	var up: Node
	var was: Transform3D
	var now: Transform3D
	var shown: Transform3D

var main: Node
var always: Array[Node3D] = []         # you, your boat, and what you're looking out of
var all := {}                          # instance id -> One
var movers := {}                       # everything in the world that moves by the tick, instance id -> it
var look_t := 0.0
var off := false                       # for a test that wants to know where things are, exactly


class After extends Node:
	var owner_: Node

	func _physics_process(_delta: float) -> void:
		owner_._moved()


func _ready() -> void:
	process_physics_priority = -10000
	process_priority = -10000
	var a := After.new()
	a.owner_ = self
	a.process_physics_priority = 10000
	add_child(a)
	get_tree().node_added.connect(_met)
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		_met(n)


func _met(n: Node) -> void:
	# (Anything that rolls belongs to the physics, which wouldn't thank you.)
	if n is Node3D and n.get_script() != null and n.has_method("_physics_process") and n != main.cam_rig and not n is RigidBody3D:
		var id := n.get_instance_id()
		movers[id] = n
		if not n.tree_exited.is_connected(_gone):
			n.tree_exited.connect(_gone.bind(id))


func _gone(id: int) -> void:
	# Out of one place and into another counts, too: it'll be met again.
	movers.erase(id)
	all.erase(id)


func keep(n: Node3D) -> void:
	always.append(n)
	_take(n)


func _take(n: Node3D) -> void:
	var o := One.new()
	o.n = n
	o.up = n.get_parent()
	o.was = n.transform
	o.now = o.was
	o.shown = o.was
	all[n.get_instance_id()] = o


func _choose() -> void:
	## Who's near enough to matter.
	var c := get_viewport().get_camera_3d()
	if c == null or main.player == null or main.boat == null:
		return
	var from := c.global_position
	var most := FAR if Engine.get_frames_per_second() > 66.0 else NEAR
	var here: Vector3 = main.boat.global_position if main.player.in_boat else main.player.global_position
	for n in always:
		if is_instance_valid(n) and n.is_inside_tree() and not all.has(n.get_instance_id()):
			_take(n)
	for id in movers:
		var n: Node3D = movers[id]
		var near := n.is_physics_processing() and n.is_visible_in_tree() and (n.global_position.distance_to(from) < most or n.global_position.distance_to(here) < NEAR)
		if near and not all.has(id):
			_take(n)
		elif not near and all.has(id) and not n in always:
			var o: One = all[id]
			if n.transform == o.shown:
				n.transform = o.now
			all.erase(id)


func _physics_process(_delta: float) -> void:
	# Back where it was, unless somebody's moved it since.
	for id in all:
		var o: One = all[id]
		if not is_instance_valid(o.n):
			continue
		if o.n.transform == o.shown:
			o.n.transform = o.now
			o.shown = o.now
		else:
			o.now = o.n.transform


func _moved() -> void:
	for id in all:
		var o: One = all[id]
		if not is_instance_valid(o.n):
			continue
		o.was = o.now
		o.now = o.n.transform
		o.shown = o.now
		if o.up != o.n.get_parent() or o.was.origin.distance_squared_to(o.now.origin) > JUMP * JUMP or o.was.basis.z.dot(o.now.basis.z) < 0.6 * o.now.basis.z.length_squared():
			o.up = o.n.get_parent()
			o.was = o.now


func _process(delta: float) -> void:
	look_t -= delta
	if look_t <= 0.0:
		look_t = 0.4
		_choose()
	if off:
		return
	var f := Engine.get_physics_interpolation_fraction()
	for id in all:
		var o: One = all[id]
		if not is_instance_valid(o.n):
			continue
		if o.n.transform != o.shown:
			# Put there by a scene, or a door, or a stopwatch. That's where it is, then.
			o.now = o.n.transform
			o.was = o.now
			o.shown = o.now
		elif o.was != o.now:
			var a := o.was
			var b := o.now
			o.shown = Transform3D(a.basis.x.lerp(b.basis.x, f), a.basis.y.lerp(b.basis.y, f), a.basis.z.lerp(b.basis.z, f), a.origin.lerp(b.origin, f))
			o.n.transform = o.shown
