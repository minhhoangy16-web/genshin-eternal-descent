extends Node2D
## Enemy projectile (crossbow bolts, fireballs). Moves in a straight line,
## damages the player on contact (passes through during dash i-frames) and
## breaks on walls and pillars.

var velocity := Vector2.ZERO
var damage := 10.0
var kind := "arrow"
var element: int = Element.Type.NONE
var source_name := ""
var life := 3.5
var radius := 10.0
var _t := 0.0


func _ready() -> void:
	if kind == "fireball":
		radius = 15.0


func _physics_process(delta: float) -> void:
	_t += delta
	global_position += velocity * delta
	if _t >= life:
		queue_free()
		return
	var pl = get_tree().get_first_node_in_group("player")
	if is_instance_valid(pl) and not pl.is_dead():
		var target: Vector2 = pl.global_position + Vector2(0, -26)
		if global_position.distance_to(target) < radius + 16.0:
			if pl.take_damage(damage, global_position - velocity.normalized() * 30.0, element, source_name):
				_impact()
				return
	var q := PhysicsPointQueryParameters2D.new()
	q.position = global_position + Vector2(0, 28)  # the floor point under the projectile
	q.collision_mask = 1
	if not get_world_2d().direct_space_state.intersect_point(q, 1).is_empty():
		_impact()
		return
	queue_redraw()


func _ecol() -> Color:
	if element == Element.Type.NONE or element == Element.Type.PYRO:
		return Color(1.0, 0.5, 0.2)
	return Element.color_of(element)


func _impact() -> void:
	if kind == "fireball":
		GameState.fx("burst", global_position, _ecol(), 34.0, 0.3)
	else:
		GameState.fx("spark", global_position, Color(0.9, 0.85, 0.75), 22.0, 0.2)
	queue_free()


func _draw() -> void:
	var d := velocity.normalized()
	if kind == "arrow":
		var o := d.orthogonal()
		draw_line(-d * 28.0, d * 4.0, Color(1.0, 0.3, 0.25, 0.35), 8.0)
		draw_line(-d * 22.0, d * 2.0, Color(0.55, 0.38, 0.22), 3.0)
		Art.poly(self, PackedVector2Array([d * 12.0, o * 4.5, -o * 4.5]), Color(0.86, 0.86, 0.92))
		draw_line(-d * 22.0 + o * 4.0, -d * 16.0, Color(0.9, 0.9, 0.85), 2.0)
		draw_line(-d * 22.0 - o * 4.0, -d * 16.0, Color(0.9, 0.9, 0.85), 2.0)
	else:
		var flick := sin(_t * 30.0) * 2.0
		var c := _ecol()
		for i in 4:
			var off := -d * (float(i) * 9.0)
			draw_circle(off, radius - float(i) * 2.5, Color(c, 0.25 - float(i) * 0.05))
		draw_circle(Vector2.ZERO, radius + 4.0 + flick, Color(c.darkened(0.1), 0.35))
		draw_circle(Vector2.ZERO, radius, c.lightened(0.1))
		draw_circle(Vector2.ZERO, radius * 0.5, c.lightened(0.6))
