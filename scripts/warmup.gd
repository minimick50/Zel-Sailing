extends Node
## While the title is up, this draws every place and every effect once into a picture
## the size of a stamp that nobody sees. A graphics card has to build its programs the
## first time each kind of thing is drawn; doing it here means the game doesn't catch
## when the player first walks into a cave or fires a gun.

const FX = preload("res://scripts/fx.gd")
const STAGE := Vector3(700, 340, 2600)     # out of everyone's way

var main: Node
var view: SubViewport
var cam: Camera3D
var jobs: Array = []
var undo: Array = []
var linger := 0
var spent := 0.0
var patience := 6.0     # seconds; a machine this slow is better off getting on with it


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	view = SubViewport.new()
	view.size = Vector2i(64, 36)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	cam = Camera3D.new()
	cam.fov = 80.0
	cam.far = 240.0
	view.add_child(cam)
	cam.make_current()
	jobs.append(_effects)
	for room in [[main.dungeon, [Vector3(0, 3, 4), Vector3(0, 3, -14), Vector3(-15, 3, -18), Vector3(0, 4, -34)]], [main.vault, [Vector3(0, 3, 4), Vector3(5, 4, -14), Vector3(8, 5, -34), Vector3(-17, 3, -50), Vector3(0, 4, -64)]],
			[main.hold, [Vector3(0, 3, 4), Vector3(6, 5, -14), Vector3(0, 4, -36), Vector3(0, 4, -64)]], [main.underforge, [Vector3(0, 3, 4), Vector3(0, 3, -14), Vector3(0, 4, -46), Vector3(0, 4, -76)]], [main.stair, [Vector3(0, 3, 8)]]]:
		for p in room[1]:
			jobs.append(_room.bind(room[0], p))
	for i in main.stair.sets.size():
		jobs.append(_band.bind(i))
	for p in [Vector3(0, 3, 6), Vector3(0, 4, -24), Vector3(0, 5, -62)]:
		jobs.append(_quiet.bind(p))
	var files := Array(DirAccess.get_files_at("res://shaders")).filter(func(f): return f.ends_with(".gdshader"))
	for i in range(0, files.size(), 6):
		jobs.append(_paints.bind(files.slice(i, i + 6)))


func _process(delta: float) -> void:
	spent += delta
	if linger > 0:
		linger -= 1
		return
	for f in undo:
		f.call()
	undo.clear()
	if jobs.is_empty() or spent > patience:
		queue_free()
		return
	# A few plain frames after each, so the title keeps moving.
	linger = 2
	jobs.pop_front().call()


func _look(from: Vector3, to: Vector3) -> void:
	cam.look_at_from_position(from, to)


func _show(n: Node3D) -> void:
	var was := n.visible
	n.visible = true
	undo.append(func():
		if not main.in_cave:
			n.visible = was)


func _room(room: Node3D, p: Vector3) -> void:
	var kit: Node3D = room.kit
	_show(room)
	_show(kit)
	_show(kit.hero_lamp)
	for z in kit.zones:
		_show(z.node)
	kit.hero_lamp.position = p + Vector3(0, 4, -4)
	_look(room.to_global(p), room.to_global(p + Vector3(0, -0.8, -5)))


func _band(i: int) -> void:
	_room(main.stair, Vector3(0, 3, 8))
	_show(main.stair.sets[i])


func _quiet(p: Vector3) -> void:
	_show(main.quiet.bed)
	# It's got a sun of its own down there, and a sun shines on everything. So it's there, but it isn't lit.
	var sun: DirectionalLight3D = main.quiet.glow
	var e := sun.light_energy
	sun.light_energy = 0.0
	undo.append(func(): sun.light_energy = e)
	_look(main.quiet.at(p), main.quiet.at(p + Vector3(0, -0.6, -6)))


func _paints(files: Array) -> void:
	## Each paint on a plain sheet, and again on a batch of one: cards build those apart.
	var root := Node3D.new()
	main.add_child(root)
	undo.append(root.queue_free)
	root.position = STAGE
	var sheet := QuadMesh.new()
	for i in files.size():
		var sh: Shader = load("res://shaders/" + files[i])
		if sh.get_mode() != Shader.MODE_SPATIAL:
			continue
		var m := ShaderMaterial.new()
		m.shader = sh
		var mi := MeshInstance3D.new()
		mi.mesh = sheet
		mi.position = Vector3(i - 2.5, 0.6, 0)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = sheet
		mm.instance_count = 1
		mm.set_instance_color(0, Color.WHITE)
		var many := MultiMeshInstance3D.new()
		many.multimesh = mm
		many.position = Vector3(i - 2.5, -0.6, 0)
		for n in [mi, many]:
			n.material_override = m
			root.add_child(n)
	_look(STAGE + Vector3(0, 0, 4), STAGE)


func _effects() -> void:
	var root := Node3D.new()
	main.add_child(root)
	undo.append(root.queue_free)
	linger = 4
	FX.burst(root, STAGE, Color(1.0, 0.6, 0.2), 30, 0.2)
	FX.burst(root, STAGE, Color(0.5, 0.5, 0.5), 14, 0.2)
	FX.burst(root, STAGE, Color(0.4, 0.8, 0.4), 10, 0.1)
	FX.splash(root, STAGE, 1.0, 12)
	FX.muzzle(root, STAGE, Vector3.RIGHT, Color(1.0, 0.8, 0.4), 1.0)
	FX.fireball(root, STAGE, 1.2)
	FX.treasure(root, STAGE)
	FX.shock_ring(root, STAGE, 1.5)
	FX.flash(root, STAGE, Color.WHITE, 1.0)
	_look(STAGE + Vector3(0, 0.6, 4), STAGE)
