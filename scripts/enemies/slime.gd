extends "res://scripts/enemies/enemy_base.gd"
## Elemental Slime — hops toward the Traveler and performs a telegraphed
## leap slam. Always carries its element (a permanent aura), which makes it
## reaction fuel: Swirl it to spread the element, or hit it with another
## element. When it dies it leaves an elemental puddle for a few seconds.
## Set slime_element before adding to the tree.

const SLAM_RADIUS := 70.0
const LEAP_TIME := 0.4
const HazardScript := preload("res://scripts/rooms/hazard.gd")

var slime_element: int = Element.Type.HYDRO
var _leap_from := Vector2.ZERO
var _struck := false


func _setup() -> void:
	display_name = "%s Slime" % Element.name_of(slime_element)
	mora_value = 5
	max_hp = 72.0
	damage = 11.0
	move_speed = 125.0
	attack_range = 220.0
	attack_cooldown = 2.0
	windup_time = 0.75
	attack_time = LEAP_TIME + 0.05
	recover_time = 0.6
	body_radius = 20.0
	body_height = 44.0
	mass = 0.8
	poise = 0.15
	aura.element = slime_element
	aura.permanent = true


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
	# Hopping: fast while in the air, slow between hops.
	var hop := 0.35 + 0.65 * absf(sin(anim_t * 5.0))
	if d > attack_range * 0.6:
		return dir * move_speed * hop + sep
	return dir.orthogonal() * _strafe * 60.0 * hop + sep


func _can_attack() -> bool:
	return _to_player().length() < attack_range


func _begin_attack() -> void:
	var to_p := _to_player()
	attack_dir = to_p.normalized() if to_p.length() > 1.0 else Vector2(facing, 0.0)
	if absf(attack_dir.x) > 0.05:
		facing = signf(attack_dir.x)
	var reach := minf(to_p.length(), attack_range)
	attack_point = global_position + attack_dir * reach
	_set_state(State.WINDUP)


func _on_attack_start() -> void:
	_struck = false
	_leap_from = global_position
	Audio.play("dash", -10.0)


func _attack_update(_delta: float) -> Vector2:
	var k := clampf(state_time / LEAP_TIME, 0.0, 1.0)
	if not _struck and k >= 1.0:
		_struck = true
		_strike_circle(attack_point, SLAM_RADIUS, damage)
		GameState.fx("burst", attack_point, Element.color_of(slime_element), SLAM_RADIUS, 0.3)
		GameState.shake(0.08)
		Audio.play("hit", -8.0)
		return Vector2.ZERO
	if _struck:
		return Vector2.ZERO
	var to := attack_point - global_position
	return to / maxf(LEAP_TIME - state_time, 0.05)


func _on_death() -> void:
	var h = HazardScript.new()
	h.kind = HazardScript.kind_for_element(slime_element)
	h.radius = 70.0
	h.lifetime = 6.0
	HazardScript.place(self, h, global_position)


func _jump_height() -> float:
	if state == State.ATTACK and not _struck:
		var k := clampf(state_time / LEAP_TIME, 0.0, 1.0)
		return sin(k * PI) * 70.0
	if state == State.CHASE:
		return absf(sin(anim_t * 5.0)) * 8.0
	return 0.0


func _draw_body() -> void:
	var col := Element.color_of(slime_element)
	var jump := _jump_height()
	var squash := 1.0
	if state == State.WINDUP:
		squash = 1.0 - 0.25 * clampf(state_time / windup_time, 0.0, 1.0) + 0.03 * sin(anim_t * 40.0)
	elif state == State.CHASE:
		squash = 0.92 + 0.08 * absf(sin(anim_t * 5.0))
	_flip(Vector2(0, -jump))
	var rx := 22.0 / sqrt(squash)
	var ry := 20.0 * squash
	var c := Vector2(0, -ry)
	Art.ellipse_o(self, c, rx, ry, _c(col.darkened(0.05)))
	Art.ellipse(self, c + Vector2(-6, -ry * 0.35), rx * 0.45, ry * 0.3, _c(Color(1, 1, 1, 0.3)))
	# Element-specific crown
	match slime_element:
		Element.Type.PYRO:
			for i in 3:
				var x := -8.0 + float(i) * 8.0
				var fl := 9.0 + 4.0 * sin(anim_t * 12.0 + float(i))
				Art.poly(self, PackedVector2Array([Vector2(x - 5, -ry * 1.8), Vector2(x + 5, -ry * 1.8), Vector2(x, -ry * 1.8 - fl)]), _c(Color(1.0, 0.75, 0.3)))
		Element.Type.HYDRO:
			Art.poly_o(self, PackedVector2Array([Vector2(0, -ry * 2.0 - 12), Vector2(6, -ry * 2.0 - 2), Vector2(0, -ry * 2.0 + 3), Vector2(-6, -ry * 2.0 - 2)]), _c(col.lightened(0.3)), 1.5)
		Element.Type.ELECTRO:
			for i in 3:
				var a := -PI / 2.0 + float(i - 1) * 0.6
				var b := c + Vector2.from_angle(a) * ry
				draw_polyline(PackedVector2Array([b, b + Vector2.from_angle(a + 0.5) * 7.0, b + Vector2.from_angle(a) * 13.0]), _c(col.lightened(0.4)), 2.0)
		Element.Type.CRYO:
			for i in 3:
				var x2 := -9.0 + float(i) * 9.0
				Art.poly_o(self, PackedVector2Array([Vector2(x2 - 4, -ry * 1.85), Vector2(x2 + 4, -ry * 1.85), Vector2(x2, -ry * 1.85 - 12)]), _c(Color(0.9, 1.0, 1.0)), 1.5)
		Element.Type.DENDRO:
			Art.poly_o(self, PackedVector2Array([Vector2(0, -ry * 2.0), Vector2(12, -ry * 2.0 - 10), Vector2(2, -ry * 2.0 - 6)]), _c(col.lightened(0.2)), 1.5)
			Art.poly_o(self, PackedVector2Array([Vector2(0, -ry * 2.0), Vector2(-11, -ry * 2.0 - 8), Vector2(-2, -ry * 2.0 - 5)]), _c(col.lightened(0.2)), 1.5)
	# Face
	var eye := _c(Color(0.08, 0.06, 0.1))
	Art.ellipse(self, c + Vector2(3, -2), 2.6, 3.4, eye)
	Art.ellipse(self, c + Vector2(11, -2), 2.6, 3.4, eye)
	draw_arc(c + Vector2(7, 4), 4.0, 0.2, PI - 0.2, 8, eye, 1.5)


func _draw_telegraph(ci: Node2D) -> void:
	if state != State.WINDUP and not (state == State.ATTACK and not _struck):
		return
	var k: float = clampf(state_time / windup_time, 0.0, 1.0) if state == State.WINDUP else 1.0
	var p := ci.to_local(attack_point)
	var col := Element.color_of(slime_element)
	ci.draw_circle(p, SLAM_RADIUS, Color(1.0, 0.25, 0.2, 0.14))
	if k > 0.03:
		ci.draw_circle(p, SLAM_RADIUS * k, Color(col, 0.28))
	ci.draw_arc(p, SLAM_RADIUS, 0.0, TAU, 40, Color(1.0, 0.35, 0.25, 0.85), 2.5)
