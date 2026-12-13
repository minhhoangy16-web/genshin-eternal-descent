extends Node2D
## Milestone 1 combat chamber. Builds the room, spawns the Traveler and
## three enemy waves, and handles victory / defeat.
## (Milestone 2 replaces the fixed waves with room templates + rewards.)

const DEFAULT_BOUNDS := Rect2(-1000, -620, 2000, 1240)
const DEFAULT_PILLARS := [Vector2(-560, -250), Vector2(560, -250), Vector2(-560, 320), Vector2(560, 320)]
const DEFAULT_WAVES := [
	{"hilichurl": 4},
	{"hilichurl": 3, "shooter": 2},
	{"hilichurl": 3, "shooter": 2, "mage": 1},
]
const HEAL_BETWEEN_WAVES := 20.0
const ENERGY_PER_KILL := 5.0

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENES := {
	"hilichurl": preload("res://scenes/enemies/hilichurl.tscn"),
	"shooter": preload("res://scenes/enemies/hilichurl_shooter.tscn"),
	"mage": preload("res://scenes/enemies/abyss_mage.tscn"),
	"slime": preload("res://scenes/enemies/slime.tscn"),
	"kenki": preload("res://scenes/enemies/maguu_kenki.tscn"),
}
const FloorScript := preload("res://scripts/rooms/arena_floor.gd")
const PillarScript := preload("res://scripts/rooms/pillar.gd")
const CameraScript := preload("res://scripts/systems/game_camera.gd")
const HudScript := preload("res://scripts/ui/hud.gd")
const PauseScript := preload("res://scripts/ui/pause_controller.gd")
const OverlayScript := preload("res://scripts/ui/overlay_menu.gd")

## Room layout (run chambers override these before _ready).
var bounds := DEFAULT_BOUNDS
var pillars: Array = DEFAULT_PILLARS.duplicate()
var waves: Array = DEFAULT_WAVES.duplicate(true)
var floor_tint := Color.WHITE
var heal_between_waves := HEAL_BETWEEN_WAVES
var title_text := "TRAINING ARENA  ·  MONDSTADT RUINS"

var world: Node2D
var hazard_root: Node2D  # floor hazards, drawn under characters
var boss = null  # the boss enemy while one is alive (HUD boss bar)
var show_wave_banner := true
var fx_root: Node2D
var player = null
var camera = null
var hud = null
var wave_index := -1
var alive := 0
var kills := 0
var run_time := 0.0
## Set to false (before adding to the tree) to stop waves auto-starting (QA).
var auto_start := true
var new_unlocks: Array = []
var phase := "intro"  # intro, between, spawning, fighting, cleared, dead


func _ready() -> void:
	add_to_group("arena")
	GameState.reset_time()
	get_tree().paused = false

	var floor_node = FloorScript.new()
	floor_node.bounds = bounds
	floor_node.modulate = floor_tint
	add_child(floor_node)
	_build_walls()

	hazard_root = Node2D.new()
	hazard_root.name = "Hazards"
	add_child(hazard_root)

	world = Node2D.new()
	world.name = "World"
	world.y_sort_enabled = true
	add_child(world)
	for pos in pillars:
		var pillar = PillarScript.new()
		pillar.position = pos
		world.add_child(pillar)

	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(0, bounds.end.y - 220.0)
	world.add_child(player)
	player.died.connect(_on_player_died)

	fx_root = Node2D.new()
	fx_root.name = "Effects"
	fx_root.z_index = 60
	fx_root.add_to_group("fx_root")
	add_child(fx_root)

	_add_ambience()

	camera = CameraScript.new()
	add_child(camera)
	camera.target = player
	camera.limit_left = int(bounds.position.x) - 200
	camera.limit_right = int(bounds.end.x) + 200
	camera.limit_top = int(bounds.position.y) - 260
	camera.limit_bottom = int(bounds.end.y) + 140
	camera.global_position = player.global_position
	camera.reset_smoothing()

	hud = HudScript.new()
	hud.player = player
	hud.arena = self
	add_child(hud)

	var pause = PauseScript.new()
	pause.arena = self
	add_child(pause)

	_add_vignette()
	GameState.weapon_unlocked.connect(_on_weapon_unlocked)

	if auto_start:
		hud.show_banner("Mondstadt Ruins", "The domain stirs... survive every wave", 2.6)
		_start_next_wave(2.2)


