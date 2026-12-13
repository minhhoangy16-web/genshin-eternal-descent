extends CanvasLayer
## Marjorie's traveling stall. Each item: icon, name, description, price,
## and a Buy button that asks for confirmation on the first click.

signal closed

var room = null
var _rows: Array = []
var _mora_label: Label
var _confirm := -1
var _was_paused := false


func setup(run_room) -> void:
	room = run_room
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.05, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PANEL, RewardIcons.SHOP, 3, 12))
	panel.position = Vector2(400, 110)
	panel.custom_minimum_size = Vector2(1120, 0)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	v.add_child(UiStyle.label("Marjorie's Traveling Stall", 44, RewardIcons.SHOP, 6))
	v.add_child(UiStyle.label("“Shiny things for a shiny Traveler! Mora only, dear.”", 22, UiStyle.TEXT, 3))
	_mora_label = UiStyle.label("", 26, RewardIcons.MORA, 4)
	v.add_child(_mora_label)

	var stock: Array = room.node.get("shop_stock", [])
	for i in stock.size():
		v.add_child(_make_row(i, stock[i]))
	v.add_child(UiStyle.button("Leave the stall", _close, Vector2(300, 56)))
	_refresh()


func _make_row(i: int, item: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(70, 70)
	icon.draw.connect(_draw_icon.bind(icon, item))
	row.add_child(icon)
	var texts := VBoxContainer.new()
	texts.custom_minimum_size = Vector2(640, 0)
	texts.add_child(UiStyle.label(str(item["name"]), 26, UiStyle.TEXT, 3))
	var d := UiStyle.label(str(item["desc"]), 19, Color(0.78, 0.82, 0.86), 2)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(640, 0)
	texts.add_child(d)
	row.add_child(texts)
	var price := UiStyle.label("%d Mora" % int(item["price"]), 24, RewardIcons.MORA, 3)
	price.custom_minimum_size = Vector2(130, 0)
	price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(price)
	var b := UiStyle.button("Buy", _on_buy.bind(i), Vector2(200, 52))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(b)
	_rows.append({"button": b, "item": item})
	return row


func _draw_icon(ci: Control, item: Dictionary) -> void:
	var c := ci.size * 0.5
	match str(item["kind"]):
		"heal":
			RewardIcons.draw_node_icon(ci, c, {"type": "healing"}, 30.0)
		"max_hp":
			RewardIcons.draw_reward_icon(ci, c, "max_hp", "", 30.0)
		"blessing":
			RewardIcons.draw_reward_icon(ci, c, "blessing", str(item.get("provider", "")), 30.0)
		_:
			RewardIcons.draw_reward_icon(ci, c, str(item["kind"]), "", 30.0)


func _refresh() -> void:
	_mora_label.text = "Your Mora: %d" % int(room.run.mora)
	for i in _rows.size():
		var r: Dictionary = _rows[i]
		var b: Button = r["button"]
		var item: Dictionary = r["item"]
		if bool(item.get("sold", false)):
			b.text = "Sold"
			b.disabled = true
		elif int(room.run.mora) < int(item["price"]):
			b.text = "Not enough Mora"
			b.disabled = true
		elif _confirm == i:
			b.text = "Confirm?"
			b.disabled = false
		else:
			b.text = "Buy"
			b.disabled = false


## First click asks for confirmation; the second click buys.
func _on_buy(i: int) -> void:
	try_buy(i)


func try_buy(i: int) -> bool:
	if i < 0 or i >= _rows.size():
		return false
	var item: Dictionary = _rows[i]["item"]
	if bool(item.get("sold", false)) or int(room.run.mora) < int(item["price"]):
		Audio.play("hurt", -10.0)
		return false
	if _confirm != i:
		_confirm = i
		_refresh()
		return false
	_confirm = -1
	room.run.mora -= int(item["price"])
	item["sold"] = true
	Audio.play("victory", -6.0)
	room.apply_shop_item(item)
	_refresh()
	return true


func _close() -> void:
	get_tree().paused = _was_paused
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_close()
