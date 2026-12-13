extends CanvasLayer
## In-game HUD, drawn procedurally: HP, energy, dash readiness, Elemental
## Skill cooldown, Burst charge, wave info, banners and control hints.

const ANEMO := Color(0.45, 1.0, 0.8)
const GOLD := Color(0.92, 0.75, 0.4)
const HELP_TIME := 18.0

var player = null
var arena = null
var run = null  # set by run chambers
var prompt_text := ""
var _canvas: Control
var _banner_text := ""
var _banner_sub := ""
var _banner_t := 0.0
var _banner_dur := 1.0
var _hp_lag := 1.0
var _time := 0.0
var _help_forced := false
var _boss_lag := 1.0


func _ready() -> void:
	layer = 10
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_canvas.draw.connect(_on_draw)


func show_banner(text: String, sub: String = "", duration: float = 2.0) -> void:
	_banner_text = text
	_banner_sub = sub
	_banner_dur = maxf(duration, 0.1)
	_banner_t = _banner_dur


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_F1:
		_help_forced = not _help_forced
		_time = HELP_TIME + 1.0


func _process(delta: float) -> void:
	_time += delta
	_banner_t = maxf(_banner_t - delta, 0.0)
	var b = _boss()
	if b != null:
		var br: float = clampf(b.hp / b.max_hp, 0.0, 1.0)
		_boss_lag = br if br > _boss_lag else lerpf(_boss_lag, br, minf(delta * 2.0, 1.0))
	if is_instance_valid(player):
		var ratio: float = clampf(player.hp / player.stats.max_hp, 0.0, 1.0)
		if ratio > _hp_lag:
			_hp_lag = ratio
		else:
			_hp_lag = lerpf(_hp_lag, ratio, minf(delta * 2.5, 1.0))
	_canvas.queue_redraw()


