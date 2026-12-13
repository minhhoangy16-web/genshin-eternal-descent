extends "res://scripts/enemies/enemy_base.gd"
## MAGUU KENKI — the boss of the descent. A masked ronin who fights with
## Anemo and Cryo. Three phases (100–66%, 66–33%, 33–0% HP).
##
## Phase 1  Kenki Combo (3 telegraphed slashes), Gale Dash (line dash),
##          Wind Burst (area around him).
## Phase 2  faster wind-ups and recovery, plus Frost Crescents (Cryo
##          projectile fan) and Shadow Clones (two clones dash through you).
##          After a Gale Dash he chains straight into a Kenki Combo.
## Phase 3  Frostfall (Cryo strikes rain around you, leaving frost) and the
##          finishing move Kenki's Judgment: he leaps to the centre and
##          charges for 2.3 s — everything except a ring around him is hit.
##          While charging he is VULNERABLE (+30% damage taken).
##
## Learning the patterns matters more than HP: each phase change makes him
## briefly immune and knocks you back; damage can't skip a phase.
## Poise: hits (especially reactions and heavy hits) wear down his poise
## bar. When it breaks he is stunned for 3.5 s and takes +30% damage.
## He resists Frozen (60% shorter). His attacks are Anemo and Cryo; Cryo
## hits chill the Traveler (slow) and Cryo strikes leave frost patches.

signal phase_changed(phase)

const StrikeScript := preload("res://scripts/enemies/boss_strike.gd")
const CloneScript := preload("res://scripts/enemies/kenki_clone.gd")
const PHASE_THRESHOLDS := [0.66, 0.33]
const SLASH_TIMES := [0.0, 0.42, 0.84]
const SLASH_RADIUS := 175.0
const SLASH_HALF_ANGLE := 1.1  # radians (~63°)
const DASH_WIDTH := 110.0
const BURST_RADIUS := 240.0
const FINISHER_SAFE := 210.0
const TRANSITION_TIME := 1.8
const BREAK_TIME := 3.5

var is_boss := true
var phase := 1
var pattern := ""
var transitioning := 0.0
var broken_t := 0.0
var vulnerable := false
var poise_max := 320.0
var poise_gauge := 320.0
var forced_pattern := ""  # QA / scripted: the next attack to use
var _attack_count := 0
var _slash_done := 0
var _did_hit := false
var _dash_from := Vector2.ZERO
var _dash_to := Vector2.ZERO
var _chain := ""
var _finisher_due := false
var _volley := 0
var _strikes_left := 0
var _strike_t := 0.0


func _setup() -> void:
	display_name = "Maguu Kenki"
	mora_value = 150
	max_hp = 2600.0
	damage = 16.0
	move_speed = 150.0
	attack_range = 900.0
	attack_cooldown = 1.3
	windup_time = 0.6
	attack_time = 0.5
	recover_time = 0.7
	body_radius = 30.0
	body_height = 128.0
	mass = 4.0
	poise = 99.0  # never flinches from ordinary hits
	freeze_resist = 0.6


func _physics_process(delta: float) -> void:
	if transitioning > 0.0:
		transitioning -= delta
	if broken_t > 0.0:
		broken_t -= delta
		if broken_t <= 0.0:
			poise_gauge = poise_max
	super._physics_process(delta)


func speed_factor() -> float:
	var f: Array = [1.0, 0.85, 0.72]
	return float(f[clampi(phase - 1, 0, 2)])


func _hp_ratio() -> float:
	return hp / max_hp


# --------------------------------------------------------------------------
# Movement
# --------------------------------------------------------------------------
func _ai_move(delta: float) -> Vector2:
	var to_p := _to_player()
	var d := to_p.length()
	if absf(to_p.x) > 6.0:
		facing = signf(to_p.x)
	_strafe_t -= delta
	if _strafe_t <= 0.0:
		_strafe_t = randf_range(1.0, 2.0)
		_strafe = -_strafe
	var dir := to_p / maxf(d, 1.0)
	var spd := move_speed * (1.0 + 0.2 * float(phase - 1))
	var want: float = 230.0 if phase == 1 else 200.0
	if d > want + 40.0:
		return dir * spd
	if d < want - 60.0:
		return -dir * spd * 0.5
	return dir.orthogonal() * _strafe * spd * 0.6


