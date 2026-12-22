extends Node3D
## What comes out of the Burning Glass: one straight line of sun for as long as you hold
## the trigger, or until the lens can't take any more.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const REACH := 24.0
const BITE := 0.3              # seconds between one scorch and the next


class Flame extends RefCounted:
	var aflame := true
	var kind := "bolt"
	func set_aflame() -> void:
		pass


var main: Node
var heat := 0.0                # 1 is too hot to hold
var spoiled := false           # overheated: has to cool right down first
var on := false
var bite_t := 0.0
var hum_t := 0.0
var flame := Flame.new()
var core: MeshInstance3D
var halo: MeshInstance3D
var spot: OmniLight3D


func _ready() -> void:
	core = _rod(0.028, Toon.unshaded(Color(1.0, 0.97, 0.82)))
	halo = _rod(0.085, Toon.unshaded(Color(1.0, 0.80, 0.34, 0.34), true))
	spot = OmniLight3D.new()
	spot.light_color = Color(1.0, 0.82, 0.45)
	spot.omni_range = 4.0
	spot.light_energy = 2.4
	add_child(spot)
	visible = false


func _rod(r: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 1.0
	c.radial_segments = 8
	c.rings = 1
	m.mesh = c
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func burn_time() -> float:
	return float(main.weapons.spec("Burning Glass").get("burn", 2.4))


func _process(delta: float) -> void:
	var p: Node3D = main.player
	var want: bool = main.weapons.current == "Burning Glass" and main.state == "play" and p.controls_enabled and p.aiming and not spoiled and Input.is_action_pressed("attack")
	if want and not on:
		main.play_sfx("whirr")
	on = want
	visible = on
	if not on:
		heat = maxf(heat - delta / (2.0 * main.weapons.spec("Burning Glass").reload), 0.0)
		if spoiled and heat <= 0.15:
			spoiled = false
			main.play_sfx("tick")
		return
	heat += delta / burn_time()
	if heat >= 1.0:
		heat = 1.0
		spoiled = true
		main.play_sfx("ice")
		main.hud.show_message("Too hot! Let the lens cool.", 1.6)
		FX.smoke(main, p.muzzle_position(), 0.12, 6)
		return
	var from: Vector3 = p.muzzle_position()
	var dir: Vector3 = (main.weapons.aim_point() - from).normalized()
	var hit := _along(from, dir)
	var to: Vector3 = hit.at
	var l := maxf(from.distance_to(to), 0.05)
	var b := Basis(Quaternion(Vector3.UP, (to - from).normalized())) if absf(dir.y) < 0.999 else Basis.IDENTITY
	for m in [core, halo]:
		var w := 1.0 + 0.18 * sin(Time.get_ticks_msec() * 0.03) + heat * 0.5
		m.global_transform = Transform3D(b * Basis.from_scale(Vector3(w, l, w)), (from + to) * 0.5)
	spot.global_position = to - dir * 0.3
	hum_t -= delta
	if hum_t <= 0.0:
		hum_t = 0.12
		main.spawn_burst(to, Color(1.0, 0.8, 0.4), 3, 0.07)
	bite_t -= delta
	if bite_t <= 0.0:
		bite_t = BITE
		if hit.foe != null:
			scorch(hit.foe, dir)


func _along(from: Vector3, dir: Vector3) -> Dictionary:
	## The first thing in the way.
	var best := REACH
	var foe: Node3D = null
	for e in get_tree().get_nodes_in_group("hittable"):
		var sz: float = e.size if "size" in e else 1.0
		var c: Vector3 = e.global_position + Vector3.UP * float(e.get_meta("hit_offset", 0.6 * sz))
		var along := (c - from).dot(dir)
		if along < 0.3 or along > best + 0.5 or (from + dir * along).distance_to(c) > 0.35 + 0.48 * sz:
			continue
		best = along
		foe = e
	var skip: Array[RID] = []
	if foe is CollisionObject3D:
		skip.append(foe.get_rid())
	var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * best, 1, skip))
	if not wall.is_empty():
		return {"at": wall.position, "foe": null}
	return {"at": from + dir * best, "foe": foe}


func scorch(foe: Node3D, dir: Vector3) -> void:
	main.hitting_shot = flame
	main.might.strike(foe, Vector3(dir.x, 0, dir.z).normalized() * 0.25, 1.4 + 0.5 * main.stair.powder(), "gun")
	main.hitting_shot = null
