extends "res://scripts/enemies/enemy_base.gd"
## Abyss Mage — floats at range, teleports away when approached and
## alternates between a 3-orb volley and a telegraphed elemental eruption.
## Variants (set mage_element before adding to the tree): Pyro, Hydro, Cryo,
## Electro. Its shield is immune to its own element and weak to its
## counter-elements (see WEAKNESS); Anemo always deals x1.6.
## Breaking the shield stuns it for 2.4s. Its innate aura makes it a
## perfect Swirl source. Heavy weapons deal extra shield damage.

const ERUPT_RADIUS := 92.0
## Shield damage multipliers per mage element: {incoming element: mult}.
const WEAKNESS := {
	Element.Type.PYRO: {Element.Type.HYDRO: 2.5, Element.Type.CRYO: 2.0},
	Element.Type.HYDRO: {Element.Type.CRYO: 2.5, Element.Type.ELECTRO: 2.0},
	Element.Type.CRYO: {Element.Type.PYRO: 2.5, Element.Type.ELECTRO: 1.6},
	Element.Type.ELECTRO: {Element.Type.CRYO: 2.5, Element.Type.PYRO: 2.0},
}

var mage_element: int = Element.Type.PYRO

var shield_max := 120.0
var shield := 120.0
var _mode := 0  # 0 = fireball volley, 1 = flame eruption
var _blink_cd := 2.0


func _setup() -> void:
	display_name = "%s Abyss Mage" % Element.name_of(mage_element)
	mora_value = 14
	max_hp = 85.0
	damage = 14.0
	move_speed = 95.0
	attack_range = 700.0
	attack_cooldown = 2.4
	windup_time = 0.8
	attack_time = 0.3
	recover_time = 0.7
	body_radius = 18.0
	body_height = 92.0
	mass = 1.4
	poise = 0.9
	shield = shield_max
	aura.element = mage_element
	aura.permanent = true


func _ai_move(delta: float) -> Vector2:
	_blink_cd -= delta
	var to_p := _to_player()
	var d := to_p.length()
	if absf(to_p.x) > 6.0:
		facing = signf(to_p.x)
	if d < 200.0 and _blink_cd <= 0.0:
		_blink()
		return Vector2.ZERO
	_strafe_t -= delta
	if _strafe_t <= 0.0:
		_strafe_t = randf_range(1.5, 3.0)
		_strafe = -_strafe
	var dir := to_p / maxf(d, 1.0)
	var sep := _separation() * 120.0
	if d < 300.0:
		return -dir * move_speed + sep
	if d > 520.0:
		return dir * move_speed + sep
	return dir.orthogonal() * _strafe * move_speed * 0.5 + sep


func _can_attack() -> bool:
	return _to_player().length() < attack_range


func _begin_attack() -> void:
	_mode = 1 if randf() < 0.45 else 0
	windup_time = 1.0 if _mode == 1 else 0.8
	attack_dir = _to_player().normalized()
	if is_instance_valid(player):
		attack_point = player.global_position
	_set_state(State.WINDUP)


func _windup_update(_delta: float) -> void:
	if _mode == 0:
		var to_p := _to_player()
		if to_p.length() > 1.0:
			attack_dir = to_p.normalized()
	if absf(attack_dir.x) > 0.05:
		facing = signf(attack_dir.x)


func _on_attack_start() -> void:
	if _mode == 0:
		var origin := global_position + Vector2(0, -60)
		var base_angle := attack_dir.angle()
		if _player_alive():
			var aim: Vector2 = player.global_position + Vector2(0, -26) - origin
			base_angle = aim.angle()
		for i in 3:
			var a := base_angle + float(i - 1) * 0.28
			var dir := Vector2.from_angle(a)
			_spawn_projectile(origin + dir * 20.0, dir * 330.0, damage, "fireball", mage_element)
		Audio.play("fire", -2.0)
	else:
		_strike_circle(attack_point, ERUPT_RADIUS, damage * 1.3)
		GameState.fx("burst", attack_point, _ecol(), ERUPT_RADIUS, 0.45)
		GameState.fx("ring", attack_point, _ecol().lightened(0.3), ERUPT_RADIUS * 1.2, 0.4)
		GameState.shake(0.15)
		Audio.play("fire")


func _blink() -> void:
	_blink_cd = 4.5
	GameState.fx("puff", global_position + Vector2(0, -40), Color(0.62, 0.32, 0.92), 46.0, 0.4)
	var arena = get_tree().get_first_node_in_group("arena")
	var best := global_position
	if arena != null and arena.has_method("random_point") and _player_alive():
		var ppos: Vector2 = player.global_position
		for i in 12:
			var p: Vector2 = arena.random_point(140.0)
			if p.distance_to(ppos) > 360.0:
				best = p
				break
	global_position = best
	GameState.fx("puff", global_position + Vector2(0, -40), Color(0.62, 0.32, 0.92), 46.0, 0.4)
	Audio.play("dash", -6.0)


func _ecol() -> Color:
	return Element.color_of(mage_element)


func shield_mult_for(element: int) -> float:
	if element == mage_element:
		return 0.0
	if element == Element.Type.ANEMO:
		return 1.6
	var table: Dictionary = WEAKNESS.get(mage_element, {})
	return float(table.get(element, 1.0))