func _can_attack() -> bool:
	return _player_alive()


# --------------------------------------------------------------------------
# Choosing attacks
# --------------------------------------------------------------------------
func _choose_pattern() -> String:
	if forced_pattern != "":
		var f := forced_pattern
		forced_pattern = ""
		return f
	if _chain != "":
		var c := _chain
		_chain = ""
		return c
	if phase == 3 and (_finisher_due or _attack_count % 5 == 4):
		_finisher_due = false
		return "finisher"
	var d := _to_player().length()
	var pool: Array = []
	if d < 300.0:
		pool = ["slash3", "slash3", "wind_burst"]
	else:
		pool = ["dash", "dash"]
	if phase >= 2:
		pool.append_array(["cryo_wave", "clones"])
		if d < 300.0:
			pool.append("slash3")
	if phase >= 3:
		pool.append_array(["frostfall", "frostfall"])
	return str(pool[randi() % pool.size()])


func _begin_attack() -> void:
	pattern = _choose_pattern()
	_attack_count += 1
	_did_hit = false
	_slash_done = 0
	var sp := speed_factor()
	var to_p := _to_player()
	attack_dir = to_p.normalized() if to_p.length() > 1.0 else Vector2(facing, 0.0)
	if absf(attack_dir.x) > 0.05:
		facing = signf(attack_dir.x)
	recover_time = 0.7 * sp
	match pattern:
		"slash3":
			windup_time = maxf(0.6 * sp, 0.42)
			attack_time = 1.25
		"dash":
			windup_time = maxf(0.85 * sp, 0.6)
			attack_time = 0.32
			_dash_from = global_position
			var reach := clampf(to_p.length() + 260.0, 360.0, 900.0)
			_dash_to = _clamp_to_arena(global_position + attack_dir * reach)
			if phase >= 2:
				_chain = "slash3"
				recover_time = 0.15
		"wind_burst":
			windup_time = maxf(1.0 * sp, 0.75)
			attack_time = 0.3
			attack_point = global_position
		"cryo_wave":
			windup_time = maxf(0.7 * sp, 0.5)
			attack_time = 0.6 if phase >= 3 else 0.2
			_volley = 0
		"clones":
			windup_time = 0.6
			attack_time = 0.4
		"frostfall":
			windup_time = 0.5
			attack_time = 1.6
			_strikes_left = 6
			_strike_t = 0.0
		"finisher":
			windup_time = 2.3
			attack_time = 0.5
			recover_time = 1.4  # tired after the big move: an opening
			_leap_to_center()
			vulnerable = true
			GameState.damage_number(global_position + Vector2(0, -170), "KENKI'S JUDGMENT", Color(1.0, 0.45, 0.45), 30)
			Audio.play("skill", -2.0)
	_set_state(State.WINDUP)


func _windup_update(_delta: float) -> void:
	if pattern == "slash3" or pattern == "cryo_wave":
		var to_p := _to_player()
		if to_p.length() > 1.0 and state_time < windup_time * 0.7:
			attack_dir = to_p.normalized()
	if absf(attack_dir.x) > 0.05:
		facing = signf(attack_dir.x)


func _on_attack_start() -> void:
	match pattern:
		"wind_burst":
			_wind_burst()
		"cryo_wave":
			_fire_volley(0.0)
			_volley = 1
		"clones":
			_spawn_clones()
		"finisher":
			_finisher()
		"dash":
			Audio.play("dash", -2.0)
			GameState.fx("puff", global_position + Vector2(0, -40), Element.color_of(Element.Type.ANEMO), 70.0, 0.3)


