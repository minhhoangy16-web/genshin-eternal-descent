extends Node
## Global singleton (autoload name: "GameState").
## - Registers the input map (WASD, mouse buttons, Space, Q, E, Esc).
## - Stores and saves player settings in user://settings.cfg.
## - Game-feel helpers: hitstop, screen shake, damage numbers and effects.
## - Scene switching.

const MAIN_MENU_SCENE := "res://scenes/main/main_menu.tscn"
const ARENA_SCENE := "res://scenes/rooms/combat_arena.tscn"
const RUN_ROOM_SCENE := "res://scenes/rooms/run_room.tscn"
const BASE_STATS_PATH := "res://data/characters/aether_base_stats.tres"
const SETTINGS_PATH := "user://settings.cfg"
const PROGRESS_PATH := "user://progress.cfg"
const PROGRESS_BACKUP_PATH := "user://progress_backup.cfg"
const HUB_SCENE := "res://scenes/hub/hub.tscn"
const SAVE_VERSION := 5
const WEAPON_IDS := ["sword", "claymore", "polearm", "bow", "catalyst"]
## Weapon unlock rules (see data/weapons/*.tres for the player-facing text).
const CLAYMORE_CHAMBERS := 5
const BOW_SHOOTER_KILLS := 10
const CATALYST_SWIRLS := 15

const DamageNumberScript := preload("res://scripts/effects/damage_number.gd")
const FxScript := preload("res://scripts/effects/fx.gd")

var settings := {
	"master_volume": 0.8,
	"fullscreen": false,
	"screen_shake": true,
	## Prototype convenience: lets testers try every implemented weapon
	## before earning it. Real unlocks are still recorded and saved.
	"unlock_all_weapons": true,
}

## Permanent progression (saved in user://progress.cfg).
var progress := {
	"unlocked_weapons": ["sword"],
	"clears": 0,
	"best_clear_time": 0.0,
	"shooters_defeated": 0,
	"swirls_triggered": 0,
	"chambers_cleared": 0,
	"runs_completed": 0,
	"runs_started": 0,
	"starglitter": 0,  # earned every descent; spent in the hub
	"starglitter_spent": 0,
	"bosses_defeated": 0,
	"best_boss_time": 0.0,
	"deaths": 0,
	"total_kills": 0,
	"upgrades": {},  # upgrade id -> rank (Statue of the Seven)
	"unlocks": [],  # unlock ids (Lisa's archives, story)
	"dialogue_seen": [],  # conversation ids already played
	"run_history": [],  # last descents, newest first
	"selected_element": "anemo",
}

## A fresh save (used by QA and a future "new game" option).
var default_progress: Dictionary = {}

## The current descent (RunState) or null outside a run.
var run = null

## Choices for the next run (made on the weapon select screen).
var selected_weapon_id := "sword"
var selected_element: int = Element.Type.ANEMO

## Emitted when a weapon unlocks in the middle of a run (e.g. from reactions).
signal weapon_unlocked(weapon_name: String)

var _hitstop_token := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	load_settings()
	default_progress = progress.duplicate(true)
	load_progress()
	apply_settings()


# --------------------------------------------------------------------------
# Input map (created in code so the project file stays simple)
# --------------------------------------------------------------------------
func _setup_input() -> void:
	_bind_keys("move_up", [KEY_W, KEY_UP])
	_bind_keys("move_down", [KEY_S, KEY_DOWN])
	_bind_keys("move_left", [KEY_A, KEY_LEFT])
	_bind_keys("move_right", [KEY_D, KEY_RIGHT])
	_bind_keys("dash", [KEY_SPACE, KEY_SHIFT])
	_bind_keys("burst", [KEY_Q])
	_bind_keys("interact", [KEY_E])
	_bind_keys("pause", [KEY_ESCAPE])
	_bind_keys("map", [KEY_TAB, KEY_M])
	_bind_mouse("attack", MOUSE_BUTTON_LEFT)
	_bind_mouse("skill", MOUSE_BUTTON_RIGHT)


