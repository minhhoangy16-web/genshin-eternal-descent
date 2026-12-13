extends "res://scripts/enemies/enemy_base.gd"
## Hilichurl Shooter — keeps its distance, repositions when approached and
## fires crossbow bolts. A red aim line warns before each shot; the line
## locks (turns solid) shortly before firing so the player can dodge.

const BOLT_SPEED := 720.0
const LOCK_TIME := 0.3

var _locked := false


func _setup() -> void:
	display_name = "Hilichurl Shooter"
	mora_value = 8
	max_hp = 65.0
	damage = 11.0
	move_speed = 135.0
	attack_range = 720.0
	attack_cooldown = 2.3
	windup_time = 0.85
	attack_time = 0.15
	recover_time = 0.45
	body_radius = 16.0
	body_height = 66.0
	poise = 0.2


func _ai_move(delta: float) -> Vector2:
	var to_p := _to_player()
	var d := to_p.length()
	if absf(to_p.x) > 6.0:
		facing = signf(to_p.x)
	_strafe_t -= delta
	if _strafe_t <= 0.0:
		_strafe_t = randf_range(1.2, 2.4)
		_strafe = -_strafe
	var dir := to_p / maxf(d, 1.0)
	var sep := _separation() * 140.0
	if d < 260.0:
		return -dir * move_speed * 1.1 + sep
	if d > 560.0:
		return dir * move_speed + sep
	return dir.orthogonal() * _strafe * move_speed * 0.55 + sep


func _can_attack() -> bool:
	var d := _to_player().length()
	return d < attack_range and d > 140.0


func _begin_attack() -> void:
	_locked = false
	attack_dir = _to_player().normalized()
	_set_state(State.WINDUP)


func _windup_update(_delta: float) -> void:
	if not _locked:
		var to_p := _to_player()
		if to_p.length() > 1.0:
			attack_dir = to_p.normalized()
		if state_time >= windup_time - LOCK_TIME:
			_locked = true
	if absf(attack_dir.x) > 0.05:
		facing = signf(attack_dir.x)


func _on_attack_start() -> void:
	_spawn_projectile(global_position + Vector2(0, -30) + attack_dir * 24.0, attack_dir * BOLT_SPEED, damage, "arrow")
	Audio.play("shoot", -3.0)


func _draw_body() -> void:
	var moving := state == State.CHASE
	var bob: float = absf(sin(anim_t * 10.0)) * 2.0 if moving else sin(anim_t * 2.5)
	_flip(Vector2(0, -bob))
	var fur := Color(0.3, 0.22, 0.17)
	var skin := Color(0.6, 0.44, 0.3)
	var bone := Color(0.94, 0.9, 0.8)
	var hood := Color(0.3, 0.5, 0.32)
	var walk: float = sin(anim_t * 10.0) * 4.0 if moving else 0.0

	Art.poly_o(self, PackedVector2Array([Vector2(-9, -15), Vector2(-2, -15), Vector2(-2 + walk * 0.5, 0), Vector2(-10 + walk * 0.5, 0)]), _c(fur), 2.0)
	Art.poly_o(self, PackedVector2Array([Vector2(2, -15), Vector2(9, -15), Vector2(10 - walk * 0.5, 0), Vector2(2 - walk * 0.5, 0)]), _c(fur), 2.0)
	Art.ellipse_o(self, Vector2(0, -26), 14.0, 13.0, _c(skin))
	# Scarf / hood
	Art.poly_o(self, PackedVector2Array([Vector2(-14, -38), Vector2(12, -38), Vector2(8, -31), Vector2(-20, -24)]), _c(hood), 2.0)
	Art.ellipse_o(self, Vector2(2, -45), 13.0, 12.0, _c(fur))
	Art.poly(self, PackedVector2Array([Vector2(-13, -48), Vector2(-4, -60), Vector2(12, -58), Vector2(15, -50), Vector2(-2, -53)]), _c(hood))
	# Mask
	Art.ellipse_o(self, Vector2(6, -44), 9.0, 10.0, _c(bone), 2.0)
	draw_line(Vector2(2, -46), Vector2(11, -46), _c(Color(0.2, 0.45, 0.3)), 2.0)
	Art.ellipse(self, Vector2(4, -43), 1.8, 2.4, _c(Color(0.1, 0.05, 0.05)))
	Art.ellipse(self, Vector2(10, -43), 1.8, 2.4, _c(Color(0.1, 0.05, 0.05)))

	# Crossbow aimed at the target (angle converted to mirrored local space)
	var aim := Vector2(attack_dir.x * facing, attack_dir.y)
	var la: float = aim.angle() if (state == State.WINDUP or state == State.ATTACK) else 0.25
	var hand := Vector2(8, -28)
	var xf := Transform2D(la, hand)
	Art.poly_o(self, xf * PackedVector2Array([Vector2(-6, -2), Vector2(26, -2), Vector2(26, 2), Vector2(-6, 2)]), _c(Color(0.5, 0.33, 0.2)), 2.0)
	draw_polyline(xf * PackedVector2Array([Vector2(16, -14), Vector2(22, 0), Vector2(16, 14)]), _c(Color(0.35, 0.24, 0.16)), 3.0)
	var pull: float = -4.0 if state == State.WINDUP else 8.0
	draw_polyline(xf * PackedVector2Array([Vector2(16, -14), Vector2(pull, 0), Vector2(16, 14)]), _c(Color(0.9, 0.88, 0.8)), 1.0)
	Art.ellipse(self, hand, 4.0, 4.0, _c(skin))


func _draw_telegraph(ci: Node2D) -> void:
	if state != State.WINDUP:
		return
	var k := clampf(state_time / windup_time, 0.0, 1.0)
	var start := ci.to_local(global_position)
	var end := start + attack_dir * 1100.0
	if _locked:
		ci.draw_line(start, end, Color(1.0, 0.2, 0.15, 0.25), 14.0)
		ci.draw_line(start, end, Color(1.0, 0.35, 0.25, 0.9), 3.0)
	else:
		ci.draw_line(start, end, Color(1.0, 0.3, 0.25, 0.15 + 0.3 * k), 2.0)
