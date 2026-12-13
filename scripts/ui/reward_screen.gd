extends CanvasLayer
## Hades-style reward selection: three cards from a blessing provider,
## weapon refinements or artifacts. Click a card (or press 1/2/3).
## Pauses the game while open and restores the previous pause state.

signal chosen(id: String, rarity: int)

var _offers: Array = []
var _was_paused := false
var _done := false


func setup(kind: String, provider_id: String, offers: Array) -> void:
	_offers = offers
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.05, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var root := VBoxContainer.new()
	root.position = Vector2(150, 110)
	root.custom_minimum_size = Vector2(1620, 0)
	root.add_theme_constant_override("separation", 22)
	add_child(root)

	var pid: String = provider_id if kind == "blessing" else ("weapon" if kind == "refinement" else "artifact")
	var p := BoonDB.provider(pid)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 26)
	root.add_child(head)
	var emblem := Control.new()
	emblem.custom_minimum_size = Vector2(110, 110)
	emblem.draw.connect(_draw_emblem.bind(emblem, kind, provider_id))
	head.add_child(emblem)
	var titles := VBoxContainer.new()
	head.add_child(titles)
	titles.add_child(UiStyle.label(str(p.get("name", "Reward")), 52, BoonDB.provider_color(pid), 8))
	titles.add_child(UiStyle.label(str(p.get("title", "")), 22, Color(0.75, 0.8, 0.85), 3))
	titles.add_child(UiStyle.label("“" + str(p.get("quote", "")) + "”", 24, UiStyle.TEXT, 3))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	root.add_child(row)
	for i in _offers.size():
		row.add_child(_make_card(i, _offers[i]))

	root.add_child(UiStyle.label("Choose one  ·  click a card or press 1 / 2 / 3", 20, Color(0.7, 0.75, 0.8), 3))
	Audio.play("wave", -6.0)


func _make_card(i: int, offer: Dictionary) -> Button:
	var entry := BoonDB.find(str(offer["id"]))
	var rarity := int(offer.get("rarity", 0))
	var rcol := BoonDB.rarity_color(entry, rarity)
	var b := Button.new()
	b.custom_minimum_size = Vector2(500, 470)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", UiStyle.box(Color(0.06, 0.08, 0.12, 0.97), Color(rcol, 0.7), 3, 12))
	b.add_theme_stylebox_override("hover", UiStyle.box(Color(0.09, 0.13, 0.18, 0.98), rcol, 4, 12))
	b.add_theme_stylebox_override("pressed", UiStyle.box(Color(0.05, 0.1, 0.12, 0.98), UiStyle.TEAL, 4, 12))
	b.pressed.connect(_choose.bind(i))
	b.draw.connect(_draw_card_frame.bind(b, rcol, rarity, entry))
	b.mouse_entered.connect(Audio.play.bind("hover", -12.0, 0.05))

	var v := VBoxContainer.new()
	v.position = Vector2(28, 24)
	v.custom_minimum_size = Vector2(444, 0)
	v.add_theme_constant_override("separation", 10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(444, 96)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(_draw_card_icon.bind(icon, entry))
	v.add_child(icon)
	var name_label := UiStyle.label(str(entry.get("name", "?")), 32, UiStyle.TEXT, 5)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(name_label)
	var tag := BoonDB.rarity_label(entry, rarity).to_upper()
	var tag_label := UiStyle.label(tag, 22, rcol, 3)
	tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tag_label)
	var cat := str(entry.get("category", ""))
	var elem := str(entry.get("element", ""))
	var cat_label := UiStyle.label(cat + ("  ·  " + elem if elem != "" else ""), 18, Color(0.7, 0.78, 0.85), 2)
	cat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cat_label)
	var desc := UiStyle.label(BoonDB.describe(entry, rarity), 23, Color(0.95, 0.93, 0.86), 3)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(444, 0)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(desc)
	var key := UiStyle.label("[%d]" % (i + 1), 18, Color(0.6, 0.65, 0.7), 2)
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(key)
	for c in v.get_children():
		if c is Control:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


## Card decoration: glow band, corner brackets and rarity gems.
func _draw_card_frame(ci: Control, col: Color, rarity: int, entry: Dictionary) -> void:
	var sz := ci.size
	for k in 6:
		var t := float(k) / 6.0
		ci.draw_rect(Rect2(Vector2(6, 6 + t * 120.0), Vector2(sz.x - 12, 21)), Color(col.r, col.g, col.b, 0.1 * (1.0 - t)))
	var arm := 34.0
	var w := 3.0
	for cv in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var corner: Vector2 = cv
		var p := Vector2(10 + corner.x * (sz.x - 20), 10 + corner.y * (sz.y - 20))
		var dx := 1.0 - 2.0 * corner.x
		var dy := 1.0 - 2.0 * corner.y
		ci.draw_line(p, p + Vector2(arm * dx, 0), col, w)
		ci.draw_line(p, p + Vector2(0, arm * dy), col, w)
		ci.draw_circle(p + Vector2(7 * dx, 7 * dy), 3.0, col)
	var gems := 1
	if not str(entry.get("provider", "")) in ["weapon", "artifact", "duo"]:
		gems = clampi(rarity, 0, 3) + 1
	var y := sz.y - 22.0
	for g in gems:
		var x := sz.x * 0.5 + (float(g) - float(gems - 1) * 0.5) * 22.0
		var pts := PackedVector2Array([Vector2(x, y - 8), Vector2(x + 6, y), Vector2(x, y + 8), Vector2(x - 6, y)])
		ci.draw_colored_polygon(pts, col)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x, y - 4), Vector2(x + 3, y), Vector2(x, y + 1), Vector2(x - 3, y)]), col.lightened(0.6))


func _draw_emblem(ci: Control, kind: String, provider_id: String) -> void:
	var c := ci.size * 0.5
	if kind == "blessing":
		RewardIcons.draw_reward_icon(ci, c, "blessing", provider_id, 50.0)
	else:
		RewardIcons.draw_reward_icon(ci, c, kind, "", 50.0)


func _draw_card_icon(ci: Control, entry: Dictionary) -> void:
	var c := Vector2(ci.size.x * 0.5, 48)
	var prov := str(entry.get("provider", ""))
	match prov:
		"weapon":
			RewardIcons.draw_reward_icon(ci, c, "refinement", "", 40.0)
		"artifact":
			RewardIcons.draw_reward_icon(ci, c, "artifact", "", 40.0)
		_:
			RewardIcons.draw_reward_icon(ci, c, "blessing", prov, 40.0)
	var cat := str(entry.get("category", ""))
	if Emblems.CATEGORY_ICONS.has(cat):
		var col := BoonDB.rarity_color(entry, 0) if prov in ["weapon", "artifact", "duo"] else Emblems.element_color(str(entry.get("element", "")))
		Emblems.draw_category_badge(ci, c + Vector2(62, 22), cat, 17.0, col, str(entry.get("element", "")))


func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var idx := -1
	match k.physical_keycode:
		KEY_1:
			idx = 0
		KEY_2:
			idx = 1
		KEY_3:
			idx = 2
	if idx >= 0 and idx < _offers.size():
		get_viewport().set_input_as_handled()
		_choose(idx)


func _choose(i: int) -> void:
	if _done or i < 0 or i >= _offers.size():
		return
	_done = true
	Audio.play("victory", -6.0)
	var offer: Dictionary = _offers[i]
	get_tree().paused = _was_paused
	chosen.emit(str(offer["id"]), int(offer.get("rarity", 0)))
	queue_free()