func _prepare_action(action: StringName) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action, 0.3)


func _bind_keys(action: StringName, keys: Array) -> void:
	_prepare_action(action)
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(action, ev)


func _bind_mouse(action: StringName, button: MouseButton) -> void:
	_prepare_action(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


# --------------------------------------------------------------------------
# Settings
# --------------------------------------------------------------------------
func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return  # Missing or corrupted file: keep the defaults.
	for key in settings.keys():
		var value = cfg.get_value("settings", key, settings[key])
		if typeof(value) == typeof(settings[key]):
			settings[key] = value


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key in settings.keys():
		cfg.set_value("settings", key, settings[key])
	cfg.save(SETTINGS_PATH)


func set_setting(key: String, value) -> void:
	settings[key] = value
	apply_settings()
	save_settings()


func apply_settings() -> void:
	var vol: float = clampf(float(settings["master_volume"]), 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(vol, 0.0001)))
	var want_fullscreen: bool = settings["fullscreen"]
	var mode := DisplayServer.window_get_mode()
	var is_fullscreen := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if want_fullscreen and not is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not want_fullscreen and is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


# --------------------------------------------------------------------------
# Progression and weapons
# --------------------------------------------------------------------------
## A save file counts only if it parses AND contains progress data.
func _read_save(path: String) -> ConfigFile:
	if not FileAccess.file_exists(path):
		return null
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK or not cfg.has_section("progress"):
		return null
	return cfg


func load_progress() -> void:
	# Every known field exists even if the save is old or partial.
	for key in default_progress.keys():
		if not progress.has(key):
			var dv = default_progress[key]
			progress[key] = dv.duplicate(true) if (typeof(dv) == TYPE_ARRAY or typeof(dv) == TYPE_DICTIONARY) else dv
	var cfg := _read_save(PROGRESS_PATH)
	if cfg == null:
		# Missing or corrupted: try the backup, otherwise start fresh.
		cfg = _read_save(PROGRESS_BACKUP_PATH)
		if cfg == null:
			return
	# Every known key is read only if its type matches the default, so a
	# damaged or old save can never crash the game.
	for key in progress.keys():
		if not cfg.has_section_key("progress", key):
			continue
		var v = cfg.get_value("progress", key)
		if typeof(v) == typeof(progress[key]):
			progress[key] = v
		elif typeof(progress[key]) == TYPE_FLOAT and typeof(v) == TYPE_INT:
			progress[key] = float(v)
	var clean: Array = []
	for id in progress.get("unlocked_weapons", []):
		if typeof(id) == TYPE_STRING and WEAPON_IDS.has(id) and not clean.has(id):
			clean.append(id)
	if not clean.has("sword"):
		clean.append("sword")
	progress["unlocked_weapons"] = clean
	var ups: Dictionary = {}
	var raw_ups = progress.get("upgrades", {})
	if typeof(raw_ups) == TYPE_DICTIONARY:
		for k in raw_ups:
			if typeof(raw_ups[k]) == TYPE_INT and MetaDB.max_rank(str(k)) > 0:
				ups[str(k)] = clampi(int(raw_ups[k]), 0, MetaDB.max_rank(str(k)))
	progress["upgrades"] = ups
	var sel = cfg.get_value("progress", "selected_weapon", "sword")
	if typeof(sel) == TYPE_STRING and WEAPON_IDS.has(sel):
		selected_weapon_id = sel
	var el := str(progress.get("selected_element", "anemo"))
	selected_element = Element.from_name(el) if is_element_available(el) else Element.Type.ANEMO


