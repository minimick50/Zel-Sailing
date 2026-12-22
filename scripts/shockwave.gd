extends Node3D
## A ring of whatever the floor's made of, rolling outward. Jump it.

const WALL_SHADER = preload("res://shaders/shock_wall.gdshader")
const BossScript = preload("res://scripts/boss.gd")

var main: Node
var reach := 10.0
var pace := 11.0
var harm := 2
var r := 0.8
var struck := false
var wall: MeshInstance3D


static func send(game: Node, at: Vector3, how_far: float, speed := 11.0, damage := 2, turf := Color(0.30, 0.36, 0.38), clod := Color(0.48, 0.54, 0.54)) -> Node3D:
	var s := new()
	s.main = game
	s.reach = how_far
	s.pace = speed
	s.harm = damage
	s.position = at + Vector3.UP * 0.12
	s.wall = MeshInstance3D.new()
	s.wall.mesh = BossScript._wall_mesh()
	var m := ShaderMaterial.new()
	m.shader = WALL_SHADER
	m.set_shader_parameter("turf", turf)
	m.set_shader_parameter("clod", clod)
	s.wall.material_override = m
	s.wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(s.wall)
	game.add_child(s)
	return s


func _physics_process(delta: float) -> void:
	r += pace * delta
	wall.scale = Vector3(r, 0.95, r)
	wall.material_override.set_shader_parameter("radius", r)
	wall.material_override.set_shader_parameter("fade", clampf((r - reach + 2.5) / 2.5, 0.0, 1.0))
	var p: CharacterBody3D = main.player
	var d := p.global_position - global_position
	if not struck and absf(Vector2(d.x, d.z).length() - r) < 0.8 and d.y < 0.9 and d.y > -1.5 and p.is_on_floor():
		struck = true
		p.take_damage(harm, Vector3(d.x, 0, d.z).normalized(), true)
	if r > reach:
		queue_free()
