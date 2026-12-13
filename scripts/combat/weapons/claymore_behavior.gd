extends "res://scripts/combat/weapons/weapon_behavior.gd"
## Claymore — slow, wide and heavy. Super armor while swinging (hits don't
## interrupt you), bonus damage to shields, huge stagger.
## Charged attack: holding the attack button spins the claymore (repeated
## hits, slow movement). Releasing (or spinning too long) ends with a slam
## that releases an elemental shockwave — big crowd control with Anemo.

var _phase := "spin"
var _tick := 0.0
var _slam_at := 0.0
var _slammed := false


func begin_charged(dir: Vector2) -> void:
	super.begin_charged(dir)
	_phase = "spin"
	_tick = 0.0
	_slammed = false
	trail_kind = "spin"


func update_charged(st: float, delta: float) -> bool:
	trail_t = st
	var c := data.charged
	if _phase == "spin":
		player._move_vel = player.move_input * player.stats.move_speed * float(c.get("slow", 0.45))
		angle += delta * 16.0
		_tick -= delta
		if _tick <= 0.0:
			_tick = float(c.get("tick", 0.28)) / speed()
			var spin_hit := {
				"shape": "circle", "range": c.get("radius", 135.0), "mult": c.get("mult", 0.75),
				"kb": 150.0, "stagger": 0.8, "energy": 0.8, "hitstop": 0.02, "shake": 0.08,
			}
			strike(spin_hit, 0)
			Audio.play("swing", -7.0)
		if not player.attack_held or st >= float(c.get("max_time", 2.4)):
			_phase = "slam"
			_slam_at = st
			attack_dir = player.aim_dir
			Audio.play("swing_heavy")
		return false

	var ft := st - _slam_at
	player._move_vel = Vector2.ZERO
	angle = lerp_angle(angle, attack_dir.angle() + 0.9, minf(delta * 18.0, 1.0))
	if not _slammed and ft >= 0.14:
		_slammed = true
		var radius := float(c.get("finisher_radius", 170.0)) * (1.0 + pmod("slam_radius") / 100.0)
		var slam := {
			"shape": "circle", "range": radius, "mult": c.get("finisher_mult", 2.2),
			"kb": 540.0, "stagger": 1.6, "element": true, "energy": 3.0,
			"hit_sound": "hit_heavy", "hitstop": 0.09, "shake": 0.4,
		}
		strike(slam, 0)
		var center: Vector2 = player.global_position + Vector2(0, -10)
		var col := Element.color_of(element())
		GameState.fx("ring", center, col, radius * 1.15, 0.45)
		GameState.fx("swirl", center, col, radius * 0.9, 0.45)
		GameState.fx("puff", player.global_position, Color(0.8, 0.75, 0.65), 60.0, 0.4)
		GameState.shake(0.3)
	return ft >= 0.45


func charged_cancelable(_st: float) -> bool:
	return _phase == "spin" or _slammed


func hand_pos(attacking: bool, facing: float, walk: float) -> Vector2:
	if attacking:
		return Vector2(0, -32) + attack_dir * (8.0 + extend)
	# Rested on the shoulder when idle.
	return Vector2(-4.0 * facing, -40.0 - absf(sin(walk)) * 2.0)


func idle_angle(facing: float) -> float:
	return -PI * 0.78 if facing > 0.0 else -PI * 0.22


func draw_trail(ci: CanvasItem, hand: Vector2) -> void:
	if trail_kind != "spin":
		super.draw_trail(ci, hand)
		return
	var col: Color = Element.color_of(element()) if _slammed else Color(1.0, 0.95, 0.82)
	var radius := float(data.charged.get("radius", 135.0))
	if _phase == "spin":
		for i in 2:
			var a0 := angle + float(i) * PI
			ci.draw_arc(Vector2(0, -20), radius * 0.8, a0 - 1.4, a0, 20, Color(col, 0.4), 18.0)
	else:
		var ft := trail_t - _slam_at
		var a := 1.0 - clampf(ft / 0.45, 0.0, 1.0)
		ci.draw_arc(Vector2(0, -10), radius * (0.6 + 0.5 * (1.0 - a)), 0.0, TAU, 48, Color(col, 0.7 * a), 8.0)
