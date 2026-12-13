extends PanelContainer
## Weapon + Traveler element selection, opened at the Domain Gate in the
## Mondstadt hub before a descent.
## Shows every weapon; locked ones are visible with their requirement.

signal start_requested
signal closed

const TEAL := Color(0.45, 1.0, 0.8)

var _selected := "sword"
var _cards := {}
var _detail: RichTextLabel
var _begin: Button
var _t := 0.0
var _element_buttons := {}
var _element_note: Label


func _ready() -> void:
	add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PANEL, UiStyle.GOLD, 2, 12))
	position = Vector2(560, 70)
	custom_minimum_size = Vector2(1260, 0)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	v.add_child(head)
	head.add_child(UiStyle.label("Choose Your Weapon", 42, UiStyle.GOLD, 6))
	var el_label := UiStyle.label("Element:", 22, UiStyle.TEXT, 3)
	el_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(el_label)
	for e in MetaDB.ELEMENTS:
		var b := UiStyle.button(str(e).capitalize(), _on_element.bind(str(e)), Vector2(150, 48))
		b.add_theme_font_size_override("font_size", 22)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(b)
		_element_buttons[str(e)] = b
	_element_note = UiStyle.label("", 16, Color(0.75, 0.8, 0.88), 2)
	_element_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_element_note)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	for id in GameState.WEAPON_IDS:
		row.add_child(_make_card(id))

	_detail = RichTextLabel.new()
	_detail.bbcode_enabled = true
	_detail.fit_content = true
	_detail.scroll_active = false
	_detail.custom_minimum_size = Vector2(1200, 380)
	_detail.add_theme_font_size_override("normal_font_size", 20)
	_detail.add_theme_font_size_override("bold_font_size", 21)
	_detail.add_theme_color_override("default_color", UiStyle.TEXT)
	v.add_child(_detail)

	if bool(GameState.settings["unlock_all_weapons"]):
		var note := UiStyle.label("Prototype: all finished weapons are unlocked for testing (turn off in Settings to play with real unlocks).", 16, Color(0.7, 0.75, 0.8), 2)
		v.add_child(note)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	v.add_child(buttons)
	_begin = UiStyle.button("Begin Descent", _on_begin, Vector2(320, 58))
	buttons.add_child(_begin)
	buttons.add_child(UiStyle.button("Back", _on_back, Vector2(200, 58)))

	var start_id := GameState.selected_weapon_id
	if not GameState.is_weapon_available(start_id):
		start_id = "sword"
	_select(start_id)
	_refresh_elements()


func _process(delta: float) -> void:
	_t += delta
	if visible:
		for card in _cards.values():
			card.queue_redraw()


func refresh() -> void:
	_select(_selected)
	_refresh_elements()


func _on_element(e: String) -> void:
	if GameState.select_element(e):
		Audio.play("click", -4.0)
	_refresh_elements()


func _refresh_elements() -> void:
	var current := Element.name_of(GameState.selected_element).to_lower()
	var locked: Array = []
	for e in _element_buttons:
		var b: Button = _element_buttons[e]
		var avail := GameState.is_element_available(str(e))
		b.disabled = not avail
		b.text = str(e).capitalize() + ("  ✓" if str(e) == current else "")
		b.add_theme_color_override("font_color", Element.color_of(Element.from_name(str(e))))
		if not avail:
			locked.append(str(e).capitalize())
	if locked.is_empty():
		_element_note.text = "Anemo: Palm Vortex + Gust Surge  ·  Geo: Starfell Sword + Wake of Earth"
	else:
		_element_note.text = "%s: defeat Maguu Kenki or study it in Lisa's archives" % ", ".join(PackedStringArray(locked))