func _modify_incoming(dmg: float, element: int, hit: Dictionary) -> float:
	if shield <= 0.0:
		return dmg
	if dmg <= 0.0:
		return 0.0
	var mult := shield_mult_for(element)
	var label_pos := global_position + Vector2(0, -body_height - 10)
	if mult == 0.0:
		GameState.damage_number(label_pos, "IMMUNE", Color(0.75, 0.7, 0.65), 20)
		return 0.0
	var weapon_mult: float = hit.get("shield_mult", 1.0)
	var absorbed := dmg * mult * weapon_mult
	shield -= absorbed
	GameState.damage_number(label_pos, str(roundi(absorbed)), _ecol().lightened(0.2), 22)
	if shield <= 0.0:
		shield = 0.0
		_break_shield()
	return 0.0


func _break_shield() -> void:
	var pos := global_position + Vector2(0, -50)
	GameState.damage_number(pos + Vector2(0, -60), "SHIELD BROKEN", Color(1.0, 0.82, 0.5), 26)
	GameState.fx("ring", pos, _ecol(), 90.0, 0.5)
	GameState.fx("spark", pos, _ecol().lightened(0.3), 60.0, 0.35)
	GameState.shake(0.2)
	Audio.play("shield_break")
	aura.permanent = false
	aura.gauge = 4.0
	_next_stagger = 2.4
	_set_state(State.STAGGER)


func _can_be_staggered() -> bool:
	return shield <= 0.0 and _stagger_immune <= 0.0


func _extra_bar() -> float:
	return shield / shield_max


func _draw_body() -> void:
	var hover := 10.0 + sin(anim_t * 3.0) * 5.0
	if state == State.STAGGER:
		hover = 3.0 + sin(anim_t * 12.0) * 1.0
	_flip(Vector2(0, -hover))
	var robe := Color(0.3, 0.17, 0.4)
	var robe_dark := Color(0.17, 0.09, 0.25)
	var trim := _ecol()
	var horn := Color(0.86, 0.8, 0.7)

	# Robe
	Art.poly_o(self, PackedVector2Array([
		Vector2(-10, -50), Vector2(10, -50), Vector2(20, -8), Vector2(10, -12),
		Vector2(2, -3), Vector2(-7, -10), Vector2(-20, -6)]), _c(robe))
	draw_polyline(PackedVector2Array([Vector2(-20, -6), Vector2(-7, -10), Vector2(2, -3), Vector2(10, -12), Vector2(20, -8)]), _c(trim), 2.0)
	# Horns
	Art.poly_o(self, PackedVector2Array([Vector2(-12, -72), Vector2(-25, -87), Vector2(-17, -89), Vector2(-6, -76)]), _c(horn), 2.0)
	Art.poly_o(self, PackedVector2Array([Vector2(12, -72), Vector2(25, -87), Vector2(17, -89), Vector2(6, -76)]), _c(horn), 2.0)
	# Hooded head with a void face and glowing eyes
	Art.ellipse_o(self, Vector2(0, -63), 17.0, 16.0, _c(robe_dark))
	Art.ellipse(self, Vector2(4, -61), 10.0, 9.0, _c(Color(0.05, 0.03, 0.08)))
	var eye := _ecol().lightened(0.2)
	Art.ellipse(self, Vector2(1, -62), 2.5, 1.8, _c(eye))
	Art.ellipse(self, Vector2(8, -62), 2.5, 1.8, _c(eye))
	# Staff with a Pyro gem
	draw_line(Vector2(15, -8), Vector2(19, -66), _c(Color(0.25, 0.17, 0.12)), 4.0)
	var gem := Vector2(19, -71)
	var charging := state == State.WINDUP
	var gr := 6.0
	if charging:
		gr += 4.0 + 3.0 * sin(anim_t * 22.0) + 6.0 * clampf(state_time / windup_time, 0.0, 1.0)
	draw_circle(gem, gr + 6.0, _c(Color(_ecol(), 0.3)))
	draw_circle(gem, gr, _c(_ecol().lightened(0.15)))
	draw_circle(gem, gr * 0.45, _c(Color(1.0, 0.95, 0.7)))

	# Shield bubble (drawn un-mirrored)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if shield > 0.0 and state != State.SPAWN:
		var center := Vector2(0, -46 - hover)
		var r := 44.0
		var pulse := 0.6 + 0.2 * sin(anim_t * 5.0)
		var sc := _ecol()
		draw_circle(center, r, Color(sc, 0.13 * _alpha))
		draw_arc(center, r, 0.0, TAU, 40, Color(sc, pulse * _alpha), 2.5)
		for i in 3:
			var a0 := anim_t * 1.5 + float(i) * TAU / 3.0
			draw_arc(center, r - 6.0, a0, a0 + 0.8, 10, Color(sc.lightened(0.35), 0.6 * _alpha), 2.0)


func _draw_telegraph(ci: Node2D) -> void:
	if state != State.WINDUP or _mode != 1:
		return
	var k := clampf(state_time / windup_time, 0.0, 1.0)
	var p := ci.to_local(attack_point)
	var ec := _ecol()
	ci.draw_circle(p, ERUPT_RADIUS, Color(ec, 0.15))
	if k > 0.03:
		ci.draw_circle(p, ERUPT_RADIUS * k, Color(ec, 0.3))
	ci.draw_arc(p, ERUPT_RADIUS, 0.0, TAU, 48, Color(ec.lightened(0.1), 0.9), 3.0)
	ci.draw_arc(p, ERUPT_RADIUS * 0.6, anim_t * 3.0, anim_t * 3.0 + 2.5, 20, Color(ec.lightened(0.35), 0.6), 2.0)
