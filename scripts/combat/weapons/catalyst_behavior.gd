extends "res://scripts/combat/weapons/weapon_behavior.gd"
## Catalyst — the elemental specialist. Weak physically, but every hit
## carries the Traveler's element and it gets +20% elemental damage.
## Normal attack: a 4-step chant of elemental orbs that gently home in on
## enemies (single, single, twin, then a large bursting orb).
## Charged attack: hold to grow an elemental field at the cursor; release
## to detonate it — area damage that pulls enemies toward the centre.
## Signature — Attunement: when an orb Swirls Pyro/Hydro/Electro/Cryo, the
## catalyst absorbs it and the next orbs (6 s) add a hit of that element.

const ATTUNE_TIME := 6.0

var attuned: int = Element.Type.NONE
var _attuned_until := 0.0
var charge_t := 0.0
var target := Vector2.ZERO
var field_radius := 90.0
var _detonated := false


func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


## Called by Reactions when one of our orbs triggers Swirl.
func absorb_element(e: int) -> void:
	if Element.can_be_swirled(e):
		attuned = e
		_attuned_until = _now() + ATTUNE_TIME * (2.0 if pmod("attune_bonus") > 0.0 else 1.0)


func attuned_element() -> int:
	if attuned != Element.Type.NONE and _now() < _attuned_until:
		return attuned
	return Element.Type.NONE


func orb_color() -> Color:
	var att := attuned_element()
	return Element.color_of(att if att != Element.Type.NONE else element())


# --------------------------------------------------------------------------
# Normal attack: orbs
# --------------------------------------------------------------------------
func begin_attack(i: int, dir: Vector2) -> void:
	super.begin_attack(i, dir)
	trail_kind = ""


func animate(_st: float) -> void:
	angle = 0.0
	extend = 0.0


func strike(s: Dictionary, _n: int) -> int:
	var count := int(s.get("orbs", 1))
	var spread := float(s.get("spread", 0.25))
	var scale := 1.0
	if is_finisher() and pmod("finisher_dmg") > 0.0:
		scale += pmod("finisher_dmg") / 100.0
	for i in count:
		var off := (float(i) - float(count - 1) * 0.5) * spread
		var pr = fire_orb(attack_dir.rotated(off), s)
		pr.mult *= scale
	Audio.play("swirl", -12.0, 0.15)
	GameState.fx("ring", player.global_position + Vector2(0, -34) + attack_dir * 18.0, orb_color(), 22.0, 0.2)
	return 0


func fire_orb(dir: Vector2, s: Dictionary):
	var spd := float(s.get("speed", 900.0))
	var mult := float(s.get("mult", 0.55))
	var radius := float(s.get("radius", 14.0))
	var pr = spawn_projectile("orb", dir, spd, float(s.get("range", 760.0)) / spd, mult, element(), radius, 1)
	pr.homing = float(s.get("homing", 6.0))
	pr.source = self
	pr.chain = int(pmod("orb_chain"))
	pr.level = 1 if radius > 18.0 else 0
	pr.explode_radius = float(s.get("explode_radius", 0.0))
	pr.explode_mult = float(s.get("explode_mult", 0.0)) * data.base_damage
	var att := attuned_element()
	if att != Element.Type.NONE:
		pr.extra_element = att
		pr.extra_mult = mult * 0.35 * data.base_damage * (1.5 if pmod("attune_bonus") > 0.0 else 1.0)
	return pr


# --------------------------------------------------------------------------
# Charged attack: elemental field
# --------------------------------------------------------------------------
func _aim_target() -> Vector2:
	var origin: Vector2 = player.global_position
	var max_range := float(data.charged.get("max_range", 520.0))
	if player.aim_override != Vector2.ZERO:
		return origin + player.aim_override.normalized() * float(data.charged.get("test_range", 300.0))
	var to: Vector2 = player.get_global_mouse_position() - origin
	return origin + to.limit_length(max_range)


func _grow_radius(t: float) -> float:
	var c := data.charged
	var k := clampf(t / float(c.get("grow_time", 0.8)), 0.0, 1.0)
	return lerpf(float(c.get("min_radius", 90.0)), float(c.get("max_radius", 140.0)), k) * (1.0 + pmod("field_radius") / 100.0)


func charging_hand(_facing: float) -> Vector2:
	return Vector2(0, -36) + player.aim_dir * 12.0


func show_charge_ring() -> bool:
	return false


