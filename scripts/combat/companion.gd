extends Node2D
## Blessing companions that fight beside the Traveler for a whole chamber.
##   guoba        Xiangling's Guoba: waddles after you and breathes a cone
##                of Pyro fire at nearby enemies.
##   oz           Fischl's raven: hovers near you and fires Electro bolts
##                at the nearest enemy.
##   rain_screen  Xingqiu's rain swords: three Hydro blades orbit you and
##                cut enemies they touch.
## Damage = the blessing value (% of ATK), through player.deal_damage so
## crits, damage bonuses and reactions all apply.

const KINDS := ["guoba", "oz", "rain_screen"]
const GUOBA_RANGE := 300.0
const GUOBA_CONE := 0.55  # radians half-angle
const OZ_RANGE := 640.0
const ORBIT_RADIUS := 78.0

var kind := "guoba"
var player = null
var _cd := 1.0
var _t := 0.0
var _breath_t := 0.0
var _breath_dir := Vector2.RIGHT
var _bolt_target := Vector2.ZERO
var _sword_icd: Dictionary = {}  # enemy instance id -> time it can be cut again
var _vel := Vector2.ZERO


func _ready() -> void:
	add_to_group("companions")
	z_index = 3


func _value() -> float:
	return float(player.mod(kind)) / 100.0 if is_instance_valid(player) else 0.0


func _interval(base: float, speed_key: String) -> float:
	if not is_instance_valid(player):
		return base
	return base / (1.0 + float(player.mod(speed_key)) / 100.0)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or player.is_dead():
		queue_redraw()
		return
	_t += delta
	_cd -= delta
	_breath_t = maxf(_breath_t - delta, 0.0)
	match kind:
		"guoba":
			_follow(player.global_position + Vector2(-70.0 * player.facing, 30.0), 230.0, delta)
			if _cd <= 0.0:
				var target = _nearest(GUOBA_RANGE)
				if target != null:
					_cd = _interval(2.4, "guoba_speed")
					_breathe(target)
				else:
					_cd = 0.3
		"oz":
			var hover: Vector2 = player.global_position + Vector2(60.0 * player.facing, -50.0 + sin(_t * 3.0) * 8.0)
			_follow(hover, 420.0, delta)
			if _cd <= 0.0:
				var t2 = _nearest(OZ_RANGE)
				if t2 != null:
					_cd = _interval(1.2, "oz_speed")
					_zap(t2)
				else:
					_cd = 0.25
		"rain_screen":
			global_position = player.global_position
			_cut_enemies()
	queue_redraw()


func _follow(target: Vector2, speed: float, delta: float) -> void:
	var to := target - global_position
	if to.length() > 600.0:
		global_position = target
		return
	var desired: Vector2 = to.limit_length(speed) if to.length() > 12.0 else Vector2.ZERO
	_vel = _vel.lerp(desired, minf(delta * 6.0, 1.0))
	global_position += _vel * delta


func _nearest(max_d: float):
	var best = null
	var bd := max_d
	for n in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(n) or not n.is_targetable():
			continue
		var d: float = n.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = n
	return best


func _breathe(target) -> void:
	_breath_dir = (target.global_position - global_position).normalized()
	_breath_t = 0.55
	Audio.play("fire", -8.0)
	for n in get_tree().get_nodes_in_group("enemies"):
		if not n.is_targetable():
			continue
		var off: Vector2 = n.global_position - global_position
		if off.length() > GUOBA_RANGE + float(n.body_radius):
			continue
		if absf(_breath_dir.angle_to(off)) > GUOBA_CONE:
			continue
		player.deal_damage(n, _value(), Element.Type.PYRO, off.normalized() * 120.0, 0.3, 1.0, null, 0.0, "companion")
	GameState.fx("flame", global_position + _breath_dir * 120.0 + Vector2(0, -20), Element.color_of(Element.Type.PYRO), 60.0, 0.5)


func _zap(target) -> void:
	var from := global_position + Vector2(0, -6)
	_bolt_target = target.global_position + Vector2(0, -40)
	GameState.fx_bolt(from, _bolt_target, Element.color_of(Element.Type.ELECTRO), 0.16)
	Audio.play("hit", -10.0)
	player.deal_damage(target, _value(), Element.Type.ELECTRO, Vector2.ZERO, 0.2, 1.0, null, 0.0, "companion")


func sword_positions() -> Array:
	var out: Array = []
	for i in 3:
		var a := _t * 2.6 + float(i) * TAU / 3.0
		out.append(global_position + Vector2(cos(a) * ORBIT_RADIUS, sin(a) * ORBIT_RADIUS * 0.6 - 30.0))
	return out


