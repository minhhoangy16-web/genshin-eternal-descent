extends CanvasLayer
## Generic modal overlay used for the pause, victory and defeat screens.
## Usage: add_child(overlay); overlay.setup(title, subtitle, [["Label", callable], ...])


func setup(title: String, subtitle: String, buttons: Array, title_color: Color = Color(0.92, 0.76, 0.42)) -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(box)

	var t := UiStyle.label(title, 76, title_color, 10)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)

	if subtitle != "":
		var s := UiStyle.label(subtitle, 24, UiStyle.TEXT, 5)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(s)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 24)
	box.add_child(spacer)

	for entry in buttons:
		var b := UiStyle.button(entry[0], entry[1])
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(b)
