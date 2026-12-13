extends CharacterBody2D
## The Traveler (Aether) — the only playable character.
## Owns input buffering, movement, dash (i-frames), Elemental Skill/Burst,
## health and the state machine. Normal and charged attacks are delegated
## to the equipped weapon (data/weapons/*.tres + scripts/combat/weapons/),
## so adding a weapon never requires changes here.
## Elements plug in the same way (Palm Vortex / Gust Surge scripts).

signal died

enum S { NORMAL, ATTACK, CHARGING, CHARGED, DASH, SKILL, BURST, HURT, DEAD }
enum Carry { HELD, SHOULDER, FLOATING }

const SKILL_SCRIPT := preload("res://scripts/combat/palm_vortex.gd")
const BURST_SCRIPT := preload("res://scripts/combat/gust_surge.gd")
## Elemental kits: each Traveler element brings its own Skill and Burst.
const GEO_SKILL_SCRIPT := preload("res://scripts/combat/starfell_sword.gd")
const GEO_BURST_SCRIPT := preload("res://scripts/combat/wake_of_earth.gd")
const AFTERIMAGE := preload("res://scripts/effects/afterimage.gd")
const COMPANION := preload("res://scripts/combat/companion.gd")
## Milestone 6 sprite rendering (visual only, OFF by default; see AetherSprite).
const VISUAL_LAYER := preload("res://scripts/player/aether_visual_layer.gd")
const HIT_FLASH := preload("res://shaders/hit_flash.gdshader")
## Element names used by infusion blessings: "<element>_<tag>" adds an
## extra hit of that element to attacks with that tag (normal, charged,
## skill, burst, crit), e.g. "pyro_charged" or "hydro_normal".
const INFUSION_ELEMENTS := ["pyro", "hydro", "electro", "cryo", "dendro", "geo"]
const INFUSION_ICD := 0.45

const ACCEL := 5200.0
const FRICTION := 4200.0
const DASH_SPEED := 1350.0
const DASH_TIME := 0.16
const BODY_RADIUS := 16.0
const SWORD_PATH := "res://data/weapons/sword.tres"
const SWORD_COMBO_ART := ["slash_a", "slash_b", "thrust", "overhead"]
const SWORD_BLEND_TIME := 0.075
const SWORD_DASH_BLEND_TIME := 0.045
const SWORD_CHARGE_POSE_TIME := 0.18

@export var base_stats: PlayerStats

var stats: PlayerStats
var weapon = null  # WeaponBehavior of the equipped weapon
var weapon_data: WeaponData
var current_element: int = Element.Type.ANEMO
var hp := 100.0
var slow_t := 0.0  # frost hazards slow the Traveler while > 0
var combat_enabled := true  # false in the hub: walk and dash only
var input_locked := false  # dialogue / menus open
var companions: Array = []
var energy := 0.0
var state: S = S.NORMAL
var st := 0.0
var facing := 1.0
var aim_dir := Vector2.RIGHT
var move_input := Vector2.ZERO
## Used by the automated QA scene to aim without a mouse. Zero = use mouse.
var aim_override := Vector2.ZERO
var _move_vel := Vector2.ZERO
var knock := Vector2.ZERO

# Combat
var combo_index := -1
var combo_window := 0.0
var attack_dir := Vector2.RIGHT
var attack_held := false
var hold_time := 0.0
var buf_attack := 0.0
var buf_dash := 0.0
var buf_skill := 0.0
var buf_burst := 0.0
var dash_cd := 0.0
var dash_dir := Vector2.RIGHT
var skill_cd := 0.0
var iframes := 0.0
var _ghost_t := 0.0

# Feedback / animation
var flash := 0.0
var hurt_flash := 0.0
var anim_t := 0.0
var walk_phase := 0.0
var gait_time := 0.0
var gait_direction := Direction8.S
var squash := 1.0
var death_t := 0.0
# Sprite rendering state (visual only; never read by gameplay code)
var dir8: int = Direction8.S
var sprite_anim := "idle"
var sprite_t := 0.0
var weapon_carry := Carry.HELD
var _float_weight := 0.0
var _last_art: Dictionary = {}
var _last_grip := Vector2.ZERO
var _last_weapon_pose: Dictionary = {}
var _blend_art: Dictionary = {}
var _blend_grip := Vector2.ZERO
var _blend_weapon_pose: Dictionary = {}
var _sword_blend := SWORD_BLEND_TIME
var _sword_blend_length := SWORD_BLEND_TIME
var _char_layer: Node2D = null
var _fx_layer: Node2D = null
var _flash_mat: ShaderMaterial = null

# Run statistics
var damage_dealt := 0.0

# Blessings / run modifiers (shared with GameState.run while in a descent)
var mods := {}
var shield := 0.0
var last_hit_crit := false
var _crit_dash_t := 0.0
var _swirl_buff_t := 0.0
var _normal_hits := 0


