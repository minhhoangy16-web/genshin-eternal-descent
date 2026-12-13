class_name EnemyBase
extends CharacterBody2D
## Shared enemy logic: state machine, health, hit reactions, elemental
## aura, knockback, wind pulls, telegraphs and drawing hooks.
##
## Subclasses (extends "res://scripts/enemies/enemy_base.gd") override the
## virtual hooks (_setup, _ai_move, _can_attack, _begin_attack,
## _on_attack_start, _attack_update, _draw_body, _draw_telegraph, ...)
## instead of _ready / _physics_process.

signal died(enemy)

enum State { SPAWN, CHASE, WINDUP, ATTACK, RECOVER, STAGGER, DEAD }

const SPAWN_TIME := 0.75
## Hades-style pacing: at most this many enemies wind up / attack at once.
const MAX_ATTACKERS := 2
const DEATH_TIME := 0.45
const GroundLayerScript := preload("res://scripts/enemies/ground_layer.gd")
const ProjectileScript := preload("res://scripts/projectiles/enemy_projectile.gd")

# Tunables (set in _setup of each subclass)
var display_name := "Enemy"
var max_hp := 100.0
var damage := 10.0
var move_speed := 140.0
var attack_range := 90.0
var attack_cooldown := 1.6
var windup_time := 0.55
var attack_time := 0.25
var recover_time := 0.5
var stagger_time := 0.3
var body_radius := 20.0
var body_height := 56.0
var mass := 1.0
var poise := 0.0  # hits with stagger above this value interrupt the enemy

# Runtime
var hp := 100.0
var state: State = State.SPAWN
var state_time := 0.0
var cooldown := 0.0
var knock_vel := Vector2.ZERO
var pull_vel := Vector2.ZERO
var flash := 0.0
var facing := 1.0
var anim_t := 0.0
var hp_show := 0.0
var aura := ElementalAura.new()
var player = null
var attack_dir := Vector2.RIGHT
var attack_point := Vector2.ZERO
var _alpha := 1.0
var _pose_scale := 1.0
var _next_stagger := -1.0
var _stagger_immune := 0.0
var _strafe := 1.0
var _strafe_t := 0.0
var _hp_lag := 1.0
var is_elite := false
var mora_value := 6

# Reaction statuses (Milestone 3)
var frozen_t := 0.0
var freeze_resist := 0.0  # 0..1 shortens Frozen (bosses resist)
var shred_t := 0.0  # Superconduct: takes more physical damage
var ec_t := 0.0  # Electro-Charged
var ec_tick := 0.0
var ec_src: Dictionary = {}
var burn_t := 0.0  # Burning
var burn_tick := 0.0
var burn_src: Dictionary = {}
var elem_icd: Dictionary = {}  # element -> anim_t when it may be applied again
var env_icd := 0.0  # hazards apply elements at most this often


func _ready() -> void:
	add_to_group("enemies")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	_setup()
	hp = max_hp
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = body_radius
	cs.shape = shape
	add_child(cs)
	var ground = GroundLayerScript.new()
	ground.host = self
	add_child(ground)
	cooldown = randf_range(0.6, attack_cooldown)
	_strafe = 1.0 if randf() < 0.5 else -1.0
	_strafe_t = randf_range(0.5, 1.5)
	anim_t = randf() * 10.0
	_set_state(State.SPAWN)