# --------------------------------------------------------------------------
# Drawing
# --------------------------------------------------------------------------
func _on_draw() -> void:
	var ci := _canvas
	if is_instance_valid(player):
		if player.hurt_flash > 0.0:
			_draw_hurt(ci, player.hurt_flash)
		_draw_vitals(ci)
		_draw_abilities(ci)
	_draw_top(ci)
	if run != null:
		_draw_run(ci)
	_draw_banner(ci)
	if prompt_text != "":
		ci.draw_rect(Rect2(660, 838, 600, 46), Color(0, 0, 0, 0.55))
		ci.draw_rect(Rect2(660, 838, 600, 46), Color(UiStyle.TEAL, 0.6), false, 2.0)
		_text(ci, Vector2(960, 870), prompt_text, 22, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, 4)
	if _time < HELP_TIME or _help_forced:
		var hint := "WASD Move  ·  LMB Attack (hold = Charged)  ·  RMB Skill  ·  Q Burst  ·  Space Dash  ·  E Interact  ·  Tab Map  ·  Esc Pause  ·  F1 Help"
		_text(ci, Vector2(960, 1062), hint, 18, Color(0.9, 0.92, 0.95, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 4)


func _text(ci: CanvasItem, pos: Vector2, text: String, size: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, outline: int = 5) -> void:
	var font := ThemeDB.fallback_font
	var w := 1400.0
	var x := pos.x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		x -= w * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		x -= w
	if outline > 0:
		ci.draw_string_outline(font, Vector2(x, pos.y), text, align, w, size, outline, Color(0, 0, 0, col.a * 0.85))
	ci.draw_string(font, Vector2(x, pos.y), text, align, w, size, col)


func _draw_hurt(ci: CanvasItem, k: float) -> void:
	var c := Color(0.9, 0.1, 0.1, 0.35 * k)
	ci.draw_rect(Rect2(0, 0, 1920, 26), c)
	ci.draw_rect(Rect2(0, 1054, 1920, 26), c)
	ci.draw_rect(Rect2(0, 0, 26, 1080), c)
	ci.draw_rect(Rect2(1894, 0, 26, 1080), c)


func _draw_vitals(ci: CanvasItem) -> void:
	var panel := Rect2(28, 912, 560, 132)
	ci.draw_rect(panel, Color(0.03, 0.04, 0.08, 0.6))
	ci.draw_rect(panel, Color(GOLD, 0.6), false, 2.0)

	# Portrait frame with a live mini Aether
	var frame := Rect2(42, 926, 104, 104)
	ci.draw_rect(frame, Color(0.1, 0.14, 0.2))
	ci.draw_circle(frame.get_center(), 44.0, Color(ANEMO, 0.12))
	AetherArt.draw_body(ci, {"facing": 1.0, "origin": Vector2(94, 1024), "scale": 1.12, "bob": sin(_time * 2.0), "scarf_sway": sin(_time * 3.0) * 2.0})
	ci.draw_rect(frame, GOLD, false, 2.0)

	# HP bar
	var bx := 164.0
	var by := 942.0
	var bw := 400.0
	var bh := 28.0
	var ratio: float = clampf(player.hp / player.stats.max_hp, 0.0, 1.0)
	var wname: String = player.weapon_data.weapon_name.to_upper() if player.weapon_data != null else ""
	_text(ci, Vector2(bx, by - 8.0), "AETHER  ·  " + wname, 18, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 3)
	ci.draw_rect(Rect2(bx - 3, by - 3, bw + 6, bh + 6), Color(0, 0, 0, 0.8))
	ci.draw_rect(Rect2(bx, by, bw * _hp_lag, bh), Color(1.0, 0.92, 0.86, 0.85))
	var hp_col: Color = Color(0.86, 0.22, 0.28) if ratio > 0.3 else Color(1.0, 0.35, 0.2)
	ci.draw_rect(Rect2(bx, by, bw * ratio, bh), hp_col)
	ci.draw_rect(Rect2(bx, by, bw * ratio, bh * 0.35), Color(1, 0.55, 0.55, 0.35))
	var sh: float = player.shield
	if sh > 0.0:
		var sw: float = bw * clampf(sh / player.stats.max_hp, 0.0, 1.0)
		ci.draw_rect(Rect2(bx, by - 8.0, sw, 6.0), Color(1.0, 0.82, 0.4))
		_text(ci, Vector2(bx + bw + 8.0, by - 1.0), "+%d" % roundi(sh), 16, Color(1.0, 0.82, 0.4), HORIZONTAL_ALIGNMENT_LEFT, 3)
	ci.draw_rect(Rect2(bx - 3, by - 3, bw + 6, bh + 6), GOLD, false, 2.0)
	_text(ci, Vector2(bx + bw * 0.5, by + 21.0), "%d / %d" % [ceili(player.hp), roundi(player.stats.max_hp)], 20, Color.WHITE)

	# Energy bar
	var ey := by + 46.0
	var er: float = clampf(player.energy / player.stats.burst_cost, 0.0, 1.0)
	ci.draw_rect(Rect2(bx - 2, ey - 2, 304, 14), Color(0, 0, 0, 0.8))
	ci.draw_rect(Rect2(bx, ey, 300.0 * er, 10), ANEMO if er < 1.0 else Color(1, 1, 1))
	_text(ci, Vector2(bx + 312.0, ey + 11.0), "ENERGY", 15, Color(0.75, 0.95, 0.9), HORIZONTAL_ALIGNMENT_LEFT, 3)

	# Dash pip
	var dash_ok: bool = player.dash_ready()
	var dp := Vector2(bx + 10.0, ey + 40.0)
	var pts := PackedVector2Array([dp + Vector2(0, -9), dp + Vector2(9, 0), dp + Vector2(0, 9), dp + Vector2(-9, 0)])
	ci.draw_colored_polygon(pts, Color(0.9, 0.97, 1.0) if dash_ok else Color(0.35, 0.38, 0.42))
	_text(ci, Vector2(bx + 26.0, ey + 46.0), "DASH  [Space]", 15, Color(0.85, 0.88, 0.92), HORIZONTAL_ALIGNMENT_LEFT, 3)


func _draw_abilities(ci: CanvasItem) -> void:
	# Elemental Skill
	var sc := Vector2(1640, 990)
	var r := 46.0
	ci.draw_circle(sc, r + 5.0, Color(0, 0, 0, 0.6))
	ci.draw_circle(sc, r, Color(0.09, 0.15, 0.19))
	_swirl_icon(ci, sc, r * 0.62, ANEMO)
	var cd: float = clampf(player.skill_cd / player.stats.skill_cooldown, 0.0, 1.0)
	if cd > 0.02:
		_sector(ci, sc, r, cd, Color(0, 0, 0, 0.62))
		_text(ci, sc + Vector2(0, 10), "%.1f" % player.skill_cd, 26, Color.WHITE)
	ci.draw_arc(sc, r, 0.0, TAU, 48, GOLD if cd <= 0.02 else Color(0.45, 0.45, 0.5), 3.0)
	_text(ci, sc + Vector2(0, r + 24.0), "SKILL [RMB]", 15, Color(0.85, 0.88, 0.92), HORIZONTAL_ALIGNMENT_CENTER, 3)

	# Elemental Burst
	var bc := Vector2(1790, 966)
	var br := 60.0
	var er: float = clampf(player.energy / player.stats.burst_cost, 0.0, 1.0)
	var burst_ready := er >= 1.0
	ci.draw_circle(bc, br + 6.0, Color(0, 0, 0, 0.6))
	ci.draw_circle(bc, br, Color(0.07, 0.13, 0.17))
	_tornado_icon(ci, bc, br * 0.6, ANEMO if burst_ready else Color(ANEMO, 0.35))
	if er > 0.01:
		ci.draw_arc(bc, br + 1.0, -PI / 2.0, -PI / 2.0 + TAU * er, 64, ANEMO, 6.0)
	if burst_ready:
		var pulse := 0.5 + 0.5 * sin(_time * 6.0)
		ci.draw_arc(bc, br + 10.0 + pulse * 4.0, 0.0, TAU, 64, Color(ANEMO, 0.25 + 0.5 * pulse), 3.0)
		_text(ci, bc + Vector2(0, -br - 16.0), "READY", 18, ANEMO, HORIZONTAL_ALIGNMENT_CENTER, 4)
	_text(ci, bc + Vector2(0, br + 28.0), "BURST [Q]", 15, Color(0.85, 0.88, 0.92), HORIZONTAL_ALIGNMENT_CENTER, 3)


func _draw_top(ci: CanvasItem) -> void:
	if arena != null and is_instance_valid(arena):
		_text(ci, Vector2(960, 46), arena.get_title_text(), 24, Color(0.96, 0.84, 0.52), HORIZONTAL_ALIGNMENT_CENTER, 5)
		_text(ci, Vector2(960, 80), arena.get_status_text(), 20, Color(0.86, 0.91, 0.96), HORIZONTAL_ALIGNMENT_CENTER, 4)
		_draw_boss(ci)
		var t: float = arena.run_time
		var info := "Defeated %d    ·    %d:%02d" % [arena.kills, floori(t / 60.0), int(t) % 60]
		_text(ci, Vector2(1890, 46), info, 20, Color(0.86, 0.91, 0.96), HORIZONTAL_ALIGNMENT_RIGHT, 4)


func _boss():
	if arena == null or not is_instance_valid(arena):
		return null
	var b = arena.get("boss")
	if b == null or not is_instance_valid(b) or b.state == 6:  # 6 = DEAD
		return null
	return b


## Big boss bar: HP with phase marks, poise bar, phase / status text.
func _draw_boss(ci: CanvasItem) -> void:
	var b = _boss()
	if b == null:
		return
	var w := 980.0
	var x := 960.0 - w * 0.5
	var y := 112.0
	_text(ci, Vector2(960, y - 6), "MAGUU KENKI", 30, Color(0.95, 0.92, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 6)
	var phase_txt := "PHASE %d" % int(b.phase)
	if float(b.transitioning) > 0.0:
		phase_txt += "  ·  IMMUNE"
	elif float(b.broken_t) > 0.0:
		phase_txt = "POISE BROKEN  ·  +30% DAMAGE"
	elif bool(b.vulnerable):
		phase_txt = "VULNERABLE  ·  +30% DAMAGE"
	_text(ci, Vector2(x + w, y - 6), phase_txt, 18, Color(1.0, 0.85, 0.45), HORIZONTAL_ALIGNMENT_RIGHT, 4)
	var by := y + 6.0
	ci.draw_rect(Rect2(x - 4, by - 4, w + 8, 30), Color(0, 0, 0, 0.75))
	ci.draw_rect(Rect2(x, by, w * clampf(_boss_lag, 0.0, 1.0), 22), Color(1, 1, 1, 0.55))
	var ratio: float = clampf(b.hp / b.max_hp, 0.0, 1.0)
	var col := Color(0.86, 0.2, 0.26)
	if int(b.phase) == 2:
		col = Color(0.35, 0.65, 0.95)
	elif int(b.phase) == 3:
		col = Color(0.75, 0.35, 0.9)
	ci.draw_rect(Rect2(x, by, w * ratio, 22), col)
	for t in b.PHASE_THRESHOLDS:
		var tx: float = x + w * float(t)
		ci.draw_line(Vector2(tx, by - 4), Vector2(tx, by + 26), Color(1.0, 0.9, 0.6), 3.0)
	ci.draw_rect(Rect2(x - 4, by - 4, w + 8, 30), Color(0.92, 0.75, 0.4, 0.8), false, 2.0)
	# poise
	var pk: float = clampf(float(b.poise_gauge) / float(b.poise_max), 0.0, 1.0)
	if float(b.broken_t) > 0.0:
		pk = 1.0 - float(b.broken_t) / float(b.BREAK_TIME)
	ci.draw_rect(Rect2(x, by + 32, w, 8), Color(0, 0, 0, 0.7))
	ci.draw_rect(Rect2(x, by + 32, w * pk, 8), Color(1.0, 0.8, 0.35) if float(b.broken_t) <= 0.0 else Color(1.0, 0.5, 0.3))
	_text(ci, Vector2(x, by + 62), "Poise — reactions and heavy hits break it", 15, Color(0.85, 0.85, 0.9, 0.85), HORIZONTAL_ALIGNMENT_LEFT, 3)


func _draw_banner(ci: CanvasItem) -> void:
	if _banner_t <= 0.0:
		return
	var k := _banner_t / _banner_dur  # 1 -> 0
	var a := clampf(minf((1.0 - k) * 6.0, k * 4.0), 0.0, 1.0)
	ci.draw_rect(Rect2(0, 250, 1920, 120), Color(0, 0, 0, 0.42 * a))
	ci.draw_rect(Rect2(0, 250, 1920, 2), Color(GOLD, 0.6 * a))
	ci.draw_rect(Rect2(0, 368, 1920, 2), Color(GOLD, 0.6 * a))
	_text(ci, Vector2(960, 322), _banner_text, 58, Color(1.0, 0.89, 0.58, a), HORIZONTAL_ALIGNMENT_CENTER, 8)
	if _banner_sub != "":
		_text(ci, Vector2(960, 356), _banner_sub, 22, Color(0.9, 0.95, 1.0, a), HORIZONTAL_ALIGNMENT_CENTER, 4)


func _draw_run(ci: CanvasItem) -> void:
	# Mora
	var mp := Vector2(60, 878)
	RewardIcons.draw_reward_icon(ci, mp, "mora", "", 14.0)
	_text(ci, mp + Vector2(24, 8), "%d Mora" % int(run.mora), 20, RewardIcons.MORA, HORIZONTAL_ALIGNMENT_LEFT, 3)
	# Blessings, refinements and artifacts collected
	var x := 40.0
	var y := 830.0
	for b in run.boons:
		var entry := BoonDB.find(str(b["id"]))
		var prov := str(entry.get("provider", ""))
		var c := Vector2(x + 18.0, y)
		match prov:
			"weapon":
				RewardIcons.draw_reward_icon(ci, c, "refinement", "", 15.0)
			"artifact":
				RewardIcons.draw_reward_icon(ci, c, "artifact", "", 15.0)
			_:
				RewardIcons.draw_reward_icon(ci, c, "blessing", prov, 15.0)
		ci.draw_arc(c, 17.0, 0.0, TAU, 20, BoonDB.rarity_color(entry, int(b["rarity"])), 2.0)
		x += 40.0
		if x > 560.0:
			x = 40.0
			y -= 40.0


# --------------------------------------------------------------------------
# Icons
# --------------------------------------------------------------------------
func _sector(ci: CanvasItem, c: Vector2, r: float, ratio: float, col: Color) -> void:
	var sweep := TAU * clampf(ratio, 0.0, 0.995)
	var pts := PackedVector2Array([c])
	var seg := 40
	for i in seg + 1:
		var a := -PI / 2.0 + sweep * float(i) / float(seg)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	ci.draw_colored_polygon(pts, col)


func _swirl_icon(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	for i in 3:
		var a0 := _time * 2.0 + float(i) * TAU / 3.0
		ci.draw_arc(c + Vector2.from_angle(a0) * r * 0.3, r * 0.7, a0 + 0.6, a0 + 3.2, 20, col, 4.0)
	ci.draw_circle(c, 5.0, Color(1, 1, 1, 0.9))


func _tornado_icon(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	for i in 5:
		var fi := float(i)
		var y := c.y + r * 0.8 - fi * r * 0.38
		var rx := r * (0.3 + fi * 0.17)
		ci.draw_set_transform(Vector2(c.x + sin(_time * 3.0 + fi) * 3.0, y), 0.0, Vector2(1.0, 0.35))
		ci.draw_arc(Vector2.ZERO, rx, _time * 4.0 + fi, _time * 4.0 + fi + 4.5, 20, col, 6.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
