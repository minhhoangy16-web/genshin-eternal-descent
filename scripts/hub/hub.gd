extends Node2D
## MONDSTADT — the hub between descents (Milestone 5).
## Walk around (WASD, Space to dash), press E near something to use it:
##   Statue of the Seven  permanent upgrades (Starglitter)
##   Domain Gate          choose weapon + Traveler element, begin a descent
##   Venti                story and hints (every NPC: talks + topic menu)
##   Katheryne            records board (statistics, recent descents)
##   Lisa                 archives: unlock givers, artifacts, Geo
##   Amber                training grounds (Training Arena)
## The plaza changes as you progress (lanterns, flowers, banners, trophy).
## Everything saves automatically.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const CameraScript := preload("res://scripts/systems/game_camera.gd")
const StationScript := preload("res://scripts/hub/hub_station.gd")
const FloorScript := preload("res://scripts/hub/hub_floor.gd")
const DialogueScript := preload("res://scripts/ui/dialogue_box.gd")
const MetaShopScript := preload("res://scripts/ui/meta_shop_screen.gd")
const RecordsScript := preload("res://scripts/ui/records_screen.gd")
const WeaponSelectScript := preload("res://scripts/ui/weapon_select.gd")
const DIALOGUE_PATH := "res://data/dialogue/hub.json"
## Topics shown at once in an NPC's menu (plus the station and goodbye).
const MAX_TOPICS := 4
const BYE_ID := "bye"
## NPC functions reachable from the topic menu (labels can be changed in hub.json).
const STATIONS := {
	"katheryne": {"id": "records", "text": "Show me the records"},
	"lisa": {"id": "archives", "text": "Open the archives"},
	"amber": {"id": "train", "text": "Take me to the training grounds"},
}

var bounds := Rect2(-1000, -640, 2000, 1220)
var transitions_enabled := true  # QA turns this off to stay in the scene
var player
var camera
var world: Node2D
var fx_root: Node2D
var floor_node
var stations: Array = []
var focus = null
var ui = null  # the open dialogue / screen, if any
var last_dialogue_id := ""
var last_topic_id := ""
var _talk_npc := ""
var _talk_then := "menu"
var _ui_layer: CanvasLayer
var _hud: Control
var _prompt := ""
var _weapon_layer: CanvasLayer
var _weapon_panel
var _menu_panel: PanelContainer
var _dialogue_data: Dictionary = {}
var _t := 0.0


func _ready() -> void:
	add_to_group("hub")
	GameState.reset_time()
	get_tree().paused = false
	GameState.run = null
	_load_dialogue()

	floor_node = FloorScript.new()
	floor_node.bounds = bounds
	_apply_evolution()
	add_child(floor_node)
	_build_walls()

	world = Node2D.new()
	world.name = "World"
	world.y_sort_enabled = true
	add_child(world)

	_add_station("statue", "", Vector2(0, -380), 170.0)
	_add_station("gate", "", Vector2(720, -300), 170.0)
	_add_station("npc", "venti", Vector2(-170, 170), 110.0)
	_add_station("npc", "katheryne", Vector2(-680, -150), 110.0)
	_add_station("npc", "lisa", Vector2(-560, 260), 110.0)
	_add_station("npc", "amber", Vector2(580, 300), 110.0)
	for pair in [[Vector2(0, -400), 95.0], [Vector2(0, 140), 105.0], [Vector2(720, -310), 90.0]]:
		_add_solid(pair[0], pair[1])

	player = PLAYER_SCENE.instantiate()
	player.combat_enabled = false
	player.position = Vector2(0, 420)
	world.add_child(player)

	fx_root = Node2D.new()
	fx_root.z_index = 60
	fx_root.add_to_group("fx_root")
	add_child(fx_root)

	camera = CameraScript.new()
	add_child(camera)
	camera.target = player
	camera.limit_left = int(bounds.position.x) - 120
	camera.limit_right = int(bounds.end.x) + 120
	camera.limit_top = int(bounds.position.y) - 120
	camera.limit_bottom = int(bounds.end.y) + 120
	camera.global_position = player.global_position
	camera.reset_smoothing()

	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 10
	add_child(_ui_layer)
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_hud)
	_ui_layer.add_child(_hud)
	_build_menu()

	Audio.play("wave", -10.0)