func _attack_update(delta: float) -> Vector2:
	match pattern:
		"slash3":
			if _slash_done < SLASH_TIMES.size() and state_time >= float(SLASH_TIMES[_slash_done]):
				_slash()
				_slash_done += 1
			var since := state_time - float(SLASH_TIMES[maxi(_slash_done - 1, 0)])
			if since < 0.14:
				return attack_dir * 260.0
		"dash":
			var k := clampf(state_time / attack_time, 0.0, 1.0)
			var target := _dash_from.lerp(_dash_to, k)
			_dash_hit_check()
			return (target - global_position) / maxf(delta, 0.001)
		"cryo_wave":
			if phase >= 3 and _volley == 1 and state_time >= 0.4:
				_fire_volley(0.5)
				_volley = 2
		"frostfall":
			_strike_t -= delta
			if _strikes_left > 0 and _strike_t <= 0.0:
				_strike_t = 0.25
				_strikes_left -= 1
				_spawn_strike()
	return Vector2.ZERO


# --------------------------------------------------------------------------
# Attacks
# --------------------------------------------------------------------------
func _slash() -> void:
	var to_p := _to_player()
	if to_p.length() > 1.0:
		var want := to_p.normalized()
		var a := clampf(attack_dir.angle_to(want), -0.6, 0.6)
		attack_dir = attack_dir.rotated(a)
	if absf(attack_dir.x) > 0.05:
		facing = signf(attack_dir.x)
	var col: Color = Element.color_of(Element.Type.ANEMO) if phase == 1 else Element.color_of(Element.Type.CRYO)
	GameState.fx("swirl", global_position + attack_dir * 90.0 + Vector2(0, -50), col, 120.0, 0.25)
	Audio.play("enemy_swing", -2.0)
	if not _player_alive():
		return
	if _in_slash(player.global_position):
		var elem: int = Element.Type.ANEMO if phase == 1 else Element.Type.CRYO
		player.take_damage(damage, global_position, elem, display_name)


func _in_slash(p: Vector2) -> bool:
	var off := p - global_position
	if off.length() > SLASH_RADIUS + 16.0:
		return false
	return absf(attack_dir.angle_to(off)) <= SLASH_HALF_ANGLE


func _dash_hit_check() -> void:
	if _did_hit or not _player_alive():
		return
	var p: Vector2 = player.global_position
	var closest := Geometry2D.get_closest_point_to_segment(p, _dash_from, global_position)
	if closest.distance_to(p) <= DASH_WIDTH * 0.5 + 16.0:
		if player.take_damage(damage * 1.25, global_position, Element.Type.ANEMO, display_name):
			_did_hit = true


func _wind_burst() -> void:
	var col := Element.color_of(Element.Type.ANEMO)
	GameState.fx("swirl", global_position + Vector2(0, -30), col, BURST_RADIUS, 0.5)
	GameState.fx("ring", global_position, col, BURST_RADIUS * 1.1, 0.4)
	GameState.shake(0.3)
	Audio.play("swirl")
	if _player_alive() and player.global_position.distance_to(global_position) <= BURST_RADIUS + 16.0:
		player.take_damage(damage * 1.1, global_position, Element.Type.ANEMO, display_name)


func _fire_volley(offset: float) -> void:
	var origin := global_position + Vector2(0, -60)
	var count := 5
	var base_angle := attack_dir.angle()
	if _player_alive():
		# aim at the Traveler's body (projectiles test against chest height)
		var aim: Vector2 = player.global_position + Vector2(0, -26) - origin
		base_angle = aim.angle()
	for i in count:
		var a := base_angle + (float(i) - float(count - 1) * 0.5 + offset) * 0.26
		var dir := Vector2.from_angle(a)
		_spawn_projectile(origin + dir * 30.0, dir * 430.0, damage * 0.85, "fireball", Element.Type.CRYO)
	Audio.play("shield_break", -8.0)


