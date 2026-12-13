class_name Reactions
extends RefCounted
## Executes elemental reactions. Every reaction gives a distinct tactical
## effect, not just a multiplier. trigger() returns the damage multiplier
## for the hit that caused it (amplifying reactions: Vaporize, Melt).
##
##   Swirl          Anemo + P/H/E/C: spreads that element, area damage
##   Vaporize       Pyro <-> Hydro: x2 (Hydro on Pyro) / x1.5 (Pyro on Hydro)
##   Melt           Pyro <-> Cryo:  x2 (Pyro on Cryo) / x1.5 (Cryo on Pyro)
##   Overloaded     Pyro + Electro: explosion with heavy knockback
##   Superconduct   Cryo + Electro: Cryo burst, -40% physical resistance 8 s
##   Electro-Charged Hydro + Electro: shocks 4 times, chains to wet enemies
##   Frozen         Hydro + Cryo: immobilised; heavy hits Shatter it
##   Burning        Dendro + Pyro: Pyro damage over time
##   Bloom          Dendro + Hydro: a Dendro Core that bursts after 5 s
##   Hyperbloom     Electro touches a core: it becomes a homing seed
##   Burgeon        Pyro touches a core: big explosion
##   Crystallize    Geo + P/H/E/C: a crystal shard; pick it up for a shield
##
## Blessings raise reaction damage through the attacker's modifiers:
## "reaction_dmg" (all) and "rx_<reaction>" (one reaction).

const SWIRL_RADIUS := 150.0
const OVERLOAD_RADIUS := 130.0
const SUPERCONDUCT_RADIUS := 130.0
const EC_CHAIN_RADIUS := 170.0
const FREEZE_TIME := 2.6
const SHRED_TIME := 8.0
const MAX_CORES := 6
const CoreScript := preload("res://scripts/combat/dendro_core.gd")
const ShardScript := preload("res://scripts/combat/crystal_shard.gd")


static func key_of(reaction: String) -> String:
	return "rx_" + reaction.to_lower().replace("-", "_")


## Extra damage fraction for a reaction from stats and blessings.
static func bonus(hit: Dictionary, reaction: String) -> float:
	var b: float = float(hit.get("reaction_bonus", 0.0))
	var attacker = hit.get("attacker", null)
	if is_instance_valid(attacker) and attacker.has_method("mod"):
		b += float(attacker.mod("reaction_dmg")) / 100.0
		b += float(attacker.mod(key_of(reaction))) / 100.0
	return b


static func attacker_mod(hit: Dictionary, key: String) -> float:
	var attacker = hit.get("attacker", null)
	if is_instance_valid(attacker) and attacker.has_method("mod"):
		return float(attacker.mod(key))
	return 0.0


static func trigger(info: Dictionary, target, hit: Dictionary) -> float:
	var reaction: String = info.get("reaction", "")
	var elem: int = info.get("element", Element.Type.NONE)
	var trig: int = info.get("trigger", Element.Type.NONE)
	if reaction == "":
		return 1.0
	GameState.record_reaction(reaction)
	match reaction:
		"Swirl":
			_swirl(target, elem, hit)
			return 1.0
		"Vaporize", "Melt":
			return _amplify(target, reaction, trig, hit)
		"Overloaded":
			_overloaded(target, hit)
		"Superconduct":
			_superconduct(target, hit)
		"Electro-Charged":
			_electro_charged(target, hit)
		"Frozen":
			_frozen(target, hit)
		"Burning":
			_burning(target, hit)
		"Bloom":
			_bloom(target, hit)
		"Crystallize":
			_crystallize(target, elem, hit)
	return 1.0


static func _popup(pos: Vector2, text: String, color: Color, size: int = 24) -> void:
	GameState.damage_number(pos, text, color, size)


static func _label_pos(target) -> Vector2:
	return target.global_position + Vector2(0, -95)


static func _base(hit: Dictionary) -> float:
	return float(hit.get("base_attack", 20.0))