## Saves automatically after every change. The previous good save is kept
## as a backup so a crash mid-write can't wipe progress.
func save_progress() -> void:
	var cfg := ConfigFile.new()
	for key in progress.keys():
		cfg.set_value("progress", key, progress[key])
	cfg.set_value("progress", "selected_weapon", selected_weapon_id)
	cfg.set_value("meta", "version", SAVE_VERSION)
	if _read_save(PROGRESS_PATH) != null:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(PROGRESS_PATH), ProjectSettings.globalize_path(PROGRESS_BACKUP_PATH))
	cfg.save(PROGRESS_PATH)


# --------------------------------------------------------------------------
# Meta progression (hub)
# --------------------------------------------------------------------------
func starglitter() -> int:
	return int(progress.get("starglitter", 0))


func upgrade_rank(id: String) -> int:
	var ups = progress.get("upgrades", {})
	if typeof(ups) != TYPE_DICTIONARY:
		return 0
	return int(ups.get(id, 0))


## Buys the next rank. Returns false if maxed or not enough Starglitter.
func buy_upgrade(id: String) -> bool:
	var rank := upgrade_rank(id)
	var cost := MetaDB.next_cost(id, rank)
	if cost < 0 or starglitter() < cost:
		return false
	progress["starglitter"] = starglitter() - cost
	progress["starglitter_spent"] = int(progress.get("starglitter_spent", 0)) + cost
	var ups: Dictionary = progress.get("upgrades", {})
	ups[id] = rank + 1
	progress["upgrades"] = ups
	save_progress()
	return true


func has_unlock(id: String) -> bool:
	var list = progress.get("unlocks", [])
	return typeof(list) == TYPE_ARRAY and list.has(id)


func grant_unlock(id: String) -> bool:
	if has_unlock(id):
		return false
	var list: Array = progress.get("unlocks", [])
	list.append(id)
	progress["unlocks"] = list
	save_progress()
	return true


func buy_unlock(id: String) -> bool:
	var u := MetaDB.unlock(id)
	if u.is_empty() or has_unlock(id) or starglitter() < int(u["cost"]):
		return false
	progress["starglitter"] = starglitter() - int(u["cost"])
	progress["starglitter_spent"] = int(progress.get("starglitter_spent", 0)) + int(u["cost"])
	return grant_unlock(id)


func is_giver_available(p: String) -> bool:
	return MetaDB.BASE_GIVERS.has(p) or has_unlock("giver_" + p)


func is_artifact_available(a: String) -> bool:
	return MetaDB.BASE_ARTIFACTS.has(a) or has_unlock("artifact_" + a)


func is_element_available(e: String) -> bool:
	return e == "anemo" or has_unlock("element_" + e)


func select_element(e: String) -> bool:
	if not is_element_available(e):
		return false
	selected_element = Element.from_name(e)
	progress["selected_element"] = e
	save_progress()
	return true


func mark_dialogue_seen(id: String) -> void:
	var seen: Array = progress.get("dialogue_seen", [])
	if not seen.has(id):
		seen.append(id)
		progress["dialogue_seen"] = seen
		save_progress()


## Keeps the last 8 descents for Katheryne's records board.
func record_run_history(entry: Dictionary) -> void:
	var hist: Array = progress.get("run_history", [])
	hist.push_front(entry)
	while hist.size() > 8:
		hist.pop_back()
	progress["run_history"] = hist
	if str(entry.get("outcome", "")) == "defeat":
		progress["deaths"] = int(progress.get("deaths", 0)) + 1
	progress["total_kills"] = int(progress.get("total_kills", 0)) + int(entry.get("kills", 0))
	save_progress()


func get_weapon_data(id: String) -> WeaponData:
	var path := "res://data/weapons/%s.tres" % id
	if not ResourceLoader.exists(path):
		return null
	return load(path) as WeaponData


func is_weapon_unlocked(id: String) -> bool:
	var d := get_weapon_data(id)
	if d == null:
		return false
	var list: Array = progress["unlocked_weapons"]
	return d.unlocked_by_default or list.has(id)


## Can this weapon be equipped right now?
func is_weapon_available(id: String) -> bool:
	var d := get_weapon_data(id)
	if d == null or not d.implemented:
		return false
	return is_weapon_unlocked(id) or bool(settings["unlock_all_weapons"])