func _spawn_clones() -> void:
	if not _player_alive():
		return
	var p: Vector2 = player.global_position
	var side := _to_player().normalized().orthogonal()
	if side.length() < 0.1:
		side = Vector2.RIGHT
	var elems := [Element.Type.ANEMO, Element.Type.CRYO]
	for i in 2:
		var s: float = 1.0 if i == 0 else -1.0
		var c = CloneScript.new()
		c.element = elems[i]
		c.damage = damage * 0.9
		c.from_pos = _clamp_to_arena(p + side * s * 460.0)
		c.to_pos = _clamp_to_arena(p - side * s * 300.0)
		get_parent().add_child(c)
	Audio.play("dash", -4.0)


func _spawn_strike() -> void:
	if not _player_alive():
		return
	var arena = get_tree().get_first_node_in_group("arena")
	var s = StrikeScript.new()
	s.damage = damage * 0.95
	s.radius = 85.0
	s.delay = 0.9
	var pos: Vector2 = player.global_position + Vector2(randf_range(-90.0, 90.0), randf_range(-60.0, 60.0))
	pos = _clamp_to_arena(pos)
	if arena != null and arena.get("hazard_root") != null:
		arena.hazard_root.add_child(s)
	else:
		get_parent().add_child(s)
	s.global_position = pos


func _leap_to_center() -> void:
	var arena = get_tree().get_first_node_in_group("arena")
	var center := Vector2.ZERO
	if arena != null and arena.has_method("get_bounds"):
		var b: Rect2 = arena.get_bounds()
		center = b.get_center()
	GameState.fx("puff", global_position + Vector2(0, -50), Color(0.5, 0.6, 0.9), 70.0, 0.4)
	global_position = center
	GameState.fx("ring", global_position, Element.color_of(Element.Type.CRYO), 120.0, 0.5)


func _finisher() -> void:
	vulnerable = false
	var col := Color(0.85, 0.95, 1.0)
	for i in 6:
		var a := randf() * TAU
		var p := global_position + Vector2.from_angle(a) * randf_range(200.0, 700.0)
		GameState.fx_bolt(p - Vector2.from_angle(a + 1.2) * 400.0, p + Vector2.from_angle(a + 1.2) * 400.0, col, 0.35)
	GameState.fx("ring", global_position, Element.color_of(Element.Type.ANEMO), 900.0, 0.6)
	GameState.shake(0.7)
	GameState.hitstop(0.08)
	Audio.play("hit_heavy")
	if _player_alive() and player.global_position.distance_to(global_position) > FINISHER_SAFE:
		player.take_damage(damage * 2.2, global_position, Element.Type.ANEMO, "Kenki's Judgment")


func _clamp_to_arena(p: Vector2) -> Vector2:
	var arena = get_tree().get_first_node_in_group("arena")
	if arena != null and arena.has_method("get_bounds"):
		var b: Rect2 = arena.get_bounds().grow(-80.0)
		return Vector2(clampf(p.x, b.position.x, b.end.x), clampf(p.y, b.position.y, b.end.y))
	return p


# --------------------------------------------------------------------------
# Damage, phases, poise
# --------------------------------------------------------------------------
func _modify_incoming(dmg: float, _element: int, hit: Dictionary) -> float:
	if dmg <= 0.0:
		return 0.0
	if transitioning > 0.0:
		GameState.damage_number(global_position + Vector2(0, -body_height - 10), "IMMUNE", Color(0.8, 0.8, 0.85), 20)
		return 0.0
	if vulnerable or broken_t > 0.0:
		dmg *= 1.3
	# Poise: reactions and heavy hits wear it down much faster.
	if broken_t <= 0.0:
		var wear := dmg * 0.35
		if bool(hit.get("is_reaction", false)):
			wear += dmg * 0.6
		if _is_heavy(hit):
			wear += 18.0
		poise_gauge -= wear
		if poise_gauge <= 0.0:
			_break_poise()
	# A phase can't be skipped: damage stops at the threshold.
	if phase <= PHASE_THRESHOLDS.size():
		var floor_hp: float = max_hp * float(PHASE_THRESHOLDS[phase - 1])
		if hp - dmg <= floor_hp:
			dmg = maxf(hp - floor_hp, 0.0)
			_start_transition(phase + 1)
	return dmg


