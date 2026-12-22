extends Control
## The compass. The card turns with the view, so up is always where you are
## looking. An arrow outside the rim blows the way the wind blows. At the helm
## the face also shows where the boat cannot go (red) and where she flies
## (green), with the boat herself in the middle. A gold lozenge on the rim
## points at the current objective.

const Kit = preload("res://scripts/hud_kit.gd")
const REACH := 74.0

var main: Node
var hud: Node
var _gust := 0.0
var _red := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func refresh(delta: float) -> void:
	_gust += delta
	var stuck: bool = main.wind_alarm() or main.player.in_boat and main.boat.sail_level > 0 and main.boat.sail_efficiency() <= 0.5
	_red = move_toward(_red, 1.0 if stuck else 0.0, delta * 3.0)
	queue_redraw()


func bearing(v: Vector3) -> float:
	## The angle on the dial of a direction in the world, clockwise from the top.
	return atan2(v.x, -v.z) + float(main.cam_rig.yaw)


func _draw() -> void:
	var c := size * 0.5
	var aboard: bool = main.player.in_boat
	var wind: float = bearing(main.wind_dir)
	Kit.icon(self, "dial", c)
	if aboard:
		var beat := 0.5 + 0.5 * sin(_gust * 7.0)
		Kit.icon(self, "nogo", c, 1.0, Color(1, 1, 1, 0.92).lerp(Color(1.9, 1.5, 1.4, 1.0), _red * beat), wind + PI)
	Kit.icon(self, "card_rose", c, 1.0, Color(1, 1, 1, 0.75 if aboard else 1.0), float(main.cam_rig.yaw))
	var goal: Variant = hud.goal_point()
	if goal != null:
		var from: Vector3 = main.boat.global_position if aboard else main.player.global_position
		var to: Vector3 = goal - from
		to.y = 0.0
		if to.length() > 6.0:
			var a := bearing(to)
			var pulse := 1.0 + 0.10 * sin(_gust * 4.0)
			Kit.icon(self, "quest", c + Vector2(sin(a), -cos(a)) * (REACH - 4.0), pulse)
	if aboard:
		Kit.icon(self, "boat_top", c, 0.86, Color.WHITE, bearing(main.boat.forward()))
	else:
		Kit.icon(self, "you", c, 0.9, Color.WHITE, bearing(main.player.facing))
	var from_way := Vector2(-sin(wind), cos(wind))
	var slide := 2.5 * sin(_gust * 3.0)
	Kit.icon(self, "windarrow", c + from_way * (REACH + 15.0 - slide), 1.0, Color.WHITE, wind + PI)
	var at := c + from_way * (REACH + 36.0) + Vector2(-30, 5)
	at.y = clampf(at.y, 14.0, size.y - 3.0)
	Kit.text(self, at, "WIND", 13, Color(0.93, 0.97, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 60, Kit.CAPS, 5)
