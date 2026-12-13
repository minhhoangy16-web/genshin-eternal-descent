extends Node2D
## Elemental floor hazards. They apply their element to enemies standing in
## them (reaction fuel) and some affect the Traveler too, always with a
## clear look or telegraph.
##
##   puddle  Hydro   enemies become Wet
##   embers  Pyro    enemies catch Pyro; the Traveler takes light burn damage
##   frost   Cryo    enemies get Cryo; the Traveler is slowed
##   static  Electro enemies get Electro
##   grass   Dendro  enemies get Dendro
##   vent    Pyro    erupts every few seconds after a glowing warning
##   pylon   Electro shocks everything nearby after a ring telegraph
##
## Palm Vortex and Gust Surge passing over a Pyro/Hydro/Electro/Cryo hazard
## absorb its element (Anemo interaction).

const PLAYER_BURN := 4.0
const VENT_DAMAGE := 12.0
const PYLON_DAMAGE := 10.0
const IDLE_TIME := 3.2
const WARN_TIME := 1.1
const ACTIVE_TIME := 0.7

var kind := "puddle"
var radius := 90.0
var lifetime := -1.0  # seconds; < 0 = permanent
var _t := 0.0
var _cycle := 0.0
var _phase := "idle"  # vent / pylon: idle, warn, active
var _burn_cd := 0.0
var _seed := 0.0


static func kind_for_element(e: int) -> String:
	match e:
		Element.Type.PYRO:
			return "embers"
		Element.Type.CRYO:
			return "frost"
		Element.Type.ELECTRO:
			return "static"
		Element.Type.DENDRO:
			return "grass"
	return "puddle"


## Adds a hazard under the characters (the arena's hazard layer).
static func place(from: Node, h: Node2D, pos: Vector2) -> void:
	var arena = from.get_tree().get_first_node_in_group("arena")
	var parent: Node = null
	if arena != null and arena.get("hazard_root") != null:
		parent = arena.hazard_root
	elif from.get_parent() != null:
		parent = from.get_parent()
	if parent == null:
		return
	parent.add_child(h)
	h.global_position = pos


func element() -> int:
	match kind:
		"embers", "vent":
			return Element.Type.PYRO
		"frost":
			return Element.Type.CRYO
		"static", "pylon":
			return Element.Type.ELECTRO
		"grass":
			return Element.Type.DENDRO
	return Element.Type.HYDRO


func is_cycling() -> bool:
	return kind == "vent" or kind == "pylon"


func is_active() -> bool:
	return _phase == "active"


func _ready() -> void:
	add_to_group("hazards")
	_seed = randf() * 10.0
	_cycle = randf_range(0.5, IDLE_TIME)


func contains(p: Vector2, extra: float = 0.0) -> bool:
	var d := p - global_position
	d.y /= 0.6  # hazards are ellipses on the floor
	return d.length() <= radius + extra


func _source_hit() -> Dictionary:
	var pl = get_tree().get_first_node_in_group("player")
	var atk := 20.0
	var rb := 0.0
	if is_instance_valid(pl):
		atk = pl.stats.attack
		rb = pl.stats.reaction_bonus
	return {"base_attack": atk, "reaction_bonus": rb, "attacker": pl, "tag": "hazard"}


func _physics_process(delta: float) -> void:
	_t += delta
	if lifetime > 0.0 and _t >= lifetime:
		queue_free()
		return
	if is_cycling():
		_update_cycle(delta)
	else:
		_update_patch(delta)
	queue_redraw()


func _update_patch(delta: float) -> void:
	var elem := element()
	var src := {}
	for n in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(n) and n.is_targetable() and contains(n.global_position, float(n.body_radius)):
			if src.is_empty():
				src = _source_hit()
			n.apply_element(elem, src)
	var pl = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(pl) or pl.is_dead() or not contains(pl.global_position, 8.0):
		return
	if kind == "frost":
		pl.slow_t = 0.15
	elif kind == "embers":
		_burn_cd -= delta
		if _burn_cd <= 0.0:
			_burn_cd = 0.7
			pl.take_damage(PLAYER_BURN, pl.global_position, Element.Type.PYRO, "Embers")