func update_charging(st: float, _delta: float) -> void:
	charge_t = st
	attack_dir = player.aim_dir
	target = _aim_target()
	field_radius = _grow_radius(st)


func begin_charged(dir: Vector2) -> void:
	step = data.charged
	charged_active = true
	_begin_step(dir)
	trail_kind = ""
	_detonated = false
	target = _aim_target()
	field_radius = _grow_radius(charge_t)
	Audio.play("skill", -6.0)


func update_charged(st: float, _delta: float) -> bool:
	var c := data.charged
	player._move_vel = player.move_input * player.stats.move_speed * 0.4
	if not _detonated and st >= float(c.get("delay", 0.22)) / speed():
		_detonated = true
		_hits_done = 1
		var blast := {
			"shape": "circle", "range": field_radius / data.attack_range, "mult": c.get("mult", 2.2),
			"kb": -280.0, "stagger": 1.0, "energy": 2.5,
		}
		var focus := target + Vector2(0, -20)
		var hits := hit_shape(blast, attack_dir, focus, element())
		var att := attuned_element()
		if att != Element.Type.NONE:
			var extra := blast.duplicate()
			extra["mult"] = float(c.get("mult", 2.2)) * 0.4
			extra["kb"] = 0.0
			hit_shape(extra, attack_dir, focus, att)
		var col := orb_color()
		GameState.fx("swirl", target, col, field_radius, 0.5)
		GameState.fx("ring", target, col, field_radius * 1.15, 0.4)
		GameState.shake(0.25)
		Audio.play("burst", -8.0)
		if hits > 0:
			Audio.play("hit_heavy")
			GameState.hitstop(0.07)
		charge_t = 0.0
	return st >= duration()


func hit_times() -> Array:
	if charged_active:
		return [data.charged.get("delay", 0.22)]
	return super.hit_times()


func charged_cancelable(_st: float) -> bool:
	return _detonated


# --------------------------------------------------------------------------
# Drawing
# --------------------------------------------------------------------------
func hand_pos(attacking: bool, facing: float, walk: float) -> Vector2:
	if attacking:
		return Vector2(0, -34) + attack_dir * 16.0
	return Vector2(13.0 * facing, -36.0 - absf(sin(walk)) * 2.0)


func idle_angle(_facing: float) -> float:
	return 0.0


func draw_weapon(ci: CanvasItem, hand: Vector2, p: Dictionary, glow: Color) -> void:
	var p2 := p.duplicate()
	p2["orb_color"] = orb_color()
	WeaponArt.draw(ci, data.art, hand, 0.0, p2, glow)


func draw_charging(ci: CanvasItem, hand: Vector2, st: float) -> void:
	var ppos: Vector2 = player.global_position
	var local := target - ppos
	var col := orb_color()
	var full := st >= float(data.charged.get("grow_time", 0.8))
	ci.draw_circle(local, field_radius, Color(col, 0.1))
	ci.draw_arc(local, field_radius, 0.0, TAU, 56, Color(col, 0.85 if full else 0.5), 3.0 if full else 2.0)
	for i in 3:
		var a0 := st * 3.0 + float(i) * TAU / 3.0
		ci.draw_arc(local, field_radius * 0.6, a0, a0 + 1.2, 16, Color(col, 0.5), 3.0)
	var dist := 24.0
	var to := local - hand
	var length := to.length()
	if length > 1.0:
		var d := to / length
		while dist < length - 10.0:
			ci.draw_line(hand + d * dist, hand + d * minf(dist + 12.0, length), Color(col, 0.35), 2.0)
			dist += 24.0


func draw_trail(ci: CanvasItem, hand: Vector2) -> void:
	if not charged_active or _detonated:
		return
	var ppos: Vector2 = player.global_position
	var local := target - ppos
	var k := clampf(trail_t / maxf(float(data.charged.get("delay", 0.22)), 0.01), 0.0, 1.0)
	var col := orb_color()
	var orb := local + Vector2(0, -120.0 * (1.0 - k))
	ci.draw_line(hand, orb, Color(col, 0.3 * (1.0 - k)), 3.0)
	ci.draw_circle(orb, 20.0, Color(col, 0.35))
	ci.draw_circle(orb, 11.0, Color(1, 1, 1, 0.9))
	ci.draw_arc(local, field_radius, 0.0, TAU, 56, Color(col, 0.8), 3.0)