# --------------------------------------------------------------------------
# Main loop
# --------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	anim_t += delta
	state_time += delta
	cooldown -= delta
	hp_show -= delta
	_stagger_immune = maxf(_stagger_immune - delta, 0.0)
	flash = maxf(flash - delta * 6.0, 0.0)
	_hp_lag = lerpf(_hp_lag, hp / max_hp, minf(delta * 4.0, 1.0))
	aura.update(delta)
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
	if state != State.DEAD and state != State.SPAWN:
		_tick_status(delta)
	if frozen_t > 0.0 and state != State.DEAD:
		frozen_t -= delta
		if frozen_t <= 0.0:
			_thaw()
		velocity = knock_vel * 0.25
		knock_vel = knock_vel.move_toward(Vector2.ZERO, 2400.0 * delta)
		pull_vel = Vector2.ZERO
		move_and_slide()
		queue_redraw()
		return

	var desired := Vector2.ZERO
	match state:
		State.SPAWN:
			if state_time >= SPAWN_TIME:
				_set_state(State.CHASE)
		State.CHASE:
			if _player_alive():
				desired = _ai_move(delta)
				if cooldown <= 0.0 and _can_attack():
					if _attack_slot_free():
						_begin_attack()
					else:
						cooldown = randf_range(0.2, 0.45)
		State.WINDUP:
			_windup_update(delta)
			if state == State.WINDUP and state_time >= windup_time:
				_set_state(State.ATTACK)
				_on_attack_start()
		State.ATTACK:
			desired = _attack_update(delta)
			if state == State.ATTACK and state_time >= attack_time:
				_set_state(State.RECOVER)
		State.RECOVER:
			if state_time >= recover_time:
				cooldown = attack_cooldown * randf_range(0.8, 1.25)
				_set_state(State.CHASE)
		State.STAGGER:
			var dur: float = stagger_time if _next_stagger < 0.0 else _next_stagger
			if state_time >= dur:
				_next_stagger = -1.0
				_stagger_immune = 0.8
				_set_state(State.CHASE)
		State.DEAD:
			if state_time >= DEATH_TIME:
				queue_free()
			queue_redraw()
			return

	velocity = desired + knock_vel + pull_vel
	pull_vel = Vector2.ZERO
	knock_vel = knock_vel.move_toward(Vector2.ZERO, 1700.0 * delta)
	move_and_slide()
	queue_redraw()


func _set_state(s: State) -> void:
	state = s
	state_time = 0.0


func _tick_status(delta: float) -> void:
	env_icd -= delta
	if shred_t > 0.0:
		shred_t -= delta
	if ec_t > 0.0:
		ec_t -= delta
		ec_tick -= delta
		if ec_tick <= 0.0:
			ec_tick = 0.5
			Reactions.ec_tick(self)
	if burn_t > 0.0 and state != State.DEAD:
		burn_t -= delta
		burn_tick -= delta
		if burn_tick <= 0.0:
			burn_tick = 0.5
			Reactions.burn_tick(self)


## Frozen: can't move or attack. Interrupts wind-ups.
func freeze(t: float) -> void:
	t *= 1.0 - clampf(freeze_resist, 0.0, 1.0)
	if t <= 0.05 or state == State.DEAD:
		return
	frozen_t = maxf(frozen_t, t)
	if state == State.WINDUP or state == State.ATTACK or state == State.RECOVER or state == State.STAGGER:
		_set_state(State.CHASE)
	cooldown = maxf(cooldown, 0.7)


func _thaw() -> void:
	frozen_t = 0.0
	GameState.fx("shards", global_position + Vector2(0, -35), Element.color_of(Element.Type.CRYO), 50.0, 0.35)


func is_frozen() -> bool:
	return frozen_t > 0.0


## True if this element may be applied by a repeating source right now.
func elem_ready(element: int, icd: float) -> bool:
	if float(elem_icd.get(element, -1.0)) > anim_t:
		return false
	elem_icd[element] = anim_t + icd
	return true


## Applies an element without damage (hazards, puddles). Uses its own
## cooldown so standing in a puddle can't spam reactions.
func apply_element(element: int, source_hit: Dictionary) -> void:
	if not is_targetable() or env_icd > 0.0:
		return
	env_icd = 1.2
	var hit := source_hit.duplicate()
	hit["damage"] = 0.0
	hit["element"] = element
	hit["gauge"] = 1.0
	hit["stagger"] = 0.0
	take_hit(hit)


static func _is_heavy(hit: Dictionary) -> bool:
	return float(hit.get("stagger", 0.0)) >= 0.9 or str(hit.get("tag", "")) == "charged" or float(hit.get("shield_mult", 1.0)) >= 1.5


## Depth scaling for run chambers (call after the enemy is in the tree).
func scale_stats(hp_mult: float, dmg_mult: float) -> void:
	max_hp *= hp_mult
	hp = max_hp
	damage *= dmg_mult