func _physics_process(delta: float) -> void:
	if phase == "between" or phase == "spawning" or phase == "fighting":
		run_time += delta
	if phase == "fighting" and alive <= 0:
		if wave_index >= waves.size() - 1:
			_on_cleared()
		else:
			if is_instance_valid(player):
				if heal_between_waves > 0.0:
					player.heal(heal_between_waves)
			_start_next_wave(1.4)


# --------------------------------------------------------------------------
# Waves
# --------------------------------------------------------------------------
func _start_next_wave(delay: float) -> void:
	phase = "between"
	await get_tree().create_timer(delay, false).timeout
	if phase == "dead" or not is_inside_tree():
		return
	wave_index += 1
	phase = "spawning"
	if show_wave_banner:
		hud.show_banner("Wave %d / %d" % [wave_index + 1, waves.size()], "", 1.6)
	Audio.play("wave", -4.0)
	var kinds: Array = []
	var wave: Dictionary = waves[wave_index]
	for kind in wave.keys():
		for i in int(wave[kind]):
			kinds.append(kind)
	kinds.shuffle()
	for kind in kinds:
		if phase == "dead" or not is_inside_tree():
			return
		_spawn_enemy(kind)
		await get_tree().create_timer(0.22, false).timeout
	if phase == "spawning":
		phase = "fighting"


## Kinds: "hilichurl", "shooter", "mage" (Pyro), "mage_<element>",
## "slime_<element>" (e.g. "slime_hydro", "mage_cryo").
func _spawn_enemy(kind: String) -> void:
	var base := kind
	var variant := ""
	var cut := kind.find("_")
	if cut > 0:
		base = kind.substr(0, cut)
		variant = kind.substr(cut + 1)
	if not ENEMY_SCENES.has(base):
		push_warning("Unknown enemy kind: %s" % kind)
		return
	var e = ENEMY_SCENES[base].instantiate()
	if variant != "":
		var elem := Element.from_name(variant)
		if base == "slime":
			e.slime_element = elem
		elif base == "mage":
			e.mage_element = elem
	e.position = _spawn_point()
	world.add_child(e)
	alive += 1
	e.died.connect(_on_enemy_died)
	_on_enemy_spawned(e)


func _spawn_point() -> Vector2:
	var ppos: Vector2 = player.global_position if is_instance_valid(player) else Vector2.ZERO
	for i in 30:
		var p := random_point(140.0)
		if p.distance_to(ppos) > 380.0:
			return p
	return random_point(140.0)


## Hook for run chambers (depth scaling, elites).
func _on_enemy_spawned(_enemy) -> void:
	pass


func _on_enemy_died(enemy) -> void:
	alive = maxi(alive - 1, 0)
	kills += 1
	_on_enemy_killed(enemy)
	if is_instance_valid(player):
		player.add_energy(ENERGY_PER_KILL)
	var unlocked: Array = GameState.record_enemy_kill(str(enemy.display_name))
	for wname in unlocked:
		new_unlocks.append(wname)
		hud.show_banner("NEW WEAPON UNLOCKED", str(wname) + " — choose it before your next descent", 2.6)
		Audio.play("victory", -2.0)


func _on_weapon_unlocked(wname: String) -> void:
	new_unlocks.append(wname)
	hud.show_banner("NEW WEAPON UNLOCKED", wname + " — choose it before your next descent", 2.6)
	Audio.play("victory", -2.0)


## Hook for run chambers (Mora drops).
func _on_enemy_killed(_enemy) -> void:
	pass


# --------------------------------------------------------------------------
# End states
# --------------------------------------------------------------------------
func _on_cleared() -> void:
	phase = "cleared"
	var clear_unlocks: Array = []  # unlocks come from descents, not training
	hud.show_banner("CHAMBER CLEARED", "The winds settle... for now.", 2.4)
	Audio.play("victory", -2.0)
	await get_tree().create_timer(2.4, false).timeout
	for wname in clear_unlocks:
		if not is_inside_tree():
			return
		hud.show_banner("NEW WEAPON UNLOCKED", str(wname) + " — choose it before your next descent", 2.6)
		Audio.play("victory", -2.0)
		await get_tree().create_timer(2.6, false).timeout
	if is_inside_tree():
		_show_end_screen(true)


func _on_player_died() -> void:
	if phase == "dead":
		return
	phase = "dead"
	hud.show_banner("DEFEATED", "", 2.0)
	await get_tree().create_timer(1.8, false).timeout
	if is_inside_tree():
		_show_end_screen(false)


