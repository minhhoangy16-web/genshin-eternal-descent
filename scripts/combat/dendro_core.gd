extends Node2D
## Dendro Core (from Bloom). Sits on the floor for a few seconds, then
## bursts and damages nearby enemies. Electro nearby turns it into a
## homing seed (Hyperbloom); Pyro nearby makes it explode hugely (Burgeon).

const LIFE := 5.0
const TRIGGER_RADIUS := 130.0
const BLOOM_RADIUS := 110.0
const BURGEON_RADIUS := 190.0
const SEED_SPEED := 760.0

var source: Dictionary = {}
var _t := 0.0
var _mode := "core"  # core, seed
var _target = null
var _seed_life := 0.0
var _done := false


func _ready() -> void:
	add_to_group("dendro_cores")
	z_index = 5


func _physics_process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if _mode == "core":
		if _t >= LIFE:
			burst()
			return
	else:
		_seed_life += delta
		if not is_instance_valid(_target) or not _target.is_targetable():
			_target = _nearest_enemy(900.0)
		if _target == null or _seed_life > 2.5:
			_finish()
			return
		var aim: Vector2 = _target.global_position + Vector2(0, -30)
		var to := aim - global_position
		if to.length() < 24.0:
			_seed_hit(_target)
			return
		global_position += to.normalized() * SEED_SPEED * delta
	queue_redraw()


func _dmg_mult() -> float:
	return 1.0 + float(source.get("bonus", 0.0))


func _base() -> float:
	return float(source.get("base_attack", 20.0))


func _hit_dict(dmg: float, kb: Vector2) -> Dictionary:
	return Reactions.reaction_hit(dmg, Element.Type.DENDRO, source, kb, 0.6)


## Natural Bloom burst.
func burst() -> void:
	if _done or _mode != "core":
		return
	_explode(BLOOM_RADIUS, _base() * 1.3 * _dmg_mult(), "Bloom")


## Electro → Hyperbloom, Pyro → Burgeon.
func react(elem: int) -> void:
	if _done or _mode != "core":
		return
	if elem == Element.Type.ELECTRO:
		GameState.record_reaction("Hyperbloom")
		GameState.damage_number(global_position + Vector2(0, -50), "Hyperbloom", Color(0.75, 0.95, 0.45), 24)
		_mode = "seed"
		_target = _nearest_enemy(900.0)
		Audio.play("dash", -6.0)
		var extra := int(Reactions.attacker_mod(source, "hyperbloom_extra"))
		for i in extra:
			var s = get_script().new()
			s.source = source
			s._mode = "seed"
			get_parent().add_child(s)
			s.global_position = global_position + Vector2.from_angle(randf() * TAU) * 20.0
	elif elem == Element.Type.PYRO:
		GameState.record_reaction("Burgeon")
		_explode(BURGEON_RADIUS, _base() * 2.0 * _dmg_mult(), "Burgeon")


func _explode(radius: float, dmg: float, label: String) -> void:
	_done = true
	var col := Element.color_of(Element.Type.DENDRO)
	if label == "Burgeon":
		GameState.damage_number(global_position + Vector2(0, -50), "Burgeon", Color(1.0, 0.7, 0.35), 26)
		GameState.fx("burst", global_position, Color(1.0, 0.55, 0.25), radius, 0.45)
		GameState.shake(0.25)
	GameState.fx("burst", global_position, col, radius * 0.8, 0.4)
	GameState.fx("petals", global_position + Vector2(0, -10), col.lightened(0.2), radius, 0.5)
	Audio.play("hit_heavy", -6.0)
	for n in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(n) or not n.is_targetable():
			continue
		var off: Vector2 = n.global_position - global_position
		if off.length() <= radius + float(n.body_radius):
			n.take_hit(_hit_dict(dmg, off.normalized() * 220.0))
	var shield_amt := Reactions.attacker_mod(source, "core_shield")
	if shield_amt > 0.0:
		var pl = get_tree().get_first_node_in_group("player")
		if is_instance_valid(pl) and pl.global_position.distance_to(global_position) < 260.0:
			pl.add_shield(shield_amt)
	_finish()


func _seed_hit(e) -> void:
	_done = true
	GameState.fx("petals", e.global_position + Vector2(0, -30), Element.color_of(Element.Type.DENDRO), 50.0, 0.35)
	e.take_hit(_hit_dict(_base() * 1.6 * _dmg_mult(), Vector2.ZERO))
	_finish()


func _finish() -> void:
	_done = true
	remove_from_group("dendro_cores")
	queue_free()


func _nearest_enemy(max_d: float):
	var best = null
	var bd := max_d
	for n in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(n) or not n.is_targetable():
			continue
		var d: float = n.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = n
	return best


func _draw() -> void:
	var col := Element.color_of(Element.Type.DENDRO)
	if _mode == "seed":
		draw_circle(Vector2.ZERO, 14.0, Color(col, 0.35))
		draw_circle(Vector2.ZERO, 8.0, col.lightened(0.3))
		draw_circle(Vector2.ZERO, 3.0, Color(1, 1, 1))
		return
	var k := clampf(_t / LIFE, 0.0, 1.0)
	var pulse := 1.0 + 0.12 * sin(_t * (6.0 + 14.0 * k))
	# shadow + ring showing the burst area as the timer runs out
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 18.0, Color(0, 0, 0, 0.3))
	draw_arc(Vector2.ZERO, BLOOM_RADIUS, -PI / 2.0, -PI / 2.0 + TAU * k, 40, Color(col, 0.35), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var c := Vector2(0, -18 - 4.0 * sin(_t * 3.0))
	draw_circle(c, 16.0 * pulse, Color(col, 0.3))
	draw_circle(c, 11.0 * pulse, col)
	draw_circle(c, 5.0, col.lightened(0.5))
	for i in 3:
		var a := _t * 2.0 + float(i) * TAU / 3.0
		var p := c + Vector2.from_angle(a) * 12.0
		Art.poly(self, PackedVector2Array([p, p + Vector2.from_angle(a + 0.6) * 9.0, p + Vector2.from_angle(a) * 12.0]), col.darkened(0.2))