func _break_poise() -> void:
	poise_gauge = 0.0
	broken_t = BREAK_TIME
	vulnerable = false
	pattern = ""
	_chain = ""
	GameState.damage_number(global_position + Vector2(0, -170), "POISE BROKEN!", Color(1.0, 0.85, 0.4), 32)
	GameState.fx("ring", global_position + Vector2(0, -60), Color(1.0, 0.85, 0.4), 120.0, 0.5)
	GameState.shake(0.3)
	Audio.play("shield_break")
	_next_stagger = BREAK_TIME
	_set_state(State.STAGGER)


func _start_transition(new_phase: int) -> void:
	phase = new_phase
	transitioning = TRANSITION_TIME
	vulnerable = false
	pattern = ""
	_chain = ""
	frozen_t = 0.0
	var cds: Array = [1.3, 0.95, 0.75]
	attack_cooldown = float(cds[clampi(phase - 1, 0, 2)])
	if phase == 3:
		_finisher_due = true
	_next_stagger = TRANSITION_TIME
	_set_state(State.STAGGER)
	cooldown = 0.4
	for c in get_tree().get_nodes_in_group("kenki_clones"):
		c.queue_free()
	var col: Color = Element.color_of(Element.Type.CRYO) if phase == 2 else Color(0.9, 0.5, 0.95)
	GameState.fx("ring", global_position, col, 420.0, 0.6)
	GameState.fx("swirl", global_position + Vector2(0, -60), col, 220.0, 0.6)
	GameState.shake(0.5)
	Audio.play("wave")
	# Shockwave: pushes the Traveler away (no damage).
	if _player_alive():
		var off: Vector2 = player.global_position - global_position
		if off.length() < 420.0:
			var dir: Vector2 = off.normalized() if off.length() > 1.0 else Vector2.DOWN
			player.knock = dir * 900.0
	phase_changed.emit(phase)


func _can_be_staggered() -> bool:
	return false


func _extra_bar() -> float:
	return 0.0


## The HUD shows the boss bars; above his head only the aura icon.
func _draw_status() -> void:
	if aura.element != Element.Type.NONE:
		var ac := Element.color_of(aura.element)
		var ip := Vector2(0, -body_height - 30.0)
		draw_circle(ip, 10.0, Color(0, 0, 0, 0.6))
		draw_circle(ip, 7.0, ac)


func _on_death() -> void:
	vulnerable = false
	for c in get_tree().get_nodes_in_group("kenki_clones"):
		c.queue_free()
	for s in get_tree().get_nodes_in_group("boss_strikes"):
		s.queue_free()
	GameState.fx("ring", global_position, Color(0.9, 0.95, 1.0), 500.0, 0.8)
	GameState.fx("shards", global_position + Vector2(0, -60), Element.color_of(Element.Type.CRYO), 200.0, 0.8)
	GameState.shake(0.8)
	GameState.hitstop(0.25, 0.15)


# --------------------------------------------------------------------------
# Drawing
# --------------------------------------------------------------------------
func _blade_color() -> Color:
	match phase:
		1:
			return Element.color_of(Element.Type.ANEMO)
		2:
			return Element.color_of(Element.Type.CRYO)
	return Color(0.9, 0.6, 1.0)


