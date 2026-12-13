class_name WeaponBehavior
extends RefCounted
## Base "attack component" for every weapon.
## The player controller owns input, states, dash and skills. The equipped
## weapon decides how attacks move, hit, look and sound. Numbers come from
## the weapon's WeaponData (.tres); subclasses add signature mechanics.
## Adding a weapon = new .tres + (optionally) a small subclass. The player
## controller never changes.

const PlayerProjectile := preload("res://scripts/projectiles/player_projectile.gd")

var player = null
var data: WeaponData
var index := -1
var step: Dictionary = {}
var attack_dir := Vector2.RIGHT
var angle := 1.8
var extend := 0.0
var swing_from := 0.0
var swing_to := 0.0
var trail_t := 0.0
var trail_kind := ""
## True while the charged attack (not the combo) is playing.
var charged_active := false
var _hits_done := 0


func setup(p, d: WeaponData) -> void:
	player = p
	data = d
	angle = idle_angle(1.0)


# --------------------------------------------------------------------------
# Info
# --------------------------------------------------------------------------
func combo_length() -> int:
	return data.combo.size()


func charge_time() -> float:
	return data.charge_time


func charge_mode() -> String:
	return str(data.charged.get("mode", "release"))


func speed() -> float:
	return maxf(data.attack_speed * player.stats.attack_speed, 0.1)


func step_time(key: String, default_value: float) -> float:
	return float(step.get(key, default_value)) / speed()


func duration() -> float:
	return step_time("time", 0.3)


func chain_ratio() -> float:
	return float(step.get("chain", 0.55))


func hit_times() -> Array:
	if step.has("hits"):
		return step["hits"]
	return [step.get("hit_at", 0.08)]


func all_hits_done() -> bool:
	return _hits_done >= hit_times().size()


func element() -> int:
	return player.current_element


func idle_angle(facing: float) -> float:
	return PI * 0.58 if facing > 0.0 else PI * 0.42


## Blessing/refinement helpers.
func pmod(key: String) -> float:
	return player.mod(key)


func range_mult() -> float:
	return 1.0 + pmod("weapon_range") / 100.0


func attack_tag() -> String:
	return "charged" if charged_active else "normal"


func is_finisher() -> bool:
	return not charged_active and index == combo_length() - 1


func blade_length() -> float:
	return WeaponArt.length_of(data.art)


# --------------------------------------------------------------------------
# Normal attack
# --------------------------------------------------------------------------
func begin_attack(i: int, dir: Vector2) -> void:
	index = i
	step = data.combo[i]
	charged_active = false
	_begin_step(dir)
	Audio.play(str(step.get("sound", "swing")), -3.0)


func _begin_step(dir: Vector2) -> void:
	attack_dir = dir
	_hits_done = 0
	swing_from = float(step.get("from", 0.0))
	swing_to = float(step.get("to", 0.0))
	extend = 0.0
	trail_t = 0.0
	trail_kind = str(step.get("trail", "arc"))


func update_attack(st: float, _delta: float) -> void:
	trail_t = st
	var k := clampf(st / duration(), 0.0, 1.0)
	var lunge := float(step.get("lunge", 0.0))
	var steer := float(step.get("move", 0.25))
	player._move_vel = attack_dir * lunge * pow(1.0 - k, 2.0) + player.move_input * player.stats.move_speed * steer
	animate(st)
	var times := hit_times()
	while _hits_done < times.size() and st >= float(times[_hits_done]) / speed():
		strike(step, _hits_done)
		_hits_done += 1


func animate(st: float) -> void:
	var first := float(hit_times()[0]) / speed()
	var sk := clampf(st / maxf(first * 1.8, 0.01), 0.0, 1.0)
	sk = 1.0 - pow(1.0 - sk, 3.0)
	angle = attack_dir.angle() + lerpf(swing_from, swing_to, sk)
	extend = sin(sk * PI) * float(step.get("thrust", 0.0))


## Resolves one hit of a step and gives feedback. Returns enemies hit.
func strike(s: Dictionary, n: int) -> int:
	var elem: int = element() if bool(s.get("element", false)) else Element.Type.NONE
	var scale := 1.0
	if is_finisher() and pmod("finisher_dmg") > 0.0:
		scale += pmod("finisher_dmg") / 100.0
		elem = element()
	var hits := hit_shape(s, attack_dir, player.global_position + Vector2(0, -20), elem, scale)
	if hits > 0:
		Audio.play(str(s.get("hit_sound", "hit")))
		GameState.hitstop(float(s.get("hitstop", 0.045)))
		GameState.shake(float(s.get("shake", 0.12)))
	on_strike(s, n, hits)
	return hits


## Hook for weapon signatures (wind blades, shockwaves...).
func on_strike(_s: Dictionary, _n: int, _hits: int) -> void:
	pass


