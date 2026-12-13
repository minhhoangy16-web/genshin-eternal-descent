extends "res://scripts/combat/weapons/weapon_behavior.gd"
## Bow — ranged, mouse aimed. Lower damage per arrow, but you fight from a
## safe distance and can keep moving while shooting.
## Normal attack: a 4-step volley (single, single, double, triple fan).
## A light aim-assist bends normal arrows toward an enemy within ~12° of
## the cursor, so shooting feels responsive rather than fiddly.
## Charged attack: hold to draw. The aim line shows 3 charge levels:
##   Lv0 quick shot · Lv1 power shot (pierces) · Lv2 elemental arrow that
##   carries the Traveler's element and bursts in a small explosion.

const AIM_ASSIST_ANGLE := 0.21
const AIM_ASSIST_RANGE := 950.0

var charge_t := 0.0
var _pull := 0.0
var _fired := false
var _fired_level := 0
var _last_level := 0


func charge_level() -> int:
	var c := data.charged
	var t := charge_t * (1.0 + pmod("charge_speed") / 100.0)
	if t >= float(c.get("lv2_time", 1.0)):
		return 2
	if t >= float(c.get("lv1_time", 0.45)):
		return 1
	return 0


func level_color(level: int) -> Color:
	if level >= 2:
		return Element.color_of(element())
	if level == 1:
		return Color(1.0, 0.85, 0.45)
	return Color(1.0, 1.0, 1.0)


# --------------------------------------------------------------------------
# Normal shots
# --------------------------------------------------------------------------
func begin_attack(i: int, dir: Vector2) -> void:
	super.begin_attack(i, dir)
	trail_kind = ""
	angle = dir.angle()
	_pull = 1.0


func animate(st: float) -> void:
	angle = attack_dir.angle()
	extend = 0.0
	var fire_at := float(hit_times()[0]) / speed()
	_pull = 1.0 if st < fire_at else 0.0


func strike(s: Dictionary, _n: int) -> int:
	var count := int(s.get("arrows", 1))
	var spread := float(s.get("spread", 0.16))
	var dir := assisted(attack_dir)
	var elem: int = element() if pmod("arrow_element") > 0.0 else Element.Type.NONE
	var scale := 1.0
	if is_finisher() and pmod("finisher_dmg") > 0.0:
		scale += pmod("finisher_dmg") / 100.0
		elem = element()
	for i in count:
		var off := (float(i) - float(count - 1) * 0.5) * spread
		fire_arrow(dir.rotated(off), float(s.get("mult", 0.6)) * scale, float(s.get("speed", 1500.0)),
			int(s.get("pierce", 1)), elem, 0, 0.0, 0.0)
	Audio.play("shoot", -5.0)
	player.knock += -dir * float(s.get("recoil", 50.0))
	return 0


## Snaps to an enemy close to the aim direction (normal shots only).
func assisted(dir: Vector2) -> Vector2:
	var origin: Vector2 = player.global_position + Vector2(0, -24)
	var best := dir
	var best_ang := AIM_ASSIST_ANGLE
	for n in player.get_tree().get_nodes_in_group("enemies"):
		var e = n
		if not e.is_targetable():
			continue
		var off: Vector2 = (e.global_position + Vector2(0, -20)) - origin
		var d := off.length()
		if d < 1.0 or d > AIM_ASSIST_RANGE:
			continue
		var a := absf(dir.angle_to(off))
		if a < best_ang:
			best_ang = a
			best = off / d
	return best


func fire_arrow(dir: Vector2, mult: float, speed_px: float, pierce: int, elem: int, level: int, explode_radius: float, explode_mult: float):
	var c := data.charged
	var life := float(c.get("arrow_range", 820.0)) / maxf(speed_px, 1.0)
	var pr = spawn_projectile("arrow", dir, speed_px, life, mult, elem, 10.0 + 4.0 * float(level), pierce + int(pmod("arrow_pierce")))
	pr.split = int(pmod("crit_split"))
	pr.level = level
	pr.explode_radius = explode_radius
	pr.explode_mult = explode_mult * data.base_damage
	pr.hitstop = 0.05 if level >= 1 else 0.0
	return pr