## Elite enemies: tougher, hit harder, resist staggers, drop more Mora.
func make_elite() -> void:
	if is_elite:
		return
	is_elite = true
	max_hp *= 1.7
	hp = max_hp
	damage *= 1.25
	mass *= 1.3
	poise += 0.3
	mora_value *= 2


func _player_alive() -> bool:
	return is_instance_valid(player) and not player.is_dead()


func is_targetable() -> bool:
	return state != State.DEAD and state != State.SPAWN


## Called every physics frame by wind effects (Palm Vortex, Gust Surge).
func apply_pull(v: Vector2) -> void:
	if state == State.DEAD:
		return
	pull_vel += v / mass


# --------------------------------------------------------------------------
# Damage
# --------------------------------------------------------------------------
func take_hit(hit: Dictionary) -> float:
	if not is_targetable():
		return 0.0
	var dmg: float = hit.get("damage", 0.0)
	var element: int = hit.get("element", Element.Type.NONE)
	var gauge: float = hit.get("gauge", 1.0)
	var crit: bool = hit.get("crit", false)
	var is_reaction: bool = hit.get("is_reaction", false)
	var no_aura: bool = hit.get("no_aura", false)

	if frozen_t > 0.0 and _is_heavy(hit) and not is_reaction:
		frozen_t = 0.0
		dmg += Reactions.shatter(self, hit)
	if element != Element.Type.NONE and not no_aura:
		var info := aura.apply(element, gauge)
		if not info.is_empty():
			dmg *= Reactions.trigger(info, self, hit)
	if element == Element.Type.PYRO or element == Element.Type.ELECTRO:
		Reactions.touch_cores(get_tree(), global_position, element)
	if not is_targetable():
		return 0.0  # died from a reaction triggered by this very hit
	if shred_t > 0.0 and element == Element.Type.NONE:
		dmg *= 1.4

	var dealt := _modify_incoming(dmg, element, hit)
	if dealt > 0.0:
		hp -= dealt
		var col := Element.color_of(element)
		var size := 26
		if crit:
			size = 34
			col = Color(1.0, 0.85, 0.3) if element == Element.Type.NONE else col.lightened(0.25)
		elif is_reaction:
			size = 28
		var txt := str(roundi(dealt))
		if crit:
			txt += "!"
		GameState.damage_number(global_position + Vector2(0, -body_height - 10), txt, col, size)
	if dmg <= 0.0 and float(hit.get("stagger", 0.0)) <= 0.0:
		return 0.0  # pure element application (hazards)
	flash = 1.0
	hp_show = 3.0
	var kb: Vector2 = hit.get("knockback", Vector2.ZERO)
	knock_vel += kb / mass
	if hp <= 0.0:
		_die()
		return dealt
	var stg: float = hit.get("stagger", 0.0)
	if frozen_t > 0.0:
		return dealt
	if stg > poise and state != State.STAGGER and _can_be_staggered():
		_set_state(State.STAGGER)
		cooldown = maxf(cooldown, 0.5)
	return dealt


func _die() -> void:
	if state == State.DEAD:
		return
	hp = 0.0
	_set_state(State.DEAD)
	remove_from_group("enemies")
	collision_layer = 0
	collision_mask = 0
	Audio.play("enemy_die", -3.0)
	GameState.fx("puff", global_position + Vector2(0, -20), Color(0.4, 0.28, 0.5), 44.0, 0.5)
	died.emit(self)
	_on_death()


## Melee hit check against the player. Returns true if it landed.
func _strike_circle(point: Vector2, radius: float, dmg: float) -> bool:
	if not _player_alive():
		return false
	var ppos: Vector2 = player.global_position
	if ppos.distance_to(point) <= radius + 16.0:
		return player.take_damage(dmg, global_position, Element.Type.NONE, display_name)
	return false


func _spawn_projectile(pos: Vector2, vel: Vector2, dmg: float, kind: String, element: int = Element.Type.NONE) -> void:
	var p = ProjectileScript.new()
	p.source_name = display_name
	p.velocity = vel
	p.damage = dmg
	p.kind = kind
	p.element = element
	get_parent().add_child(p)
	p.global_position = pos