# --------------------------------------------------------------------------
# Building
# --------------------------------------------------------------------------
func _add_station(kind: String, npc: String, pos: Vector2, r: float):
	var s = StationScript.new()
	s.kind = kind
	s.npc_id = npc
	s.radius = r
	s.position = pos
	if npc != "":
		s.facing = 1.0 if pos.x < 0.0 else -1.0
	if kind == "statue":
		s.glow = clampf(float(total_upgrade_ranks()) / 12.0, 0.0, 1.0)
	if kind == "gate":
		s.golden = int(GameState.progress.get("bosses_defeated", 0)) > 0
	world.add_child(s)
	stations.append(s)
	return s


func _add_solid(pos: Vector2, r: float) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = r
	cs.shape = c
	body.add_child(cs)
	body.position = pos
	add_child(body)


func _build_walls() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var t := 300.0
	var b := bounds
	b.position.y += 150.0  # houses along the top edge
	b.size.y -= 150.0
	for rect in [Rect2(b.position.x - t, b.position.y - t, b.size.x + 2.0 * t, t), Rect2(b.position.x - t, b.end.y, b.size.x + 2.0 * t, t),
			Rect2(b.position.x - t, b.position.y, t, b.size.y), Rect2(b.end.x, b.position.y, t, b.size.y)]:
		var r: Rect2 = rect
		var cs := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = r.size
		cs.shape = shape
		cs.position = r.get_center()
		body.add_child(cs)


func total_upgrade_ranks() -> int:
	var n := 0
	var ups = GameState.progress.get("upgrades", {})
	if typeof(ups) == TYPE_DICTIONARY:
		for k in ups:
			n += int(ups[k])
	return n


## The plaza reflects your progress.
func _apply_evolution() -> void:
	var p: Dictionary = GameState.progress
	floor_node.lanterns_lit = mini(int(p.get("runs_started", 0)), 6)
	floor_node.flowers = total_upgrade_ranks() * 3
	floor_node.banners = int(p.get("bosses_defeated", 0)) > 0
	floor_node.trophy = int(p.get("bosses_defeated", 0)) > 0
	var unl = p.get("unlocks", [])
	floor_node.library_lit = typeof(unl) == TYPE_ARRAY and not unl.is_empty()


func evolution() -> Dictionary:
	return {"lanterns": floor_node.lanterns_lit, "flowers": floor_node.flowers, "banners": floor_node.banners, "trophy": floor_node.trophy, "library": floor_node.library_lit}


# --------------------------------------------------------------------------
# Loop / input
# --------------------------------------------------------------------------
func _process(delta: float) -> void:
	_t += delta
	player.input_locked = is_instance_valid(ui) or _menu_panel.visible or (_weapon_layer != null and _weapon_layer.visible)
	focus = null
	if not player.input_locked:
		var best := INF
		for s in stations:
			if s.in_range(player.global_position):
				var d: float = s.global_position.distance_to(player.global_position)
				if d < best:
					best = d
					focus = s
	_prompt = focus.prompt() if focus != null else ""
	_hud.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if _weapon_layer != null and _weapon_layer.visible:
			_close_gate()
		elif not is_instance_valid(ui):
			_menu_panel.visible = not _menu_panel.visible
		get_viewport().set_input_as_handled()
		return
	if player.input_locked:
		return
	if event.is_action_pressed("interact") and focus != null:
		get_viewport().set_input_as_handled()
		use(focus)


func use(s) -> void:
	match str(s.kind):
		"statue":
			open_upgrades()
		"gate":
			open_gate()
		"npc":
			talk(str(s.npc_id))