func _draw_body() -> void:
	var bob := sin(anim_t * 2.2) * 2.0
	var lean := 0.0
	if state == State.STAGGER:
		bob = 4.0 + sin(anim_t * 14.0) * 1.5
		lean = -0.12
	_flip(Vector2(0, -bob), lean)
	var robe := Color(0.17, 0.19, 0.3)
	var robe2 := Color(0.27, 0.3, 0.45)
	var cloth := Color(0.82, 0.8, 0.72)
	var hair := Color(0.92, 0.93, 0.97)
	var mask := Color(0.86, 0.2, 0.18)
	var blade := _blade_color()
	# legs / hakama
	Art.poly_o(self, PackedVector2Array([Vector2(-26, -50), Vector2(26, -50), Vector2(34, 0), Vector2(4, 0), Vector2(0, -24), Vector2(-4, 0), Vector2(-34, 0)]), _c(robe))
	# torso and cape
	Art.poly_o(self, PackedVector2Array([Vector2(-30, -98), Vector2(26, -98), Vector2(30, -48), Vector2(-30, -48)]), _c(robe2))
	Art.poly(self, PackedVector2Array([Vector2(-30, -98), Vector2(-46, -36), Vector2(-24, -44)]), _c(robe.darkened(0.2)))
	draw_line(Vector2(-28, -60), Vector2(28, -60), _c(cloth), 5.0)
	# shoulders / armour
	Art.ellipse_o(self, Vector2(-28, -96), 13.0, 9.0, _c(Color(0.35, 0.38, 0.5)), 2.0)
	Art.ellipse_o(self, Vector2(28, -96), 13.0, 9.0, _c(Color(0.35, 0.38, 0.5)), 2.0)
	# long white hair
	Art.poly(self, PackedVector2Array([Vector2(-16, -128), Vector2(14, -128), Vector2(4, -70), Vector2(-24, -74)]), _c(hair))
	# head + oni mask with horns
	Art.ellipse_o(self, Vector2(2, -116), 15.0, 16.0, _c(hair))
	Art.ellipse_o(self, Vector2(7, -114), 12.0, 13.0, _c(mask), 2.0)
	Art.poly_o(self, PackedVector2Array([Vector2(-2, -126), Vector2(-10, -146), Vector2(3, -129)]), _c(Color(0.95, 0.9, 0.8)), 1.5)
	Art.poly_o(self, PackedVector2Array([Vector2(10, -128), Vector2(20, -146), Vector2(15, -125)]), _c(Color(0.95, 0.9, 0.8)), 1.5)
	var eye := _c(blade.lightened(0.3))
	Art.ellipse(self, Vector2(3, -117), 2.6, 1.8, eye)
	Art.ellipse(self, Vector2(12, -117), 2.6, 1.8, eye)
	draw_line(Vector2(2, -107), Vector2(13, -107), _c(Color(0.95, 0.9, 0.8)), 2.0)
	# katana
	var swing := 0.0
	match state:
		State.WINDUP:
			swing = -1.9 * clampf(state_time / maxf(windup_time, 0.01) * 2.0, 0.0, 1.0)
		State.ATTACK:
			swing = 0.9 * sin(state_time * 14.0)
		State.STAGGER:
			swing = 1.4
	var hand := Vector2(26, -70)
	var xf := Transform2D(-0.5 + swing, hand)
	draw_line(hand, xf * Vector2(12, 0), _c(Color(0.25, 0.2, 0.18)), 6.0)
	draw_line(xf * Vector2(12, 0), xf * Vector2(96, 0), _c(Color(blade, 0.35)), 12.0)
	draw_line(xf * Vector2(12, 0), xf * Vector2(96, 0), _c(Color(0.92, 0.95, 1.0)), 4.0)
	Art.ellipse(self, hand, 6.0, 6.0, _c(cloth))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if vulnerable:
		var pulse := 0.5 + 0.5 * sin(anim_t * 12.0)
		draw_string(ThemeDB.fallback_font, Vector2(-80, -body_height - 50), "VULNERABLE", HORIZONTAL_ALIGNMENT_CENTER, 160.0, 18, Color(1.0, 0.9, 0.4, 0.6 + 0.4 * pulse))
	if broken_t > 0.0:
		for i in 3:
			var a := anim_t * 4.0 + float(i) * TAU / 3.0
			draw_circle(Vector2(cos(a) * 26.0, -body_height - 18 + sin(a) * 6.0), 4.0, Color(1.0, 0.85, 0.4))