func _ready() -> void:
	add_to_group("player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1 | 4
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = BODY_RADIUS
	cs.shape = shape
	add_child(cs)
	_build_visual_layers()
	var run = GameState.run
	if run != null and run.active:
		# In a descent: stats, HP, energy and blessings carry across chambers.
		stats = run.stats
		hp = clampf(run.hp, 1.0, stats.max_hp)
		energy = run.energy
		mods = run.mods
		current_element = run.element
		equip(GameState.get_weapon_data(run.weapon_id))
		return
	if base_stats != null:
		stats = base_stats.duplicate() as PlayerStats
	if stats == null:
		stats = PlayerStats.new()
	hp = stats.max_hp
	current_element = GameState.selected_element
	equip(GameState.get_selected_weapon())


func equip(d: WeaponData) -> void:
	if d == null or d.behavior == null:
		d = load(SWORD_PATH) as WeaponData
	weapon_data = d
	weapon = d.behavior.new()
	weapon.setup(self, d)


# --------------------------------------------------------------------------
# Public API
# --------------------------------------------------------------------------
func mod(key: String) -> float:
	return float(mods.get(key, 0.0))


## Statue's Grace (hub upgrade): rise again once with half HP.
func _statue_grace() -> void:
	GameState.run.revives = int(GameState.run.revives) - 1
	hp = stats.max_hp * 0.5
	iframes = 2.0
	knock = Vector2.ZERO
	_set_state(S.NORMAL)
	GameState.damage_number(global_position + Vector2(0, -120), "STATUE'S GRACE", Element.color_of(Element.Type.ANEMO), 32)
	GameState.fx("ring", global_position, Element.color_of(Element.Type.ANEMO), 160.0, 0.6)
	GameState.fx("swirl", global_position + Vector2(0, -40), Color(1.0, 0.95, 0.7), 120.0, 0.6)
	Audio.play("victory", -4.0)
	for n in get_tree().get_nodes_in_group("enemies"):
		var off: Vector2 = n.global_position - global_position
		if off.length() < 260.0:
			n.knock_vel = off.normalized() * 600.0


func move_speed() -> float:
	return stats.move_speed * (0.7 if slow_t > 0.0 else 1.0)


func is_melee() -> bool:
	return weapon_data.weapon_type <= WeaponData.WeaponType.POLEARM


## Copies HP/energy back into the run before leaving a chamber.
func save_to_run() -> void:
	var run = GameState.run
	if run != null and run.active:
		run.hp = hp
		run.energy = energy


## Called by the room when a chamber begins.
func on_room_start() -> void:
	if mod("room_shield") > 0.0:
		add_shield(mod("room_shield"))
	spawn_companions()


## Blessing companions (Guoba, Oz, Rain Screen swords) join each chamber.
func spawn_companions() -> void:
	for c in companions:
		if is_instance_valid(c):
			c.queue_free()
	companions.clear()
	for kind in COMPANION.KINDS:
		if mod(kind) > 0.0:
			var c = COMPANION.new()
			c.kind = kind
			c.player = self
			get_parent().add_child(c)
			c.global_position = global_position + Vector2(-60, 20)
			companions.append(c)


func add_shield(amount: float) -> void:
	var cap := stats.max_hp * 0.8
	shield = minf(shield + amount * (1.0 + mod("shield_mult") / 100.0), cap)
	GameState.fx("ring", global_position + Vector2(0, -30), Color(1.0, 0.82, 0.4), 50.0, 0.35)


## Called by the reaction system when one of Aether's hits Swirls.
func on_swirl() -> void:
	if mod("swirl_buff") > 0.0:
		_swirl_buff_t = 6.0


func is_dead() -> bool:
	return state == S.DEAD


func is_attacking() -> bool:
	return state == S.ATTACK or state == S.CHARGED


func dash_ready() -> bool:
	return dash_cd <= 0.0 and state != S.DASH


func add_energy(amount: float) -> void:
	energy = minf(energy + amount * stats.energy_recharge, stats.burst_cost)


func heal(amount: float) -> void:
	if state == S.DEAD:
		return
	var before := hp
	hp = minf(hp + amount, stats.max_hp)
	if hp > before:
		GameState.damage_number(global_position + Vector2(0, -90), "+" + str(roundi(hp - before)), Color(0.5, 1.0, 0.55), 26)


## Central damage function: every player-sourced hit goes through here so
## stats, crits and future blessings apply consistently.
## tag: "normal", "charged", "skill", "burst", "echo" or "other" — used by
## blessings that boost specific kinds of attacks.
func deal_damage(target, mult: float, element: int, kb: Vector2, stagger: float, gauge: float = 1.0, source = null, energy_gain: float = 0.0, tag: String = "other") -> float:
	if not is_instance_valid(target):
		return 0.0
	var low_hp := hp < stats.max_hp * 0.5
	var crit_chance := stats.crit_rate + weapon_data.crit_rate_bonus
	if _crit_dash_t > 0.0:
		crit_chance += mod("crit_after_dash") / 100.0
	if low_hp:
		crit_chance += mod("low_hp_crit") / 100.0
	if mod("aura_crit") > 0.0 and target.get("aura") != null and target.aura.element != Element.Type.NONE:
		crit_chance += mod("aura_crit") / 100.0
	var crit := randf() < crit_chance
	var dmg := stats.attack * mult * randf_range(0.93, 1.07)
	var bonus := 0.0
	if element != Element.Type.NONE:
		dmg *= 1.0 + stats.elemental_bonus + weapon_data.elemental_damage_bonus
		bonus += mod(Element.name_of(element).to_lower() + "_dmg")
	match tag:
		"normal":
			bonus += mod("normal_dmg")
			if is_melee():
				bonus += mod("melee_normal")
		"charged":
			bonus += mod("charged_dmg")
			if not is_melee():
				bonus += mod("ranged_charged")
		"skill":
			bonus += mod("skill_dmg")
		"burst":
			bonus += mod("burst_dmg")
	if low_hp:
		bonus += mod("low_hp_dmg")
	if shield > 0.0:
		bonus += mod("shielded_dmg")
	if element != Element.Type.NONE and _swirl_buff_t > 0.0:
		bonus += mod("swirl_buff")
	dmg *= 1.0 + bonus / 100.0
	if crit:
		dmg *= 1.0 + stats.crit_damage
	var hit := {
		"damage": dmg,
		"element": element,
		"crit": crit,
		"knockback": kb,
		"stagger": stagger,
		"gauge": gauge,
		"source": source,
		"base_attack": stats.attack,
		"reaction_bonus": stats.reaction_bonus,
		"shield_mult": weapon_data.shield_damage_mult,
		"attacker": self,
		"tag": tag,
	}
	var dealt: float = target.take_hit(hit)
	last_hit_crit = crit
	if dealt > 0.0:
		damage_dealt += dealt
		var run = GameState.run
		if run != null and run.active:
			run.damage_dealt += dealt
			run.best_hit = maxf(run.best_hit, dealt)
		if energy_gain > 0.0:
			add_energy(energy_gain)
		_after_hit(target, tag, crit, dealt)
	return dealt


func _after_hit(target, tag: String, crit: bool, dealt: float) -> void:
	_infuse(target, tag, crit)
	if tag == "normal" and mod("wind_echo") > 0.0:
		_normal_hits += 1
		if _normal_hits >= 3 and is_instance_valid(target):
			_normal_hits = 0
			var tpos: Vector2 = target.global_position
			wind_gust(tpos, mod("wind_echo") / 100.0, 80.0)
	if crit and tag != "echo" and mod("crit_echo") > 0.0 and is_instance_valid(target) and target.is_targetable():
		var tpos2: Vector2 = target.global_position
		target.take_hit({"damage": dealt * mod("crit_echo") / 100.0, "element": Element.Type.NONE, "stagger": 0.0, "tag": "echo"})
		GameState.fx("spark", tpos2 + Vector2(0, -30), Color(1.0, 0.9, 0.5), 30.0, 0.2)
	if tag != "infusion" and is_instance_valid(target) and not target.is_targetable():
		_on_kill()


## Elemental infusions from blessings (Xiangling, Fischl, Xingqiu, Nahida,
## Zhongli): an extra small hit of another element, with a short per-enemy
## cooldown so fast combos don't spam reactions.
func _infuse(target, tag: String, crit: bool) -> void:
	if tag == "infusion" or tag == "echo" or tag == "companion" or tag == "other":
		return
	for en in INFUSION_ELEMENTS:
		if not is_instance_valid(target) or not target.is_targetable():
			return
		var v := mod(en + "_" + tag)
		if crit:
			v += mod(en + "_crit")
		if v <= 0.0:
			continue
		var elem := Element.from_name(en)
		if not target.elem_ready(elem, INFUSION_ICD):
			continue
		var pos: Vector2 = target.global_position + Vector2(0, -40)
		GameState.fx("spark", pos, Element.color_of(elem), 26.0, 0.2)
		deal_damage(target, v / 100.0, elem, Vector2.ZERO, 0.0, 1.0, null, 0.0, "infusion")


## Elemental burst centred on a point (dash blessings).
func element_burst(center: Vector2, elem: int, mult: float, radius: float) -> void:
	var col := Element.color_of(elem)
	GameState.fx("burst", center + Vector2(0, -20), col, radius, 0.35)
	for n in get_tree().get_nodes_in_group("enemies"):
		if not n.is_targetable():
			continue
		var off: Vector2 = n.global_position - center
		if off.length() <= radius + float(n.body_radius):
			deal_damage(n, mult, elem, off.normalized() * 160.0, 0.4, 1.0, null, 0.0, "echo")


func _nearest_enemy(max_d: float):
	var best = null
	var bd := max_d
	for n in get_tree().get_nodes_in_group("enemies"):
		if not n.is_targetable():
			continue
		var d: float = n.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = n
	return best


func _on_kill() -> void:
	if mod("kill_heal") > 0.0:
		heal(mod("kill_heal"))


## A small burst of the Traveler's element (blessings: gusts, dash wind).
func wind_gust(center: Vector2, mult: float, radius: float) -> void:
	var col := Element.color_of(current_element)
	GameState.fx("swirl", center + Vector2(0, -20), col, radius, 0.35)
	for n in get_tree().get_nodes_in_group("enemies"):
		var e = n
		if not e.is_targetable():
			continue
		var off: Vector2 = e.global_position - center
		if off.length() > radius + float(e.body_radius):
			continue
		var push: Vector2 = off.normalized() * 240.0 if off.length() > 1.0 else Vector2.ZERO
		deal_damage(e, mult, current_element, push, 0.5, 0.5, null, 0.0, "echo")


## Returns true if the damage actually landed (false during i-frames).
func take_damage(amount: float, from_pos: Vector2, element: int = Element.Type.NONE, source_name: String = "") -> bool:
	if state == S.DEAD or iframes > 0.0:
		return false
	var run = GameState.run
	if element == Element.Type.CRYO:
		slow_t = maxf(slow_t, 1.2)  # Cryo hits chill the Traveler
	var dmg := amount * (1.0 - clampf(stats.damage_reduction, 0.0, 0.9))
	if is_attacking() and mod("armor_dr") > 0.0:
		dmg *= 1.0 - clampf(mod("armor_dr") / 100.0, 0.0, 0.9)
	if shield > 0.0:
		var absorbed := minf(shield, dmg)
		shield -= absorbed
		dmg -= absorbed
		GameState.damage_number(global_position + Vector2(0, -80), str(roundi(absorbed)), Color(1.0, 0.82, 0.4), 24)
		if dmg <= 0.01:
			iframes = 0.5
			flash = 0.6
			Audio.play("shield_break", -8.0)
			return true
	var lost := minf(dmg, maxf(hp, 0.0))
	hp -= dmg
	if run != null and run.active:
		run.damage_taken += lost
		if source_name != "":
			run.last_hit_by = source_name
	flash = 1.0
	hurt_flash = 1.0
	iframes = 0.75
	var armored: bool = weapon_data.super_armor and is_attacking()
	var dir := global_position - from_pos
	knock = dir.normalized() * (130.0 if armored else 520.0) if dir.length() > 0.1 else Vector2.ZERO
	var col: Color = Color(1.0, 0.35, 0.35) if element == Element.Type.NONE else Element.color_of(element)
	GameState.damage_number(global_position + Vector2(0, -70), str(roundi(dmg)), col, 30)
	GameState.shake(0.45)
	GameState.hitstop(0.07)
	Audio.play("hurt")
	if hp <= 0.0 and run != null and run.active and int(run.revives) > 0:
		_statue_grace()
	elif hp <= 0.0:
		hp = 0.0
		_die()
	elif state != S.DASH and not armored:
		_set_state(S.HURT)
	return true


# --------------------------------------------------------------------------
# Input (buffered so presses are never lost, even during hitstop)
# --------------------------------------------------------------------------
func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode == KEY_F7:
		AetherSprite.cycle_mode()  # debug switch: OFF -> SPRITES -> TEST
		get_viewport().set_input_as_handled()
		return
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode == KEY_F8:
		AetherSprite.toggle_3d()  # debug switch: painted <-> 3D-rendered Idle/Run
		get_viewport().set_input_as_handled()
		return
	if state == S.DEAD or input_locked:
		return
	if not combat_enabled:
		if event.is_action_pressed("dash"):
			buf_dash = 0.15
		return
	if event.is_action_pressed("attack"):
		buf_attack = 0.25
		attack_held = true
		hold_time = 0.0
	elif event.is_action_released("attack"):
		attack_held = false
	if event.is_action_pressed("dash"):
		buf_dash = 0.15
	if event.is_action_pressed("skill"):
		buf_skill = 0.2
	if event.is_action_pressed("burst"):
		buf_burst = 0.2


# --------------------------------------------------------------------------
# Main loop
# --------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	anim_t += delta
	st += delta
	_tick_timers(delta)
	if state == S.DEAD:
		death_t += delta
		_move_vel = _move_vel.move_toward(Vector2.ZERO, FRICTION * delta)
		velocity = _move_vel + knock
		knock = knock.move_toward(Vector2.ZERO, 2600.0 * delta)
		move_and_slide()
		_update_visual(delta)
		queue_redraw()
		return

	move_input = Vector2.ZERO if input_locked else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var to_mouse := get_global_mouse_position() - (global_position + Vector2(0, -28))
	if aim_override != Vector2.ZERO:
		aim_dir = aim_override.normalized()
	elif to_mouse.length() > 4.0:
		aim_dir = to_mouse.normalized()

	match state:
		S.NORMAL:
			_state_normal(delta)
		S.ATTACK:
			_state_attack(delta)
		S.CHARGING:
			_state_charging(delta)
		S.CHARGED:
			_state_charged(delta)
		S.DASH:
			_state_dash(delta)
		S.SKILL:
			_state_cast(delta, 0.2)
		S.BURST:
			_state_cast(delta, 0.38)
		S.HURT:
			_state_hurt(delta)

	velocity = _move_vel + knock
	knock = knock.move_toward(Vector2.ZERO, 2600.0 * delta)
	move_and_slide()
	_update_anim(delta)
	_update_visual(delta)
	queue_redraw()


func _tick_timers(delta: float) -> void:
	buf_attack = maxf(buf_attack - delta, 0.0)
	buf_dash = maxf(buf_dash - delta, 0.0)
	buf_skill = maxf(buf_skill - delta, 0.0)
	buf_burst = maxf(buf_burst - delta, 0.0)
	dash_cd = maxf(dash_cd - delta, 0.0)
	skill_cd = maxf(skill_cd - delta, 0.0)
	iframes = maxf(iframes - delta, 0.0)
	combo_window = maxf(combo_window - delta, 0.0)
	flash = maxf(flash - delta * 5.0, 0.0)
	hurt_flash = maxf(hurt_flash - delta * 2.5, 0.0)
	_crit_dash_t = maxf(_crit_dash_t - delta, 0.0)
	_swirl_buff_t = maxf(_swirl_buff_t - delta, 0.0)
	slow_t = maxf(slow_t - delta, 0.0)
	if shield > 0.0 and mod("shield_regen") > 0.0 and state != S.DEAD:
		hp = minf(hp + mod("shield_regen") * delta, stats.max_hp)
	if attack_held:
		if not Input.is_action_pressed("attack"):
			attack_held = false  # release was swallowed (e.g. by a menu)
		else:
			hold_time += delta


func _set_state(s: S) -> void:
	state = s
	st = 0.0


## Dash / Burst / Skill / Attack in priority order. Returns true if one began.
func _try_actions(allow_attack: bool) -> bool:
	if buf_dash > 0.0 and dash_cd <= 0.0:
		_start_dash()
		return true
	if buf_burst > 0.0 and energy >= stats.burst_cost:
		_start_burst()
		return true
	if buf_skill > 0.0 and skill_cd <= 0.0:
		_start_skill()
		return true
	if allow_attack and buf_attack > 0.0:
		var next := 0
		if combo_window > 0.0 and combo_index < weapon.combo_length() - 1:
			next = combo_index + 1
		_start_attack(next)
		return true
	return false


# --------------------------------------------------------------------------
# States
# --------------------------------------------------------------------------
func _state_normal(delta: float) -> void:
	var target := move_input * move_speed()
	var rate: float = ACCEL if move_input != Vector2.ZERO else FRICTION
	_move_vel = _move_vel.move_toward(target, rate * delta)
	if absf(move_input.x) > 0.1:
		facing = signf(move_input.x)
	weapon.angle = lerp_angle(weapon.angle, weapon.idle_angle(facing), minf(12.0 * delta, 1.0))
	weapon.extend = 0.0
	if _try_actions(true):
		return
	if attack_held and hold_time >= weapon.charge_time():
		_enter_charge()


func _enter_charge() -> void:
	if weapon.charge_mode() == "spin":
		_start_charged()
	else:
		_set_state(S.CHARGING)


func _start_attack(i: int) -> void:
	combo_index = i
	buf_attack = 0.0
	attack_dir = aim_dir
	if absf(attack_dir.x) > 0.05:
		facing = signf(attack_dir.x)
	squash = 0.9
	weapon.begin_attack(i, aim_dir)
	_set_state(S.ATTACK)


func _state_attack(delta: float) -> void:
	weapon.update_attack(st, delta)
	# Dash can cancel at any time (Hades-style responsiveness).
	if buf_dash > 0.0 and dash_cd <= 0.0:
		_start_dash()
		return
	if weapon.all_hits_done() and _try_actions(false):
		return
	var dur: float = weapon.duration()
	if st >= dur * weapon.chain_ratio() and weapon.all_hits_done() and buf_attack > 0.0 and combo_index < weapon.combo_length() - 1:
		_start_attack(combo_index + 1)
		return
	if st >= dur:
		combo_window = 0.35
		if attack_held and hold_time >= weapon.charge_time():
			_enter_charge()
		else:
			_set_state(S.NORMAL)


func _state_charging(delta: float) -> void:
	_move_vel = _move_vel.move_toward(move_input * move_speed() * 0.4, ACCEL * delta)
	if absf(aim_dir.x) > 0.1:
		facing = signf(aim_dir.x)
	weapon.update_charging(st, delta)
	if buf_dash > 0.0 and dash_cd <= 0.0:
		attack_held = false
		_start_dash()
		return
	if not attack_held:
		_start_charged()


func _start_charged() -> void:
	attack_dir = aim_dir
	if absf(attack_dir.x) > 0.05:
		facing = signf(attack_dir.x)
	if weapon.charge_mode() != "spin":
		attack_held = false
	hold_time = 0.0
	buf_attack = 0.0
	squash = 0.85
	combo_window = 0.0
	weapon.begin_charged(aim_dir)
	_set_state(S.CHARGED)


func _state_charged(delta: float) -> void:
	var done: bool = weapon.update_charged(st, delta)
	if buf_dash > 0.0 and dash_cd <= 0.0 and weapon.charged_cancelable(st):
		attack_held = false
		_start_dash()
		return
	if done:
		attack_held = false
		collision_mask = 1 | 4
		_set_state(S.NORMAL)


func _start_dash() -> void:
	buf_dash = 0.0
	dash_dir = move_input.normalized() if move_input.length() > 0.1 else aim_dir
	if absf(dash_dir.x) > 0.1:
		facing = signf(dash_dir.x)
	iframes = maxf(iframes, DASH_TIME + 0.06)
	collision_mask = 1  # pass through enemies while dashing
	_ghost_t = 0.0
	weapon.extend = 0.0
	_set_state(S.DASH)
	Audio.play("dash", -4.0)
	GameState.fx("puff", global_position, Color(0.85, 0.95, 1.0), 26.0, 0.3)
	if mod("crit_after_dash") > 0.0:
		_crit_dash_t = 2.0
	if mod("dash_gust") > 0.0:
		wind_gust(global_position, mod("dash_gust") / 100.0, 100.0)
	if mod("dash_dendro") > 0.0:
		element_burst(global_position, Element.Type.DENDRO, mod("dash_dendro") / 100.0, 110.0)
	if mod("dash_lightning") > 0.0:
		var t = _nearest_enemy(520.0)
		if t != null:
			GameState.fx_bolt(t.global_position + Vector2(0, -260), t.global_position + Vector2(0, -30), Element.color_of(Element.Type.ELECTRO), 0.25)
			deal_damage(t, mod("dash_lightning") / 100.0, Element.Type.ELECTRO, Vector2.ZERO, 0.5, 1.0, null, 0.0, "echo")


func _state_dash(delta: float) -> void:
	_move_vel = dash_dir * DASH_SPEED
	_ghost_t -= delta
	if _ghost_t <= 0.0:
		_ghost_t = 0.03
		_spawn_ghost()
	if st >= DASH_TIME:
		collision_mask = 1 | 4
		dash_cd = stats.dash_cooldown
		_move_vel = dash_dir * stats.move_speed
		_set_state(S.NORMAL)


func _spawn_ghost() -> void:
	var g = AFTERIMAGE.new()
	var p := _art_params()
	p["tint"] = 0.4
	if p.has("sword_progress"):
		p["swing_grip"] = _sample_visual_hand(p)
	g.params = p
	g.position = position
	get_parent().add_child(g)


func _start_skill() -> void:
	buf_skill = 0.0
	skill_cd = stats.skill_cooldown
	if absf(aim_dir.x) > 0.1:
		facing = signf(aim_dir.x)
	attack_dir = aim_dir
	var v = (GEO_SKILL_SCRIPT if current_element == Element.Type.GEO else SKILL_SCRIPT).new()
	v.player = self
	v.radius_mult = 1.0 + mod("vortex_radius") / 100.0
	if mod("skill_shield") > 0.0:
		add_shield(mod("skill_shield"))
	v.position = position + aim_dir * 110.0
	get_parent().add_child(v)
	squash = 0.88
	weapon.attack_dir = aim_dir
	weapon.extend = 0.0
	_set_state(S.SKILL)


func _start_burst() -> void:
	buf_burst = 0.0
	energy = 0.0
	if absf(aim_dir.x) > 0.1:
		facing = signf(aim_dir.x)
	attack_dir = aim_dir
	var g = (GEO_BURST_SCRIPT if current_element == Element.Type.GEO else BURST_SCRIPT).new()
	g.player = self
	g.duration_mult = 1.0 + mod("burst_duration") / 100.0
	if mod("burst_heal") > 0.0:
		heal(stats.max_hp * mod("burst_heal") / 100.0)
	g.direction = aim_dir
	g.position = position + aim_dir * 60.0
	get_parent().add_child(g)
	iframes = maxf(iframes, 0.4)
	squash = 0.82
	weapon.attack_dir = aim_dir
	weapon.extend = 0.0
	_set_state(S.BURST)
	Audio.play("burst")
	GameState.shake(0.4)
	GameState.hitstop(0.12, 0.15)
	GameState.fx("ring", global_position + Vector2(0, -30), Element.color_of(Element.Type.ANEMO), 150.0, 0.45)


func _state_cast(delta: float, dur: float) -> void:
	_move_vel = _move_vel.move_toward(move_input * move_speed() * 0.3, ACCEL * delta)
	weapon.angle = lerp_angle(weapon.angle, attack_dir.angle() - 0.4, minf(16.0 * delta, 1.0))
	if st > 0.08 and buf_dash > 0.0 and dash_cd <= 0.0:
		_start_dash()
		return
	if st >= dur:
		_set_state(S.NORMAL)


func _state_hurt(delta: float) -> void:
	_move_vel = _move_vel.move_toward(Vector2.ZERO, FRICTION * delta)
	if st > 0.08 and buf_dash > 0.0 and dash_cd <= 0.0:
		_start_dash()
		return
	if st >= 0.2:
		_set_state(S.NORMAL)


func _die() -> void:
	_set_state(S.DEAD)
	collision_mask = 1
	attack_held = false
	Audio.play("enemy_die", 0.0, 0.0)
	GameState.hitstop(0.3, 0.1)
	died.emit()


# --------------------------------------------------------------------------
# Animation & drawing
# --------------------------------------------------------------------------
func _update_anim(delta: float) -> void:
	var spd := velocity.length()
	var sword_step := weapon_data.art == "sword" and state in [S.ATTACK, S.CHARGED]
	if sword_step:
		spd = _move_vel.length()
	if (state == S.NORMAL or sword_step) and spd > 1.0:
		gait_direction = Direction8.pick(_move_vel, gait_direction)
		gait_time += delta * clampf(spd / maxf(stats.move_speed, 1.0), 0.2, 1.25)
		walk_phase += delta * 14.0 * clampf(spd / stats.move_speed, 0.3, 1.3)
	squash = lerpf(squash, 1.0, minf(10.0 * delta, 1.0))


func _hand_pos() -> Vector2:
	match state:
		S.CHARGING:
			return weapon.charging_hand(facing)
		S.DEAD:
			return Vector2(18.0 * facing, -4)
	var attacking := state == S.ATTACK or state == S.CHARGED or state == S.SKILL or state == S.BURST
	return weapon.hand_pos(attacking, facing, walk_phase)


func _art_params() -> Dictionary:
	var moving: float = 0.0
	if state == S.NORMAL or (weapon_data.art == "sword" and state in [S.ATTACK, S.CHARGED]):
		moving = clampf(velocity.length() / maxf(stats.move_speed, 1.0), 0.0, 1.0)
	var bob := absf(sin(walk_phase)) * 3.0 * moving + sin(anim_t * 3.0)
	var lean := 0.0
	match state:
		S.DASH:
			lean = 0.35
		S.ATTACK, S.CHARGED:
			lean = 0.12
		S.CHARGING:
			lean = -0.1
		S.HURT:
			lean = -0.25
		S.DEAD:
			lean = -minf(death_t * 3.0, 1.45)
	var alpha := 1.0
	if iframes > 0.0 and state != S.DASH and state != S.DEAD and state != S.BURST:
		alpha = 0.45 if int(anim_t * 20.0) % 2 == 0 else 1.0
	if state == S.DEAD:
		alpha = maxf(1.0 - death_t * 0.4, 0.55)
	var params := {
		"facing": facing,
		"bob": bob,
		"walk": walk_phase,
		"moving": moving,
		"lean": lean,
		"squash": squash,
		"tint": flash,
		"alpha": alpha,
		"scarf_sway": sin(anim_t * 5.0) * 2.0,
		"shoulder_carry": weapon_carry == Carry.SHOULDER,
		# Sprite renderer keys (ignored by the procedural AetherArt)
		"sprite": AetherSprite.active(),
		"anim": sprite_anim,
		"anim_t": sprite_t,
		"dir8": dir8,
		"flip": Direction8.is_flipped(dir8),
		"floating_carry": weapon_carry == Carry.FLOATING,
	}
	if weapon_data.art == "sword":
		match state:
			S.ATTACK, S.CHARGED:
				params["gait_time"] = gait_time
				params["gait_direction"] = gait_direction
				params["sword_progress"] = clampf(st / maxf(weapon.duration(), 0.01), 0.0, 1.0)
			S.CHARGING:
				params["sword_progress"] = minf(st / SWORD_CHARGE_POSE_TIME, 1.0)
			S.DASH:
				params["sword_progress"] = minf(st / DASH_TIME, 1.0)
	return params


func _draw() -> void:
	Art.shadow(self, Vector2.ZERO, 20.0)
	var anemo := Element.color_of(current_element)

	if state == S.CHARGING and weapon.show_charge_ring():
		var k := clampf(st / 0.45, 0.0, 1.0)
		var col := Color(1.0, 0.9, 0.6).lerp(anemo, k)
		draw_arc(Vector2(0, -6), 70.0 - 34.0 * k, 0.0, TAU, 40, Color(col, 0.75), 3.0)
		if k >= 1.0:
			draw_arc(Vector2(0, -6), 42.0 + sin(anim_t * 30.0) * 3.0, 0.0, TAU, 40, Color(1, 1, 1, 0.6), 2.0)

	if AetherSprite.active():
		return  # the CHARACTER / FRONT_FX child layers draw the rest
	_draw_character(self)
	_draw_front_fx(self)


## Weapon (behind or in front), body and hand. Same order as before Milestone 6.
func _draw_character(ci: CanvasItem) -> void:
	var p := _art_params()
	var hand := _visual_hand(p)
	var glow := Color(0, 0, 0, 0)
	if state == S.CHARGING and st >= 0.45:
		glow = Color(Element.color_of(current_element), 0.45)
	var pose := _weapon_visual_pose(p, hand)
	var behind: bool = pose["behind"]
	if behind:
		_draw_equipped_weapon(ci, p, pose, glow)
	var sprite_body: bool = p["sprite"] and _draw_sprite_body(ci, p, hand)
	if not sprite_body:
		if p.has("sword_progress") or _sword_blend < _sword_blend_length:
			p["swing_grip"] = hand
		AetherArt.draw_body(ci, p)
	if not behind:
		_draw_equipped_weapon(ci, p, pose, glow)
	if not sprite_body:
		Art.ellipse_o(ci, hand, 4.0, 4.0, AetherArt.c(AetherArt.SKIN, p), 2.0)


func _draw_equipped_weapon(ci: CanvasItem, p: Dictionary, pose: Dictionary, glow: Color) -> void:
	if weapon_carry == Carry.HELD and _sword_blend >= _sword_blend_length and p["anim"] != "sword_dash":
		weapon.draw_weapon(ci, pose["grip"], p, glow)
	else:
		WeaponArt.draw(ci, weapon_data.art, pose["grip"], pose["angle"], p, glow)


## Weapon presentation in player-local coordinates. Combat still uses its
## own hand and weapon angle.
func _weapon_visual_pose(p: Dictionary, hand: Vector2) -> Dictionary:
	var pose := _target_weapon_pose(p, hand)
	if _sword_blend < _sword_blend_length and not _blend_weapon_pose.is_empty():
		var weight := _sword_blend_weight()
		pose["angle"] = lerp_angle(_blend_weapon_pose["angle"], pose["angle"], weight)
		if _blend_art.get("floating_carry", false) or p.get("floating_carry", false):
			var start: Vector2 = _blend_weapon_pose["grip"]
			pose["grip"] = start.lerp(pose["grip"], weight)
	return pose


func _target_weapon_pose(p: Dictionary, hand: Vector2) -> Dictionary:
	if p["anim"] == "sword_dash":
		var tail := Vector2(-dash_dir.x, 0.32 - dash_dir.y * 0.48)
		if absf(tail.x) < 0.25:
			tail.x = -0.65 * facing
		return {"grip": hand, "angle": tail.angle(), "behind": dash_dir.y >= -0.25}
	var heading := Direction8.vector_of(dir8)
	match weapon_carry:
		Carry.SHOULDER:
			var angle := deg_to_rad(-154.0)
			match Direction8.strip_of(dir8):
				"s": angle = deg_to_rad(-117.0)
				"n": angle = deg_to_rad(-68.0)
			if p["sprite"] and sprite_anim == "run_shoulder":
				if p["flip"]:
					angle = PI - angle
			else:
				angle = deg_to_rad(-151.0 if facing > 0.0 else -29.0)
			return {"grip": hand, "angle": angle, "behind": false}
		Carry.FLOATING:
			var side := -signf(heading.x)
			if absf(heading.x) < 0.2:
				side = 1.0 if heading.y < 0.0 else -1.0
			var height := -69.0 if p["sprite"] else -55.0
			var drift := Vector2(side * sin(anim_t * 5.5) * 1.8, sin(anim_t * 8.0) * 3.2)
			var target := Vector2(side * (24.0 + absf(heading.x) * 11.0), height - heading.y * 7.0) + drift
			var tip_side := -side if absf(heading.x) < 0.2 else side
			var drop := minf(0.58, 46.0 / WeaponArt.length_of(weapon_data.art))
			var angle := atan2(drop, tip_side) + sin(anim_t * 7.0) * 0.055
			return {"grip": hand.lerp(target, _float_weight),
				"angle": lerp_angle(weapon.angle, angle, _float_weight),
				"behind": _float_weight > 0.35 and heading.y >= -0.25}
	return {"grip": hand, "angle": weapon.angle,
		"behind": sin(weapon.angle) < -0.25 or (p["sprite"] and AetherSprite.weapon_behind(p))}


## Swing trails and charging effects (always above the body).
func _draw_front_fx(ci: CanvasItem) -> void:
	var p := _art_params()
	var hand := _visual_hand(p)
	if state == S.ATTACK or state == S.CHARGED:
		weapon.draw_trail(ci, hand)
	elif state == S.CHARGING:
		weapon.draw_charging(ci, hand, st)
	if p["sprite"]:
		var label := AetherSprite.status_label()
		if label != "":
			ci.draw_string(ThemeDB.fallback_font, Vector2(-80, -132), label,
				HORIZONTAL_ALIGNMENT_CENTER, 160, 14, Color(1.0, 0.2, 0.85))


## Called by the child layers while sprite rendering is on.
func draw_layer(ci: CanvasItem, kind: int) -> void:
	if kind == VISUAL_LAYER.Kind.CHARACTER:
		_draw_character(ci)
	else:
		_draw_front_fx(ci)


## Visual grip point: the painted hand anchor when the current sprite frame
## has one, otherwise the existing weapon code's hand position.
## Drawing only - hitboxes and damage never use this.
func _visual_hand(p: Dictionary) -> Vector2:
	var hand := _sample_visual_hand(p)
	if _sword_blend < _sword_blend_length:
		return _blend_grip.lerp(hand, _sword_blend_weight())
	return hand


func _sample_visual_hand(p: Dictionary) -> Vector2:
	if p["sprite"]:
		var h = AetherSprite.hand_local(p)
		if h != null:
			return h
	if p.has("sword_progress"):
		var direction := attack_dir
		if state == S.DASH:
			direction = dash_dir
		elif state == S.CHARGING:
			direction = aim_dir
		return AetherArt.sword_grip(p, direction, weapon.angle, weapon.extend)
	if weapon_carry == Carry.SHOULDER:
		return AetherArt.shoulder_grip(p)
	return _hand_pos()


func _draw_sprite_body(ci: CanvasItem, p: Dictionary, hand: Vector2) -> bool:
	if p.has("sword_progress") and AetherSprite.mode == AetherSprite.Mode.SPRITES:
		if not AetherSprite.resolve(p).get("exact", false):
			return false
	if _sword_blend >= _sword_blend_length or _blend_art.is_empty():
		return AetherSprite.draw_body(ci, p)
	var weight := _sword_blend_weight()
	var from_hand: Vector2 = _blend_art["sample_grip"]
	AetherSprite.draw_body(ci, _blend_art, hand - from_hand, 1.0 - weight)
	return AetherSprite.draw_body(ci, p, hand - _sample_visual_hand(p), weight)


func _sword_blend_weight() -> float:
	return smoothstep(0.0, _sword_blend_length, _sword_blend)


func _update_sword_blend(delta: float, changed: bool) -> void:
	if weapon_data.art != "sword" or _last_art.get("sprite_mode") != AetherSprite.mode:
		_sword_blend = SWORD_BLEND_TIME
		_last_art.clear()
	if weapon_data.art != "sword":
		return
	var art := _art_params()
	var turned: bool = art["dir8"] != _last_art.get("dir8")
	if (changed or turned) and not _last_art.is_empty() and (art.has("sword_progress") or _last_art.has("sword_progress")):
		_blend_art = _last_art.duplicate()
		_blend_weapon_pose = _last_weapon_pose
		_blend_grip = _last_grip
		_sword_blend = 0.0
		_sword_blend_length = SWORD_DASH_BLEND_TIME if state == S.DASH else SWORD_BLEND_TIME
	else:
		_sword_blend = minf(_sword_blend + delta, _sword_blend_length)
	art["sprite_mode"] = AetherSprite.mode
	art["sample_grip"] = _sample_visual_hand(art)
	_last_grip = _visual_hand(art)
	_last_weapon_pose = _weapon_visual_pose(art, _last_grip)
	_last_art = art


# --------------------------------------------------------------------------
# Sprite rendering support (Milestone 6, visual only)
# --------------------------------------------------------------------------
func _build_visual_layers() -> void:
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = HIT_FLASH
	var cl = VISUAL_LAYER.new()
	cl.name = "CharacterLayer"
	cl.player = self
	cl.kind = VISUAL_LAYER.Kind.CHARACTER
	cl.material = _flash_mat
	cl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(cl)
	_char_layer = cl
	var fl = VISUAL_LAYER.new()
	fl.name = "FrontFxLayer"
	fl.player = self
	fl.kind = VISUAL_LAYER.Kind.FRONT_FX
	add_child(fl)
	_fx_layer = fl


## Picks the picture direction and animation. Reads gameplay state, never
## writes it (facing, movement and combat are unchanged).
func _update_visual(delta: float) -> void:
	var look := Vector2.ZERO
	match state:
		S.ATTACK, S.CHARGED, S.SKILL, S.BURST:
			look = attack_dir
		S.CHARGING:
			look = aim_dir
		S.DASH:
			look = dash_dir
		S.NORMAL:
			if velocity.length() > 30.0:
				look = velocity
	dir8 = Direction8.pick(look, dir8)
	_update_weapon_carry(delta)
	var anim := sprite_anim_for_state()
	var changed := anim != sprite_anim
	if changed:
		if not (anim.begins_with("run") and sprite_anim.begins_with("run")):
			sprite_t = 0.0
		sprite_anim = anim
	var rate := 1.0
	if anim.begins_with("run") and stats != null:
		rate = clampf(velocity.length() / maxf(stats.move_speed, 1.0), 8.0 / 12.0, 15.0 / 12.0)
	sprite_t += delta * rate
	if anim.begins_with("run") and weapon_data.art == "sword":
		sprite_t = gait_time
	_update_sword_blend(delta, changed)
	if _flash_mat != null:
		_flash_mat.set_shader_parameter("flash", clampf(flash, 0.0, 1.0) if AetherSprite.active() else 0.0)
	if _char_layer != null:
		_char_layer.queue_redraw()
		_fx_layer.queue_redraw()


func _update_weapon_carry(delta: float) -> void:
	weapon_carry = Carry.HELD
	if state != S.NORMAL or AetherSprite.mode == AetherSprite.Mode.TEST:
		_float_weight = 0.0
		return
	if velocity.length_squared() > 30.0 * 30.0:
		if not _room_has_enemies():
			weapon_carry = Carry.FLOATING
			_float_weight = minf(_float_weight + delta * 8.0, 1.0)
			return
		if weapon_data.art == "sword" and (not AetherSprite.active()
				or AetherSprite.has_anim("run_shoulder", Direction8.strip_of(dir8))):
			weapon_carry = Carry.SHOULDER
		_float_weight = 0.0
	else:
		_float_weight = maxf(_float_weight - delta * 8.0, 0.0)
		if _float_weight > 0.0:
			weapon_carry = Carry.FLOATING


func _room_has_enemies() -> bool:
	if not combat_enabled:
		return false
	var world := get_parent()
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.is_queued_for_deletion() and world.is_ancestor_of(enemy):
			return true  # enemies leave the group as soon as death begins
	return false


func sprite_anim_for_state() -> String:
	match state:
		S.NORMAL:
			if weapon_carry == Carry.SHOULDER and AetherSprite.active():
				return "run_shoulder"
			return "run" if velocity.length() > 30.0 else "idle"
		S.ATTACK:
			if weapon_data.art == "sword":
				return SWORD_COMBO_ART[clampi(weapon.index, 0, SWORD_COMBO_ART.size() - 1)]
			return "attack"
		S.CHARGING:
			return "sword_charge_hold" if weapon_data.art == "sword" else "charge_hold"
		S.CHARGED:
			return "charge_release"
		S.DASH:
			return "sword_dash" if weapon_data.art == "sword" else "dash"
		S.SKILL:
			return "skill_geo" if current_element == Element.Type.GEO else "skill"
		S.BURST:
			return "burst"
		S.HURT:
			return "hurt"
		S.DEAD:
			return "death"
	return "idle"