# --------------------------------------------------------------------------
func _make_card(id: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(232, 176)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", UiStyle.box(Color(0.06, 0.08, 0.12, 0.95), Color(UiStyle.GOLD, 0.35)))
	b.add_theme_stylebox_override("hover", UiStyle.box(Color(0.08, 0.14, 0.18, 0.95), Color(TEAL, 0.7)))
	b.add_theme_stylebox_override("pressed", UiStyle.box(Color(0.05, 0.12, 0.14, 0.95), TEAL))
	b.pressed.connect(_select.bind(id))
	b.pressed.connect(Audio.play.bind("click", -2.0, 0.0))
	b.draw.connect(_draw_card.bind(b, id))
	_cards[id] = b
	return b


func _draw_card(card: Button, id: String) -> void:
	var d := GameState.get_weapon_data(id)
	if d == null:
		return
	var avail := GameState.is_weapon_available(id)
	var sz := card.size
	var c := Vector2(sz.x * 0.5, 72.0)
	var accent: Color = d.accent_color if avail else Color(0.45, 0.45, 0.5)
	card.draw_circle(c, 52.0, Color(accent, 0.13))
	card.draw_arc(c, 52.0, 0.0, TAU, 48, Color(accent, 0.5), 2.0)
	WeaponArt.draw_icon(card, c + Vector2(0, 6), d.art, 0.85, avail)
	var font := ThemeDB.fallback_font
	var name_col: Color = UiStyle.TEXT if avail else Color(0.6, 0.6, 0.65)
	card.draw_string(font, Vector2(0, 150), d.weapon_name, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 22, name_col)
	var tag := ""
	if not d.implemented:
		tag = "COMING SOON"
	elif not GameState.is_weapon_unlocked(id):
		tag = "LOCKED" if not avail else "PROTOTYPE UNLOCK"
	if tag != "":
		card.draw_string(font, Vector2(0, 168), tag, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 13, Color(1.0, 0.55, 0.45) if not avail else Color(0.7, 0.8, 0.85))
	if not avail:
		var lp := Vector2(sz.x - 30.0, 26.0)
		card.draw_arc(lp + Vector2(0, -6), 7.0, PI, TAU, 12, Color(1.0, 0.6, 0.5), 2.5)
		card.draw_rect(Rect2(lp + Vector2(-10, -6), Vector2(20, 15)), Color(1.0, 0.6, 0.5))
	if id == _selected:
		var pulse := 0.6 + 0.4 * sin(_t * 4.0)
		card.draw_rect(Rect2(Vector2(2, 2), sz - Vector2(4, 4)), Color(TEAL, pulse), false, 3.0)


func _select(id: String) -> void:
	_selected = id
	var d := GameState.get_weapon_data(id)
	if d == null:
		return
	var avail := GameState.is_weapon_available(id)
	_begin.disabled = not avail
	_detail.text = _describe(d, avail)
	for card in _cards.values():
		card.queue_redraw()


func _bar(n: int) -> String:
	var s := ""
	for i in 5:
		s += "■" if i < n else "□"
	return s


func _describe(d: WeaponData, avail: bool) -> String:
	var gold := "#f0c46a"
	var teal := "#73ffcc"
	var t := "[font_size=34][color=%s]%s[/color][/font_size]   [color=#9fb0bd]%s[/color]\n" % [gold, d.weapon_name, d.type_label]
	t += d.description + "\n\n"
	t += "[color=%s][b]Normal Attack[/b][/color]  %s\n" % [teal, d.normal_attack_desc]
	t += "[color=%s][b]Charged Attack[/b][/color]  %s\n" % [teal, d.charged_attack_desc]
	t += "[color=%s][b]Special[/b][/color]  %s\n\n" % [teal, d.special_desc]
	t += "[b]Damage[/b] [color=%s]%s[/color]      [b]Speed[/b] [color=%s]%s[/color]      [b]Range[/b] [color=%s]%s[/color]\n" % [gold, _bar(d.rating_damage), gold, _bar(d.rating_speed), gold, _bar(d.rating_range)]
	t += "[color=#9fb0bd]Weapon Mastery: Lv 0 — mastery rewards arrive in Weapon Milestone E.[/color]\n"
	if not d.implemented:
		t += "[color=#ff8c73][b]Not available yet.[/b] Unlock: %s[/color]" % d.unlock_requirement
	elif not GameState.is_weapon_unlocked(d.weapon_id):
		if avail:
			t += "[color=#9fb0bd]Unlocked for testing. Real unlock: %s[/color]" % d.unlock_requirement
		else:
			t += "[color=#ff8c73][b]Locked.[/b] Unlock: %s[/color]" % d.unlock_requirement
		var prog := GameState.unlock_progress_text(d.weapon_id)
		if prog != "":
			t += "  [color=#9fb0bd](%s)[/color]" % prog
	else:
		t += "[color=%s]Unlocked[/color]" % teal
	return t


func _on_begin() -> void:
	if not GameState.is_weapon_available(_selected):
		return
	GameState.select_weapon(_selected)
	start_requested.emit()


func _on_back() -> void:
	visible = false
	closed.emit()