## A hit dictionary for reaction damage that never re-applies an aura
## (prevents endless reaction loops) but keeps the element's colour.
static func reaction_hit(dmg: float, elem: int, hit: Dictionary, kb: Vector2 = Vector2.ZERO, stagger: float = 0.0) -> Dictionary:
	return {
		"damage": dmg,
		"element": elem,
		"no_aura": true,
		"crit": false,
		"knockback": kb,
		"stagger": stagger,
		"is_reaction": true,
		"base_attack": _base(hit),
		"reaction_bonus": hit.get("reaction_bonus", 0.0),
		"attacker": hit.get("attacker", null),
		"tag": "reaction",
	}


static func _enemies_near(target: Node, center: Vector2, radius: float) -> Array:
	var out: Array = []
	for n in target.get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(n) or not n.is_targetable():
			continue
		if (n.global_position - center).length() <= radius + float(n.body_radius):
			out.append(n)
	return out


# --------------------------------------------------------------------------
# Swirl — spreads the absorbed element to nearby enemies, area damage.
# Also lets Palm Vortex / Gust Surge absorb it.
# --------------------------------------------------------------------------
static func _swirl(target, elem: int, hit: Dictionary) -> void:
	var color := Element.color_of(elem)
	var base := _base(hit)
	var b := bonus(hit, "Swirl")
	var dmg := base * 0.9 * (1.0 + b)
	var center: Vector2 = target.global_position
	var radius := SWIRL_RADIUS * (1.0 + attacker_mod(hit, "swirl_radius") / 100.0)
	var attacker = hit.get("attacker", null)
	if is_instance_valid(attacker) and attacker.has_method("on_swirl"):
		attacker.on_swirl()
	GameState.fx("swirl", center + Vector2(0, -20), color, radius, 0.5)
	_popup(center + Vector2(0, -95), "Swirl", Element.color_of(Element.Type.ANEMO))
	Audio.play("swirl", -2.0)
	var src = hit.get("source", null)
	if is_instance_valid(src) and src.has_method("absorb_element"):
		src.absorb_element(elem)
	for e in _enemies_near(target, center, radius):
		var off: Vector2 = e.global_position - center
		var push: Vector2 = off.normalized() * 160.0
		e.take_hit({
			"damage": dmg,
			"element": elem,
			"crit": false,
			"knockback": push,
			"stagger": 0.5,
			"gauge": 1.0,
			"is_reaction": true,
			"base_attack": base,
			"reaction_bonus": hit.get("reaction_bonus", 0.0),
			"attacker": attacker,
			"tag": "reaction",
		})


# --------------------------------------------------------------------------
# Amplifying reactions
# --------------------------------------------------------------------------
static func _amplify(target, reaction: String, trig: int, hit: Dictionary) -> float:
	var strong := false
	if reaction == "Vaporize":
		strong = trig == Element.Type.HYDRO
	else:
		strong = trig == Element.Type.PYRO
	var mult := 2.0 if strong else 1.5
	mult *= 1.0 + bonus(hit, reaction)
	var col := Element.color_of(trig)
	var pos: Vector2 = target.global_position + Vector2(0, -40)
	GameState.fx("burst", pos, col, 70.0, 0.35)
	GameState.fx("ring", pos, col.lightened(0.3), 95.0, 0.4)
	_popup(_label_pos(target), reaction.to_upper(), col.lightened(0.2), 30 if strong else 26)
	Audio.play("hit_heavy", -4.0)
	GameState.shake(0.12)
	return mult


# --------------------------------------------------------------------------
# Overloaded — Pyro explosion that hurls enemies away
# --------------------------------------------------------------------------
static func _overloaded(target, hit: Dictionary) -> void:
	var col := Color(1.0, 0.45, 0.55)
	var size_mult := 1.0 + attacker_mod(hit, "rx_overloaded") / 100.0
	var radius := OVERLOAD_RADIUS * size_mult
	var dmg := _base(hit) * 1.6 * (1.0 + bonus(hit, "Overloaded"))
	var center: Vector2 = target.global_position
	_popup(_label_pos(target), "Overloaded", col, 26)
	GameState.fx("burst", center + Vector2(0, -20), Element.color_of(Element.Type.PYRO), radius, 0.4)
	GameState.fx("spark", center + Vector2(0, -20), Element.color_of(Element.Type.ELECTRO), radius * 0.7, 0.35)
	GameState.shake(0.25)
	Audio.play("fire", -2.0)
	for e in _enemies_near(target, center, radius):
		var off: Vector2 = e.global_position - center
		var push: Vector2 = off.normalized() * 420.0 if off.length() > 1.0 else Vector2(0, -300)
		e.take_hit(reaction_hit(dmg, Element.Type.PYRO, hit, push, 1.0))


