extends "res://scripts/combat/weapons/weapon_behavior.gd"
## Polearm — fast, long reach, narrow thrusts, strong single-target and
## crit damage. Flurry steps hit several times in quick succession and
## carry the Traveler's element.
## Charged attack: a lunging thrust — Aether dashes forward (briefly
## invulnerable), pierces everything along the path and fires a wind lance.

var _lunge_start := Vector2.ZERO
var _hit := false


func animate(st: float) -> void:
	if not step.has("hits"):
		super.animate(st)
		return
	# Flurry: rapid in-and-out jabs.
	var per := 0.06 / speed()
	extend = absf(sin(st / per * PI)) * float(step.get("thrust", 24.0))
	angle = attack_dir.angle() + sin(st * 40.0) * 0.06


func begin_charged(dir: Vector2) -> void:
	super.begin_charged(dir)
	_lunge_start = player.global_position
	_hit = false
	trail_kind = "line"


func update_charged(st: float, delta: float) -> bool:
	trail_t = st
	var c := data.charged
	var dash_t := float(c.get("dash_time", 0.18)) / speed()
	angle = attack_dir.angle()
	if st < dash_t:
		player._move_vel = attack_dir * float(c.get("dash_speed", 1400.0)) * (1.0 + pmod("lunge_dist") / 100.0)
		player.iframes = maxf(player.iframes, 0.06)
		player.collision_mask = 1
		extend = 30.0
	else:
		player._move_vel = player._move_vel.move_toward(Vector2.ZERO, 7000.0 * delta)
		player.collision_mask = 1 | 4
		extend = lerpf(extend, 0.0, minf(delta * 10.0, 1.0))
		if not _hit:
			_hit = true
			var ppos: Vector2 = player.global_position
			var travelled := ppos.distance_to(_lunge_start)
			var s := c.duplicate()
			s["range"] = (travelled + float(c.get("range", 120.0)) * data.attack_range) / data.attack_range
			s["range"] = float(s["range"]) / range_mult()  # path length is already absolute
			var hits := hit_shape(s, attack_dir, _lunge_start + Vector2(0, -20), Element.Type.NONE)
			if hits > 0:
				Audio.play("hit_heavy")
				GameState.hitstop(0.08)
				GameState.shake(0.3)
			_hits_done = 1
			spawn_projectile("lance", attack_dir,
				float(c.get("lance_speed", 1100.0)), float(c.get("lance_life", 0.3)),
				float(c.get("lance_mult", 0.8)), element(), 34.0, 99)
	return st >= duration()


func hit_times() -> Array:
	if charged_active:
		return [0.18]
	if step.has("hits") and pmod("flurry_hits") > 0.0:
		# Refinement: Lightning Flurry — extra jabs at the same rhythm.
		var times: Array = (step["hits"] as Array).duplicate()
		var last := float(times[times.size() - 1])
		for i in int(pmod("flurry_hits")):
			times.append(last + 0.06 * float(i + 1))
		return times
	return super.hit_times()


func draw_trail(ci: CanvasItem, hand: Vector2) -> void:
	if not charged_active:
		super.draw_trail(ci, hand)
		return
	var a := 1.0 - clampf(trail_t / 0.4, 0.0, 1.0)
	if a <= 0.0:
		return
	var ppos: Vector2 = player.global_position
	var back := _lunge_start - ppos
	var col := Element.color_of(element())
	ci.draw_line(back + Vector2(0, -26), hand + attack_dir * 110.0, Color(col, 0.45 * a), 22.0)
	ci.draw_line(back + Vector2(0, -26), hand + attack_dir * 120.0, Color(1, 1, 1, 0.8 * a), 3.0)