func get_selected_weapon() -> WeaponData:
	if not is_weapon_available(selected_weapon_id):
		selected_weapon_id = "sword"
	return get_weapon_data(selected_weapon_id)


func select_weapon(id: String) -> void:
	if is_weapon_available(id):
		selected_weapon_id = id
		save_progress()


## Permanently unlocks a weapon. Returns true if it was newly unlocked.
func unlock_weapon(id: String) -> bool:
	if is_weapon_unlocked(id):
		return false
	var list: Array = progress["unlocked_weapons"]
	list.append(id)
	save_progress()
	return true


## Called when a descent chamber is cleared. Returns newly unlocked weapons.
func record_chamber_clear() -> Array:
	progress["chambers_cleared"] = int(progress.get("chambers_cleared", 0)) + 1
	var unlocked: Array = []
	if int(progress["chambers_cleared"]) >= CLAYMORE_CHAMBERS and unlock_weapon("claymore"):
		unlocked.append("Claymore")
	save_progress()
	return unlocked


## Called when a whole descent is completed (Guardian defeated).
func record_run_victory(run_time: float) -> Array:
	progress["runs_completed"] = int(progress.get("runs_completed", 0)) + 1
	progress["clears"] = int(progress["clears"]) + 1
	var best: float = progress["best_clear_time"]
	if best <= 0.0 or run_time < best:
		progress["best_clear_time"] = run_time
	var unlocked: Array = []
	if unlock_weapon("polearm"):
		unlocked.append("Polearm")
	save_progress()
	return unlocked


## Adds Starglitter (permanent currency) and returns the new total.
func award_starglitter(amount: int) -> int:
	progress["starglitter"] = int(progress.get("starglitter", 0)) + maxi(amount, 0)
	save_progress()
	return int(progress["starglitter"])


func record_boss_defeat(fight_time: float) -> void:
	progress["bosses_defeated"] = int(progress.get("bosses_defeated", 0)) + 1
	# Story unlock: Maguu Kenki's defeat awakens the Geo resonance.
	if not has_unlock("element_geo"):
		var list: Array = progress.get("unlocks", [])
		list.append("element_geo")
		progress["unlocks"] = list
	var best: float = float(progress.get("best_boss_time", 0.0))
	if fight_time > 0.0 and (best <= 0.0 or fight_time < best):
		progress["best_boss_time"] = fight_time
	save_progress()


# --------------------------------------------------------------------------
# Runs
# --------------------------------------------------------------------------
func start_run(seed_value: int = -1) -> void:
	var base := load(BASE_STATS_PATH) as PlayerStats
	if base == null:
		base = PlayerStats.new()
	run = RunState.new()
	run.setup(get_selected_weapon().weapon_id, base, seed_value)
	run.element = selected_element
	MetaDB.apply_to_run(run, progress.get("upgrades", {}))
	progress["runs_started"] = int(progress.get("runs_started", 0)) + 1
	save_progress()


func end_run(outcome: String) -> void:
	if run != null:
		run.outcome = outcome
		run.active = false