# --------------------------------------------------------------------------
# Superconduct — Cryo burst, shreds physical resistance
# --------------------------------------------------------------------------
static func _superconduct(target, hit: Dictionary) -> void:
	var col := Color(0.72, 0.68, 1.0)
	var dmg := _base(hit) * 0.6 * (1.0 + bonus(hit, "Superconduct"))
	var center: Vector2 = target.global_position
	_popup(_label_pos(target), "Superconduct", col, 26)
	GameState.fx("burst", center + Vector2(0, -20), col, SUPERCONDUCT_RADIUS, 0.4)
	GameState.fx("shards", center + Vector2(0, -30), Element.color_of(Element.Type.CRYO), SUPERCONDUCT_RADIUS * 0.8, 0.45)
	Audio.play("shield_break", -6.0)
	for e in _enemies_near(target, center, SUPERCONDUCT_RADIUS):
		e.shred_t = SHRED_TIME
		e.take_hit(reaction_hit(dmg, Element.Type.CRYO, hit, Vector2.ZERO, 0.3))


# --------------------------------------------------------------------------
# Electro-Charged — repeated shocks that jump to wet enemies
# --------------------------------------------------------------------------
static func _electro_charged(target, hit: Dictionary) -> void:
	_popup(_label_pos(target), "Electro-Charged", Element.color_of(Element.Type.ELECTRO), 24)
	target.ec_t = 2.0
	target.ec_tick = 0.0
	target.ec_src = _status_source(hit, "Electro-Charged")


static func ec_tick(enemy) -> void:
	var src: Dictionary = enemy.ec_src
	var dmg := float(src.get("base_attack", 20.0)) * 0.5 * (1.0 + float(src.get("bonus", 0.0)))
	var col := Element.color_of(Element.Type.ELECTRO)
	var from: Vector2 = enemy.global_position + Vector2(0, -40)
	GameState.fx("spark", from, col, 34.0, 0.2)
	Audio.play("hit", -12.0)
	enemy.take_hit(reaction_hit(dmg, Element.Type.ELECTRO, src, Vector2.ZERO, 0.25))
	# Chain to nearby enemies that are wet (Hydro aura) or also charged.
	var chains := 2 + int(float(src.get("ec_chain", 0.0)))
	for e in _enemies_near(enemy, enemy.global_position, EC_CHAIN_RADIUS):
		if chains <= 0:
			break
		if e == enemy:
			continue
		if e.aura.element != Element.Type.HYDRO and e.ec_t <= 0.0:
			continue
		chains -= 1
		GameState.fx_bolt(from, e.global_position + Vector2(0, -40), col)
		e.take_hit(reaction_hit(dmg * 0.6, Element.Type.ELECTRO, src, Vector2.ZERO, 0.2))


static func _status_source(hit: Dictionary, reaction: String) -> Dictionary:
	return {
		"base_attack": _base(hit),
		"bonus": bonus(hit, reaction),
		"reaction_bonus": hit.get("reaction_bonus", 0.0),
		"attacker": hit.get("attacker", null),
		"ec_chain": attacker_mod(hit, "ec_chain"),
	}


