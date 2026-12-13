extends Node2D
## Geo Traveler Elemental Burst — Wake of Earth.
## Four rock shockwaves ripple out from the Traveler over ~2 s, each dealing
## Geo area damage and knocking enemies back. When it starts, every Starfell
## construct shatters in an extra explosion.

const WAVES := 4
const INTERVAL := 0.6
const RADIUS := 230.0

var player = null
var direction := Vector2.RIGHT  # unused (kept for the shared burst API)
var duration_mult := 1.0
var _t := 0.0
var _waves_done := 0
var _ring_t := -1.0


func _ready() -> void:
	Audio.play("burst")
	GameState.shake(0.35)
	for c in get_tree().get_nodes_in_group("geo_constructs"):
		c.shatter(true)
	_wave()


func _physics_process(delta: float) -> void:
	_t += delta
	if is_instance_valid(player):
		global_position = player.global_position
	_ring_t += delta
	var interval := INTERVAL * duration_mult
	if _waves_done < WAVES and _t >= float(_waves_done) * interval:
		_wave()
	if _waves_done >= WAVES and _ring_t > 0.5:
		queue_free()
		return
	queue_redraw()


func _wave() -> void:
	_waves_done += 1
	_ring_t = 0.0
	var col := Element.color_of(Element.Type.GEO)
	GameState.fx("ring", global_position, col, RADIUS, 0.45)
	GameState.fx("shards", global_position + Vector2(0, -10), col, RADIUS * 0.7, 0.4)
	GameState.shake(0.2)
	Audio.play("hit_heavy", -6.0)
	if not is_instance_valid(player):
		return
	for n in get_tree().get_nodes_in_group("enemies"):
		if not n.is_targetable():
			continue
		var off: Vector2 = n.global_position - global_position
		if off.length() <= RADIUS + float(n.body_radius):
			player.deal_damage(n, 1.6, Element.Type.GEO, off.normalized() * 240.0, 0.9, 1.0, null, 0.0, "burst")


func _draw() -> void:
	if _ring_t < 0.0 or _ring_t > 0.5:
		return
	var k := _ring_t / 0.5
	var col := Element.color_of(Element.Type.GEO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	draw_arc(Vector2.ZERO, RADIUS * k, 0.0, TAU, 48, Color(col, 1.0 - k), 8.0 * (1.0 - k) + 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in 10:
		var a := float(i) * TAU / 10.0
		var p := Vector2(cos(a) * RADIUS * k, sin(a) * RADIUS * k * 0.6)
		var h := 26.0 * (1.0 - k)
		Art.poly(self, PackedVector2Array([p + Vector2(-7, 0), p + Vector2(7, 0), p + Vector2(0, -h)]), Color(0.7, 0.56, 0.35, 1.0 - k))