func _attack_slot_free() -> bool:
	var busy := 0
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == self:
			continue
		var other = n
		if other.state == State.WINDUP or other.state == State.ATTACK:
			busy += 1
	return busy < MAX_ATTACKERS


func _separation() -> Vector2:
	var push := Vector2.ZERO
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == self:
			continue
		var other = n
		var off: Vector2 = global_position - other.global_position
		var d := off.length()
		if d < 70.0 and d > 0.1:
			push += off / d * (1.0 - d / 70.0)
	return push


func _to_player() -> Vector2:
	if not is_instance_valid(player):
		return Vector2.ZERO
	var ppos: Vector2 = player.global_position
	return ppos - global_position


# --------------------------------------------------------------------------
# Virtual hooks
# --------------------------------------------------------------------------
func _setup() -> void:
	pass


func _ai_move(_delta: float) -> Vector2:
	return Vector2.ZERO


func _can_attack() -> bool:
	return false


func _begin_attack() -> void:
	_set_state(State.WINDUP)


func _windup_update(_delta: float) -> void:
	pass


func _on_attack_start() -> void:
	pass


func _attack_update(_delta: float) -> Vector2:
	return Vector2.ZERO


func _modify_incoming(dmg: float, _element: int, _hit: Dictionary) -> float:
	return dmg


func _can_be_staggered() -> bool:
	return _stagger_immune <= 0.0


func _extra_bar() -> float:
	return 0.0


func _on_death() -> void:
	pass


func _draw_body() -> void:
	pass


func _draw_telegraph(_ci: Node2D) -> void:
	pass


# --------------------------------------------------------------------------
# Drawing
# --------------------------------------------------------------------------
## Colour helper: applies hit flash and spawn/death fade.
func _c(col: Color) -> Color:
	var o := col.lerp(Color.WHITE, flash * 0.85)
	o.a *= _alpha
	return o


## Sets a mirrored transform so body art is always drawn facing right.
func _flip(offset: Vector2 = Vector2.ZERO, rot: float = 0.0) -> void:
	var sq := 1.0 + flash * 0.12
	draw_set_transform(offset, rot * facing, Vector2(facing * sq * _pose_scale, _pose_scale / sq))


func _draw() -> void:
	_alpha = 1.0
	_pose_scale = 1.0
	if state == State.SPAWN:
		_alpha = clampf(state_time / SPAWN_TIME, 0.0, 1.0)
		_pose_scale = 0.4 + 0.6 * _alpha
	elif state == State.DEAD:
		var k := clampf(state_time / DEATH_TIME, 0.0, 1.0)
		_alpha = 1.0 - k
		_pose_scale = 1.0 - 0.3 * k
	Art.shadow(self, Vector2.ZERO, body_radius * 1.15, 0.32 * maxf(_alpha, 0.2))
	_draw_body()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if state != State.DEAD and state != State.SPAWN:
		_draw_reaction_status()
		_draw_status()