## Fades to black, changes scene, fades back in.
func goto_scene_fade(path: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var rect := ColorRect.new()
	rect.color = Color(0.01, 0.02, 0.04, 0.0)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(rect)
	get_tree().root.add_child(layer)
	var tw := layer.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(rect, "color:a", 1.0, 0.22)
	await tw.finished
	reset_time()
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var tw2 := layer.create_tween()
	tw2.set_ignore_time_scale(true)
	tw2.tween_property(rect, "color:a", 0.0, 0.3)
	await tw2.finished
	layer.queue_free()


## Called whenever an enemy dies. Returns names of newly unlocked weapons.
func record_enemy_kill(enemy_name: String) -> Array:
	var unlocked: Array = []
	if enemy_name == "Hilichurl Shooter":
		progress["shooters_defeated"] = int(progress.get("shooters_defeated", 0)) + 1
		if int(progress["shooters_defeated"]) >= BOW_SHOOTER_KILLS and unlock_weapon("bow"):
			unlocked.append("Bow")
		save_progress()
	return unlocked


## Called by the reaction system. Swirls count toward the Catalyst.
func record_reaction(reaction: String) -> Array:
	var unlocked: Array = []
	if run != null and run.active:
		run.reactions[reaction] = int(run.reactions.get(reaction, 0)) + 1
	if reaction == "Swirl" and not is_weapon_unlocked("catalyst"):
		progress["swirls_triggered"] = int(progress.get("swirls_triggered", 0)) + 1
		if int(progress["swirls_triggered"]) >= CATALYST_SWIRLS and unlock_weapon("catalyst"):
			unlocked.append("Catalyst")
			weapon_unlocked.emit("Catalyst")
		save_progress()
	return unlocked


## Progress toward a weapon's unlock ("" if none to show).
func unlock_progress_text(id: String) -> String:
	if id == "bow":
		return "%d / %d Shooters defeated" % [mini(int(progress.get("shooters_defeated", 0)), BOW_SHOOTER_KILLS), BOW_SHOOTER_KILLS]
	if id == "catalyst":
		return "%d / %d Swirls triggered" % [mini(int(progress.get("swirls_triggered", 0)), CATALYST_SWIRLS), CATALYST_SWIRLS]
	if id == "claymore":
		return "%d / %d chambers cleared" % [mini(int(progress.get("chambers_cleared", 0)), CLAYMORE_CHAMBERS), CLAYMORE_CHAMBERS]
	if id == "polearm":
		return "Descents completed: %d" % int(progress.get("runs_completed", 0))
	return ""


# --------------------------------------------------------------------------
# Game feel
# --------------------------------------------------------------------------
## Briefly slows the whole game to make hits feel heavy.
func hitstop(duration: float, slow_scale: float = 0.05) -> void:
	_hitstop_token += 1
	var token := _hitstop_token
	Engine.time_scale = slow_scale
	await get_tree().create_timer(duration, true, false, true).timeout
	if token == _hitstop_token:
		Engine.time_scale = 1.0


func reset_time() -> void:
	_hitstop_token += 1
	Engine.time_scale = 1.0


func shake(amount: float) -> void:
	var cam = get_tree().get_first_node_in_group("game_camera")
	if cam != null and cam.has_method("add_trauma"):
		cam.add_trauma(amount)


func _fx_root() -> Node:
	return get_tree().get_first_node_in_group("fx_root")


func damage_number(pos: Vector2, text: String, color: Color, size: int = 28) -> void:
	var root := _fx_root()
	if root == null:
		return
	var d = DamageNumberScript.new()
	d.text = text
	d.color = color
	d.font_size = size
	root.add_child(d)
	d.global_position = pos + Vector2(randf_range(-16.0, 16.0), randf_range(-8.0, 8.0))


func fx(kind: String, pos: Vector2, color: Color = Color.WHITE, radius: float = 40.0, life: float = 0.3) -> Node2D:
	var root := _fx_root()
	if root == null:
		return null
	var f = FxScript.new()
	f.kind = kind
	f.color = color
	f.radius = radius
	f.life = life
	root.add_child(f)
	f.global_position = pos
	return f


## A lightning line between two points (Electro-Charged, Oz, pylons).
func fx_bolt(from: Vector2, to_pos: Vector2, color: Color, life: float = 0.18) -> void:
	var root := _fx_root()
	if root == null:
		return
	var f = FxScript.new()
	f.kind = "bolt"
	f.color = color
	f.life = life
	f.to = to_pos - from
	root.add_child(f)
	f.global_position = from


# --------------------------------------------------------------------------
# Scenes
# --------------------------------------------------------------------------
func goto_scene(path: String) -> void:
	reset_time()
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
