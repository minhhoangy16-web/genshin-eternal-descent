extends "res://scripts/enemies/enemy_base.gd"
## Hilichurl — approaches and performs a clearly telegraphed club smash
## (red circle on the ground fills up before the hit lands).

const STRIKE_RADIUS := 58.0

var _struck := false


func _setup() -> void:
	display_name = "Hilichurl"
	max_hp = 95.0
	damage = 12.0
	move_speed = 150.0
	attack_range = 110.0
	attack_cooldown = 1.5
	windup_time = 0.55
	attack_time = 0.25
	recover_time = 0.55
	body_radius = 18.0
	body_height = 70.0
	poise = 0.3


func _ai_move(delta: float) -> Vector2:
	var to_p := _to_player()
	var d := to_p.length()
	if absf(to_p.x) > 6.0:
		facing = signf(to_p.x)
	_strafe_t -= delta
	if _strafe_t <= 0.0:
		_strafe_t = randf_range(1.0, 2.2)
		_strafe = -_strafe
	var dir := to_p / maxf(d, 1.0)
	var sep := _separation() * 140.0
	if d > attack_range * 0.7:
		return dir * move_speed + sep
	return dir.orthogonal() * _strafe * 50.0 + sep


func _can_attack() -> bool:
	return _to_player().length() < attack_range


func _begin_attack() -> void:
	var to_p := _to_player()
	attack_dir = to_p.normalized() if to_p.length() > 1.0 else Vector2(facing, 0.0)
	if absf(attack_dir.x) > 0.05:
		facing = signf(attack_dir.x)
	attack_point = global_position + attack_dir * 62.0
	_set_state(State.WINDUP)


func _on_attack_start() -> void:
	_struck = false
	Audio.play("enemy_swing", -4.0)


func _attack_update(_delta: float) -> Vector2:
	if not _struck and state_time >= 0.05:
		_struck = true
		_strike_circle(attack_point, STRIKE_RADIUS, damage)
		GameState.fx("puff", attack_point, Color(0.8, 0.7, 0.55), 34.0, 0.3)
	return attack_dir * 330.0 * (1.0 - clampf(state_time / attack_time, 0.0, 1.0))


func _club_angle() -> float:
	match state:
		State.WINDUP:
			var k := clampf(state_time / windup_time * 1.5, 0.0, 1.0)
			var shake: float = 0.05 * sin(anim_t * 40.0) if state_time > windup_time * 0.6 else 0.0
			return lerpf(0.4, -2.3, k) + shake
		State.ATTACK:
			return lerpf(-2.3, 1.0, clampf(state_time / 0.08, 0.0, 1.0))
		State.RECOVER:
			return 1.0 - 0.6 * clampf(state_time / recover_time, 0.0, 1.0)
		State.STAGGER:
			return 1.2
	return 0.4 + sin(anim_t * 4.0) * 0.08


func _draw_body() -> void:
	var moving := state == State.CHASE
	var bob: float = absf(sin(anim_t * 9.0)) * 2.0 if moving else sin(anim_t * 2.5)
	var lean: float = -0.2 if state == State.STAGGER else 0.0
	_flip(Vector2(0, -bob), lean)
	var fur := Color(0.32, 0.23, 0.17)
	var skin := Color(0.64, 0.46, 0.3)
	var bone := Color(0.95, 0.91, 0.8)
	var red := Color(0.78, 0.16, 0.14)
	var walk: float = sin(anim_t * 9.0) * 4.0 if moving else 0.0

	# Legs
	Art.poly_o(self, PackedVector2Array([Vector2(-11, -16), Vector2(-3, -16), Vector2(-3 + walk * 0.5, 0), Vector2(-12 + walk * 0.5, 0)]), _c(fur), 2.0)
	Art.poly_o(self, PackedVector2Array([Vector2(3, -16), Vector2(11, -16), Vector2(12 - walk * 0.5, 0), Vector2(3 - walk * 0.5, 0)]), _c(fur), 2.0)
	# Body and loincloth
	Art.ellipse_o(self, Vector2(0, -27), 17.0, 15.0, _c(skin))
	Art.poly(self, PackedVector2Array([Vector2(-15, -20), Vector2(15, -20), Vector2(11, -9), Vector2(-11, -9)]), _c(Color(0.46, 0.22, 0.15)))
	draw_line(Vector2(-15, -20), Vector2(15, -20), _c(Color(0.25, 0.14, 0.1)), 2.0)
	# Head (fur) and horns
	Art.poly_o(self, PackedVector2Array([Vector2(-8, -55), Vector2(-12, -67), Vector2(-3, -57)]), _c(bone), 2.0)
	Art.poly_o(self, PackedVector2Array([Vector2(6, -57), Vector2(10, -69), Vector2(13, -55)]), _c(bone), 2.0)
	Art.ellipse_o(self, Vector2(2, -46), 14.0, 13.0, _c(fur))
	# Bone mask with red markings
	Art.ellipse_o(self, Vector2(6, -46), 10.0, 11.5, _c(bone), 2.0)
	draw_line(Vector2(1, -51), Vector2(11, -51), _c(red), 2.0)
	draw_line(Vector2(6, -56), Vector2(6, -37), _c(red), 2.0)
	Art.ellipse(self, Vector2(3, -46), 2.0, 2.6, _c(Color(0.1, 0.05, 0.05)))
	Art.ellipse(self, Vector2(10, -46), 2.0, 2.6, _c(Color(0.1, 0.05, 0.05)))
	# Arm + wooden club
	var shoulder := Vector2(10, -31)
	var xf := Transform2D(_club_angle(), shoulder)
	draw_line(shoulder, xf * Vector2(4, 0), _c(skin), 6.0)
	var club := PackedVector2Array([Vector2(0, -3), Vector2(18, -4), Vector2(36, -8), Vector2(41, 0), Vector2(36, 8), Vector2(18, 4), Vector2(0, 3)])
	Art.poly_o(self, xf * club, _c(Color(0.56, 0.37, 0.2)), 2.0)
	Art.ellipse(self, xf * Vector2(4, 0), 4.0, 4.0, _c(skin))


func _draw_telegraph(ci: Node2D) -> void:
	if state != State.WINDUP:
		return
	var k := clampf(state_time / windup_time, 0.0, 1.0)
	var p := ci.to_local(attack_point)
	ci.draw_circle(p, STRIKE_RADIUS, Color(1.0, 0.25, 0.2, 0.16))
	if k > 0.03:
		ci.draw_circle(p, STRIKE_RADIUS * k, Color(1.0, 0.3, 0.2, 0.3))
	ci.draw_arc(p, STRIKE_RADIUS, 0.0, TAU, 40, Color(1.0, 0.35, 0.25, 0.85), 2.5)
