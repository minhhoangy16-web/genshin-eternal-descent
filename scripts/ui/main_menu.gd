extends Control
## Main menu: animated Mondstadt night scene, menu buttons, settings and
## credits panels.

var _t := 0.0
var _bg: Control
var _settings_panel: PanelContainer
var _credits_panel: PanelContainer
var _weapon_panel: PanelContainer
var _title_nodes: Array = []
var _stars: Array = []


func _ready() -> void:
	GameState.reset_time()
	get_tree().paused = false
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 140:
		_stars.append(Vector3(rng.randf() * 1920.0, rng.randf() * 640.0, rng.randf()))

	_bg = Control.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	_bg.draw.connect(_draw_background)

	var small := UiStyle.label("GENSHIN", 36, UiStyle.GOLD, 6)
	small.position = Vector2(144, 140)
	add_child(small)
	var title := UiStyle.label("ETERNAL DESCENT", 100, Color(0.98, 0.96, 0.9), 12)
	title.position = Vector2(132, 180)
	add_child(title)
	var tag := UiStyle.label("A Teyvat action roguelite  ·  fan-made prototype", 22, Color(0.72, 0.96, 0.88), 4)
	tag.position = Vector2(146, 312)
	add_child(tag)
	_title_nodes = [small, title, tag]

	var menu := VBoxContainer.new()
	menu.position = Vector2(140, 420)
	menu.add_theme_constant_override("separation", 14)
	add_child(menu)
	# Progress is saved automatically; the hub is where every descent starts.
	var first := int(GameState.progress.get("runs_started", 0)) == 0
	menu.add_child(UiStyle.button("Start Journey" if first else "Continue", _on_new_run))
	menu.add_child(UiStyle.button("Training Arena", _on_training))
	menu.add_child(UiStyle.button("Settings", _toggle_settings))
	menu.add_child(UiStyle.button("Credits", _toggle_credits))
	menu.add_child(UiStyle.button("Exit", _on_exit))

	var ver := UiStyle.label("Milestone 5 · Mondstadt hub  ·  v0.8", 18, Color(0.7, 0.75, 0.8), 3)
	ver.position = Vector2(144, 1030)
	add_child(ver)
	var pr: Dictionary = GameState.progress
	var record := "Starglitter %d   ·   Descents completed %d   ·   Maguu Kenki defeated %d×" % [
		int(pr.get("starglitter", 0)), int(pr.get("runs_completed", 0)), int(pr.get("bosses_defeated", 0))]
	var rec := UiStyle.label(record, 18, Color(0.75, 0.85, 1.0), 3)
	rec.position = Vector2(144, 1000)
	add_child(rec)

	_build_settings()
	_build_credits()
	_weapon_panel = preload("res://scripts/ui/weapon_select.gd").new()
	_weapon_panel.visible = false
	add_child(_weapon_panel)
	_weapon_panel.start_requested.connect(_start_run)


func _process(delta: float) -> void:
	_t += delta
	_bg.queue_redraw()
	# The weapon panel is wide: hide the big title while it is open.
	var show_title := not _weapon_panel.visible
	for node in _title_nodes:
		node.visible = show_title


# --------------------------------------------------------------------------
# Buttons
# --------------------------------------------------------------------------
func _on_new_run() -> void:
	GameState.run = null
	GameState.goto_scene_fade(GameState.HUB_SCENE)


func _start_run() -> void:
	GameState.start_run()
	GameState.goto_scene_fade(GameState.RUN_ROOM_SCENE)


func _on_training() -> void:
	GameState.run = null
	GameState.goto_scene(GameState.ARENA_SCENE)


func _noop() -> void:
	pass


func _on_exit() -> void:
	get_tree().quit()


func _toggle_settings() -> void:
	_credits_panel.visible = false
	_weapon_panel.visible = false
	_settings_panel.visible = not _settings_panel.visible


func _toggle_credits() -> void:
	_settings_panel.visible = false
	_weapon_panel.visible = false
	_credits_panel.visible = not _credits_panel.visible


