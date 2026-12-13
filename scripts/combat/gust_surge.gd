extends Node2D
## Anemo Traveler Elemental Burst — Gust Surge.
## A travelling tornado that drags enemies along, deals repeated Anemo
## damage and bounces off the arena walls. Absorbs elements via Swirl.

const DURATION := 4.2
const FADE := 0.35
const SPEED := 220.0
const RADIUS := 140.0
const PULL_RADIUS := 240.0
const TICK := 0.28

var player = null
var duration_mult := 1.0  # blessings (Venti: Stormeye)
var direction := Vector2.RIGHT
var absorbed: int = Element.Type.NONE
var life := 0.0
var _tick_t := 0.1
var _spin := 0.0
var _debris: Array = []


func _ready() -> void:
	direction = direction.normalized() if direction.length() > 0.01 else Vector2.RIGHT
	for i in 12:
		_debris.append(Vector3(randf() * TAU, randf_range(20.0, 110.0), randf_range(-150.0, -10.0)))


func absorb_element(e: int) -> void:
	if absorbed == Element.Type.NONE and Element.can_be_swirled(e):
		absorbed = e


func _physics_process(delta: float) -> void:
	life += delta
	_spin += delta * 9.0
	if life > DURATION * duration_mult + FADE:
		queue_free()
		return
	if life <= DURATION * duration_mult:
		_move(delta)
		_pull_and_hit(delta)
		_absorb_from_hazards(60.0)
	queue_redraw()


func _move(delta: float) -> void:
	var next := global_position + direction * SPEED * delta
	var arena = get_tree().get_first_node_in_group("arena")
	if arena != null and arena.has_method("get_bounds"):
		var b: Rect2 = arena.get_bounds()
		b = b.grow(-70.0)
		if next.x < b.position.x or next.x > b.end.x:
			direction.x = -direction.x
		if next.y < b.position.y or next.y > b.end.y:
			direction.y = -direction.y
		next = global_position + direction * SPEED * delta
	global_position = next


func _pull_and_hit(delta: float) -> void:
	for n in get_tree().get_nodes_in_group("enemies"):
		var e = n
		var to_center: Vector2 = global_position - e.global_position
		var d := to_center.length()
		if d < PULL_RADIUS and d > 10.0:
			var pull := to_center / d * minf(d * 4.0, 520.0)
			e.apply_pull(pull + direction * SPEED * 0.85)
	_tick_t -= delta
	if _tick_t > 0.0 or not is_instance_valid(player):
		return
	_tick_t = TICK
	var hits := 0
	for n in get_tree().get_nodes_in_group("enemies"):
		var e = n
		if not e.is_targetable():
			continue
		var off: Vector2 = e.global_position - global_position
		if off.length() > RADIUS + float(e.body_radius):
			continue
		player.deal_damage(e, 0.7, Element.Type.ANEMO, Vector2.ZERO, 0.6, 0.5, self, 0.0, "burst")
		if absorbed != Element.Type.NONE and is_instance_valid(e) and e.is_targetable():
			player.deal_damage(e, 0.45, absorbed, Vector2.ZERO, 0.0, 0.5, null, 0.0, "burst")
		hits += 1
	if hits > 0:
		Audio.play("hit", -6.0)
		GameState.shake(0.08)


func _draw() -> void:
	var a := 1.0
	if life < 0.2:
		a = life / 0.2
	elif life > DURATION * duration_mult:
		a = clampf(1.0 - (life - DURATION * duration_mult) / FADE, 0.0, 1.0)
	var col := Element.color_of(Element.Type.ANEMO)
	var col2: Color = col if absorbed == Element.Type.NONE else Element.color_of(absorbed)

	# Ground swirl
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, RADIUS, Color(col, 0.12 * a))
	for i in 3:
		var g0 := -_spin * 0.7 + float(i) * TAU / 3.0
		draw_arc(Vector2.ZERO, RADIUS * 0.9, g0, g0 + 1.6, 24, Color(col, 0.5 * a), 6.0)

	# Funnel
	for i in 9:
		var fi := float(i)
		var y := -fi * 22.0
		var rx := 30.0 + fi * 13.0 + sin(_spin + fi) * 5.0
		var sway := sin(_spin * 0.5 + fi * 0.6) * fi * 2.0
		draw_set_transform(Vector2(sway, y), 0.0, Vector2(1.0, 0.32))
		var c2: Color = col2 if i % 3 == 1 else col
		draw_arc(Vector2.ZERO, rx, _spin + fi, _spin + fi + 4.4, 28, Color(c2, 0.7 * a), 7.0)
		draw_arc(Vector2.ZERO, rx * 0.7, -_spin * 1.3 + fi, -_spin * 1.3 + fi + 3.0, 20, Color(1, 1, 1, 0.45 * a), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Debris (leaves and dust caught in the wind)
	for d in _debris:
		var ang: float = d.x + _spin * 0.8
		var pos := Vector2(cos(ang) * d.y * 0.8, d.z + sin(ang) * d.y * 0.25)
		draw_circle(pos, 3.0, Color(0.55, 0.78, 0.45, 0.85 * a))


## Anemo interaction: passing over an elemental hazard absorbs its element.
func _absorb_from_hazards(reach: float) -> void:
	if absorbed != Element.Type.NONE:
		return
	for hz in get_tree().get_nodes_in_group("hazards"):
		if not is_instance_valid(hz):
			continue
		var e: int = hz.element()
		if Element.can_be_swirled(e) and hz.contains(global_position, reach):
			absorb_element(e)
			GameState.damage_number(global_position + Vector2(0, -90), "Absorbed " + Element.name_of(e), Element.color_of(e), 22)
			GameState.fx("swirl", global_position, Element.color_of(e), 90.0, 0.4)
			return
