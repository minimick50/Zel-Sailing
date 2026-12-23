extends Node3D
## A Redsail boarding party, coming over by the bagful. Put a hole in it and nobody's coming.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const Fighter = preload("res://scripts/fighter.gd")
const PACE := 9.5
const OVER := 8.0              # how far above the deck they get out

var main: Node
var ship: Node3D
var size := 2.6
var health := 12
var dead := false
var load_ := 3                 # how many are in it
var kinds: Array = [0, 0, 1]
var spot := Vector3.ZERO       # where on the deck they mean to land, by the ship
var mode := "in"               # in, over, away, down
var wait := 0.8
var v := Vector3.ZERO
var hurt := 0.0
var t := 0.0
var skin: ShaderMaterial
var bag: MeshInstance3D
var riders: Array = []


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("raidballoons")
	set_meta("hit_offset", 3.0)
	skin = main.balloon._paint()
	bag = MeshInstance3D.new()
	bag.mesh = _bag()
	bag.material_override = skin
	add_child(bag)
	Toon.add(self, Toon.model("barrel_body"), Color(0.46, 0.31, 0.21), Vector3(0, 0.55, 0), Vector3.ZERO, Vector3.ONE * 1.9)
	Toon.add(self, Toon.model("barrel_hoops"), Color(0.30, 0.28, 0.28), Vector3(0, 0.55, 0), Vector3.ZERO, Vector3.ONE * 1.9)
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		var foot := Vector3(cos(a) * 0.62, 1.1, sin(a) * 0.62)
		var head := Vector3(cos(a) * 1.0, 3.2, sin(a) * 1.0)
		var line := Toon.add(self, Toon.cyl(0.025, 0.025, foot.distance_to(head), 5), Color(0.78, 0.66, 0.46), (foot + head) * 0.5)
		line.basis = Basis(Quaternion(Vector3.UP, (head - foot).normalized()))
	for k in 2:
		riders.append(Fighter.crew(self, "redsail", ["roar", "wave"][k], Vector3(-0.32 + 0.64 * k, 0.62, 0.0), 0.0, 0.88, Fighter.raider(randi() % 900)))


static func _bag() -> ArrayMesh:
	var side := [[3.0, 0.75], [3.6, 1.45], [4.3, 2.05], [5.1, 2.40], [5.9, 2.36], [6.6, 1.95], [7.1, 1.20], [7.35, 0.0]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hues := [Color(0.74, 0.15, 0.14), Color(0.20, 0.17, 0.24)]
	for i in 10:
		for row in side.size() - 1:
			for c in 3:
				var pts := []
				for q in [[row, c], [row + 1, c], [row + 1, c + 1], [row, c + 1]]:
					var a: float = TAU * (i * 3 + q[1]) / 30.0
					var r: float = side[q[0]][1] * (1.0 + 0.07 * sin(float(q[1]) / 3.0 * PI))
					pts.append(Vector3(cos(a) * r, side[q[0]][0], sin(a) * r))
				st.set_color(hues[i % 2].darkened(0.14 if c == 0 else 0.0))
				for tri in [[0, 1, 2], [0, 2, 3]]:
					for n in tri:
						st.set_normal((pts[n] - Vector3(0, 5.1, 0)).normalized())
						st.add_vertex(pts[n])
	return st.commit()


func _physics_process(delta: float) -> void:
	t += delta
	hurt = maxf(hurt - delta, 0.0)
	skin.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0)))
	match mode:
		"in":
			var to: Vector3 = ship.to_global(spot + Vector3.UP * OVER) - global_position
			v = v.move_toward(to.normalized() * minf(PACE, maxf(to.length() * 0.9, 1.2)), delta * 6.0)
			if to.length() < 1.0:
				mode = "over"
				v = Vector3.ZERO
		"over":
			wait -= delta
			if wait <= 0.0:
				if load_ > 0:
					wait = 0.7
					load_ -= 1
					ship.raider_down(kinds[load_ % kinds.size()], ship.to_local(global_position) + Vector3(randf_range(-0.8, 0.8), -1.4, randf_range(-1.0, 1.0)))
					main.play_sfx("whirr")
					if load_ < riders.size():
						riders[load_].visible = false
				else:
					mode = "away"
					wait = 7.0
					remove_from_group("hittable")
		"away":
			wait -= delta
			var off: Vector3 = (global_position - ship.global_position) * Vector3(1, 0, 1)
			v = v.move_toward((off.normalized() if off.length() > 1.0 else Vector3.RIGHT) * 8.0 + Vector3.UP * 4.0, delta * 5.0)
			if wait <= 0.0:
				queue_free()
		"down":
			v.y = maxf(v.y - 9.0 * delta, -22.0)
			rotation.y += delta * 7.0
			rotation.z = 0.5 * sin(t * 9.0)
			bag.scale = bag.scale.move_toward(Vector3(0.45, 0.75, 0.45), delta * 0.8)
			if global_position.y < 1.0:
				main.play_sfx("splash")
				queue_free()
	global_position += v * delta
	if mode != "down":
		rotation.z = 0.05 * sin(t * 1.7)


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.1:
		return
	health -= dmg
	hurt = 0.3
	v += dir * 2.0
	main.play_sfx("hit")
	if health <= 0:
		dead = true
		mode = "down"
		remove_from_group("hittable")
		main.play_sfx("pop")
		main.play_sfx("boom")
		FX.smoke(main, global_position + Vector3.UP * 5.0, 2.4, 9, Color(0.30, 0.26, 0.30))
		main.spawn_burst(global_position + Vector3.UP * 5.0, Color(0.80, 0.20, 0.18), 34, 0.3)
		main.hitmarks.shout("GOING DOWN", global_position + Vector3.UP * 3.0)
		ship.raid_burst(load_)