func _draw_telegraph(ci: Node2D) -> void:
	if state == State.WINDUP:
		var k := clampf(state_time / maxf(windup_time, 0.01), 0.0, 1.0)
		match pattern:
			"slash3":
				_draw_wedge(ci, k)
			"dash":
				_draw_dash_line(ci, k)
			"wind_burst":
				_draw_circle_tele(ci, ci.to_local(attack_point), BURST_RADIUS, k, Element.color_of(Element.Type.ANEMO))
			"cryo_wave":
				for i in 5:
					var a := attack_dir.angle() + (float(i) - 2.0) * 0.26
					var d := Vector2.from_angle(a)
					ci.draw_line(d * 40.0, d * (120.0 + 300.0 * k), Color(1.0, 0.35, 0.3, 0.55), 3.0)
			"finisher":
				_draw_finisher(ci, k)
	elif state == State.ATTACK and pattern == "slash3" and _slash_done < SLASH_TIMES.size():
		var next_t := float(SLASH_TIMES[_slash_done])
		var lead := next_t - state_time
		if lead <= 0.32:
			_draw_wedge(ci, 1.0 - lead / 0.32)


func _draw_wedge(ci: Node2D, k: float) -> void:
	var pts := PackedVector2Array([Vector2.ZERO])
	var a0 := attack_dir.angle() - SLASH_HALF_ANGLE
	for i in 13:
		var a := a0 + SLASH_HALF_ANGLE * 2.0 * float(i) / 12.0
		pts.append(Vector2.from_angle(a) * SLASH_RADIUS)
	Art.poly(ci, pts, Color(1.0, 0.25, 0.2, 0.14 + 0.2 * k))
	pts.append(Vector2.ZERO)
	ci.draw_polyline(pts, Color(1.0, 0.35, 0.3, 0.85), 2.5)


func _draw_dash_line(ci: Node2D, k: float) -> void:
	var a := ci.to_local(_dash_from)
	var b := ci.to_local(_dash_to)
	var dir := (b - a).normalized()
	var side := dir.orthogonal() * DASH_WIDTH * 0.5
	Art.poly(ci, PackedVector2Array([a + side, b + side, b - side, a - side]), Color(1.0, 0.25, 0.2, 0.13))
	var m := a.lerp(b, k)
	Art.poly(ci, PackedVector2Array([a + side, m + side, m - side, a - side]), Color(1.0, 0.3, 0.2, 0.25))
	ci.draw_polyline(PackedVector2Array([a + side, b + side, b - side, a - side, a + side]), Color(1.0, 0.35, 0.3, 0.9), 2.5)


func _draw_circle_tele(ci: Node2D, p: Vector2, r: float, k: float, col: Color) -> void:
	ci.draw_circle(p, r, Color(1.0, 0.25, 0.2, 0.12))
	if k > 0.03:
		ci.draw_circle(p, r * k, Color(col, 0.25))
	ci.draw_arc(p, r, 0.0, TAU, 64, Color(1.0, 0.35, 0.3, 0.9), 3.0)


func _draw_finisher(ci: Node2D, k: float) -> void:
	# Everything is dangerous except the ring around Kenki.
	ci.draw_circle(Vector2.ZERO, 1500.0, Color(1.0, 0.15, 0.15, 0.06 + 0.12 * k))
	ci.draw_circle(Vector2.ZERO, FINISHER_SAFE, Color(0.4, 1.0, 0.8, 0.18))
	ci.draw_arc(Vector2.ZERO, FINISHER_SAFE, 0.0, TAU, 64, Color(0.5, 1.0, 0.85, 0.9), 4.0)
	ci.draw_arc(Vector2.ZERO, FINISHER_SAFE + 30.0 + 600.0 * (1.0 - k), 0.0, TAU, 96, Color(1.0, 0.35, 0.3, 0.8), 4.0)