# --------------------------------------------------------------------------
# NPCs and dialogue
# --------------------------------------------------------------------------
## Data: data/dialogue/hub.json. For each NPC:
##   talks   scripted conversations, played once each, in order, when their
##           `when` conditions are met. "then" says what follows the lines:
##           "menu" (default, the topic menu), "close", "station" (opens the
##           NPC's screen directly) or "offer" (station choice + "Maybe later").
##   topics  menu entries {id, text, when, lines}; asking one plays its lines
##           and returns to the menu. Asked topics are saved like talks.
##   idle    greetings used when no talk is pending.
##   station {text} label of the choice that opens the NPC's screen.
##   bye     label of the choice that ends the conversation.
func _load_dialogue() -> void:
	var f := FileAccess.open(DIALOGUE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		_dialogue_data = parsed


func _npc_data(npc: String) -> Dictionary:
	var d = _dialogue_data.get(npc, {})
	return d if typeof(d) == TYPE_DICTIONARY else {}


func _cond_ok(when: Dictionary) -> bool:
	var p: Dictionary = GameState.progress
	if when.has("runs_started_max") and int(p.get("runs_started", 0)) > int(when["runs_started_max"]):
		return false
	if when.has("runs_started_min") and int(p.get("runs_started", 0)) < int(when["runs_started_min"]):
		return false
	if when.has("deaths_min") and int(p.get("deaths", 0)) < int(when["deaths_min"]):
		return false
	if when.has("deaths_max") and int(p.get("deaths", 0)) > int(when["deaths_max"]):
		return false
	if when.has("bosses_min") and int(p.get("bosses_defeated", 0)) < int(when["bosses_min"]):
		return false
	if when.has("bosses_max") and int(p.get("bosses_defeated", 0)) > int(when["bosses_max"]):
		return false
	if when.has("runs_completed_min") and int(p.get("runs_completed", 0)) < int(when["runs_completed_min"]):
		return false
	if when.has("chambers_min") and int(p.get("chambers_cleared", 0)) < int(when["chambers_min"]):
		return false
	if when.has("upgrades_min") and total_upgrade_ranks() < int(when["upgrades_min"]):
		return false
	if when.has("unlock") and not GameState.has_unlock(str(when["unlock"])):
		return false
	if when.has("not_unlock") and GameState.has_unlock(str(when["not_unlock"])):
		return false
	if when.has("unlocks_min") and _count_array(p.get("unlocks", [])) < int(when["unlocks_min"]):
		return false
	if when.has("unlock_kind") and not _has_unlock_kind(str(when["unlock_kind"])):
		return false
	if when.has("weapon") and not GameState.is_weapon_unlocked(str(when["weapon"])):
		return false
	if when.has("weapons_min") and _count_array(p.get("unlocked_weapons", [])) < int(when["weapons_min"]):
		return false
	if when.has("seen") and not _count_seen(str(when["seen"])):
		return false
	return true


func _count_array(v) -> int:
	return (v as Array).size() if typeof(v) == TYPE_ARRAY else 0


func _count_seen(id: String) -> bool:
	var seen = GameState.progress.get("dialogue_seen", [])
	return typeof(seen) == TYPE_ARRAY and (seen as Array).has(id)


func _has_unlock_kind(kind: String) -> bool:
	var unl = GameState.progress.get("unlocks", [])
	if typeof(unl) != TYPE_ARRAY:
		return false
	for id in unl:
		if str(MetaDB.unlock(str(id)).get("kind", "")) == kind:
			return true
	return false


func _when_of(entry: Dictionary) -> Dictionary:
	var w = entry.get("when", {})
	return w if typeof(w) == TYPE_DICTIONARY else {}


## The next conversation for this NPC: the first unseen one whose
## conditions are met, otherwise a random idle line.
func pick_conversation(npc: String) -> Dictionary:
	var d := _npc_data(npc)
	for talk_data in d.get("talks", []):
		if typeof(talk_data) != TYPE_DICTIONARY or _count_seen(str(talk_data.get("id", ""))):
			continue
		if _cond_ok(_when_of(talk_data)):
			return talk_data
	var idle: Array = d.get("idle", [["..."]])
	if idle.is_empty():
		idle = [["..."]]
	return {"id": "", "lines": idle[randi() % idle.size()]}


## Topics the menu offers right now, in data order. When more than
## MAX_TOPICS are available, topics already asked make room for new ones.
func available_topics(npc: String) -> Array:
	var out: Array = []
	for t in _npc_data(npc).get("topics", []):
		if typeof(t) == TYPE_DICTIONARY and _cond_ok(_when_of(t)):
			out.append(t)
	var i := out.size() - 1
	while out.size() > MAX_TOPICS and i >= 0:
		if _count_seen(str(out[i].get("id", ""))):
			out.remove_at(i)
		i -= 1
	while out.size() > MAX_TOPICS:
		out.pop_back()
	return out


func _find_topic(npc: String, id: String) -> Dictionary:
	if id == "":
		return {}
	for t in _npc_data(npc).get("topics", []):
		if typeof(t) == TYPE_DICTIONARY and str(t.get("id", "")) == id:
			return t
	return {}


## The choice that opens this NPC's screen ({} if the NPC has none).
func station_choice(npc: String) -> Dictionary:
	if not STATIONS.has(npc):
		return {}
	var c: Dictionary = (STATIONS[npc] as Dictionary).duplicate()
	var custom = _npc_data(npc).get("station", {})
	if typeof(custom) == TYPE_DICTIONARY and custom.has("text"):
		c["text"] = str(custom["text"])
	return c


## Topic menu: available topics, the station function, then goodbye.
func menu_choices(npc: String) -> Array:
	var out: Array = []
	for t in available_topics(npc):
		var id := str(t.get("id", ""))
		var text := str(t.get("text", id))
		if not _count_seen(id):
			text += "   (new)"
		out.append({"id": id, "text": text})
	var st := station_choice(npc)
	if not st.is_empty():
		out.append(st)
	out.append({"id": BYE_ID, "text": str(_npc_data(npc).get("bye", "Goodbye"))})
	return out


func talk(npc: String) -> void:
	if is_instance_valid(ui):
		return
	var conv := pick_conversation(npc)
	last_dialogue_id = str(conv.get("id", ""))
	last_topic_id = ""
	_talk_npc = npc
	_talk_then = str(conv.get("then", "menu")) if last_dialogue_id != "" else "menu"
	var choices: Array = []
	match _talk_then:
		"menu":
			choices = menu_choices(npc)
		"offer":
			var st := station_choice(npc)
			if not st.is_empty():
				choices = [st, {"id": "stay", "text": "Maybe later"}]
	var lines: Array = conv.get("lines", ["..."])
	var box = DialogueScript.new()
	box.cancel_id = BYE_ID
	add_child(box)
	box.setup(npc, lines if not lines.is_empty() else ["..."], choices)
	box.finished.connect(_on_talk_done)
	ui = box


## The box reports a choice ("" when it had none). Topics keep the same
## box open and return to the menu; anything else ends the conversation.
func _on_talk_done(choice: String) -> void:
	var npc := _talk_npc
	if last_dialogue_id != "":
		GameState.mark_dialogue_seen(last_dialogue_id)
	var topic := _find_topic(npc, choice)
	if not topic.is_empty() and is_instance_valid(ui) and ui.has_method("play"):
		last_topic_id = choice
		GameState.mark_dialogue_seen(choice)
		_talk_then = "menu"
		var lines: Array = topic.get("lines", ["..."])
		ui.play(lines if not lines.is_empty() else ["..."], menu_choices(npc))
		return
	ui = null
	var st := station_choice(npc)
	if (not st.is_empty() and choice == str(st["id"])) or (choice == "" and _talk_then == "station"):
		_run_station(npc)


func _run_station(npc: String) -> void:
	match npc:
		"katheryne":
			open_records()
		"lisa":
			open_archives()
		"amber":
			go_training()


# --------------------------------------------------------------------------
# Screens
# --------------------------------------------------------------------------
func open_upgrades():
	return _open_shop("upgrades")


func open_archives():
	return _open_shop("archives")


func _open_shop(mode: String):
	if is_instance_valid(ui):
		return ui
	var s = MetaShopScript.new()
	add_child(s)
	s.setup(mode)
	s.closed.connect(_on_screen_closed)
	ui = s
	return s


func open_records():
	if is_instance_valid(ui):
		return ui
	var r = RecordsScript.new()
	add_child(r)
	r.setup()
	r.closed.connect(_on_screen_closed)
	ui = r
	return r


func _on_screen_closed() -> void:
	ui = null
	# Purchases change the plaza.
	_apply_evolution()
	for s in stations:
		if s.kind == "statue":
			s.glow = clampf(float(total_upgrade_ranks()) / 12.0, 0.0, 1.0)


func open_gate() -> void:
	if _weapon_layer == null:
		_weapon_layer = CanvasLayer.new()
		_weapon_layer.layer = 20
		add_child(_weapon_layer)
		_weapon_panel = WeaponSelectScript.new()
		_weapon_layer.add_child(_weapon_panel)
		_weapon_panel.start_requested.connect(begin_descent)
		_weapon_panel.closed.connect(_close_gate)
	_weapon_panel.refresh()
	_weapon_panel.visible = true
	_weapon_layer.visible = true


func _close_gate() -> void:
	if _weapon_layer != null:
		_weapon_layer.visible = false


func begin_descent() -> void:
	GameState.start_run()
	if transitions_enabled:
		GameState.goto_scene_fade(GameState.RUN_ROOM_SCENE)


func go_training() -> void:
	GameState.run = null
	if transitions_enabled:
		GameState.goto_scene_fade(GameState.ARENA_SCENE)


# --------------------------------------------------------------------------
# HUD and menu
# --------------------------------------------------------------------------
func _draw_hud() -> void:
	var font := ThemeDB.fallback_font
	var ci := _hud
	ci.draw_string_outline(font, Vector2(40, 60), "MONDSTADT", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 6, Color(0, 0, 0, 0.8))
	ci.draw_string(font, Vector2(40, 60), "MONDSTADT", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, UiStyle.GOLD)
	var sg := "Starglitter  %d" % GameState.starglitter()
	ci.draw_string_outline(font, Vector2(42, 98), sg, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 4, Color(0, 0, 0, 0.8))
	ci.draw_string(font, Vector2(42, 98), sg, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.75, 0.85, 1.0))
	var el := "Traveler: %s  ·  %s" % [Element.name_of(GameState.selected_element), GameState.get_selected_weapon().weapon_name]
	ci.draw_string_outline(font, Vector2(42, 130), el, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 4, Color(0, 0, 0, 0.8))
	ci.draw_string(font, Vector2(42, 130), el, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Element.color_of(GameState.selected_element))
	var help := "WASD move  ·  Space dash  ·  E interact  ·  Esc menu"
	ci.draw_string_outline(font, Vector2(0, 1056), help, HORIZONTAL_ALIGNMENT_CENTER, 1920, 18, 4, Color(0, 0, 0, 0.8))
	ci.draw_string(font, Vector2(0, 1056), help, HORIZONTAL_ALIGNMENT_CENTER, 1920, 18, Color(0.85, 0.88, 0.92))
	if _prompt != "" and not is_instance_valid(ui):
		var w := font.get_string_size(_prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 60.0
		ci.draw_rect(Rect2(960 - w * 0.5, 900, w, 50), Color(0.04, 0.06, 0.1, 0.85))
		ci.draw_rect(Rect2(960 - w * 0.5, 900, w, 50), Color(UiStyle.GOLD, 0.7), false, 2.0)
		ci.draw_string(font, Vector2(0, 934), _prompt, HORIZONTAL_ALIGNMENT_CENTER, 1920, 24, UiStyle.TEXT)


func _build_menu() -> void:
	_menu_panel = PanelContainer.new()
	_menu_panel.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PANEL, UiStyle.GOLD, 2, 10))
	_menu_panel.position = Vector2(760, 360)
	_menu_panel.visible = false
	_ui_layer.add_child(_menu_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	_menu_panel.add_child(v)
	v.add_child(UiStyle.label("Mondstadt", 36, UiStyle.GOLD, 5))
	v.add_child(UiStyle.button("Resume", func(): _menu_panel.visible = false))
	v.add_child(UiStyle.button("Main Menu", func(): GameState.goto_scene(GameState.MAIN_MENU_SCENE)))
	v.add_child(UiStyle.button("Quit Game", func(): get_tree().quit()))