func _cut_enemies() -> void:
	var swords := sword_positions()
	for n in get_tree().get_nodes_in_group("enemies"):
		if not n.is_targetable():
			continue
		var id: int = n.get_instance_id()
		if float(_sword_icd.get(id, -1.0)) > _t:
			continue
		var epos: Vector2 = n.global_position + Vector2(0, -30)
		for sp in swords:
			if epos.distance_to(sp) <= 26.0 + float(n.body_radius):
				_sword_icd[id] = _t + 0.7
				GameState.fx("spark", sp, Element.color_of(Element.Type.HYDRO), 26.0, 0.2)
				player.deal_damage(n, _value(), Element.Type.HYDRO, Vector2.ZERO, 0.15, 0.6, null, 0.0, "companion")
				break


func _draw() -> void:
	match kind:
		"guoba":
			_draw_guoba()
		"oz":
			_draw_oz()
		"rain_screen":
			_draw_swords()


func _draw_guoba() -> void:
	var bob: float = absf(sin(_t * 8.0)) * 3.0 if _vel.length() > 20.0 else sin(_t * 2.0)
	var f: float = -1.0 if _breath_dir.x < 0.0 and _breath_t > 0.0 else (1.0 if _vel.x >= 0.0 else -1.0)
	Art.shadow(self, Vector2.ZERO, 18.0, 0.3)
	draw_set_transform(Vector2(0, -bob), 0.0, Vector2(f, 1.0))
	var fur := Color(0.62, 0.22, 0.18)
	Art.ellipse_o(self, Vector2(0, -20), 17.0, 16.0, fur)
	Art.ellipse(self, Vector2(3, -16), 10.0, 9.0, Color(0.95, 0.85, 0.7))
	Art.ellipse_o(self, Vector2(-9, -37), 6.0, 7.0, fur, 2.0)
	Art.ellipse_o(self, Vector2(9, -37), 6.0, 7.0, fur, 2.0)
	draw_circle(Vector2(-1, -24), 2.4, Color(0.1, 0.05, 0.05))
	draw_circle(Vector2(8, -24), 2.4, Color(0.1, 0.05, 0.05))
	draw_circle(Vector2(4, -10), 3.0, Color(0.3, 0.1, 0.1))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _breath_t > 0.0:
		var k := _breath_t / 0.55
		var base := Vector2(0, -16)
		var d := _breath_dir
		var o := d.orthogonal()
		var reach := GUOBA_RANGE * (1.0 - k * 0.3)
		var pts := PackedVector2Array([base, base + d * reach + o * reach * 0.45, base + d * reach * 1.05, base + d * reach - o * reach * 0.45])
		Art.poly(self, pts, Color(1.0, 0.45, 0.15, 0.35 * k + 0.1))
		Art.poly(self, PackedVector2Array([base, base + d * reach * 0.7 + o * reach * 0.2, base + d * reach * 0.75, base + d * reach * 0.7 - o * reach * 0.2]), Color(1.0, 0.85, 0.4, 0.5 * k))


func _draw_oz() -> void:
	var col := Element.color_of(Element.Type.ELECTRO)
	var flap := sin(_t * 12.0) * 10.0
	draw_set_transform(Vector2(0, 40), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 12.0, Color(0, 0, 0, 0.2))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(Vector2.ZERO, 22.0, Color(col, 0.18))
	Art.poly(self, PackedVector2Array([Vector2(-4, -2), Vector2(-26, -8 - flap), Vector2(-16, 4)]), Color(0.22, 0.12, 0.3))
	Art.poly(self, PackedVector2Array([Vector2(4, -2), Vector2(26, -8 - flap), Vector2(16, 4)]), Color(0.22, 0.12, 0.3))
	Art.ellipse_o(self, Vector2(0, 0), 9.0, 11.0, Color(0.25, 0.14, 0.34), 2.0)
	Art.ellipse(self, Vector2(0, -9), 7.0, 6.0, Color(0.25, 0.14, 0.34))
	draw_circle(Vector2(-2.5, -10), 1.8, col.lightened(0.5))
	draw_circle(Vector2(2.5, -10), 1.8, col.lightened(0.5))
	Art.poly(self, PackedVector2Array([Vector2(-2, -7), Vector2(2, -7), Vector2(0, -3)]), Color(1.0, 0.8, 0.3))


func _draw_swords() -> void:
	var col := Element.color_of(Element.Type.HYDRO)
	for sp in sword_positions():
		var p: Vector2 = sp - global_position
		var d := (p - Vector2(0, -30)).normalized().orthogonal()
		draw_circle(p, 13.0, Color(col, 0.2))
		Art.poly(self, PackedVector2Array([p + d * 18.0, p + d.orthogonal() * 4.0, p - d * 10.0, p - d.orthogonal() * 4.0]), col.lightened(0.35))
		draw_line(p - d * 10.0, p - d * 15.0, Color(0.9, 0.95, 1.0), 3.0)
