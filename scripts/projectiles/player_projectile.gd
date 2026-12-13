extends Node2D
## Projectile fired by the Traveler's weapons (wind blades, wind lances,
## arrows; catalyst orbs later). Damages each enemy once, can pierce,
## carries an element, can explode on hit and breaks on walls.

var player = null
var kind := "blade"
var velocity := Vector2.ZERO
var life := 0.3
var mult := 0.5
var element: int = Element.Type.NONE
var radius := 40.0
var pierce := 99
var level := 0  # arrows: charge level (0-2) for visuals
var explode_radius := 0.0  # > 0: bursts on every enemy hit
var explode_mult := 0.0
var hitstop := 0.0
var homing := 0.0  # orbs: max turn rate (rad/s) toward the nearest enemy
var source = null  # passed to reactions (e.g. Catalyst attunement)
var extra_element: int = Element.Type.NONE  # second elemental hit
var extra_mult := 0.0
var tag := "other"  # "normal" / "charged" for blessing bonuses
var split := 0  # Bow refinement: critical arrows split into N arrows
var chain := 0  # Catalyst refinement: orbs bounce to N more enemies
var is_split := false
var _t := 0.0
var _hit: Array = []


func _physics_process(delta: float) -> void:
	_t += delta
	if homing > 0.0:
		_steer(delta)
	global_position += velocity * delta
	if _t >= life:
		queue_free()
		return
	if is_instance_valid(player):
		var gauge: float = 1.0 if element != Element.Type.NONE else 0.0
		for n in get_tree().get_nodes_in_group("enemies"):
			var e = n
			if _hit.has(e) or not e.is_targetable():
				continue
			var epos: Vector2 = e.global_position + Vector2(0, -20)
			if epos.distance_to(global_position) > radius + float(e.body_radius):
				continue
			_hit.append(e)
			player.deal_damage(e, mult, element, velocity.normalized() * 220.0, 0.6, gauge, source, 0.5, tag)
			var was_crit: bool = player.last_hit_crit
			if extra_element != Element.Type.NONE and is_instance_valid(e) and e.is_targetable():
				player.deal_damage(e, extra_mult, extra_element, Vector2.ZERO, 0.0, 0.5, null, 0.0)
			GameState.fx("spark", epos, Element.color_of(element), 28.0, 0.2)
			if hitstop > 0.0:
				GameState.hitstop(hitstop)
				hitstop = 0.0
			if explode_radius > 0.0:
				_explode(epos)
			if was_crit and split > 0 and not is_split:
				_split_arrows(epos)
			if chain > 0 and _bounce(epos):
				chain -= 1
				continue
			pierce -= 1
			if pierce <= 0:
				queue_free()
				return
	var q := PhysicsPointQueryParameters2D.new()
	q.position = global_position + Vector2(0, 24)
	q.collision_mask = 1
	if not get_world_2d().direct_space_state.intersect_point(q, 1).is_empty():
		queue_free()
		return
	queue_redraw()


func _split_arrows(at: Vector2) -> void:
	for i in split:
		var ang := (float(i) - float(split - 1) * 0.5) * 0.9
		var child = get_script().new()
		child.player = player
		child.kind = kind
		child.velocity = velocity.rotated(ang + (0.45 if split == 1 else 0.0))
		child.life = 0.35
		child.mult = mult * 0.5
		child.element = element
		child.radius = radius
		child.pierce = 1
		child.tag = tag
		child.is_split = true
		child._hit = _hit.duplicate()
		get_parent().add_child(child)
		child.global_position = at


## Redirects toward the nearest enemy not yet hit. Returns false if none.
func _bounce(at: Vector2) -> bool:
	var best = null
	var best_d := 360.0
	for n in get_tree().get_nodes_in_group("enemies"):
		var e = n
		if _hit.has(e) or not e.is_targetable():
			continue
		var epos: Vector2 = e.global_position + Vector2(0, -20)
		var d := epos.distance_to(at)
		if d < best_d:
			best_d = d
			best = epos
	if best == null:
		return false
	var target: Vector2 = best
	velocity = (target - global_position).normalized() * velocity.length()
	_t = minf(_t, life * 0.5)
	GameState.fx("ring", at, Element.color_of(element), 24.0, 0.2)
	return true


