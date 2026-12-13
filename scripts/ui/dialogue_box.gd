extends CanvasLayer
## Dialogue box: portrait, name, typewriter text over several lines, and
## optional reply choices at the end.
##   E / Space / Enter / click  next line (or finish the current one)
##   1 .. 9 or click            pick a choice
##   Esc                        picks cancel_id, when one is set
## Emits finished(choice_id) — "" when there were no choices. A listener may
## call play() from that signal to continue in the same box (topic menus);
## otherwise the box closes.

signal finished(choice_id: String)

const CHARS_PER_SEC := 70.0

var npc_id := ""
var lines: Array = []
var choices: Array = []  # [{"id": "...", "text": "..."}]
## Choice picked by Esc ("" = Esc does nothing here).
var cancel_id := ""
var line_index := 0
var _shown := 0.0
var _portrait: Control
var _name: Label
var _text: Label
var _hint: Label
var _choice_box: VBoxContainer
var _done := false


func setup(id: String, new_lines: Array, new_choices: Array = []) -> void:
	npc_id = id
	lines = new_lines
	choices = new_choices
	layer = 22
	process_mode = Node.PROCESS_MODE_ALWAYS
	var info := NpcArt.info(id)
	var accent: Color = info["accent"]

	var panel := Panel.new()
	panel.position = Vector2(260, 720)
	panel.size = Vector2(1400, 300)
	panel.add_theme_stylebox_override("panel", UiStyle.box(Color(0.04, 0.06, 0.1, 0.94), Color(accent, 0.9), 2, 10))
	add_child(panel)
	_portrait = Control.new()
	_portrait.position = Vector2(284, 660)
	_portrait.size = Vector2(220, 260)
	_portrait.draw.connect(func(): NpcArt.draw_portrait(_portrait, npc_id, Rect2(Vector2.ZERO, _portrait.size)))
	add_child(_portrait)
	_name = UiStyle.label(str(info["name"]) + "   ·   " + str(info["title"]), 28, accent, 5)
	_name.position = Vector2(530, 736)
	add_child(_name)
	_text = UiStyle.label("", 26, UiStyle.TEXT, 3)
	_text.position = Vector2(530, 786)
	_text.size = Vector2(1100, 150)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_text)
	_hint = UiStyle.label("", 18, Color(0.7, 0.75, 0.82), 3)
	_hint.position = Vector2(1040, 980)
	_hint.size = Vector2(600, 24)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_hint)
	_new_choice_box()
	_show_line(0)


## Continues in the same box with new lines and choices (used by topic menus).
func play(new_lines: Array, new_choices: Array = []) -> void:
	lines = new_lines if not new_lines.is_empty() else ["..."]
	choices = new_choices
	_done = false
	_choice_box.queue_free()
	_new_choice_box()
	_show_line(0)


func _new_choice_box() -> void:
	_choice_box = VBoxContainer.new()
	_choice_box.add_theme_constant_override("separation", 10)
	_choice_box.visible = false
	add_child(_choice_box)
	_hint.text = "[E]  continue" + ("   ·   [Esc]  leave" if cancel_id != "" else "")


func current_text() -> String:
	return str(lines[line_index]) if line_index < lines.size() else ""


func _show_line(i: int) -> void:
	line_index = i
	_shown = 0.0
	_text.text = ""
	_text.visible_characters = 0
	_text.text = current_text()


func _process(delta: float) -> void:
	if _done:
		return
	_shown += delta * CHARS_PER_SEC
	_text.visible_characters = int(_shown)
	_portrait.queue_redraw()


func is_line_complete() -> bool:
	return _shown >= float(current_text().length())


## Next line, or completes the current one.
func advance() -> void:
	if _done or _choice_box.visible:
		return
	if not is_line_complete():
		_shown = float(current_text().length())
		return
	if line_index + 1 < lines.size():
		_show_line(line_index + 1)
		Audio.play("click", -10.0)
		return
	if choices.is_empty():
		_finish("")
	else:
		_show_choices()


func _show_choices() -> void:
	_choice_box.visible = true
	_hint.text = "[1-%d]  choose" % choices.size() + ("   ·   [Esc]  leave" if cancel_id != "" else "")
	# The list grows upwards from just above the panel.
	var n := choices.size()
	_choice_box.position = Vector2(530, 706.0 - float(n * 56 + maxi(n - 1, 0) * 10))
	for i in choices.size():
		var c: Dictionary = choices[i]
		var b := UiStyle.button("%d.  %s" % [i + 1, str(c["text"])], choose.bind(str(c["id"])), Vector2(1080, 56))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 21)
		_choice_box.add_child(b)


func choose(id: String) -> void:
	if _done:
		return
	_finish(id)


func _finish(choice_id: String) -> void:
	_done = true
	Audio.play("click", -6.0)
	finished.emit(choice_id)
	if _done:  # nobody continued the conversation with play()
		queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if cancel_id != "" and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		choose(cancel_id)
		return
	if _choice_box.visible:
		var key := event as InputEventKey
		if key != null and key.pressed and not key.echo:
			var k: int = key.physical_keycode - KEY_1
			if k >= 0 and k < choices.size():
				get_viewport().set_input_as_handled()
				choose(str(choices[k]["id"]))
		return
	var go := event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or event.is_action_pressed("dash")
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		go = true
	if go:
		get_viewport().set_input_as_handled()
		advance()