func _update_cycle(delta: float) -> void:
	_cycle -= delta
	if _cycle > 0.0:
		return
	match _phase:
		"idle":
			_phase = "warn"
			_cycle = WARN_TIME
		"warn":
			_phase = "active"
			_cycle = ACTIVE_TIME
			_erupt()
		_:
			_phase = "idle"
			_cycle = IDLE_TIME


## Vent / pylon activation: hits everything inside, including the Traveler.
func _erupt() -> void:
	var elem := element()
	var col := Element.color_of(elem)
	var src := _source_hit()
	if kind == "vent":
		GameState.fx("burst", global_position + Vector2(0, -20), col, radius, 0.5)
		GameState.fx("flame", global_position + Vector2(0, -10), col, radius * 0.6, 0.6)
		Audio.play("fire", -4.0)
	else:
		GameState.fx("ring", global_position + Vector2(0, -30), col, radius * 1.1, 0.4)
		GameState.fx("spark", global_position + Vector2(0, -40), col, radius * 0.7, 0.3)
		Audio.play("hit_heavy", -8.0)
	GameState.shake(0.1)
	for n in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(n) or not n.is_targetable():
			continue
		if not contains(n.global_position, float(n.body_radius)):
			continue
		if kind == "pylon":
			GameState.fx_bolt(global_position + Vector2(0, -60), n.global_position + Vector2(0, -40), col)
		var hit := src.duplicate()
		hit["damage"] = float(src["base_attack"]) * 0.6
		hit["element"] = elem
		hit["gauge"] = 1.0
		hit["stagger"] = 0.4
		hit["is_reaction"] = false
		n.take_hit(hit)
	Reactions.touch_cores(get_tree(), global_position, elem)
	var pl = get_tree().get_first_node_in_group("player")
	if is_instance_valid(pl) and not pl.is_dead() and contains(pl.global_position, 8.0):
		if kind == "pylon":
			GameState.fx_bolt(global_position + Vector2(0, -60), pl.global_position + Vector2(0, -40), col)
		pl.take_damage(VENT_DAMAGE if kind == "vent" else PYLON_DAMAGE, global_position, elem, "Pyro Vent" if kind == "vent" else "Electro Pylon")