# --------------------------------------------------------------------------
# Panels
# --------------------------------------------------------------------------
func _make_panel(title: String) -> Array:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PANEL, UiStyle.GOLD, 2, 10))
	panel.position = Vector2(640, 400)
	panel.custom_minimum_size = Vector2(620, 0)
	panel.visible = false
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	panel.add_child(v)
	v.add_child(UiStyle.label(title, 40, UiStyle.GOLD, 6))
	return [panel, v]


func _build_settings() -> void:
	var made := _make_panel("Settings")
	_settings_panel = made[0]
	var v: VBoxContainer = made[1]

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	v.add_child(row)
	var vol_label := UiStyle.label("Master Volume", 24, UiStyle.TEXT, 3)
	vol_label.custom_minimum_size = Vector2(220, 0)
	row.add_child(vol_label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = float(GameState.settings["master_volume"])
	slider.custom_minimum_size = Vector2(300, 32)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(_on_volume_changed)
	row.add_child(slider)

	v.add_child(UiStyle.check("Fullscreen", bool(GameState.settings["fullscreen"]), _on_fullscreen_toggled))
	v.add_child(UiStyle.check("Screen shake", bool(GameState.settings["screen_shake"]), _on_shake_toggled))
	v.add_child(UiStyle.check("Prototype: unlock all weapons", bool(GameState.settings["unlock_all_weapons"]), _on_unlock_all_toggled))
	v.add_child(UiStyle.button("Back", _toggle_settings, Vector2(200, 52)))


func _build_credits() -> void:
	var made := _make_panel("Credits")
	_credits_panel = made[0]
	var v: VBoxContainer = made[1]
	var text := "A non-commercial fan project.\n\n" \
		+ "Genshin Impact, its world, characters and names belong to HoYoverse.\n" \
		+ "Gameplay structure inspired by Hades (Supergiant Games).\n\n" \
		+ "All placeholder art, effects and sounds are generated procedurally inside Godot.\n" \
		+ "Built with Godot Engine 4."
	var l := UiStyle.label(text, 21, UiStyle.TEXT, 3)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(570, 0)
	v.add_child(l)
	v.add_child(UiStyle.button("Back", _toggle_credits, Vector2(200, 52)))


func _on_volume_changed(value: float) -> void:
	GameState.set_setting("master_volume", value)


func _on_fullscreen_toggled(on: bool) -> void:
	GameState.set_setting("fullscreen", on)


func _on_shake_toggled(on: bool) -> void:
	GameState.set_setting("screen_shake", on)


func _on_unlock_all_toggled(on: bool) -> void:
	GameState.set_setting("unlock_all_weapons", on)


# --------------------------------------------------------------------------
# Animated background
# --------------------------------------------------------------------------
func _draw_background() -> void:
	var c := _bg
	# Sky gradient
	var top := Color(0.04, 0.05, 0.14)
	var mid := Color(0.12, 0.2, 0.33)
	var hor := Color(0.42, 0.6, 0.6)
	for i in 54:
		var k := float(i) / 53.0
		var col: Color = top.lerp(mid, k / 0.6) if k < 0.6 else mid.lerp(hor, (k - 0.6) / 0.4)
		c.draw_rect(Rect2(0, float(i) * 20.0, 1920, 21), col)

	# Stars
	for s in _stars:
		var tw := 0.45 + 0.55 * absf(sin(_t * (0.6 + s.z) + s.z * 10.0))
		c.draw_circle(Vector2(s.x, s.y), 1.0 + s.z * 1.4, Color(1, 1, 1, 0.65 * tw))

	# Moon
	var moon := Vector2(1560, 190)
	c.draw_circle(moon, 150.0, Color(0.7, 0.9, 1.0, 0.05))
	c.draw_circle(moon, 105.0, Color(0.7, 0.9, 1.0, 0.08))
	c.draw_circle(moon, 72.0, Color(0.93, 0.96, 0.98))
	c.draw_circle(moon + Vector2(-20, -12), 12.0, Color(0.85, 0.88, 0.92))
	c.draw_circle(moon + Vector2(22, 18), 8.0, Color(0.85, 0.88, 0.92))

	# Far mountains
	var far := PackedVector2Array([Vector2(0, 1080), Vector2(0, 700), Vector2(180, 620), Vector2(380, 690),
		Vector2(560, 590), Vector2(760, 680), Vector2(980, 600), Vector2(1200, 690), Vector2(1420, 610),
		Vector2(1650, 700), Vector2(1920, 630), Vector2(1920, 1080)])
	c.draw_colored_polygon(far, Color(0.1, 0.17, 0.24))

	# Mondstadt silhouette on a hill
	var city := Color(0.06, 0.1, 0.15)
	c.draw_colored_polygon(PackedVector2Array([Vector2(300, 1080), Vector2(380, 800), Vector2(820, 780), Vector2(960, 1080)]), city)
	c.draw_rect(Rect2(450, 690, 70, 120), city)
	c.draw_colored_polygon(PackedVector2Array([Vector2(440, 692), Vector2(485, 600), Vector2(530, 692)]), city)
	c.draw_rect(Rect2(540, 640, 90, 170), city)
	c.draw_colored_polygon(PackedVector2Array([Vector2(530, 642), Vector2(585, 520), Vector2(640, 642)]), city)
	c.draw_rect(Rect2(650, 720, 60, 90), city)
	c.draw_colored_polygon(PackedVector2Array([Vector2(642, 722), Vector2(680, 660), Vector2(718, 722)]), city)
	for w in [Vector2(470, 730), Vector2(570, 690), Vector2(600, 740), Vector2(670, 750)]:
		c.draw_rect(Rect2(w, Vector2(8, 12)), Color(1.0, 0.82, 0.45, 0.85))

	# Windmill
	var hub := Vector2(790, 700)
	c.draw_colored_polygon(PackedVector2Array([Vector2(770, 800), Vector2(780, 705), Vector2(800, 705), Vector2(812, 800)]), city)
	var spin := _t * 0.8
	for i in 4:
		var xf := Transform2D(spin + float(i) * PI / 2.0, hub)
		c.draw_colored_polygon(xf * PackedVector2Array([Vector2(6, -5), Vector2(80, -12), Vector2(80, 12), Vector2(6, 5)]), Color(0.09, 0.14, 0.2))
	c.draw_circle(hub, 7.0, city)

	# Wind streaks
	for i in 6:
		var fi := float(i)
		var x := fmod(_t * (90.0 + fi * 25.0) + fi * 400.0, 2400.0) - 300.0
		var y := 380.0 + fi * 70.0 + sin(_t + fi) * 20.0
		c.draw_arc(Vector2(x, y), 120.0 + fi * 10.0, PI * 1.15, PI * 1.6, 24, Color(0.55, 1.0, 0.85, 0.22), 3.0)

	# Foreground cliff where the Traveler stands
	c.draw_colored_polygon(PackedVector2Array([Vector2(1050, 1080), Vector2(1220, 900), Vector2(1380, 872),
		Vector2(1720, 868), Vector2(1920, 905), Vector2(1920, 1080)]), Color(0.03, 0.05, 0.08))
	c.draw_colored_polygon(PackedVector2Array([Vector2(1230, 902), Vector2(1380, 874), Vector2(1720, 870), Vector2(1700, 882), Vector2(1380, 886)]), Color(0.18, 0.32, 0.26))

	# Aether looking toward the city
	var p := {"facing": -1.0, "origin": Vector2(1470, 872), "scale": 2.6, "bob": sin(_t * 2.0) * 1.2, "scarf_sway": sin(_t * 2.5) * 5.0}
	AetherArt.draw_sword(c, Vector2(1470, 872) + Vector2(-10, -28) * 2.6, PI * 0.42, p)
	AetherArt.draw_body(c, p)

	# Floating motes
	for i in 24:
		var fi := float(i)
		var mx := fmod(fi * 97.0 + _t * (12.0 + fmod(fi, 5.0) * 4.0), 1920.0)
		var my := 1080.0 - fmod(fi * 53.0 + _t * (20.0 + fmod(fi, 3.0) * 8.0), 700.0)
		c.draw_circle(Vector2(mx, my), 2.0 + fmod(fi, 3.0), Color(0.6, 1.0, 0.85, 0.4))

	# Darken behind the menu for readability
	for i in 40:
		var fade := 1.0 - float(i) / 40.0
		c.draw_rect(Rect2(float(i) * 22.0, 0, 22.0, 1080), Color(0.0, 0.02, 0.05, 0.42 * fade))