func _show_end_screen(victory: bool) -> void:
	var dealt := 0
	if is_instance_valid(player):
		dealt = roundi(player.damage_dealt)
	var summary := "Time %s   ·   Enemies defeated %d   ·   Damage dealt %d" % [_fmt_time(run_time), kills, dealt]
	var o = OverlayScript.new()
	add_child(o)
	if victory:
		var extra := ""
		if not new_unlocks.is_empty():
			extra = "\nNew weapon unlocked: " + ", ".join(PackedStringArray(new_unlocks)) + "!"
		o.setup("Victory", summary + extra + "\nThe full run arrives in Milestone 2.",
			[["Fight Again", _restart], ["Main Menu", _menu]], Color(0.97, 0.85, 0.5))
	else:
		o.setup("Defeated", summary + "\nThe Abyss reclaims you... but the Traveler always returns.",
			[["Try Again", _restart], ["Main Menu", _menu]], Color(1.0, 0.5, 0.5))
	get_tree().paused = true


func _restart() -> void:
	GameState.goto_scene(GameState.ARENA_SCENE)


func _menu() -> void:
	GameState.goto_scene(GameState.MAIN_MENU_SCENE)


# --------------------------------------------------------------------------
# Helpers used by other systems
# --------------------------------------------------------------------------
func get_bounds() -> Rect2:
	return bounds


func is_finished() -> bool:
	return phase == "dead" or phase == "cleared"


func get_title_text() -> String:
	return title_text


func get_status_text() -> String:
	match phase:
		"intro":
			return "Prepare yourself"
		"cleared":
			return "All waves cleared"
		"dead":
			return "Defeated"
	if wave_index < 0:
		return "Prepare yourself"
	return "Wave %d / %d   ·   Enemies remaining: %d" % [wave_index + 1, waves.size(), alive]


## Random walkable point inside the room, away from pillars.
func random_point(margin: float = 120.0) -> Vector2:
	for i in 40:
		var p := Vector2(
			randf_range(bounds.position.x + margin, bounds.end.x - margin),
			randf_range(bounds.position.y + margin + 40.0, bounds.end.y - margin))
		var ok := true
		for pp in pillars:
			if p.distance_to(pp) < 110.0:
				ok = false
				break
		if ok:
			return p
	return bounds.get_center()


func _fmt_time(t: float) -> String:
	var s := int(t)
	return "%d:%02d" % [floori(t / 60.0), s % 60]


# --------------------------------------------------------------------------
# Room construction
# --------------------------------------------------------------------------
func _build_walls() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var t := 300.0
	var b := bounds
	var rects := [
		Rect2(b.position.x - t, b.position.y - t, b.size.x + 2.0 * t, t),
		Rect2(b.position.x - t, b.end.y, b.size.x + 2.0 * t, t),
		Rect2(b.position.x - t, b.position.y, t, b.size.y),
		Rect2(b.end.x, b.position.y, t, b.size.y),
	]
	for r in rects:
		var rect: Rect2 = r
		var cs := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		cs.shape = shape
		cs.position = rect.get_center()
		body.add_child(cs)


func _add_ambience() -> void:
	var motes := CPUParticles2D.new()
	motes.amount = 46
	motes.lifetime = 7.0
	motes.preprocess = 7.0
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = bounds.size * 0.5
	motes.position = bounds.get_center()
	motes.direction = Vector2(1, -0.2)
	motes.spread = 25.0
	motes.gravity = Vector2(8, -4)
	motes.initial_velocity_min = 15.0
	motes.initial_velocity_max = 45.0
	motes.scale_amount_min = 2.0
	motes.scale_amount_max = 4.5
	motes.color = Color(0.7, 1.0, 0.9, 0.35)
	motes.z_index = 40
	add_child(motes)

	var leaves := CPUParticles2D.new()
	leaves.amount = 18
	leaves.lifetime = 9.0
	leaves.preprocess = 9.0
	leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	leaves.emission_rect_extents = bounds.size * 0.5
	leaves.position = bounds.get_center()
	leaves.direction = Vector2(1, 0.3)
	leaves.spread = 30.0
	leaves.gravity = Vector2(10, 6)
	leaves.initial_velocity_min = 30.0
	leaves.initial_velocity_max = 70.0
	leaves.angular_velocity_min = -120.0
	leaves.angular_velocity_max = 120.0
	leaves.scale_amount_min = 3.0
	leaves.scale_amount_max = 5.0
	leaves.color = Color(0.55, 0.78, 0.4, 0.7)
	leaves.z_index = 41
	add_child(leaves)


func _add_vignette() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	grad.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.05), Color(0.0, 0.02, 0.05, 0.6)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	var rect := TextureRect.new()
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