func _steer(delta: float) -> void:
	var best = null
	var best_d := 320.0
	var dir := velocity.normalized()
	for n in get_tree().get_nodes_in_group("enemies"):
		var e = n
		if _hit.has(e) or not e.is_targetable():
			continue
		var off: Vector2 = (e.global_position + Vector2(0, -20)) - global_position
		var d := off.length()
		if d < best_d and dir.dot(off / maxf(d, 1.0)) > 0.2:
			best_d = d
			best = off
	if best == null:
		return
	var want: float = dir.angle_to(best)
	var turn := clampf(want, -homing * delta, homing * delta)
	velocity = velocity.rotated(turn)


func _explode(center: Vector2) -> void:
	var col := Element.color_of(element)
	GameState.fx("swirl", center, col, explode_radius, 0.4)
	GameState.fx("ring", center, col, explode_radius * 1.1, 0.35)
	Audio.play("hit_heavy", -4.0)
	var gauge: float = 1.0 if element != Element.Type.NONE else 0.0
	for n in get_tree().get_nodes_in_group("enemies"):
		var e = n
		if not e.is_targetable():
			continue
		var off: Vector2 = (e.global_position + Vector2(0, -20)) - center
		if off.length() > explode_radius + float(e.body_radius):
			continue
		player.deal_damage(e, explode_mult, element, off.normalized() * 260.0, 0.7, gauge, null, 0.0)


func _draw() -> void:
	var d := velocity.normalized()
	var a := 1.0 - (_t / maxf(life, 0.01)) * 0.6
	var col := Element.color_of(element)
	if kind == "orb":
		var oc: Color = Element.color_of(extra_element) if extra_element != Element.Type.NONE else col
		var r := radius
		for i in 4:
			var tail := -d * (float(i) * r * 0.7)
			draw_circle(tail, r * (0.8 - 0.15 * float(i)), Color(col, 0.18 - 0.04 * float(i)))
		draw_circle(Vector2.ZERO, r + 5.0 + sin(_t * 30.0) * 1.5, Color(oc, 0.3))
		draw_circle(Vector2.ZERO, r, Color(col, 0.85))
		draw_circle(Vector2.ZERO, r * 0.5, Color(1, 1, 1, 0.95))
		draw_arc(Vector2.ZERO, r * 0.8, _t * 12.0, _t * 12.0 + 2.0, 12, Color(1, 1, 1, 0.7), 2.0)
	elif kind == "arrow":
		var o := d.orthogonal()
		var glow_col: Color = col if level >= 2 else (Color(1.0, 0.85, 0.45) if level == 1 else Color(1, 1, 1))
		var tail := 26.0 + 10.0 * float(level)
		draw_line(-d * (tail + 14.0), d * 4.0, Color(glow_col, 0.3 + 0.15 * float(level)), 6.0 + 4.0 * float(level))
		draw_line(-d * tail, d * 2.0, Color(0.6, 0.42, 0.25), 3.0)
		Art.poly(self, PackedVector2Array([d * 12.0, o * 4.5, -o * 4.5]), Color(0.92, 0.92, 0.96))
		draw_line(-d * tail + o * 4.0, -d * (tail - 7.0), Color(0.95, 0.95, 0.9), 2.0)
		draw_line(-d * tail - o * 4.0, -d * (tail - 7.0), Color(0.95, 0.95, 0.9), 2.0)
		if level >= 2:
			draw_circle(d * 6.0, 7.0 + sin(_t * 40.0) * 1.5, Color(col, 0.55))
	elif kind == "lance":
		draw_line(-d * 70.0, d * 20.0, Color(col, 0.45 * a), 16.0)
		draw_line(-d * 60.0, d * 24.0, Color(1, 1, 1, 0.85 * a), 3.0)
		draw_circle(d * 20.0, 7.0, Color(col, 0.8 * a))
	else:
		var ang := d.angle()
		draw_arc(-d * 12.0, radius, ang - 1.1, ang + 1.1, 20, Color(col, 0.55 * a), 10.0)
		draw_arc(-d * 12.0, radius - 4.0, ang - 0.9, ang + 0.9, 20, Color(1, 1, 1, 0.8 * a), 3.0)