## Damages every enemy inside the step's shape.
func hit_shape(s: Dictionary, dir: Vector2, center: Vector2, elem: int, mult_scale: float = 1.0) -> int:
	var shape := str(s.get("shape", "arc"))
	var reach := float(s.get("range", 100.0)) * data.attack_range * range_mult()
	var mult := float(s.get("mult", 1.0)) * data.base_damage * mult_scale
	var tag := attack_tag()
	var kb := float(s.get("kb", 200.0))
	var stagger := float(s.get("stagger", 0.5))
	var energy := float(s.get("energy", 1.5))
	var gauge: float = 1.0 if elem != Element.Type.NONE else 0.0
	var focus := center
	if shape == "point":
		focus = center + dir * float(s.get("offset", 80.0)) * data.attack_range
	var spark_col: Color = Element.color_of(elem) if elem != Element.Type.NONE else Color(1.0, 0.95, 0.8)
	var count := 0
	for n in player.get_tree().get_nodes_in_group("enemies"):
		var e = n
		if not e.is_targetable():
			continue
		var r: float = e.body_radius
		var off: Vector2 = (e.global_position + Vector2(0, -20)) - focus
		var dist := off.length()
		var inside := false
		var kb_dir := dir
		if shape == "arc":
			inside = dist <= reach + r and (dist < 34.0 or absf(dir.angle_to(off)) <= float(s.get("arc", 2.0)) * 0.5)
		elif shape == "line":
			var along := off.dot(dir)
			var side := absf(off.dot(dir.orthogonal()))
			inside = along >= -24.0 and along <= reach + r and side <= float(s.get("width", 36.0)) * 0.5 + r
		else:
			inside = dist <= reach + r
			if dist > 1.0:
				kb_dir = off / dist
		if not inside:
			continue
		player.deal_damage(e, mult, elem, kb_dir * kb, stagger, gauge, null, energy, tag)
		GameState.fx("spark", e.global_position + Vector2(0, -26), spark_col, 34.0, 0.22)
		count += 1
	return count


# --------------------------------------------------------------------------
# Charged attack
# --------------------------------------------------------------------------
func begin_charged(dir: Vector2) -> void:
	step = data.charged
	charged_active = true
	_begin_step(dir)
	Audio.play(str(step.get("sound", "swing_heavy")))


## Returns true when the charged attack has finished.
func update_charged(st: float, delta: float) -> bool:
	update_attack(st, delta)
	return st >= duration()


func charged_cancelable(_st: float) -> bool:
	return all_hits_done()


## Called every frame while the attack button is held in the CHARGING state.
func update_charging(_st: float, delta: float) -> void:
	angle = lerp_angle(angle, player.aim_dir.angle() - 2.4, minf(14.0 * delta, 1.0))


func charging_hand(facing: float) -> Vector2:
	return Vector2(-6.0 * facing, -34)


## Whether the player shows the generic gold charge ring.
func show_charge_ring() -> bool:
	return true


## Extra charge visuals (aim lines etc.), drawn in the player's space.
func draw_charging(_ci: CanvasItem, _hand: Vector2, _st: float) -> void:
	pass


# --------------------------------------------------------------------------
# Projectiles (wind blades etc.)
# --------------------------------------------------------------------------
func spawn_projectile(kind: String, dir: Vector2, speed_px: float, life: float, mult: float, elem: int, radius: float, pierce: int):
	var pr = PlayerProjectile.new()
	pr.player = player
	pr.kind = kind
	pr.velocity = dir.normalized() * speed_px
	pr.life = life
	pr.mult = mult * data.base_damage
	pr.element = elem
	pr.radius = radius
	pr.pierce = pierce
	pr.tag = attack_tag()
	player.get_parent().add_child(pr)
	pr.global_position = player.global_position + Vector2(0, -24) + dir.normalized() * 30.0
	return pr


# --------------------------------------------------------------------------
# Drawing
# --------------------------------------------------------------------------
func hand_pos(attacking: bool, facing: float, walk: float) -> Vector2:
	if attacking:
		return Vector2(0, -30) + attack_dir * (12.0 + extend)
	return Vector2(10.0 * facing, -28.0 - absf(sin(walk)) * 2.0)


func draw_weapon(ci: CanvasItem, hand: Vector2, p: Dictionary, glow: Color) -> void:
	WeaponArt.draw(ci, data.art, hand, angle, p, glow)


func trail_color() -> Color:
	if bool(step.get("element", false)):
		return Element.color_of(element())
	return Color(1.0, 0.97, 0.85)


func draw_trail(ci: CanvasItem, hand: Vector2) -> void:
	if trail_kind == "" or step.is_empty():
		return
	var first := float(hit_times()[0]) / speed()
	var life := first * 1.8 + 0.1
	var a := 1.0 - clampf(trail_t / life, 0.0, 1.0)
	if a <= 0.0:
		return
	var col := trail_color()
	var reach := float(step.get("range", 100.0)) * data.attack_range
	if trail_kind == "line":
		ci.draw_line(hand, hand + attack_dir * reach, Color(col, 0.5 * a), 14.0)
		ci.draw_line(hand, hand + attack_dir * (reach + 8.0), Color(1, 1, 1, 0.8 * a), 3.0)
	elif trail_kind == "arc":
		var start := attack_dir.angle() + swing_from
		var r := blade_length() * 0.85
		ci.draw_arc(hand, r, start, angle, 24, Color(col, 0.45 * a), 20.0)
		ci.draw_arc(hand, r + 12.0, start, angle, 24, Color(1, 1, 1, 0.85 * a), 4.0)
	elif trail_kind == "slam":
		var focus := Vector2(0, -20) + attack_dir * float(step.get("offset", 80.0)) * data.attack_range
		ci.draw_arc(focus, reach * (1.2 - a * 0.4), 0.0, TAU, 40, Color(col, 0.6 * a), 6.0)
		ci.draw_circle(focus, reach * 0.5 * a, Color(col, 0.15 * a))
