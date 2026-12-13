extends Node2D
## Anemo Traveler Elemental Skill — Palm Vortex.
## A wind vortex that pulls nearby enemies in, deals rapid Anemo ticks and
## finishes with a strong burst. If it Swirls Pyro/Hydro/Electro/Cryo it
## absorbs that element and adds extra elemental damage.

const DURATION := 1.1
const PULL_RADIUS := 230.0
const HIT_RADIUS := 110.0
const BURST_RADIUS := 175.0
const TICK := 0.18

var player = null
var absorbed: int = Element.Type.NONE
var radius_mult := 1.0  # hook for future blessings (e.g. Venti)
var life := 0.0
var _tick_t := 0.05
var _spin := 0.0
var _done := false


func _ready() -> void:
	Audio.play("skill", -2.0)


func absorb_element(e: int) -> void:
	if absorbed == Element.Type.NONE and Element.can_be_swirled(e):
		absorbed = e


func _physics_process(delta: float) -> void:
	if _done:
		return
	life += delta
	_spin += delta * 14.0
	_tick_t -= delta
	var pull_r := PULL_RADIUS * radius_mult
	_absorb_from_hazards(pull_r * 0.4)
	for n in get_tree().get_nodes_in_group("enemies"):
		var e = n
		var to_center: Vector2 = global_position - e.global_position
		var d := to_center.length()
		if d < pull_r and d > 14.0:
			var strength := 380.0 * (0.45 + 0.55 * (1.0 - d / pull_r))
			e.apply_pull(to_center / d * strength)
	if _tick_t <= 0.0:
		_tick_t = TICK
		_hit_area(HIT_RADIUS * radius_mult, 0.22, 0.0, 0.2, 0.5)
	if life >= DURATION:
		_explode()
		return
	queue_redraw()


func _hit_area(radius: float, mult: float, kb_strength: float, stagger: float, energy: float) -> int:
	if not is_instance_valid(player):
		return 0
	var hits := 0
	for n in get_tree().get_nodes_in_group("enemies"):
		var e = n
		if not e.is_targetable():
			continue
		var off: Vector2 = e.global_position - global_position
		if off.length() > radius + float(e.body_radius):
			continue
		var kb: Vector2 = off.normalized() * kb_strength
		player.deal_damage(e, mult, Element.Type.ANEMO, kb, stagger, 0.5, self, energy, "skill")
		if absorbed != Element.Type.NONE and is_instance_valid(e) and e.is_targetable():
			player.deal_damage(e, mult * 0.6, absorbed, Vector2.ZERO, 0.0, 0.5, null, 0.0, "skill")
		hits += 1
	return hits


func _explode() -> void:
	_done = true
	var col := Element.color_of(Element.Type.ANEMO)
	var col2: Color = col if absorbed == Element.Type.NONE else Element.color_of(absorbed)
	GameState.fx("ring", global_position, col, BURST_RADIUS * radius_mult, 0.4)
	GameState.fx("swirl", global_position, col2, BURST_RADIUS * radius_mult * 0.8, 0.45)
	var hits := _hit_area(BURST_RADIUS * radius_mult, 1.9, 380.0, 1.0, 3.0)
	if hits > 0:
		Audio.play("hit_heavy")
		GameState.hitstop(0.06)
	GameState.shake(0.3)
	queue_free()


func _draw() -> void:
	var k := clampf(life / DURATION, 0.0, 1.0)
	var col := Element.color_of(Element.Type.ANEMO)
	var col2: Color = col if absorbed == Element.Type.NONE else Element.color_of(absorbed)
	var pr := PULL_RADIUS * radius_mult
	draw_circle(Vector2.ZERO, pr, Color(col, 0.05))
	draw_arc(Vector2.ZERO, pr, 0.0, TAU, 64, Color(col, 0.18), 2.0)
	var r := 70.0 + k * 25.0
	for i in 4:
		var a0 := _spin + float(i) * TAU / 4.0
		var c: Color = col if i % 2 == 0 else col2
		draw_arc(Vector2.ZERO, r * (0.4 + 0.18 * float(i)), a0, a0 + 2.2, 20, Color(c, 0.8), 6.0 - float(i))
	for i in 3:
		var a1 := -_spin * 0.6 + float(i) * TAU / 3.0
		draw_arc(Vector2.ZERO, pr * (0.55 - 0.3 * k), a1, a1 + 1.0, 16, Color(col, 0.4), 3.0)
	draw_circle(Vector2.ZERO, 14.0 + 6.0 * k, Color(1, 1, 1, 0.85))
	draw_circle(Vector2.ZERO, 22.0 + 6.0 * k, Color(col2, 0.35))
	draw_arc(Vector2.ZERO, r + 6.0, 0.0, TAU, 48, Color(col2, 0.35), 3.0)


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