func _draw_reaction_status() -> void:
	var h := body_height
	if frozen_t > 0.0:
		var ice := Element.color_of(Element.Type.CRYO)
		var w := body_radius + 12.0
		var pts := PackedVector2Array([Vector2(-w, 4), Vector2(-w - 4, -h * 0.55), Vector2(-w * 0.4, -h - 10),
			Vector2(w * 0.5, -h - 4), Vector2(w + 4, -h * 0.5), Vector2(w, 4)])
		Art.poly(self, pts, Color(ice, 0.38))
		var outline := pts.duplicate()
		outline.append(pts[0])
		draw_polyline(outline, Color(0.9, 1.0, 1.0, 0.85), 2.0)
		draw_line(Vector2(-w * 0.5, -h * 0.7), Vector2(-w * 0.1, -h * 0.25), Color(1, 1, 1, 0.6), 2.0)
	if burn_t > 0.0:
		var fire := Element.color_of(Element.Type.PYRO)
		for i in 4:
			var x := -body_radius + float(i) * body_radius * 0.66
			var fl := 10.0 + 6.0 * sin(anim_t * 14.0 + float(i) * 1.7)
			Art.poly(self, PackedVector2Array([Vector2(x - 6, -h * 0.3), Vector2(x + 6, -h * 0.3), Vector2(x, -h * 0.3 - fl * 1.6)]), Color(fire, 0.8))
	if ec_t > 0.0:
		var el := Element.color_of(Element.Type.ELECTRO)
		for i in 3:
			var a := anim_t * 9.0 + float(i) * TAU / 3.0
			var p0 := Vector2(cos(a) * body_radius, -h * 0.5 + sin(a * 1.3) * h * 0.35)
			var p1 := p0 + Vector2.from_angle(a + 2.0) * 12.0
			var p2 := p1 + Vector2.from_angle(a - 1.0) * 10.0
			draw_polyline(PackedVector2Array([p0, p1, p2]), Color(el, 0.9), 2.0)
	if shred_t > 0.0:
		var sc := Color(0.75, 0.7, 1.0)
		var ip := Vector2(body_radius + 10.0, -h - 4.0)
		draw_circle(ip, 7.0, Color(0, 0, 0, 0.55))
		draw_line(ip + Vector2(-4, -4), ip + Vector2(4, 4), sc, 2.0)
		draw_line(ip + Vector2(4, -4), ip + Vector2(-4, 4), sc, 2.0)


func _draw_status() -> void:
	var y := -body_height - 22.0
	var extra := _extra_bar()
	if hp < max_hp or hp_show > 0.0 or extra > 0.0:
		var w := 56.0
		draw_rect(Rect2(-w * 0.5 - 2.0, y - 2.0, w + 4.0, 9.0), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(-w * 0.5, y, w * clampf(_hp_lag, 0.0, 1.0), 5.0), Color(1, 1, 1, 0.7))
		draw_rect(Rect2(-w * 0.5, y, w * clampf(hp / max_hp, 0.0, 1.0), 5.0), Color(0.92, 0.26, 0.26))
		if extra > 0.0:
			draw_rect(Rect2(-w * 0.5, y - 6.0, w * extra, 4.0), Color(1.0, 0.6, 0.2))
	if is_elite:
		draw_string(ThemeDB.fallback_font, Vector2(-40, y - 6.0), "ELITE", HORIZONTAL_ALIGNMENT_CENTER, 80.0, 13, Color(1.0, 0.8, 0.35))
	if aura.element != Element.Type.NONE:
		var ac := Element.color_of(aura.element)
		var ip := Vector2(0, y - 18.0)
		draw_circle(ip, 9.0, Color(0, 0, 0, 0.6))
		draw_circle(ip, 6.5, ac)
		draw_arc(ip, 10.0, 0.0, TAU, 20, Color(ac, 0.8), 1.5)


## Called by the GroundLayer child (drawn beneath all characters).
func draw_ground(ci: Node2D) -> void:
	if state == State.SPAWN:
		var k := clampf(state_time / SPAWN_TIME, 0.0, 1.0)
		var col := Color(0.58, 0.32, 0.88)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.55))
		ci.draw_circle(Vector2.ZERO, 46.0, Color(col, 0.3 * (1.0 - k)))
		ci.draw_arc(Vector2.ZERO, 52.0, anim_t * 3.0, anim_t * 3.0 + TAU * 0.75, 32, Color(col, 0.9 * (1.0 - k * 0.5)), 3.0)
		ci.draw_arc(Vector2.ZERO, 34.0, -anim_t * 4.0, -anim_t * 4.0 + TAU * 0.6, 24, Color(0.92, 0.65, 1.0, 0.8), 2.0)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif state != State.DEAD:
		if is_elite:
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
			var pulse := 0.6 + 0.4 * sin(anim_t * 4.0)
			ci.draw_arc(Vector2.ZERO, body_radius + 16.0, 0.0, TAU, 32, Color(1.0, 0.78, 0.3, 0.7 * pulse), 4.0)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_draw_telegraph(ci)