func _draw() -> void:
	var col := Element.color_of(element())
	var fade := 1.0
	if lifetime > 0.0:
		fade = clampf((lifetime - _t) / 1.0, 0.0, 1.0) * clampf(_t / 0.3, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	match kind:
		"puddle":
			draw_circle(Vector2.ZERO, radius, Color(col.darkened(0.3), 0.45 * fade))
			draw_circle(Vector2(-radius * 0.2, -radius * 0.15), radius * 0.55, Color(col, 0.25 * fade))
			for i in 2:
				var k := fmod(_t * 0.6 + float(i) * 0.5, 1.0)
				draw_arc(Vector2(radius * 0.15, radius * 0.1), radius * 0.6 * k, 0.0, TAU, 32, Color(1, 1, 1, 0.35 * (1.0 - k) * fade), 2.0)
		"embers":
			draw_circle(Vector2.ZERO, radius, Color(0.35, 0.12, 0.05, 0.5 * fade))
			draw_circle(Vector2.ZERO, radius * 0.8, Color(col, 0.22 * fade))
		"frost":
			draw_circle(Vector2.ZERO, radius, Color(col, 0.3 * fade))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(1, 1, 1, 0.5 * fade), 2.0)
		"static":
			draw_circle(Vector2.ZERO, radius, Color(col.darkened(0.4), 0.35 * fade))
		"grass":
			draw_circle(Vector2.ZERO, radius, Color(col.darkened(0.35), 0.45 * fade))
		"vent":
			draw_circle(Vector2.ZERO, radius, Color(0.12, 0.08, 0.06, 0.55))
			var glow := 0.15
			if _phase == "warn":
				glow = 0.2 + 0.5 * (1.0 - _cycle / WARN_TIME)
			elif _phase == "active":
				glow = 0.8
			draw_circle(Vector2.ZERO, radius * 0.9, Color(col, glow * 0.5))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(col, 0.35 + glow * 0.6), 3.0)
			if _phase == "warn":
				var k2 := 1.0 - _cycle / WARN_TIME
				draw_circle(Vector2.ZERO, radius * k2, Color(1.0, 0.3, 0.2, 0.25))
		"pylon":
			draw_circle(Vector2.ZERO, radius, Color(col, 0.07))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(col, 0.3), 2.0)
			if _phase == "warn":
				var k3 := 1.0 - _cycle / WARN_TIME
				draw_circle(Vector2.ZERO, radius * k3, Color(1.0, 0.3, 0.3, 0.2))
				draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(1.0, 0.35, 0.3, 0.9), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Details drawn upright
	match kind:
		"embers":
			for i in 5:
				var a := _seed + float(i) * 1.3
				var p := Vector2(cos(a) * radius * 0.6, sin(a) * radius * 0.35)
				var fl := 8.0 + 5.0 * sin(_t * 9.0 + float(i))
				Art.poly(self, PackedVector2Array([p + Vector2(-5, 0), p + Vector2(5, 0), p + Vector2(0, -fl * 1.6)]), Color(1.0, 0.65, 0.25, 0.8 * fade))
		"frost":
			for i in 4:
				var a2 := _seed + float(i) * 1.6
				var p2 := Vector2(cos(a2) * radius * 0.55, sin(a2) * radius * 0.3)
				Art.poly(self, PackedVector2Array([p2 + Vector2(-5, 0), p2 + Vector2(5, 0), p2 + Vector2(0, -16)]), Color(0.9, 1.0, 1.0, 0.75 * fade))
		"static":
			for i in 3:
				var a3 := _t * 3.0 + float(i) * TAU / 3.0
				var p3 := Vector2(cos(a3) * radius * 0.5, sin(a3) * radius * 0.3)
				draw_polyline(PackedVector2Array([p3, p3 + Vector2(6, -8), p3 + Vector2(-2, -14), p3 + Vector2(5, -22)]), Color(col, 0.85 * fade), 2.0)
		"grass":
			for i in 9:
				var a4 := _seed + float(i) * 0.7
				var p4 := Vector2(cos(a4) * radius * 0.7 * fmod(float(i) * 0.37, 1.0), sin(a4) * radius * 0.4 * fmod(float(i) * 0.53 + 0.3, 1.0))
				var sway := sin(_t * 2.0 + float(i)) * 3.0
				draw_line(p4, p4 + Vector2(sway - 3, -14), Color(col.lightened(0.1), 0.9 * fade), 2.5)
				draw_line(p4, p4 + Vector2(sway + 4, -11), Color(col, 0.9 * fade), 2.0)
		"vent":
			if _phase == "active":
				for i in 6:
					var a5 := _seed + float(i) * 1.05
					var p5 := Vector2(cos(a5) * radius * 0.5, sin(a5) * radius * 0.3)
					var h := 30.0 + 20.0 * sin(_t * 20.0 + float(i))
					Art.poly(self, PackedVector2Array([p5 + Vector2(-9, 0), p5 + Vector2(9, 0), p5 + Vector2(0, -h)]), Color(1.0, 0.6, 0.2, 0.85))
		"pylon":
			var top := Vector2(0, -64)
			Art.poly_o(self, PackedVector2Array([Vector2(-14, 0), Vector2(14, 0), Vector2(8, -50), Vector2(-8, -50)]), Color(0.3, 0.26, 0.36), 2.0)
			var gk := 0.6
			if _phase == "warn":
				gk = 0.6 + 0.4 * sin(_t * 30.0)
			elif _phase == "active":
				gk = 1.0
			draw_circle(top, 14.0, Color(col, 0.35 * gk))
			Art.poly(self, PackedVector2Array([top + Vector2(0, -12), top + Vector2(8, 0), top + Vector2(0, 12), top + Vector2(-8, 0)]), Color(col.lightened(0.2), gk))
