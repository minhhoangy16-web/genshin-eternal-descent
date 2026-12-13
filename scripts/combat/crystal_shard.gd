extends Node2D
## Crystallize shard. Floats above the floor for a while; when the Traveler
## walks over it, it becomes an elemental shield (absorbs damage).

const LIFE := 12.0
const PICKUP_RADIUS := 62.0

var element: int = Element.Type.PYRO
var bonus := 0.0  # extra shield fraction from blessings
var _t := 0.0


func _ready() -> void:
	add_to_group("crystal_shards")
	z_index = 4


func shield_amount(max_hp: float) -> float:
	return max_hp * 0.18 * (1.0 + bonus)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	var pl = get_tree().get_first_node_in_group("player")
	if is_instance_valid(pl) and not pl.is_dead() and pl.global_position.distance_to(global_position) <= PICKUP_RADIUS:
		var amt := shield_amount(pl.stats.max_hp)
		pl.add_shield(amt)
		GameState.damage_number(global_position + Vector2(0, -60), "+%d Shield" % roundi(amt), Element.color_of(Element.Type.GEO), 22)
		GameState.fx("ring", global_position + Vector2(0, -20), Element.color_of(element), 60.0, 0.35)
		Audio.play("shield_break", -10.0)
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var fade := clampf((LIFE - _t) / 1.5, 0.0, 1.0)
	var blink := 1.0
	if _t > LIFE - 3.0:
		blink = 0.5 + 0.5 * absf(sin(_t * 10.0))
	var col := Element.color_of(element)
	var geo := Element.color_of(Element.Type.GEO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 16.0, Color(0, 0, 0, 0.25 * fade))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var c := Vector2(0, -26 - 5.0 * sin(_t * 3.0))
	var a := blink * fade
	draw_circle(c, 20.0, Color(col, 0.22 * a))
	var pts := PackedVector2Array([c + Vector2(0, -16), c + Vector2(10, 0), c + Vector2(0, 16), c + Vector2(-10, 0)])
	Art.poly(self, pts, Color(geo.lerp(col, 0.5), a))
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(1, 1, 1, 0.8 * a), 2.0)
	draw_line(c + Vector2(0, -16), c + Vector2(0, 16), Color(1, 1, 1, 0.4 * a), 1.5)
