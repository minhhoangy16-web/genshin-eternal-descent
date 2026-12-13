extends Node2D
## Maguu Kenki's shadow clone (phase 2+). Appears, shows a dash line for
## a moment, dashes through it, then fades. Not an enemy: it can't be hit.

const WARN_TIME := 1.0
const DASH_TIME := 0.25
const FADE_TIME := 0.35
const WIDTH := 60.0

var element: int = Element.Type.ANEMO
var damage := 14.0
var from_pos := Vector2.ZERO
var to_pos := Vector2.ZERO
var _t := 0.0
var _hit := false


func _ready() -> void:
	add_to_group("kenki_clones")
	global_position = from_pos
	GameState.fx("puff", from_pos + Vector2(0, -50), Element.color_of(element), 60.0, 0.4)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t > WARN_TIME and _t <= WARN_TIME + DASH_TIME:
		var k := (_t - WARN_TIME) / DASH_TIME
		global_position = from_pos.lerp(to_pos, clampf(k, 0.0, 1.0))
		_check_hit()
	elif _t > WARN_TIME + DASH_TIME:
		global_position = to_pos
		if _t > WARN_TIME + DASH_TIME + FADE_TIME:
			queue_free()
			return
	queue_redraw()


func _check_hit() -> void:
	if _hit:
		return
	var pl = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(pl) or pl.is_dead():
		return
	var p: Vector2 = pl.global_position
	var closest := Geometry2D.get_closest_point_to_segment(p, from_pos, global_position)
	if closest.distance_to(p) <= WIDTH * 0.5 + 16.0:
		if pl.take_damage(damage, global_position, element, "Maguu Kenki's shadow"):
			_hit = true


func _draw() -> void:
	var col := Element.color_of(element)
	if _t <= WARN_TIME:
		var k := _t / WARN_TIME
		var a := to_local(from_pos)
		var b := to_local(to_pos)
		var dir := (b - a).normalized()
		var side := dir.orthogonal() * WIDTH * 0.5
		Art.poly(self, PackedVector2Array([a + side, b + side, b - side, a - side]), Color(1.0, 0.25, 0.2, 0.12))
		var m := a.lerp(b, k)
		Art.poly(self, PackedVector2Array([a + side, m + side, m - side, a - side]), Color(col, 0.25))
		draw_polyline(PackedVector2Array([a + side, b + side, b - side, a - side, a + side]), Color(1.0, 0.35, 0.3, 0.85), 2.0)
	var alpha := 0.55
	if _t > WARN_TIME + DASH_TIME:
		alpha *= 1.0 - (_t - WARN_TIME - DASH_TIME) / FADE_TIME
	elif _t < 0.3:
		alpha *= _t / 0.3
	_draw_silhouette(Color(col.darkened(0.2), alpha))


func _draw_silhouette(c: Color) -> void:
	Art.ellipse(self, Vector2(0, -50), 22.0, 46.0, c)
	Art.ellipse(self, Vector2(0, -104), 16.0, 16.0, c)
	Art.poly(self, PackedVector2Array([Vector2(-10, -116), Vector2(-20, -138), Vector2(-4, -120)]), c)
	Art.poly(self, PackedVector2Array([Vector2(10, -116), Vector2(20, -138), Vector2(4, -120)]), c)
	draw_line(Vector2(14, -60), Vector2(64, -96), Color(c.lightened(0.5), c.a), 4.0)
