extends Node2D
## Geo Traveler Elemental Skill — Starfell Sword.
## A meteor falls where you aim (shadow telegraph for 0.3 s), deals Geo
## area damage and leaves a stone construct for 8 s. The construct blocks
## enemies and projectiles' paths (it is solid), and Wake of Earth shatters
## it for extra damage. Geo + an elemental aura = Crystallize shields.

const FALL_TIME := 0.3
const IMPACT_RADIUS := 120.0
const CONSTRUCT_LIFE := 8.0
const CONSTRUCT_RADIUS := 34.0
const MAX_CONSTRUCTS := 2

var player = null
var radius_mult := 1.0
var _t := 0.0
var _landed := false
var _body: StaticBody2D = null


func _ready() -> void:
	add_to_group("geo_constructs_pending")
	Audio.play("skill", -2.0)
	z_index = 0


func _physics_process(delta: float) -> void:
	_t += delta
	if not _landed and _t >= FALL_TIME:
		_land()
	if _landed and _t >= FALL_TIME + CONSTRUCT_LIFE:
		shatter(false)
		return
	queue_redraw()


func _land() -> void:
	_landed = true
	remove_from_group("geo_constructs_pending")
	# Only a couple of constructs at once: the oldest crumbles.
	var existing := get_tree().get_nodes_in_group("geo_constructs")
	if existing.size() >= MAX_CONSTRUCTS:
		existing[0].shatter(false)
	add_to_group("geo_constructs")
	var col := Element.color_of(Element.Type.GEO)
	var r := IMPACT_RADIUS * radius_mult
	GameState.fx("burst", global_position + Vector2(0, -10), col, r, 0.4)
	GameState.fx("shards", global_position + Vector2(0, -20), col, r * 0.8, 0.4)
	GameState.shake(0.25)
	Audio.play("hit_heavy", -4.0)
	if is_instance_valid(player):
		for n in get_tree().get_nodes_in_group("enemies"):
			if not n.is_targetable():
				continue
			var off: Vector2 = n.global_position - global_position
			if off.length() <= r + float(n.body_radius):
				player.deal_damage(n, 2.2, Element.Type.GEO, off.normalized() * 280.0, 1.0, 1.0, self, 1.0, "skill")
	# The construct: a solid stone that blocks movement.
	_body = StaticBody2D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = CONSTRUCT_RADIUS
	shape.shape = circle
	_body.add_child(shape)
	add_child(_body)


## Breaks the construct. With burst=true it explodes for extra Geo damage.
func shatter(burst: bool) -> void:
	if not is_inside_tree():
		return
	remove_from_group("geo_constructs")
	var col := Element.color_of(Element.Type.GEO)
	GameState.fx("shards", global_position + Vector2(0, -30), col, 80.0, 0.4)
	if burst and is_instance_valid(player):
		GameState.fx("burst", global_position, col, 140.0, 0.35)
		for n in get_tree().get_nodes_in_group("enemies"):
			if not n.is_targetable():
				continue
			var off: Vector2 = n.global_position - global_position
			if off.length() <= 140.0 + float(n.body_radius):
				player.deal_damage(n, 1.5, Element.Type.GEO, off.normalized() * 200.0, 0.8, 1.0, null, 0.0, "burst")
	queue_free()


func is_landed() -> bool:
	return _landed


func _draw() -> void:
	var col := Element.color_of(Element.Type.GEO)
	if not _landed:
		var k := clampf(_t / FALL_TIME, 0.0, 1.0)
		var r := IMPACT_RADIUS * radius_mult
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, r * (0.4 + 0.6 * k), Color(col, 0.18))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(col, 0.6), 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var h := 420.0 * (1.0 - k)
		var m := Vector2(0, -h - 40)
		draw_circle(m, 26.0, Color(col, 0.35))
		Art.poly_o(self, PackedVector2Array([m + Vector2(-18, -10), m + Vector2(0, -26), m + Vector2(18, -8), m + Vector2(10, 18), m + Vector2(-12, 16)]), col.darkened(0.2), 2.0)
		return
	var left := FALL_TIME + CONSTRUCT_LIFE - _t
	var a: float = 1.0 if left > 1.5 else 0.55 + 0.45 * absf(sin(_t * 12.0))
	Art.shadow(self, Vector2.ZERO, 40.0, 0.35)
	var stone := Color(0.62, 0.5, 0.33, a)
	Art.poly_o(self, PackedVector2Array([Vector2(-32, 0), Vector2(-26, -58), Vector2(-8, -92), Vector2(14, -84), Vector2(30, -40), Vector2(32, 0)]), stone, 2.5)
	draw_line(Vector2(-10, -80), Vector2(4, -20), Color(col.lightened(0.3), a), 3.0)
	draw_line(Vector2(4, -20), Vector2(18, -46), Color(col.lightened(0.3), a), 3.0)
	draw_circle(Vector2(0, -60), 6.0, Color(col.lightened(0.5), 0.6 * a))
