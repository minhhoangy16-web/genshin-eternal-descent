extends Node2D
## A delayed ground strike used by Maguu Kenki (Frostfall). Shows a clear
## filling circle on the floor, then hits the Traveler if still inside.
## Cryo strikes leave a frost patch behind (which also gives the boss Cryo
## if it walks through — a reaction opportunity).

const HazardScript := preload("res://scripts/rooms/hazard.gd")

var radius := 85.0
var delay := 0.9
var damage := 15.0
var element: int = Element.Type.CRYO
var leaves_frost := true
var source_name := "Maguu Kenki"
var _t := 0.0
var _done := false


func _ready() -> void:
	add_to_group("boss_strikes")


func _physics_process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if _t >= delay:
		_impact()
		return
	queue_redraw()


func _impact() -> void:
	_done = true
	var col := Element.color_of(element)
	GameState.fx("shards", global_position + Vector2(0, -20), col, radius, 0.45)
	GameState.fx("burst", global_position, col, radius, 0.35)
	GameState.shake(0.12)
	Audio.play("shield_break", -8.0)
	var pl = get_tree().get_first_node_in_group("player")
	if is_instance_valid(pl) and not pl.is_dead() and pl.global_position.distance_to(global_position) <= radius + 14.0:
		pl.take_damage(damage, global_position, element, source_name)
	if leaves_frost:
		var h = HazardScript.new()
		h.kind = "frost"
		h.radius = radius
		h.lifetime = 6.0
		HazardScript.place(self, h, global_position)
	queue_free()


func _draw() -> void:
	var k := clampf(_t / delay, 0.0, 1.0)
	var col := Element.color_of(element)
	draw_circle(Vector2.ZERO, radius, Color(1.0, 0.25, 0.2, 0.12))
	draw_circle(Vector2.ZERO, radius * k, Color(col, 0.3))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(1.0, 0.35, 0.3, 0.9), 2.5)
	# falling ice shard above the circle
	var h := 260.0 * (1.0 - k)
	var tip := Vector2(0, -h)
	Art.poly(self, PackedVector2Array([tip + Vector2(0, 18), tip + Vector2(9, -14), tip + Vector2(0, -26), tip + Vector2(-9, -14)]), Color(col.lightened(0.3), 0.4 + 0.6 * k))