# --------------------------------------------------------------------------
# Charged (aimed) shot
# --------------------------------------------------------------------------
func charging_hand(_facing: float) -> Vector2:
	return Vector2(0, -30) + player.aim_dir * 14.0


func show_charge_ring() -> bool:
	return false


func update_charging(st: float, _delta: float) -> void:
	charge_t = st
	attack_dir = player.aim_dir
	angle = attack_dir.angle()
	_pull = clampf(st * (1.0 + pmod("charge_speed") / 100.0) / float(data.charged.get("lv2_time", 1.0)), 0.15, 1.0)
	var lvl := charge_level()
	if lvl > _last_level:
		Audio.play("click", -2.0, 0.0)
		GameState.fx("ring", player.global_position + Vector2(0, -30), level_color(lvl), 46.0, 0.25)
	_last_level = lvl
	if st < 0.02:
		_last_level = 0


func begin_charged(dir: Vector2) -> void:
	step = data.charged
	charged_active = true
	_begin_step(dir)
	trail_kind = ""
	_fired = false
	_fired_level = charge_level()
	_last_level = 0


func update_charged(st: float, _delta: float) -> bool:
	player._move_vel = player.move_input * player.stats.move_speed * 0.5
	angle = attack_dir.angle()
	_pull = 0.0
	if not _fired:
		_fired = true
		_hits_done = 1
		var c := data.charged
		var lvl := _fired_level
		var mult := float(c.get("mult%d" % lvl, 1.0))
		var pierce := int(c.get("pierce%d" % lvl, 1))
		var spd := float(c.get("speed", 1900.0))
		if lvl >= 2:
			fire_arrow(attack_dir, mult, spd, pierce, element(), lvl,
				float(c.get("explode_radius", 95.0)), float(c.get("explode_mult", 1.0)))
			Audio.play("skill", -4.0)
			GameState.shake(0.15)
		else:
			fire_arrow(attack_dir, mult, spd, pierce, Element.Type.NONE, lvl, 0.0, 0.0)
		Audio.play("shoot")
		player.knock += -attack_dir * (60.0 + 50.0 * float(lvl))
		charge_t = 0.0
	return st >= duration()


func hit_times() -> Array:
	if charged_active:
		return [0.0]
	return super.hit_times()


func charged_cancelable(_st: float) -> bool:
	return true


# --------------------------------------------------------------------------
# Drawing
# --------------------------------------------------------------------------
func idle_angle(facing: float) -> float:
	return PI * 0.62 if facing > 0.0 else PI * 0.38


func hand_pos(attacking: bool, facing: float, walk: float) -> Vector2:
	if attacking:
		return Vector2(0, -30) + attack_dir * 14.0
	return Vector2(10.0 * facing, -28.0 - absf(sin(walk)) * 2.0)


func draw_weapon(ci: CanvasItem, hand: Vector2, p: Dictionary, glow: Color) -> void:
	var p2 := p.duplicate()
	p2["pull"] = _pull
	p2["arrow_color"] = level_color(charge_level())
	WeaponArt.draw(ci, data.art, hand, angle, p2, glow)


func draw_charging(ci: CanvasItem, hand: Vector2, st: float) -> void:
	var lvl := charge_level()
	var col := level_color(lvl)
	var dir: Vector2 = player.aim_dir
	var length := 260.0 + 140.0 * float(lvl)
	# Dashed aim line
	var dist := 30.0
	while dist < length:
		var a := 0.55 * (1.0 - dist / (length + 60.0))
		ci.draw_line(hand + dir * dist, hand + dir * minf(dist + 16.0, length), Color(col, a), 3.0)
		dist += 28.0
	# Charge pips above Aether's head
	for i in 3:
		var pos := Vector2(-18.0 + 18.0 * float(i), -96.0)
		var filled := i <= lvl
		ci.draw_circle(pos, 5.5, Color(0, 0, 0, 0.6))
		ci.draw_circle(pos, 4.0, col if filled else Color(0.4, 0.4, 0.45))
	if lvl >= 2:
		var pulse := 0.5 + 0.5 * sin(st * 18.0)
		ci.draw_arc(hand + dir * 20.0, 14.0 + pulse * 4.0, 0.0, TAU, 24, Color(col, 0.7), 2.0)