# --------------------------------------------------------------------------
# Frozen — the enemy can't move or attack; heavy hits Shatter it
# --------------------------------------------------------------------------
static func _frozen(target, hit: Dictionary) -> void:
	var t := FREEZE_TIME * (1.0 + attacker_mod(hit, "rx_frozen") / 100.0)
	_popup(_label_pos(target), "Frozen", Element.color_of(Element.Type.CRYO), 26)
	GameState.fx("ring", target.global_position + Vector2(0, -30), Element.color_of(Element.Type.CRYO), 60.0, 0.35)
	Audio.play("shield_break", -8.0)
	target.freeze(t)
	# A frozen enemy carries Cryo, so Swirl can spread the cold to others.
	if not target.aura.permanent:
		target.aura.element = Element.Type.CRYO
		target.aura.gauge = maxf(target.aura.gauge, t)


## Called by EnemyBase when a heavy hit lands on a frozen enemy.
static func shatter(enemy, hit: Dictionary) -> float:
	var dmg := _base(hit) * 1.5 * (1.0 + bonus(hit, "Shatter") + attacker_mod(hit, "rx_frozen") / 200.0)
	_popup(enemy.global_position + Vector2(0, -115), "Shatter", Color(0.85, 0.97, 1.0), 28)
	GameState.fx("shards", enemy.global_position + Vector2(0, -35), Element.color_of(Element.Type.CRYO), 90.0, 0.5)
	GameState.shake(0.2)
	Audio.play("shield_break", -2.0)
	GameState.record_reaction("Shatter")
	return dmg


# --------------------------------------------------------------------------
# Burning — Pyro damage over time
# --------------------------------------------------------------------------
static func _burning(target, hit: Dictionary) -> void:
	_popup(_label_pos(target), "Burning", Element.color_of(Element.Type.PYRO), 24)
	target.burn_t = 4.0
	target.burn_tick = 0.0
	target.burn_src = _status_source(hit, "Burning")


static func burn_tick(enemy) -> void:
	var src: Dictionary = enemy.burn_src
	var dmg := float(src.get("base_attack", 20.0)) * 0.3 * (1.0 + float(src.get("bonus", 0.0)))
	GameState.fx("flame", enemy.global_position + Vector2(0, -30), Element.color_of(Element.Type.PYRO), 34.0, 0.4)
	enemy.take_hit(reaction_hit(dmg, Element.Type.PYRO, src))


# --------------------------------------------------------------------------
# Bloom — spawns a Dendro Core (Hyperbloom / Burgeon when touched)
# --------------------------------------------------------------------------
static func _bloom(target, hit: Dictionary) -> void:
	_popup(_label_pos(target), "Bloom", Element.color_of(Element.Type.DENDRO), 24)
	var cores: Array = target.get_tree().get_nodes_in_group("dendro_cores")
	if cores.size() >= MAX_CORES:
		cores[0].burst()  # the oldest core bursts to make room
	var core = CoreScript.new()
	core.source = _status_source(hit, "Bloom")
	var parent: Node = target.get_parent()
	parent.add_child(core)
	core.global_position = target.global_position + Vector2(randf_range(-40.0, 40.0), randf_range(10.0, 40.0))
	GameState.fx("petals", core.global_position + Vector2(0, -20), Element.color_of(Element.Type.DENDRO), 50.0, 0.4)


## Electro or Pyro landing near Dendro Cores sets them off.
static func touch_cores(tree: SceneTree, center: Vector2, elem: int) -> void:
	if elem != Element.Type.ELECTRO and elem != Element.Type.PYRO:
		return
	for c in tree.get_nodes_in_group("dendro_cores"):
		if is_instance_valid(c) and c.global_position.distance_to(center) <= CoreScript.TRIGGER_RADIUS:
			c.react(elem)


# --------------------------------------------------------------------------
# Crystallize — drops a shard; walking over it grants a shield
# --------------------------------------------------------------------------
static func _crystallize(target, elem: int, hit: Dictionary) -> void:
	_popup(_label_pos(target), "Crystallize", Element.color_of(Element.Type.GEO), 24)
	var shard = ShardScript.new()
	shard.element = elem
	shard.bonus = attacker_mod(hit, "rx_crystallize") / 100.0
	target.get_parent().add_child(shard)
	shard.global_position = target.global_position + Vector2(randf_range(-50.0, 50.0), randf_range(30.0, 60.0))
