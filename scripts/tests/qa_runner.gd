extends Node
## Automated QA suite for Milestone 1.
## Open res://scenes/tests/qa_runner.tscn in the editor and press F6
## (Run Current Scene). Results print in the Output panel; the final line
## is "QA RESULT: X passed, Y failed". Not part of the shipped game.

const ARENA := preload("res://scenes/rooms/combat_arena.tscn")
const MENU := preload("res://scenes/main/main_menu.tscn")
const HILI := preload("res://scenes/enemies/hilichurl.tscn")
const SHOOTER := preload("res://scenes/enemies/hilichurl_shooter.tscn")
const MAGE := preload("res://scenes/enemies/abyss_mage.tscn")
const VORTEX := preload("res://scripts/combat/palm_vortex.gd")
const TORNADO := preload("res://scripts/combat/gust_surge.gd")
const PROJECTILE := preload("res://scripts/projectiles/enemy_projectile.gd")
const PLAYER_PROJECTILE := preload("res://scripts/projectiles/player_projectile.gd")
const RUN_ROOM := preload("res://scenes/rooms/run_room.tscn")
const REWARD_SCREEN := preload("res://scripts/ui/reward_screen.gd")
const SHOP_SCREEN := preload("res://scripts/ui/shop_screen.gd")
const MAP_SCREEN := preload("res://scripts/ui/map_screen.gd")
const SLIME := preload("res://scenes/enemies/slime.tscn")
const HAZARD := preload("res://scripts/rooms/hazard.gd")
const CORE := preload("res://scripts/combat/dendro_core.gd")
const SHARD := preload("res://scripts/combat/crystal_shard.gd")
const COMPANION := preload("res://scripts/combat/companion.gd")

# Enum values mirrored from player.gd / enemy_base.gd
const P_NORMAL := 0
const P_CHARGING := 2
const P_DASH := 4
const P_DEAD := 8
const E_WINDUP := 2
const E_ATTACK := 3
const E_STAGGER := 5

var passed := 0
var failed := 0
var arena = null
var player = null
var _lines: PackedStringArray = []


func _log(text: String) -> void:
	print(text)
	_lines.append(text)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_log("QA run " + Time.get_datetime_string_from_system())
	await _run_all()
	Engine.time_scale = 1.0
	get_tree().paused = false
	_log("========== QA RESULT: %d passed, %d failed ==========" % [passed, failed])
	var f := FileAccess.open("res://docs/QA_REPORT.txt", FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(_lines))
		f.close()


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		_log("PASS  " + label)
	else:
		failed += 1
		_log("FAIL  " + label)
		push_error("QA FAIL: " + label)


func secs(t: float) -> void:
	await get_tree().create_timer(t, true, false, false).timeout  # game time


func spawn(scene: PackedScene, pos: Vector2, props: Dictionary = {}):
	var e = scene.instantiate()
	for k in props:
		e.set(k, props[k])
	e.position = pos
	arena.world.add_child(e)
	e.cooldown = 999.0
	e.move_speed = 0.0  # test dummies stay where they are placed
	await secs(0.85)  # wait out the summon animation
	return e


func dummy(e) -> void:
	e.move_speed = 0.0
	e.cooldown = 999.0
	e.max_hp = 5000.0
	e.hp = 5000.0


func find_child_with_script(parent: Node, script: Script):
	for c in parent.get_children():
		if c.get_script() == script:
			return c
	return null


func new_arena() -> void:
	if is_instance_valid(arena):
		arena.queue_free()
		await get_tree().process_frame
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameState.run = null
	arena = ARENA.instantiate()
	arena.auto_start = false
	add_child(arena)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = arena.player
	player.aim_override = Vector2.RIGHT


func clear_enemies() -> void:
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	await get_tree().physics_frame


# --------------------------------------------------------------------------
func _run_all() -> void:
	var saved_unlock_all: bool = GameState.settings["unlock_all_weapons"]
	var saved_progress: Dictionary = GameState.progress.duplicate(true)
	var saved_weapon: String = GameState.selected_weapon_id
	var saved_element: int = GameState.selected_element
	# Tests run on a clean save so the player's own upgrades (e.g. Statue's
	# Grace) can't change results. The real save is restored at the end.
	GameState.progress = GameState.default_progress.duplicate(true)
	GameState.selected_element = Element.Type.ANEMO
	GameState.settings["unlock_all_weapons"] = true
	GameState.selected_weapon_id = "sword"
	_test_settings()
	await _test_menu()
	await new_arena()
	_test_arena_setup()
	await _test_movement()
	await _test_combo()
	await _test_charged()
	await _test_dash_and_damage()
	await _test_skill()
	await _test_swirl()
	await _test_mage_shield()
	await _test_burst()
	await _test_projectiles()
	await _test_enemy_attacks()
	await _test_pause()
	await _test_waves_and_victory()
	_test_weapon_data()
	await _test_weapon("sword")
	await _test_weapon("claymore")
	await _test_weapon("polearm")
	await _test_weapon("bow")
	await _test_bow()
	await _test_weapon("catalyst")
	await _test_catalyst()
	_test_unlocks()
	GameState.settings["unlock_all_weapons"] = true
	_test_run_map()
	_test_boon_data()
	await _test_hooks()
	await _test_run_flow()
	await _test_room_types()
	await _test_run_end()
	await _test_reactions()
	await _test_elemental_blessings()
	await _test_elemental_enemies()
	await _test_hazards()
	await _test_elemental_chambers()
	await _test_boss()
	await _test_run_summary()
	await _test_meta()
	await _test_geo()
	await _test_events()
	await _test_hub()
	await _test_dialogue_topics()
	_test_ui_art()
	await _test_sprite_pipeline()
	GameState.progress = GameState.default_progress.duplicate(true)
	GameState.selected_element = Element.Type.ANEMO
	GameState.run = null
	GameState.selected_weapon_id = "sword"
	await new_arena()
	await _test_death()
	GameState.settings["unlock_all_weapons"] = saved_unlock_all
	GameState.progress = saved_progress
	GameState.selected_weapon_id = saved_weapon
	GameState.selected_element = saved_element
	GameState.save_progress()
	GameState.save_progress()  # twice: the backup copy is the real save too
	GameState.save_settings()
	if is_instance_valid(arena):
		arena.queue_free()


func _test_settings() -> void:
	var old_vol: float = GameState.settings["master_volume"]
	GameState.set_setting("master_volume", 0.55)
	GameState.settings["master_volume"] = 0.1
	GameState.load_settings()
	check(is_equal_approx(float(GameState.settings["master_volume"]), 0.55), "Settings save and load")
	var f := FileAccess.open(GameState.SETTINGS_PATH, FileAccess.WRITE)
	f.store_string("@@ corrupted [[[ file")
	f.close()
	GameState.load_settings()
	check(typeof(GameState.settings["master_volume"]) == TYPE_FLOAT, "Corrupted settings file handled gracefully")
	GameState.set_setting("master_volume", old_vol)


func _test_menu() -> void:
	var m = MENU.instantiate()
	add_child(m)
	await secs(0.2)
	check(m.get_child_count() > 5, "Main menu builds its UI")
	m.queue_free()
	await get_tree().process_frame


func _test_arena_setup() -> void:
	check(is_instance_valid(player), "Arena spawns the Traveler")
	check(get_tree().get_first_node_in_group("game_camera") != null, "Camera exists")
	check(arena.hud != null, "HUD exists")
	check(get_tree().get_first_node_in_group("fx_root") != null, "Effects layer exists")
	check(is_equal_approx(player.hp, player.stats.max_hp), "Traveler starts at full HP (%d)" % roundi(player.hp))


func _test_movement() -> void:
	var p0: Vector2 = player.global_position
	Input.action_press("move_right")
	await secs(0.3)
	Input.action_release("move_right")
	check(player.global_position.x > p0.x + 50.0, "WASD moves the Traveler (moved %d px)" % roundi(player.global_position.x - p0.x))
	Input.action_press("move_up")
	await secs(0.2)
	Input.action_release("move_up")
	await secs(0.2)
	check(player.velocity.length() < 40.0, "Traveler stops when keys are released")


func _test_combo() -> void:
	player.global_position = Vector2(-200, 200)
	var h = await spawn(HILI, Vector2(-130, 200))
	dummy(h)
	var hp0: float = h.hp
	player.buf_attack = 0.25
	await secs(0.2)
	check(h.hp < hp0, "Normal attack damages an enemy (%d dmg)" % roundi(hp0 - h.hp))
	check(player.energy > 0.0, "Hits generate energy")
	var max_combo := 0
	for i in 3:
		player.buf_attack = 0.25
		await secs(0.2)
		max_combo = maxi(max_combo, player.combo_index)
	check(max_combo == 3, "4-hit combo chains to the finisher (reached hit %d)" % (max_combo + 1))
	await secs(0.6)
	check(player.state == P_NORMAL, "Traveler returns to idle after the combo")
	h.queue_free()


func _test_charged() -> void:
	await clear_enemies()
	player.global_position = Vector2(-200, 200)
	var h = await spawn(HILI, Vector2(-100, 200))
	dummy(h)
	var hp0: float = h.hp
	Input.action_press("attack")
	player.attack_held = true
	player.hold_time = 0.0
	await secs(0.45)
	check(player.state == P_CHARGING, "Holding attack enters the charge state")
	Input.action_release("attack")
	await secs(0.3)
	check(h.hp < hp0, "Charged attack damages an enemy (%d dmg)" % roundi(hp0 - h.hp))
	await secs(0.4)
	check(player.state == P_NORMAL, "Traveler recovers after the charged attack")
	h.queue_free()


func _test_dash_and_damage() -> void:
	await clear_enemies()
	await secs(0.3)
	var hp0: float = player.hp
	player.buf_dash = 0.15
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(player.state == P_DASH, "Space starts a dash")
	check(player.iframes > 0.0, "Dash grants i-frames")
	var landed: bool = player.take_damage(10.0, player.global_position + Vector2(40, 0))
	check(not landed and is_equal_approx(player.hp, hp0), "Damage is ignored during a dash")
	check(player.collision_mask == 1, "Dash passes through enemies")
	await secs(0.3)
	check(player.state == P_NORMAL and player.collision_mask == 5, "Dash ends and collisions are restored")
	check(not player.dash_ready() or player.dash_cd <= 0.0, "Dash cooldown runs")
	await secs(0.4)
	var hp1: float = player.hp
	landed = player.take_damage(10.0, player.global_position + Vector2(40, 0))
	check(landed and player.hp < hp1, "Traveler takes damage outside a dash")
	check(player.iframes > 0.5, "Post-hit invulnerability prevents instant re-hits")
	player.heal(100.0)
	check(is_equal_approx(player.hp, player.stats.max_hp), "Healing is capped at max HP")


func _test_skill() -> void:
	await clear_enemies()
	await secs(0.8)
	player.global_position = Vector2(-300, 0)
	var h = await spawn(HILI, Vector2(-120, 0))
	dummy(h)
	player.skill_cd = 0.0
	player.buf_skill = 0.2
	await get_tree().physics_frame
	await get_tree().physics_frame
	var v = find_child_with_script(arena.world, VORTEX)
	check(v != null, "Right click casts Palm Vortex")
	check(player.skill_cd > 0.0, "Elemental Skill goes on cooldown")
	if v == null:
		return
	var d0: float = h.global_position.distance_to(v.global_position)
	await secs(0.5)
	var d1: float = h.global_position.distance_to(v.global_position) if is_instance_valid(v) else 0.0
	check(d1 < d0 - 10.0, "Palm Vortex pulls enemies in (%d → %d px)" % [roundi(d0), roundi(d1)])
	check(h.hp < h.max_hp, "Palm Vortex deals Anemo damage")
	await secs(1.0)
	check(not is_instance_valid(v), "Palm Vortex bursts and cleans itself up")
	h.queue_free()


func _test_swirl() -> void:
	await clear_enemies()
	var a = await spawn(HILI, Vector2(300, 0))
	var b = await spawn(HILI, Vector2(380, 0))
	dummy(a)
	dummy(b)
	a.aura.element = Element.Type.PYRO
	a.aura.gauge = 6.0
	player.deal_damage(a, 0.5, Element.Type.ANEMO, Vector2.ZERO, 0.0, 1.0)
	check(b.aura.element == Element.Type.PYRO, "Swirl spreads Pyro to a nearby enemy")
	check(b.hp < b.max_hp, "Swirl damages nearby enemies")
	a.aura.element = Element.Type.HYDRO
	a.aura.gauge = 6.0
	var v = VORTEX.new()
	v.player = player
	v.position = a.position
	arena.world.add_child(v)
	await secs(0.15)
	check(v.absorbed == Element.Type.HYDRO, "Palm Vortex absorbs the swirled element")
	var info: Dictionary = ElementalAura.new().apply(Element.Type.PYRO, 1.0)
	check(info.is_empty(), "Applying an element to a clean target creates an aura, no reaction")
	var aura := ElementalAura.new()
	aura.apply(Element.Type.HYDRO, 1.0)
	check(aura.apply(Element.Type.PYRO, 1.0).get("reaction", "") == "Vaporize", "Hydro + Pyro resolves to Vaporize")
	await secs(1.2)
	a.queue_free()
	b.queue_free()


func _test_mage_shield() -> void:
	await clear_enemies()
	var m = await spawn(MAGE, Vector2(300, 250))
	m.move_speed = 0.0
	m._blink_cd = 999.0
	var s0: float = m.shield
	var hp0: float = m.hp
	m.take_hit({"damage": 50.0, "element": Element.Type.PYRO})
	check(is_equal_approx(m.shield, s0) and is_equal_approx(m.hp, hp0), "Abyss Mage shield is immune to Pyro")
	m.take_hit({"damage": 10.0, "element": Element.Type.ANEMO})
	check(is_equal_approx(m.shield, s0 - 16.0), "Anemo deals 1.6x to the Pyro shield (%.1f lost)" % (s0 - m.shield))
	check(is_equal_approx(m.hp, hp0), "Shield protects HP")
	m.take_hit({"damage": 500.0, "element": Element.Type.NONE})
	check(m.shield <= 0.0 and m.state == E_STAGGER, "Breaking the shield stuns the mage")
	m.take_hit({"damage": 30.0, "element": Element.Type.NONE})
	check(m.hp < hp0, "Mage takes HP damage once the shield is gone")
	m.take_hit({"damage": 9999.0, "element": Element.Type.NONE})
	check(not m.is_in_group("enemies"), "Enemy death removes it from combat")
	await secs(0.6)
	check(not is_instance_valid(m), "Dead enemy is removed after its death animation")


func _test_burst() -> void:
	await clear_enemies()
	player.global_position = Vector2(-300, 0)
	var h = await spawn(HILI, Vector2(-120, 0))
	dummy(h)
	player.energy = 0.0
	player.buf_burst = 0.2
	await get_tree().physics_frame
	check(find_child_with_script(arena.world, TORNADO) == null, "Burst cannot be used without full energy")
	player.energy = player.stats.burst_cost
	player.buf_burst = 0.2
	await get_tree().physics_frame
	await get_tree().physics_frame
	var t = find_child_with_script(arena.world, TORNADO)
	check(t != null, "Q casts Gust Surge with full energy")
	check(player.energy == 0.0, "Burst consumes all energy")
	await secs(1.0)
	check(h.hp < h.max_hp, "Gust Surge damages enemies")
	await secs(4.0)
	check(not is_instance_valid(t), "Gust Surge expires and cleans itself up")
	h.queue_free()


func _test_projectiles() -> void:
	await clear_enemies()
	await secs(1.0)
	player.global_position = Vector2(0, 0)
	var hp0: float = player.hp
	var pr = PROJECTILE.new()
	pr.velocity = Vector2(-600, 0)
	pr.damage = 7.0
	arena.world.add_child(pr)
	pr.global_position = player.global_position + Vector2(150, -26)
	await secs(0.4)
	check(player.hp < hp0, "Enemy bolt damages the Traveler")
	check(not is_instance_valid(pr), "Bolt disappears on hit")
	var wall_pr = PROJECTILE.new()
	wall_pr.velocity = Vector2(900, 0)
	arena.world.add_child(wall_pr)
	wall_pr.global_position = Vector2(850, 0)
	await secs(0.5)
	check(not is_instance_valid(wall_pr), "Bolt breaks on the arena wall")


func _test_enemy_attacks() -> void:
	await clear_enemies()
	await secs(1.0)
	player.heal(999.0)
	player.global_position = Vector2(0, 300)
	var enemies: Array = []
	for i in 4:
		var e = HILI.instantiate()
		e.position = Vector2(-90 + i * 60, 380)
		arena.world.add_child(e)
		enemies.append(e)
	await secs(0.85)
	var hp0: float = player.hp
	var saw_windup := false
	var max_busy := 0
	for k in 40:
		var busy := 0
		for e in enemies:
			if is_instance_valid(e) and (e.state == E_WINDUP or e.state == E_ATTACK):
				busy += 1
				saw_windup = true
		max_busy = maxi(max_busy, busy)
		await secs(0.05)
	check(saw_windup, "Hilichurls telegraph (wind up) before attacking")
	check(max_busy <= 2, "At most 2 enemies attack at the same time (saw %d)" % max_busy)
	check(player.hp < hp0, "Hilichurl smash damages the Traveler")
	await clear_enemies()
	var s = await spawn(SHOOTER, Vector2(400, 300))
	s.cooldown = 0.0
	var hp1: float = player.hp
	await secs(2.5)
	check(player.hp < hp1 or player.iframes > 0.0, "Hilichurl Shooter fires bolts that can hit")
	await clear_enemies()


func _test_pause() -> void:
	var ev := InputEventAction.new()
	ev.action = "pause"
	ev.pressed = true
	Input.parse_input_event(ev)
	await secs(0.1)
	check(get_tree().paused, "Esc opens the pause menu")
	Input.parse_input_event(ev)
	await secs(0.1)
	check(not get_tree().paused, "Esc again resumes the game")


func _test_waves_and_victory() -> void:
	await clear_enemies()
	player.heal(999.0)
	player.iframes = 999.0  # keep the Traveler safe during the wave test
	arena._start_next_wave(0.1)
	await secs(2.2)
	check(arena.wave_index == 0 and arena.alive == 4, "Wave 1 spawns 4 enemies (alive %d)" % arena.alive)
	for wave in 3:
		await secs(1.0)
		for pass_i in 2:  # second pass finishes enemies whose shield broke
			for n in get_tree().get_nodes_in_group("enemies"):
				n.take_hit({"damage": 99999.0, "element": Element.Type.NONE})
		await secs(2.8)
		if wave < 2:
			check(arena.wave_index == wave + 1, "Clearing wave %d starts wave %d" % [wave + 1, wave + 2])
	check(arena.phase == "cleared", "Clearing all 3 waves wins the chamber")
	check(arena.kills >= 15, "Kills are counted (%d)" % arena.kills)
	check(not arena.new_unlocks.has("Claymore") and not arena.new_unlocks.has("Polearm"), "Training arena clears do not unlock Claymore/Polearm")
	var waited := 0.0
	while not get_tree().paused and waited < 10.0:
		await secs(0.25)
		waited += 0.25
	check(get_tree().paused, "Victory screen appears and pauses the game (after %.1fs)" % waited)
	player.iframes = 0.0


func _test_death() -> void:
	player.take_damage(9999.0, player.global_position + Vector2(10, 0))
	check(player.state == P_DEAD, "Traveler dies at 0 HP")
	check(arena.phase == "dead", "Arena registers the defeat")
	await secs(2.2)
	check(get_tree().paused, "Defeat screen appears")
	get_tree().paused = false


# --------------------------------------------------------------------------
# Weapons
# --------------------------------------------------------------------------
func _test_weapon_data() -> void:
	for id in GameState.WEAPON_IDS:
		var d := GameState.get_weapon_data(id)
		check(d != null and d.weapon_id == id, "Weapon data loads: %s" % id)
		if d != null and d.implemented:
			check(d.behavior != null and d.combo.size() >= 3 and not d.charged.is_empty(), "%s has behaviour, combo and charged attack" % d.weapon_name)
	check(GameState.is_weapon_unlocked("sword"), "Sword is unlocked from the start")
	var all_done := true
	for id in GameState.WEAPON_IDS:
		all_done = all_done and GameState.get_weapon_data(id).implemented
	check(all_done, "All 5 weapons are implemented")


func _test_weapon(id: String) -> void:
	GameState.selected_weapon_id = id
	await new_arena()
	var wname: String = player.weapon_data.weapon_name
	check(player.weapon_data.weapon_id == id, "%s: equips correctly" % wname)
	player.global_position = Vector2(-200, 200)
	var h = await spawn(HILI, Vector2(-110, 200))
	dummy(h)
	var hp0: float = h.hp
	var n: int = player.weapon.combo_length()
	var max_idx := 0
	var elapsed := 0.0
	while elapsed < 5.0:
		if player.buf_attack <= 0.0:
			player.buf_attack = 0.3
		max_idx = maxi(max_idx, player.combo_index)
		if max_idx >= n - 1:
			break
		await secs(0.05)
		elapsed += 0.05
	await secs(1.0)
	check(max_idx == n - 1, "%s: full %d-hit combo chains (reached %d)" % [wname, n, max_idx + 1])
	check(h.hp < hp0, "%s: combo damages enemies (%d dmg)" % [wname, roundi(hp0 - h.hp)])
	check(player.state == P_NORMAL, "%s: returns to idle after the combo" % wname)

	# Charged attack
	var offset := 90.0
	if id == "bow":
		offset = 600.0
	elif id == "catalyst":
		offset = 300.0
	h.global_position = player.global_position + Vector2(offset, 0)
	h.knock_vel = Vector2.ZERO
	var hp1: float = h.hp
	var start_pos: Vector2 = player.global_position
	Input.action_press("attack")
	player.attack_held = true
	player.hold_time = 0.0
	if player.weapon.charge_mode() == "spin":
		await secs(0.9)
		check(player.state == 3, "%s: holding attack spins (charged state)" % wname)
		check(h.hp < hp1, "%s: spin hits repeatedly (%d dmg)" % [wname, roundi(hp1 - h.hp)])
		player.iframes = 0.0
		player.take_damage(5.0, player.global_position + Vector2(30, 0))
		check(player.state == 3, "%s: super armor — getting hit does not interrupt the spin" % wname)
		Input.action_release("attack")
		await secs(0.8)
		check(player.state == P_NORMAL, "%s: release ends with the slam and recovers" % wname)
	else:
		await secs(player.weapon.charge_time() + 0.15)
		check(player.state == P_CHARGING, "%s: holding attack charges" % wname)
		Input.action_release("attack")
		await secs(0.2)
		var proj = find_child_with_script(arena.world, PLAYER_PROJECTILE)
		if id == "polearm":
			var moved: float = player.global_position.distance_to(start_pos)
			check(moved > 120.0, "%s: charged lunge moves Aether forward (%d px)" % [wname, roundi(moved)])
		if id != "catalyst":
			check(proj != null, "%s: charged attack releases an elemental projectile" % wname)
		await secs(0.6)
		check(h.hp < hp1, "%s: charged attack damages (%d dmg)" % [wname, roundi(hp1 - h.hp)])
		check(player.state == P_NORMAL, "%s: recovers after the charged attack" % wname)
	check(player.collision_mask == 5, "%s: collisions restored after attacks" % wname)

	if id == "claymore":
		var m = await spawn(MAGE, Vector2(300, 250))
		var s0: float = m.shield
		m.take_hit({"damage": 10.0, "element": Element.Type.NONE, "shield_mult": player.weapon_data.shield_damage_mult})
		check(is_equal_approx(s0 - m.shield, 17.5), "Claymore deals 1.75x shield damage (%.1f)" % (s0 - m.shield))


func _test_unlocks() -> void:
	GameState.progress = {"unlocked_weapons": ["sword"], "clears": 0, "best_clear_time": 0.0, "chambers_cleared": 0, "runs_completed": 0}
	GameState.settings["unlock_all_weapons"] = false
	check(not GameState.is_weapon_available("claymore"), "Locked Claymore cannot be equipped without the prototype unlock")
	GameState.selected_weapon_id = "claymore"
	check(GameState.get_selected_weapon().weapon_id == "sword", "Selecting a locked weapon falls back to the Sword")
	var early: Array = []
	for i in 4:
		early.append_array(GameState.record_chamber_clear())
	check(early.is_empty(), "4 chambers are not enough for the Claymore")
	var fifth: Array = GameState.record_chamber_clear()
	check(fifth == ["Claymore"], "Clearing 5 chambers unlocks the Claymore (%s)" % str(fifth))
	var win: Array = GameState.record_run_victory(800.0)
	check(win == ["Polearm"], "Completing a descent unlocks the Polearm (%s)" % str(win))
	check(GameState.record_run_victory(700.0).is_empty() and GameState.record_chamber_clear().is_empty(), "Unlocks are only announced once")
	var got: Array = []
	for i in 10:
		got.append_array(GameState.record_enemy_kill("Hilichurl Shooter"))
	check(got == ["Bow"], "Defeating 10 Hilichurl Shooters unlocks the Bow, announced once (%s)" % str(got))
	check(GameState.is_weapon_available("bow"), "Unlocked Bow can be equipped")
	check(GameState.record_enemy_kill("Hilichurl").is_empty(), "Other enemies don't count toward the Bow")
	GameState.progress = {"unlocked_weapons": ["sword"], "clears": 0, "best_clear_time": 0.0, "shooters_defeated": 0}
	GameState.load_progress()
	check(GameState.is_weapon_unlocked("claymore") and GameState.is_weapon_unlocked("polearm") and GameState.is_weapon_unlocked("bow"), "Weapon unlocks are saved and reloaded")
	check(int(GameState.progress["shooters_defeated"]) == 10, "Shooter kill progress is saved")
	var signalled: Array = []
	var cb := func(w): signalled.append(w)
	GameState.weapon_unlocked.connect(cb)
	var swirl_unlocks: Array = []
	for i in 15:
		swirl_unlocks.append_array(GameState.record_reaction("Swirl"))
	GameState.weapon_unlocked.disconnect(cb)
	check(swirl_unlocks == ["Catalyst"] and signalled == ["Catalyst"], "15 Swirls unlock the Catalyst with one notification")
	check(GameState.record_reaction("Vaporize").is_empty(), "Other reactions don't count toward the Catalyst")
	GameState.progress = {"unlocked_weapons": ["sword"], "clears": 0, "best_clear_time": 0.0}
	GameState.load_progress()
	check(GameState.is_weapon_unlocked("catalyst") and int(GameState.progress["swirls_triggered"]) == 15, "Catalyst unlock and Swirl count are saved")
	check(int(GameState.progress["chambers_cleared"]) == 6 and int(GameState.progress["runs_completed"]) == 2, "Chamber and descent counts are saved")
	var f := FileAccess.open(GameState.PROGRESS_PATH, FileAccess.WRITE)
	f.store_string("garbage [[[")
	f.close()
	GameState.progress = {"unlocked_weapons": ["sword"], "clears": 0, "best_clear_time": 0.0}
	GameState.load_progress()
	check(GameState.is_weapon_unlocked("sword"), "Corrupted progress file handled gracefully")
	GameState.settings["unlock_all_weapons"] = true


func _test_bow() -> void:
	GameState.selected_weapon_id = "bow"
	await new_arena()
	player.global_position = Vector2(-400, 0)
	player.aim_override = Vector2.RIGHT
	var far = await spawn(HILI, Vector2(0, 50))
	dummy(far)
	var hp0: float = far.hp
	player.buf_attack = 0.25
	await secs(0.6)
	check(far.hp < hp0, "Bow: arrow hits an enemy 400 px away and 7° off the cursor (aim assist)")
	await secs(0.4)
	var p0: Vector2 = player.global_position
	Input.action_press("move_down")
	for i in 6:
		player.buf_attack = 0.25
		await secs(0.1)
	Input.action_release("move_down")
	check(player.global_position.y > p0.y + 40.0, "Bow: Aether keeps moving while shooting (%d px)" % roundi(player.global_position.y - p0.y))
	await secs(0.6)

	await clear_enemies()
	player.global_position = Vector2(-400, 0)
	var a = await spawn(HILI, Vector2(-100, 0))
	var b = await spawn(HILI, Vector2(150, 0))
	var c = await spawn(HILI, Vector2(-100, 70))
	dummy(a)
	dummy(b)
	dummy(c)
	a.aura.element = Element.Type.PYRO
	a.aura.gauge = 6.0
	Input.action_press("attack")
	player.attack_held = true
	player.hold_time = 0.0
	await secs(0.55)
	check(player.weapon.charge_level() == 0 or player.weapon.charge_level() == 1, "Bow: charge level rises gradually")
	await secs(0.95)
	check(player.weapon.charge_level() == 2, "Bow: holding reaches full charge (Lv2)")
	Input.action_release("attack")
	await secs(0.5)
	check(a.hp < a.max_hp and b.hp < b.max_hp, "Bow: fully charged arrow pierces through several enemies")
	check(c.hp < c.max_hp, "Bow: elemental arrow bursts and damages nearby enemies")
	check(c.aura.element == Element.Type.PYRO, "Bow: elemental arrow triggers Swirl (Pyro spread to a neighbour)")
	await secs(0.4)
	check(player.state == P_NORMAL, "Bow: recovers after the aimed shot")
	await clear_enemies()
	var wall_shot = PLAYER_PROJECTILE.new()
	wall_shot.player = player
	wall_shot.kind = "arrow"
	wall_shot.velocity = Vector2(1900, 0)
	wall_shot.life = 2.0
	arena.world.add_child(wall_shot)
	wall_shot.global_position = Vector2(800, 0)
	await secs(0.3)
	check(not is_instance_valid(wall_shot), "Bow: arrows break on the arena wall")


func _test_catalyst() -> void:
	GameState.selected_weapon_id = "catalyst"
	await new_arena()
	player.global_position = Vector2(-400, 0)
	player.aim_override = Vector2.RIGHT
	# Homing: an enemy 25° off the aim line, outside the bow-style assist cone
	var off_line = await spawn(HILI, Vector2(-400 + 260 * cos(0.44), 260 * sin(0.44)))
	dummy(off_line)
	var hp0: float = off_line.hp
	player.buf_attack = 0.25
	await secs(0.8)
	check(off_line.hp < hp0, "Catalyst: orbs home in on an enemy 25° off the cursor")
	await clear_enemies()
	await secs(0.5)
	# Swirl + attunement
	var a = await spawn(HILI, Vector2(-180, 0))
	var b = await spawn(HILI, Vector2(-180, 80))
	dummy(a)
	dummy(b)
	a.aura.element = Element.Type.PYRO
	a.aura.gauge = 6.0
	player.buf_attack = 0.25
	await secs(0.6)
	check(b.aura.element == Element.Type.PYRO, "Catalyst: orbs apply Anemo and trigger Swirl")
	check(player.weapon.attuned_element() == Element.Type.PYRO, "Catalyst: Attunement absorbs the swirled element")
	await secs(0.3)
	var pr = player.weapon.fire_orb(Vector2.RIGHT, player.weapon_data.combo[0])
	check(pr.extra_element == Element.Type.PYRO, "Catalyst: attuned orbs carry an extra Pyro hit")
	await clear_enemies()
	await secs(0.6)
	# Charged field: damages a group at the cursor and pulls it inward
	var centre: Vector2 = player.global_position + Vector2(300, 0)
	var ring: Array = []
	for i in 3:
		var e = await spawn(HILI, centre + Vector2.from_angle(float(i) * TAU / 3.0) * 70.0)
		dummy(e)
		ring.append(e)
	var d_before := 0.0
	for e in ring:
		d_before += e.global_position.distance_to(centre)
	Input.action_press("attack")
	player.attack_held = true
	player.hold_time = 0.0
	await secs(1.2)
	check(player.weapon.field_radius >= 139.0, "Catalyst: the field grows to full size while charging (%d px)" % roundi(player.weapon.field_radius))
	Input.action_release("attack")
	await secs(0.5)
	var all_hit := true
	var d_after := 0.0
	for e in ring:
		all_hit = all_hit and e.hp < e.max_hp
		d_after += e.global_position.distance_to(centre)
	check(all_hit, "Catalyst: detonation damages every enemy in the field")
	check(d_after < d_before, "Catalyst: detonation pulls enemies toward the centre")
	await secs(0.4)
	check(player.state == P_NORMAL, "Catalyst: recovers after the charged attack")


# --------------------------------------------------------------------------
# Milestone 2 — roguelite descent
# --------------------------------------------------------------------------
func _base_stats() -> PlayerStats:
	return load(GameState.BASE_STATS_PATH) as PlayerStats


func _test_run_map() -> void:
	var invalid := 0
	var first_error := ""
	for seed_value in 60:
		var r := RunState.new()
		r.setup("sword", _base_stats(), seed_value)
		var err := _map_error(r)
		if err != "":
			invalid += 1
			if first_error == "":
				first_error = "seed %d: %s" % [seed_value, err]
	check(invalid == 0, "Room maps are valid for 60 random seeds %s" % first_error)


func _map_error(r: RunState) -> String:
	if r.map.size() != 9:
		return "wrong depth count"
	if str(r.map[8][0]["type"]) != "boss":
		return "no boss at the end"
	var reach := [{0: true}]
	for d in range(1, 9):
		reach.append({})
	var found := {"healing": false, "shop": false, "elite": false}
	for d in 9:
		for i in r.map[d].size():
			var node: Dictionary = r.map[d][i]
			if found.has(str(node["type"])):
				found[str(node["type"])] = true
			if d < 8:
				if (node["links"] as Array).is_empty():
					return "dead end at %d/%d" % [d, i]
				for j in node["links"]:
					if int(j) >= r.map[d + 1].size():
						return "bad link"
					if reach[d].has(i):
						reach[d + 1][int(j)] = true
			if str(node["reward"]) == "blessing" and str(node["provider"]) == "":
				return "blessing without provider"
	for d in 9:
		if reach[d].size() != r.map[d].size():
			return "unreachable chamber at depth %d" % d
	for k in found:
		if not found[k]:
			return "missing " + k
	return ""


func _test_boon_data() -> void:
	var entries := BoonDB.all_entries()
	check(entries.size() >= 50, "Blessing data loads (%d entries)" % entries.size())
	for p in BoonDB.BLESSING_PROVIDERS:
		check(BoonDB.pool("blessing", p, "").size() >= 6, "%s offers at least 6 blessings" % str(BoonDB.provider(p).get("name", p)))
	for w in GameState.WEAPON_IDS:
		check(BoonDB.pool("refinement", "", w).size() >= 4, "%s has 4 weapon refinements" % w)
	check(BoonDB.pool("artifact", "", "").size() >= 8, "8 artifacts exist")
	var bad := 0
	for e in entries:
		for rr in 4:
			if BoonDB.describe(e, rr).contains("{v}"):
				bad += 1
	check(bad == 0, "Every description fills in its values")

	var r := RunState.new()
	r.setup("sword", _base_stats(), 1)
	var hp0: float = r.stats.max_hp
	r.add_boon("zhongli_contract", 0)
	check(is_equal_approx(r.stats.max_hp, hp0 + 20.0) and is_equal_approx(r.hp, hp0 + 20.0), "Contract of Stone raises Max HP and heals")
	var atk0: float = r.stats.attack
	r.add_boon("bennett_voyage", 3)
	check(is_equal_approx(r.stats.attack, atk0 * 1.3), "Legendary Fantastic Voyage gives +30% ATK")
	var cd0: float = r.stats.skill_cooldown
	r.add_boon("kazuha_chihaya", 0)
	check(is_equal_approx(r.stats.skill_cooldown, cd0 * 0.85), "Chihayaburu shortens the skill cooldown")
	check(not r.add_boon("zhongli_contract", 0), "The same blessing can't be taken twice")
	for e in entries:
		r.add_boon(str(e["id"]), 1)
	check(r.boons.size() == entries.size(), "Every blessing, refinement and artifact applies without errors")

	var r2 := RunState.new()
	r2.setup("bow", _base_stats(), 7)
	var offers: Array = r2.roll_offers("blessing", "venti")
	var ids := {}
	var all_venti := true
	for o in offers:
		ids[str(o["id"])] = true
		all_venti = all_venti and str(BoonDB.find(str(o["id"]))["provider"]) == "venti"
	check(offers.size() == 3 and ids.size() == 3 and all_venti, "Blessing rewards offer 3 different blessings from that provider")
	var refs: Array = r2.roll_offers("refinement", "")
	var all_bow := true
	for o in refs:
		all_bow = all_bow and str(BoonDB.find(str(o["id"]))["weapon"]) == "bow"
	check(refs.size() == 3 and all_bow, "Weapon refinements match the equipped weapon (Bow)")
	var counts := [0, 0, 0, 0]
	for i in 400:
		counts[r2._roll_rarity(0)] += 1
	check(counts[0] > counts[1] and counts[1] > counts[2] and counts[2] > counts[3], "Rarity weighting: Common > Rare > Epic > Legendary %s" % str(counts))
	var min_ok := true
	for i in 100:
		min_ok = min_ok and r2._roll_rarity(1) >= 1
	check(min_ok, "Elite rewards are at least Rare")
	r2.add_boon("venti_gale", 0)
	r2.add_boon("kazuha_maple", 0)
	var saw_duo := false
	for i in 30:
		for o in r2.roll_offers("blessing", "venti"):
			if str(o["id"]) == "duo_windsong":
				saw_duo = true
	check(saw_duo, "Duo blessing appears once Venti and Kazuha are both chosen")
	var r3 := RunState.new()
	r3.setup("sword", _base_stats(), 3)
	var no_duo := true
	for i in 30:
		for o in r3.roll_offers("blessing", "venti"):
			no_duo = no_duo and str(o["id"]) != "duo_windsong"
	check(no_duo, "Duo blessing stays hidden without both providers")
	for e in BoonDB.pool("blessing", "venti", ""):
		if str(e["id"]) != "venti_gale":
			r3.add_boon(str(e["id"]), 0)
	check(r3.roll_offers("blessing", "venti").size() == 1, "Owned blessings are never offered again")


func _test_hooks() -> void:
	GameState.selected_weapon_id = "sword"
	await new_arena()
	player.stats.crit_rate = -1.0  # no crits: deterministic damage checks
	player.global_position = Vector2(-300, 0)
	var a = await spawn(HILI, Vector2(-200, 0))
	var b = await spawn(HILI, Vector2(-200, 60))
	dummy(a)
	dummy(b)
	# Damage bonus by attack type
	var plain := 0.0
	var boosted := 0.0
	for i in 10:
		plain += player.deal_damage(a, 1.0, Element.Type.NONE, Vector2.ZERO, 0.0, 0.0, null, 0.0, "other")
	player.mods["normal_dmg"] = 50.0
	for i in 10:
		boosted += player.deal_damage(a, 1.0, Element.Type.NONE, Vector2.ZERO, 0.0, 0.0, null, 0.0, "normal")
	check(boosted / plain > 1.35 and boosted / plain < 1.65, "Normal-attack blessing adds ~50%% damage (x%.2f)" % (boosted / plain))
	player.mods.clear()
	# Wind echo: every 3rd normal hit releases a gust that hits neighbours
	player.mods["wind_echo"] = 100.0
	var b_hp: float = b.hp
	for i in 3:
		player.deal_damage(a, 0.1, Element.Type.NONE, Vector2.ZERO, 0.0, 0.0, null, 0.0, "normal")
	check(b.hp < b_hp, "Windborne Ballad: the 3rd hit releases a gust")
	player.mods.clear()
	# Shields
	player.iframes = 0.0
	player.add_shield(30.0)
	var hp0: float = player.hp
	player.take_damage(20.0, player.global_position + Vector2(30, 0))
	check(is_equal_approx(player.hp, hp0) and player.shield > 5.0, "Shields absorb damage before HP")
	player.shield = 0.0
	player.mods["room_shield"] = 20.0
	player.on_room_start()
	check(is_equal_approx(player.shield, 20.0), "Jade Shield: chambers start with a shield")
	player.shield = 0.0
	player.mods.clear()
	# Kill heal
	player.mods["kill_heal"] = 5.0
	player.hp = 50.0
	var weak = await spawn(HILI, Vector2(-100, 200))
	weak.hp = 1.0
	player.deal_damage(weak, 1.0, Element.Type.NONE, Vector2.ZERO, 0.0)
	check(is_equal_approx(player.hp, 55.0), "Lucky Day: defeating an enemy heals")
	player.mods.clear()
	# Dash gust
	player.mods["dash_gust"] = 100.0
	player.iframes = 0.0
	a.global_position = player.global_position + Vector2(40, 0)
	var a_hp: float = a.hp
	await secs(0.4)
	player.buf_dash = 0.15
	await secs(0.1)
	check(a.hp < a_hp, "Zephyr's Step: dashing releases a damaging gust")
	player.mods.clear()
	await secs(0.4)
	# Crit echo
	player.stats.crit_rate = 5.0
	player.mods["crit_echo"] = 50.0
	var c_hp: float = a.hp
	var dealt: float = player.deal_damage(a, 1.0, Element.Type.NONE, Vector2.ZERO, 0.0)
	check(c_hp - a.hp > dealt * 1.3, "Echoing Thrust: critical hits strike again")
	player.stats.crit_rate = -1.0
	player.mods.clear()
	# Skill / burst hooks
	player.mods["vortex_radius"] = 50.0
	player.mods["skill_shield"] = 12.0
	player.skill_cd = 0.0
	player.buf_skill = 0.2
	await get_tree().physics_frame
	await get_tree().physics_frame
	var v = find_child_with_script(arena.world, VORTEX)
	check(v != null and is_equal_approx(v.radius_mult, 1.5), "Gale of the Wanderer: larger Palm Vortex")
	check(player.shield >= 11.0, "Stone Stele: the skill grants a shield")
	player.shield = 0.0
	player.mods.clear()
	await secs(1.4)
	player.mods["burst_heal"] = 20.0
	player.hp = 40.0
	player.energy = player.stats.burst_cost
	player.buf_burst = 0.2
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(player.hp >= 59.0, "Inspiration Field: the burst heals")
	player.mods.clear()
	# Swirl buff
	player.mods["swirl_buff"] = 30.0
	a.aura.element = Element.Type.PYRO
	a.aura.gauge = 6.0
	player.deal_damage(a, 0.2, Element.Type.ANEMO, Vector2.ZERO, 0.0, 1.0)
	check(player._swirl_buff_t > 5.0, "Crimson Maple: Swirl grants an elemental damage buff")
	player.mods.clear()
	await secs(4.5)
	# Weapon refinements
	await _test_refinements()


func _test_refinements() -> void:
	GameState.selected_weapon_id = "polearm"
	await new_arena()
	player.mods["flurry_hits"] = 2.0
	player.weapon.charged_active = false
	player.weapon.step = player.weapon_data.combo[3]
	check(player.weapon.hit_times().size() == 5, "Lightning Flurry: the flurry hits 5 times")
	GameState.selected_weapon_id = "bow"
	await new_arena()
	player.mods["arrow_pierce"] = 1.0
	player.mods["crit_split"] = 2.0
	var pr = player.weapon.fire_arrow(Vector2.RIGHT, 0.5, 1500.0, 1, Element.Type.NONE, 0, 0.0, 0.0)
	check(pr.pierce == 2 and pr.split == 2, "Bow refinements: extra pierce and splitting arrows")
	GameState.selected_weapon_id = "catalyst"
	await new_arena()
	player.mods["orb_chain"] = 1.0
	var orb = player.weapon.fire_orb(Vector2.RIGHT, player.weapon_data.combo[0])
	check(orb.chain == 1, "Chain Spell: orbs bounce to another enemy")
	GameState.selected_weapon_id = "sword"
	await new_arena()
	player.global_position = Vector2(-300, 0)
	var h = await spawn(HILI, Vector2(-220, 0))
	dummy(h)
	player.mods["sword_extra_slash"] = 1.0
	player.weapon.charged_active = false
	player.weapon.index = 2
	player.weapon.attack_dir = Vector2.RIGHT
	var hp0: float = h.hp
	player.weapon.on_strike({}, 0, 0)
	check(h.hp < hp0, "Triple Edge: the 3rd sword hit adds an extra slash")


func new_run_room() -> void:
	if is_instance_valid(arena):
		arena.queue_free()
		await get_tree().process_frame
	get_tree().paused = false
	Engine.time_scale = 1.0
	arena = RUN_ROOM.instantiate()
	arena.transitions_enabled = false
	add_child(arena)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = arena.player
	player.aim_override = Vector2.RIGHT


func clear_room(timeout: float = 30.0) -> void:
	var waited := 0.0
	while waited < timeout and arena.phase != "cleared" and arena.phase != "victory":
		for pass_i in 2:
			for n in get_tree().get_nodes_in_group("enemies"):
				n.take_hit({"damage": 99999.0, "element": Element.Type.NONE})
		await secs(0.4)
		waited += 0.4


func find_screen(script: Script):
	for c in arena.get_children():
		if c.get_script() == script:
			return c
	return null


func _test_run_flow() -> void:
	GameState.selected_weapon_id = "sword"
	GameState.start_run(12345)
	var run = GameState.run
	check(run != null and run.active and run.depth == 0, "New Run starts a descent at chamber 1")
	await new_run_room()
	check(is_equal_approx(player.hp, run.stats.max_hp), "The descent starts at full HP")
	check(arena.doors.size() == run.exits().size() and arena.doors.size() >= 2, "Chamber 1 has %d exit doors" % arena.doors.size())
	var all_closed := true
	for d in arena.doors:
		all_closed = all_closed and not d.enabled
	check(all_closed, "Doors stay closed during combat")
	player.iframes = 999.0
	await secs(3.0)
	check(arena.alive > 0, "Chamber 1 spawns enemies")
	var mora0: int = run.mora
	await clear_room()
	check(arena.phase == "cleared", "Defeating every enemy clears the chamber")
	check(run.mora > mora0, "Enemies drop Mora (%d)" % run.mora)
	check(arena.reward_orb != null and arena.reward_orb.reward_kind == "blessing", "A blessing reward appears in chamber 1")
	arena.use(arena.reward_orb)
	await get_tree().process_frame
	var scr = find_screen(REWARD_SCREEN)
	check(scr != null and get_tree().paused, "Claiming opens the 3-card reward screen and pauses")
	await snapshot("qa_reward_screen")
	if scr != null:
		scr._choose(0)
	await get_tree().process_frame
	check(run.boons.size() == 1 and not get_tree().paused, "Choosing a card adds the blessing and resumes")
	var all_open := true
	for d in arena.doors:
		all_open = all_open and d.enabled
	check(all_open, "Doors open after the reward is claimed")
	await secs(0.5)
	await snapshot("qa_doors_open")
	arena.open_map()
	await get_tree().process_frame
	check(find_screen(MAP_SCREEN) != null and get_tree().paused, "Tab/M opens the room map")
	find_screen(MAP_SCREEN).close()
	await get_tree().process_frame
	check(not get_tree().paused, "Closing the map resumes the game")
	player.iframes = 0.0
	player.hp = 42.0
	var target_index: int = arena.doors[0].link_index
	arena.enter_door(target_index)
	check(run.depth == 1 and run.node_index == target_index and is_equal_approx(run.hp, 42.0), "Entering a door advances the descent and stores HP")
	await new_run_room()
	check(is_equal_approx(player.hp, 42.0), "HP carries over to the next chamber")
	check(player.mods == run.mods and run.boons.size() == 1, "Blessings carry over to the next chamber")
	arena.grant("mora", "")
	check(run.mora > mora0 + 60, "Mora rewards add Mora")
	var max0: float = run.stats.max_hp
	arena.grant("max_hp", "")
	check(is_equal_approx(run.stats.max_hp, max0 + 15.0), "Max HP reward adds 15 Max HP")


func _goto_node(type: String) -> bool:
	var run = GameState.run
	for d in run.map.size():
		for i in run.map[d].size():
			if str(run.map[d][i]["type"]) == type:
				run.depth = d
				run.node_index = i
				return true
	return false


func _test_room_types() -> void:
	GameState.start_run(777)
	var run = GameState.run
	run._set_type(2, 0, "treasure")
	# Healing
	check(_goto_node("healing"), "The map contains a healing chamber")
	await new_run_room()
	var fountain = null
	for it in arena.interactables:
		if it.kind == "fountain":
			fountain = it
	player.hp = 30.0
	arena.use(fountain)
	check(fountain != null and player.hp >= 30.0 + run.stats.max_hp * 0.39, "Statue of the Seven heals 40%% (%d HP)" % roundi(player.hp))
	check(arena.doors.size() > 0 and arena.doors[0].enabled, "Rest chambers open their doors immediately")
	# Shop
	check(_goto_node("shop"), "The map contains a shop")
	await new_run_room()
	var merchant = null
	for it in arena.interactables:
		if it.kind == "merchant":
			merchant = it
	run.mora = 200
	player.hp = 30.0
	arena.use(merchant)
	await get_tree().process_frame
	var shop = find_screen(SHOP_SCREEN)
	check(shop != null and get_tree().paused, "Marjorie's shop opens")
	await snapshot("qa_shop_screen")
	if shop != null:
		var first_click: bool = shop.try_buy(0)
		var second_click: bool = shop.try_buy(0)
		check(not first_click and second_click, "Purchases ask for confirmation first")
		check(run.mora == 155 and player.hp > 30.0, "Buying Sweet Madame spends 45 Mora and heals")
		check(not shop.try_buy(0) and not shop.try_buy(0), "Sold items can't be bought again")
		run.mora = 0
		check(not shop.try_buy(1) and not shop.try_buy(1), "Items can't be bought without enough Mora")
		shop._close()
	await get_tree().process_frame
	check(not get_tree().paused, "Leaving the shop resumes the game")
	# Treasure
	run.depth = 2
	run.node_index = 0
	await new_run_room()
	var chest = null
	for it in arena.interactables:
		if it.kind == "chest":
			chest = it
	var boons0: int = run.boons.size()
	arena.use(chest)
	await get_tree().process_frame
	var scr = find_screen(REWARD_SCREEN)
	check(scr != null, "The treasure chest offers artifacts")
	if scr != null:
		scr._choose(0)
	await get_tree().process_frame
	var got_artifact: bool = run.boons.size() == boons0 + 1 and str(BoonDB.find(str(run.boons[-1]["id"]))["provider"]) == "artifact"
	check(got_artifact, "Choosing from the chest adds an artifact")
	# Elite
	check(_goto_node("elite"), "The map contains an elite chamber")
	await new_run_room()
	check(arena.waves.size() == 2 and int(arena.node.get("rarity_bonus", 0)) == 1, "Elite chambers have 2 waves and better rewards")
	player.iframes = 999.0
	await secs(3.2)
	var scaled := true
	for n in get_tree().get_nodes_in_group("enemies"):
		scaled = scaled and n.max_hp > 60.0
	check(scaled, "Enemies get tougher deeper in the descent")
	await clear_room()


func _test_run_end() -> void:
	# Boss victory (quick path; the full boss fight is tested in _test_boss)
	GameState.start_run(99)
	var run = GameState.run
	run.depth = 8
	run.node_index = 0
	await new_run_room()
	check(arena.doors.is_empty() and arena.waves.size() == 1 and arena.waves[0].has("kenki"), "The final chamber holds Maguu Kenki and has no exits")
	player.iframes = 999.0
	await secs(3.4)
	await clear_room(60.0)
	check(arena.phase == "victory" and run.outcome == "victory" and not run.active, "Defeating Maguu Kenki completes the descent")
	var waited := 0.0
	while not get_tree().paused and waited < 6.0:
		await secs(0.25)
		waited += 0.25
	check(get_tree().paused, "The descent summary screen appears")
	get_tree().paused = false
	# Defeat
	GameState.start_run(5)
	run = GameState.run
	await new_run_room()
	player.iframes = 0.0
	player.take_damage(9999.0, player.global_position + Vector2(10, 0))
	waited = 0.0
	while not get_tree().paused and waited < 5.0:
		await secs(0.25)
		waited += 0.25
	check(run.outcome == "defeat" and get_tree().paused, "Dying ends the descent with a summary")
	get_tree().paused = false


func snapshot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("res://docs/" + shot_name + ".png")


# --------------------------------------------------------------------------
# Milestone 3 — elemental combat
# --------------------------------------------------------------------------
const PY := Element.Type.PYRO
const HY := Element.Type.HYDRO
const EL := Element.Type.ELECTRO
const CR := Element.Type.CRYO
const DE := Element.Type.DENDRO
const GE := Element.Type.GEO
const PH := Element.Type.NONE


func target(pos: Vector2, aura_elem: int = Element.Type.NONE):
	var e = await spawn(HILI, pos)
	dummy(e)
	if aura_elem != Element.Type.NONE:
		e.aura.element = aura_elem
		e.aura.gauge = 6.0
	return e


func hitp(e, mult: float, elem: int, tag: String = "other", stagger: float = 0.0) -> float:
	return player.deal_damage(e, mult, elem, Vector2.ZERO, stagger, 1.0, null, 0.0, tag)


func reset_reaction_arena() -> void:
	await clear_enemies()
	for c in get_tree().get_nodes_in_group("dendro_cores"):
		c.queue_free()
	for c in get_tree().get_nodes_in_group("crystal_shards"):
		c.queue_free()
	player.global_position = Vector2(-700, 300)
	player.mods.clear()
	player.stats.crit_rate = -1.0
	player.iframes = 999.0
	player.shield = 0.0
	await get_tree().physics_frame


func _test_reactions() -> void:
	GameState.selected_weapon_id = "sword"
	await new_arena()
	await reset_reaction_arena()
	# Vaporize / Melt — amplifying, strength depends on the order
	var plain = await target(Vector2(-400, -300))
	var a = await target(Vector2(-100, -300), HY)
	var b = await target(Vector2(200, -300), PY)
	var c = await target(Vector2(500, -300), CR)
	var dp := 0.0
	for i in 4:
		plain.aura.clear()
		dp += hitp(plain, 1.0, PY) / 4.0
	var d_vap_weak := hitp(a, 1.0, PY)
	var d_vap_strong := hitp(b, 1.0, HY)
	var d_melt := hitp(c, 1.0, PY)
	check(d_vap_weak / dp > 1.3 and d_vap_weak / dp < 1.75, "Vaporize (Pyro on Hydro) x1.5 (x%.2f)" % (d_vap_weak / dp))
	check(d_vap_strong / dp > 1.7, "Vaporize (Hydro on Pyro) x2 (x%.2f)" % (d_vap_strong / dp))
	check(d_melt / dp > 1.7, "Melt (Pyro on Cryo) x2 (x%.2f)" % (d_melt / dp))
	# Overloaded — explosion damages and knocks back neighbours
	await reset_reaction_arena()
	var o1 = await target(Vector2(0, -200), PY)
	var o2 = await target(Vector2(70, -200))
	var o2_pos: Vector2 = o2.global_position
	hitp(o1, 0.2, EL)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(o2.hp < 5000.0 and o2.global_position.distance_to(o2_pos) > 2.0, "Overloaded explodes and knocks enemies back")
	# Superconduct — shreds physical resistance
	await reset_reaction_arena()
	var s1 = await target(Vector2(0, -200), CR)
	var s2 = await target(Vector2(400, -200))
	var phys_before := 0.0
	for i in 4:
		phys_before += hitp(s2, 1.0, PH) / 4.0
	hitp(s1, 0.2, EL)
	var phys_after := 0.0
	for i in 4:
		phys_after += hitp(s1, 1.0, PH) / 4.0
	check(s1.shred_t > 5.0 and phys_after / phys_before > 1.25, "Superconduct: +40%% physical damage taken (x%.2f)" % (phys_after / phys_before))
	# Electro-Charged — ticks and chains to wet enemies
	await reset_reaction_arena()
	var e1 = await target(Vector2(0, -200), HY)
	var e2 = await target(Vector2(110, -200), HY)
	var e3 = await target(Vector2(600, -200), HY)
	hitp(e1, 0.1, EL)
	var e1_hp: float = e1.hp
	await secs(1.3)
	check(e1.ec_t > 0.0 or e1.hp < e1_hp, "Electro-Charged shocks the target over time")
	check(e2.hp < 5000.0 and is_equal_approx(e3.hp, 5000.0), "Electro-Charged chains to a nearby wet enemy only")
	# Frozen — immobilised, Shatter on a heavy hit
	await reset_reaction_arena()
	var f1 = await target(Vector2(0, -200), HY)
	hitp(f1, 0.1, CR)
	check(f1.is_frozen(), "Frozen: Hydro + Cryo freezes the enemy")
	var fpos: Vector2 = f1.global_position
	for i in 20:
		f1.apply_pull(Vector2(600, 0))
		await get_tree().physics_frame
	check(f1.global_position.distance_to(fpos) < 6.0, "Frozen enemies can't move")
	check(f1.aura.element == CR, "Frozen enemies carry Cryo (Swirl spreads it)")
	var hp_f: float = f1.hp
	var normal_hit := hitp(f1, 0.5, PH, "normal", 0.3)
	check(f1.is_frozen(), "Light hits don't break the ice")
	hp_f = f1.hp
	hitp(f1, 0.5, PH, "charged", 1.0)
	check(not f1.is_frozen() and hp_f - f1.hp > normal_hit * 2.0, "Heavy hits Shatter Frozen enemies for bonus damage")
	# Burning
	await reset_reaction_arena()
	var b1 = await target(Vector2(0, -200), DE)
	hitp(b1, 0.1, PY)
	var b_hp: float = b1.hp
	await secs(1.2)
	check(b1.burn_t > 0.0 and b1.hp < b_hp, "Burning: Dendro + Pyro burns over time")
	# Bloom → core → bursts by itself
	await reset_reaction_arena()
	var bl = await target(Vector2(0, -200), DE)
	hitp(bl, 0.1, HY)
	await get_tree().physics_frame
	check(get_tree().get_nodes_in_group("dendro_cores").size() == 1, "Bloom creates a Dendro Core")
	var bl_hp: float = bl.hp
	await secs(5.4)
	check(get_tree().get_nodes_in_group("dendro_cores").is_empty() and bl.hp < bl_hp, "Dendro Cores burst after 5 s and damage enemies")
	# Hyperbloom — Electro turns the core into a homing seed
	await reset_reaction_arena()
	var h1 = await target(Vector2(0, -200), DE)
	var h2 = await target(Vector2(500, -200))
	hitp(h1, 0.1, HY)
	await get_tree().physics_frame
	h1.aura.clear()
	var h2_hp: float = h2.hp
	hitp(h1, 0.1, EL)
	await secs(1.2)
	check(get_tree().get_nodes_in_group("dendro_cores").is_empty() and (h2.hp < h2_hp or h1.hp < 4990.0), "Hyperbloom: Electro launches the core at an enemy")
	# Burgeon — Pyro makes the core explode widely
	await reset_reaction_arena()
	var g1 = await target(Vector2(0, -200), DE)
	var g2 = await target(Vector2(120, -170))
	hitp(g1, 0.1, HY)
	await get_tree().physics_frame
	g1.aura.clear()
	var g2_hp: float = g2.hp
	hitp(g1, 0.1, PY)
	await get_tree().physics_frame
	check(get_tree().get_nodes_in_group("dendro_cores").is_empty() and g2.hp < g2_hp, "Burgeon: Pyro detonates the core in a wide blast")
	# Crystallize — shard → shield
	await reset_reaction_arena()
	var c1 = await target(Vector2(0, -200), PY)
	hitp(c1, 0.1, GE)
	await get_tree().physics_frame
	var shards := get_tree().get_nodes_in_group("crystal_shards")
	check(shards.size() == 1, "Crystallize drops a crystal shard")
	if shards.size() == 1:
		player.shield = 0.0
		player.global_position = shards[0].global_position
		await get_tree().physics_frame
		await get_tree().physics_frame
		check(player.shield > 10.0, "Picking up the shard grants a shield (%d)" % roundi(player.shield))
	# Reaction blessings
	await reset_reaction_arena()
	var r1 = await target(Vector2(-300, -200), HY)
	var r2 = await target(Vector2(300, -200), HY)
	var base_v := hitp(r1, 1.0, PY)
	player.mods["rx_vaporize"] = 100.0
	var boosted_v := hitp(r2, 1.0, PY)
	check(boosted_v / base_v > 1.6, "Reaction blessings boost reaction damage (x%.2f)" % (boosted_v / base_v))
	player.mods.clear()
	# Reaction counter in a descent
	GameState.start_run(321)
	var rs = GameState.run
	var k1 = await target(Vector2(0, 100), HY)
	hitp(k1, 0.1, PY)
	check(int(rs.reactions.get("Vaporize", 0)) == 1, "Reactions are counted for the run summary")
	GameState.run = null


func _test_elemental_blessings() -> void:
	await reset_reaction_arena()
	# Infusion: normal attacks also apply Pyro
	player.mods["pyro_normal"] = 40.0
	var i1 = await target(Vector2(0, -200))
	hitp(i1, 0.2, Element.Type.NONE, "normal")
	check(i1.aura.element == PY, "Infusion blessings add an element to attacks (Pyro on normal hits)")
	var i2 = await target(Vector2(400, -200), HY)
	var i2_hp: float = i2.hp
	hitp(i2, 0.2, Element.Type.NONE, "normal")
	var after_first: float = i2_hp - i2.hp
	i2.aura.element = HY
	i2.aura.gauge = 6.0
	var hp_mid: float = i2.hp
	hitp(i2, 0.2, Element.Type.NONE, "normal")
	check(after_first > hp_mid - i2.hp, "Infusions have a short cooldown per enemy")
	player.mods.clear()
	# Element damage bonus
	var j1 = await target(Vector2(-400, 100))
	var j_plain := 0.0
	for i in 4:
		j1.aura.clear()
		j_plain += hitp(j1, 1.0, PY) / 4.0
	player.mods["pyro_dmg"] = 50.0
	var j_boost := 0.0
	for i in 4:
		j1.aura.clear()
		j_boost += hitp(j1, 1.0, PY) / 4.0
	check(j_boost / j_plain > 1.35 and j_boost / j_plain < 1.65, "Elemental damage blessings (+50%% Pyro: x%.2f)" % (j_boost / j_plain))
	player.mods.clear()
	# Crit infusion (Fischl)
	player.mods["electro_crit"] = 50.0
	player.stats.crit_rate = 5.0
	var k = await target(Vector2(0, 300))
	hitp(k, 0.2, Element.Type.NONE, "normal")
	check(k.aura.element == EL, "Thundering Retribution: crits add Electro")
	player.stats.crit_rate = -1.0
	player.mods.clear()
	# Companions
	await reset_reaction_arena()
	player.global_position = Vector2(0, 200)
	player.mods["guoba"] = 50.0
	player.mods["oz"] = 40.0
	player.mods["rain_screen"] = 40.0
	player.spawn_companions()
	check(player.companions.size() == 3, "Guoba, Oz and Rain Screen join the Traveler")
	player.mods.clear()
	player.mods["guoba"] = 50.0
	player.spawn_companions()
	var gt = await target(Vector2(-120, 230))
	await secs(2.6)
	check(gt.hp < 5000.0 and gt.aura.element == PY, "Guoba breathes Pyro fire on nearby enemies")
	await clear_enemies()
	player.mods.clear()
	player.mods["oz"] = 40.0
	player.spawn_companions()
	var ot = await target(Vector2(350, -100))
	await secs(2.0)
	check(ot.hp < 5000.0 and ot.aura.element == EL, "Oz shoots Electro bolts at enemies")
	await clear_enemies()
	player.mods.clear()
	player.mods["rain_screen"] = 40.0
	player.spawn_companions()
	var orbit = null
	for c in player.companions:
		if c.kind == "rain_screen":
			orbit = c
	var rt = await target(Vector2(800, 400))
	var rt_hp: float = rt.hp
	if orbit != null:
		for i in 30:
			var sp: Vector2 = orbit.sword_positions()[0]
			rt.global_position = sp + Vector2(0, 30)
			await get_tree().physics_frame
	check(rt.hp < rt_hp, "Rain Screen swords cut enemies with Hydro")
	for c in player.companions:
		c.queue_free()
	player.companions.clear()
	player.mods.clear()
	# Dash blessings
	await reset_reaction_arena()
	player.global_position = Vector2(0, 200)
	player.mods["dash_lightning"] = 80.0
	var dl = await target(Vector2(300, 200))
	await secs(0.3)
	player.buf_dash = 0.15
	await secs(0.15)
	check(dl.aura.element == EL and dl.hp < 5000.0, "Midnight Phantasmagoria: dashing calls lightning")
	await reset_reaction_arena()
	player.global_position = Vector2(0, 200)
	player.mods["dash_dendro"] = 80.0
	var dd = await target(Vector2(40, 200))
	await secs(0.5)
	player.buf_dash = 0.15
	await secs(0.15)
	check(dd.hp < 5000.0 and dd.aura.element == DE, "Illusory Heart: dashing releases Dendro")
	player.mods.clear()
	# Blessing data for the new givers
	for p in ["xiangling", "fischl", "xingqiu", "nahida"]:
		check(BoonDB.pool("blessing", p, "").size() >= 6, "%s offers elemental blessings" % str(BoonDB.provider(p).get("name", p)))


func _test_elemental_enemies() -> void:
	await reset_reaction_arena()
	var names := {}
	var all_ok := true
	var x := -600.0
	for el in [PY, HY, EL, CR, DE]:
		var sl = await spawn(SLIME, Vector2(x, -250), {"slime_element": el})
		x += 260.0
		all_ok = all_ok and sl.aura.element == el and sl.aura.permanent
		names[str(sl.display_name)] = true
	check(all_ok and names.size() == 5, "5 elemental Slimes carry their element permanently")
	var hz_before := get_tree().get_nodes_in_group("hazards").size()
	var victim = get_tree().get_nodes_in_group("enemies")[0]
	var v_el: int = victim.slime_element
	victim.take_hit({"damage": 99999.0, "element": Element.Type.NONE})
	await get_tree().physics_frame
	var hz_after := get_tree().get_nodes_in_group("hazards")
	var made_puddle: bool = hz_after.size() == hz_before + 1 and hz_after[-1].element() == v_el
	check(made_puddle, "Slimes leave an elemental puddle when defeated")
	for h in get_tree().get_nodes_in_group("hazards"):
		h.queue_free()
	# Slime attack is telegraphed and lands
	await reset_reaction_arena()
	player.iframes = 0.0
	player.global_position = Vector2(0, 0)
	var atk = await spawn(SLIME, Vector2(150, 0), {"slime_element": HY})
	atk.cooldown = 0.0
	atk.move_speed = 0.0
	var saw_windup := false
	var hp0: float = player.hp
	for i in 150:
		await get_tree().physics_frame
		if atk.state == E_WINDUP:
			saw_windup = true
		if player.hp < hp0:
			break
	check(saw_windup and player.hp < hp0, "Slimes telegraph a leap slam before it lands")
	player.iframes = 999.0
	# Frozen enemies can't attack
	await reset_reaction_arena()
	player.global_position = Vector2(0, 0)
	var fz = await spawn(HILI, Vector2(80, 0))
	fz.freeze(2.0)
	fz.cooldown = 0.0
	var attacked := false
	for i in 60:
		await get_tree().physics_frame
		if fz.state == E_WINDUP or fz.state == E_ATTACK:
			attacked = true
	check(not attacked, "Frozen enemies can't start attacks")
	# Mage variants
	await reset_reaction_arena()
	var mc = await spawn(MAGE, Vector2(-300, -200), {"mage_element": CR})
	dummy(mc)
	check(str(mc.display_name) == "Cryo Abyss Mage" and mc.aura.element == CR, "Abyss Mage variants (Cryo Abyss Mage)")
	var sh0: float = mc.shield
	hitp(mc, 1.0, CR)
	check(is_equal_approx(mc.shield, sh0), "A Cryo shield is immune to Cryo")
	var sh1: float = mc.shield
	hitp(mc, 0.3, PY)
	var pyro_loss: float = sh1 - mc.shield
	var sh2: float = mc.shield
	hitp(mc, 0.3, Element.Type.ANEMO)
	var anemo_loss: float = sh2 - mc.shield
	check(pyro_loss > anemo_loss, "A Cryo shield is weakest to Pyro")
	var me = await spawn(MAGE, Vector2(300, -200), {"mage_element": EL})
	check(me.shield_mult_for(CR) > me.shield_mult_for(Element.Type.NONE), "An Electro shield is weak to Cryo")


func _test_hazards() -> void:
	await reset_reaction_arena()
	var puddle = HAZARD.new()
	puddle.kind = "puddle"
	puddle.radius = 120.0
	arena.hazard_root.add_child(puddle)
	puddle.global_position = Vector2(-300, -200)
	var w = await target(Vector2(-300, -200))
	await secs(0.3)
	check(w.aura.element == HY, "Hydro puddles make enemies Wet")
	w.take_hit({"damage": 99999.0, "element": Element.Type.NONE})
	# Vortex over a puddle absorbs Hydro
	player.global_position = Vector2(-300, 0)
	player.aim_override = Vector2(0, -1)
	player.skill_cd = 0.0
	player.buf_skill = 0.2
	await get_tree().physics_frame
	await get_tree().physics_frame
	var v = find_child_with_script(arena.world, VORTEX)
	if v != null:
		v.global_position = puddle.global_position
	await secs(0.15)
	check(v != null and v.absorbed == HY, "Palm Vortex over a puddle absorbs Hydro")
	player.aim_override = Vector2.RIGHT
	await secs(1.2)
	puddle.queue_free()
	# Frost slows the Traveler
	var frost = HAZARD.new()
	frost.kind = "frost"
	arena.hazard_root.add_child(frost)
	frost.global_position = Vector2(400, 200)
	player.global_position = Vector2(400, 200)
	await secs(0.1)
	check(player.move_speed() < player.stats.move_speed, "Frost patches slow the Traveler")
	frost.queue_free()
	# Embers burn the Traveler lightly
	var embers = HAZARD.new()
	embers.kind = "embers"
	arena.hazard_root.add_child(embers)
	embers.global_position = Vector2(-500, 300)
	player.global_position = Vector2(-500, 300)
	player.iframes = 0.0
	player.shield = 0.0
	player.hp = 100.0
	await secs(0.2)
	check(player.hp < 100.0 and player.hp > 90.0, "Embers burn the Traveler lightly")
	embers.queue_free()
	player.global_position = Vector2(0, 300)
	# Pylon: telegraph, then shock
	var pylon = HAZARD.new()
	pylon.kind = "pylon"
	pylon.radius = 150.0
	arena.hazard_root.add_child(pylon)
	pylon.global_position = Vector2(500, -250)
	pylon._phase = "idle"
	pylon._cycle = 0.05
	var pz = await target(Vector2(520, -250))
	var warned := false
	for i in 120:
		await get_tree().physics_frame
		if pylon._phase == "warn":
			warned = true
		if pz.hp < 5000.0:
			break
	check(warned and pz.hp < 5000.0 and pz.aura.element == EL, "Electro pylons warn, then shock everything nearby")
	pylon.queue_free()
	await get_tree().physics_frame
	await _reaction_showcase()


## Visual snapshot: hazards, statuses, companions, a core and a shard.
func _reaction_showcase() -> void:
	await reset_reaction_arena()
	player.global_position = Vector2(0, 150)
	arena.camera.global_position = player.global_position
	for spec in [["puddle", Vector2(-330, 60)], ["embers", Vector2(330, 60)], ["pylon", Vector2(0, -170)], ["grass", Vector2(-330, 300)], ["frost", Vector2(330, 300)]]:
		var hz = HAZARD.new()
		hz.kind = spec[0]
		hz.radius = 95.0
		arena.hazard_root.add_child(hz)
		hz.global_position = spec[1]
	var fz = await target(Vector2(-200, -40), HY)
	var bn = await target(Vector2(200, -40), DE)
	var ec = await target(Vector2(-90, 300), HY)
	await spawn(SLIME, Vector2(160, 290), {"slime_element": EL})
	await spawn(MAGE, Vector2(420, -120), {"mage_element": HY})
	var bl = await target(Vector2(-450, 180), DE)
	var cr = await target(Vector2(450, 220), PY)
	player.mods["guoba"] = 1.0
	player.mods["oz"] = 1.0
	player.mods["rain_screen"] = 1.0
	player.spawn_companions()
	hitp(fz, 0.1, CR)
	hitp(bn, 0.1, PY)
	hitp(ec, 0.1, EL)
	hitp(bl, 0.1, HY)
	hitp(cr, 0.1, GE)
	await secs(0.3)
	await snapshot("qa_reactions")
	for c in player.companions:
		c.queue_free()
	player.companions.clear()
	player.mods.clear()
	for h in get_tree().get_nodes_in_group("hazards"):
		h.queue_free()


func _test_elemental_chambers() -> void:
	var missing := 0
	for seed_value in 20:
		var r := RunState.new()
		r.setup("sword", _base_stats(), seed_value)
		for row in r.map:
			for nd in row:
				if not RunState.CHAMBER_ELEMENTS.has(str(nd.get("element", ""))):
					missing += 1
	check(missing == 0, "Every chamber on the map has an elemental theme")
	GameState.selected_weapon_id = "sword"
	GameState.start_run(2024)
	var run = GameState.run
	run.depth = 4
	run.node_index = 0
	run.map[4][0]["type"] = "combat"
	run.map[4][0]["element"] = "electro"
	await new_run_room()
	var has_slime := false
	for wv in arena.waves:
		for kname in wv:
			if str(kname) == "slime_electro":
				has_slime = true
	check(has_slime, "Chamber waves include slimes of the chamber's element")
	check(arena.hazards.size() == 3, "Deep chambers place 3 elemental hazards (%d)" % arena.hazards.size())
	var reacts := true
	for hz in arena.hazards:
		reacts = reacts and hz.element() != EL
	check(reacts, "Hazards use an element that reacts with the chamber's enemies")
	player.iframes = 999.0
	await secs(3.6)
	var kinds := {}
	for n in get_tree().get_nodes_in_group("enemies"):
		kinds[str(n.display_name)] = true
	check(kinds.has("Electro Slime"), "Electro Slimes spawn in an Electro chamber")
	await snapshot("qa_elemental_chamber")
	await clear_room()
	check(arena.phase == "cleared", "Elemental chambers can be cleared")
	GameState.run = null


# --------------------------------------------------------------------------
# Milestone 4 — Maguu Kenki and the complete run
# --------------------------------------------------------------------------
const E_CHASE := 1
const E_RECOVER := 4
const SUMMARY := preload("res://scripts/ui/run_summary.gd")


func _boss_idle(b) -> void:
	b.cooldown = 999.0
	for i in 400:
		if not is_instance_valid(b):
			return
		if b.state == E_CHASE and b.transitioning <= 0.0 and b.broken_t <= 0.0 and b.frozen_t <= 0.0:
			return
		await get_tree().physics_frame


## Forces one boss attack with the Traveler at `ppos`. Returns whether the
## wind-up (telegraph) was shown and whether the Traveler was hit.
func boss_attack(b, pat: String, offset: Vector2, extra_wait: float = 0.0, from_center: bool = false) -> Dictionary:
	await _boss_idle(b)
	var center: Vector2 = arena.get_bounds().get_center()
	if not from_center:
		b.global_position = center + Vector2(-250, 0)
	var origin: Vector2 = center if from_center else b.global_position
	player.global_position = origin + offset
	player.knock = Vector2.ZERO
	player.hp = player.stats.max_hp
	player.shield = 0.0
	player.slow_t = 0.0
	player.iframes = 0.0
	var hp0: float = player.hp
	b.forced_pattern = pat
	b.cooldown = 0.0
	var saw := false
	var vulnerable_seen := false
	for i in 360:
		await get_tree().physics_frame
		if not is_instance_valid(b):
			break
		if b.state == E_WINDUP and b.pattern == pat:
			saw = true
			if b.vulnerable:
				vulnerable_seen = true
		if saw and b.state == E_CHASE:
			break
	if is_instance_valid(b):
		b.cooldown = 999.0
	if extra_wait > 0.0:
		await secs(extra_wait)
	var out := {"windup": saw, "hit": player.hp < hp0, "chilled": player.slow_t > 0.0, "vulnerable": vulnerable_seen}
	player.iframes = 999.0
	return out


func _test_boss() -> void:
	GameState.selected_weapon_id = "sword"
	GameState.start_run(4242)
	var run = GameState.run
	run.depth = 8
	run.node_index = 0
	await new_run_room()
	check(str(arena.node.get("type", "")) == "boss" and arena.get_title_text().contains("KENKI'S SHRINE"), "The boss chamber uses its own arena (Kenki's Shrine)")
	player.iframes = 999.0
	player.stats.crit_rate = -1.0
	await secs(3.6)
	var b = arena.boss
	check(is_instance_valid(b) and str(b.display_name) == "Maguu Kenki", "Maguu Kenki appears")
	if not is_instance_valid(b):
		return
	check(is_equal_approx(b.max_hp, 2600.0), "The boss is not scaled by chamber depth")
	check(arena.hud._boss() != null, "The HUD shows the boss health bar")
	b.move_speed = 0.0
	for h in arena.hazards:
		h.queue_free()
	await _boss_idle(b)
	# Phase 1 patterns
	var r := await boss_attack(b, "slash3", Vector2(130, 0))
	check(r["windup"] and r["hit"], "Kenki Combo: telegraphed slashes hit a Traveler in front")
	r = await boss_attack(b, "slash3", Vector2(650, 0))
	check(r["windup"] and not r["hit"], "Kenki Combo misses a Traveler who keeps distance")
	r = await boss_attack(b, "dash", Vector2(420, 0))
	check(r["windup"] and r["hit"], "Gale Dash: a line telegraph, then a dash that hits")
	r = await boss_attack(b, "wind_burst", Vector2(160, 40))
	check(r["windup"] and r["hit"], "Wind Burst hits everything around him")
	r = await boss_attack(b, "wind_burst", Vector2(420, 40))
	check(not r["hit"], "Wind Burst can be avoided by leaving the circle")
	# Phase 2 / 3 patterns (forced in any phase)
	r = await boss_attack(b, "cryo_wave", Vector2(380, 0), 0.6)
	check(r["windup"] and r["hit"] and r["chilled"], "Frost Crescents hit and chill (slow) the Traveler")
	r = await boss_attack(b, "clones", Vector2(300, 150), 0.1)
	check(get_tree().get_nodes_in_group("kenki_clones").size() == 2, "Shadow Clones: two clones appear")
	await secs(1.7)
	check(player.hp < player.stats.max_hp, "Shadow Clones dash through the Traveler")
	check(get_tree().get_nodes_in_group("kenki_clones").is_empty(), "Shadow Clones vanish after their dash")
	player.iframes = 0.0
	player.hp = player.stats.max_hp
	r = await boss_attack(b, "frostfall", Vector2(260, 100), 0.1)
	check(get_tree().get_nodes_in_group("boss_strikes").size() > 0 or r["hit"], "Frostfall: Cryo strikes rain around the Traveler")
	await secs(1.6)
	var frost := 0
	for h in get_tree().get_nodes_in_group("hazards"):
		if h.kind == "frost":
			frost += 1
	check(frost >= 3, "Frostfall leaves frost patches (%d)" % frost)
	r = await boss_attack(b, "finisher", Vector2(0, 120), 0.0, true)
	check(r["windup"] and r["vulnerable"] and not r["hit"], "Kenki's Judgment: standing close to him is safe (and he is vulnerable)")
	r = await boss_attack(b, "finisher", Vector2(0, 470), 0.0, true)
	check(r["hit"], "Kenki's Judgment hits a Traveler who stays far away")
	# Elemental exploitation
	await _boss_idle(b)
	b.freeze(2.6)
	check(b.frozen_t > 0.5 and b.frozen_t < 1.3, "Maguu Kenki resists Frozen (shorter freeze)")
	b.frozen_t = 0.0
	await _boss_idle(b)
	var normal := hitp(b, 1.0, PH, "normal")
	b.poise_gauge = 5.0
	hitp(b, 1.0, PH, "charged", 1.0)
	check(b.broken_t > 0.0 and b.state == E_STAGGER, "Breaking his poise stuns Maguu Kenki")
	var broken_hit := hitp(b, 1.0, PH, "normal")
	check(broken_hit / normal > 1.15, "A poise-broken Kenki takes extra damage (x%.2f)" % (broken_hit / normal))
	await _boss_idle(b)
	b.poise_gauge = b.poise_max
	var p_plain: float = b.poise_gauge
	b.take_hit({"damage": 50.0, "element": PH})
	var plain_wear: float = p_plain - b.poise_gauge
	var p_rx: float = b.poise_gauge
	b.take_hit({"damage": 50.0, "element": PH, "is_reaction": true})
	var rx_wear: float = p_rx - b.poise_gauge
	check(rx_wear > plain_wear * 2.0, "Reactions wear down his poise much faster")
	# Visual: the finisher telegraph with the boss bar
	await _boss_idle(b)
	player.global_position = arena.get_bounds().get_center() + Vector2(120, 330)
	b.forced_pattern = "finisher"
	b.cooldown = 0.0
	await secs(1.3)
	await snapshot("qa_boss_finisher")
	await secs(1.6)
	# Phases
	await _boss_idle(b)
	b.hp = b.max_hp * 0.7
	b.take_hit({"damage": 99999.0, "element": PH})
	check(b.phase == 2 and is_equal_approx(b.hp, b.max_hp * 0.66), "Phase 2 begins at 66% HP — damage can't skip it")
	var hp_lock: float = b.hp
	b.take_hit({"damage": 500.0, "element": PH})
	check(is_equal_approx(b.hp, hp_lock), "He is immune while changing phase")
	await secs(2.0)
	b.take_hit({"damage": 99999.0, "element": PH})
	check(b.phase == 3 and is_equal_approx(b.hp, b.max_hp * 0.33), "Phase 3 begins at 33% HP")
	check(b._finisher_due, "Phase 3 opens with Kenki's Judgment")
	await secs(2.0)
	# Kill him: the descent is complete
	var sg0 := int(GameState.progress.get("starglitter", 0))
	var bd0 := int(GameState.progress.get("bosses_defeated", 0))
	for i in 20:
		if not is_instance_valid(b) or not b.is_targetable():
			break
		b.take_hit({"damage": 99999.0, "element": PH})
		await secs(0.3)
	var waited := 0.0
	while arena._summary == null and waited < 8.0:
		await secs(0.25)
		waited += 0.25
	var sm = arena._summary
	check(arena.phase == "victory" and run.outcome == "victory", "Defeating Maguu Kenki wins the descent")
	check(sm != null and sm.victory and get_tree().paused, "The Victory screen appears")
	if sm != null:
		var txt: String = sm.all_text()
		check(txt.contains("DESCENT COMPLETE") and txt.contains("Damage dealt") and txt.contains("Boss fight"), "The Victory screen lists the run statistics")
	await snapshot("qa_victory_screen")
	check(int(GameState.progress.get("starglitter", 0)) > sg0 + 99, "Victory awards Starglitter")
	check(int(GameState.progress.get("bosses_defeated", 0)) == bd0 + 1, "Boss defeats are recorded")
	check(run.damage_dealt > 0.0 and run.damage_taken > 0.0 and run.best_hit > 0.0 and run.mora_earned >= 150, "Run statistics are tracked (dealt, taken, best hit, Mora)")
	check(arena.hud._boss() == null, "The boss bar disappears after his defeat")
	get_tree().paused = false
	GameState.run = null


func _test_run_summary() -> void:
	GameState.start_run(808)
	var run = GameState.run
	await new_run_room()
	player.iframes = 0.0
	var sg0 := int(GameState.progress.get("starglitter", 0))
	player.take_damage(9999.0, player.global_position + Vector2(10, 0), Element.Type.NONE, "Test Hilichurl")
	var waited := 0.0
	while arena._summary == null and waited < 5.0:
		await secs(0.25)
		waited += 0.25
	var sm = arena._summary
	check(sm != null and not sm.victory and get_tree().paused, "The Game Over screen appears when the Traveler falls")
	if sm != null:
		var txt: String = sm.all_text()
		check(txt.contains("FALLEN") and txt.contains("Slain by Test Hilichurl in Chamber 1"), "Game Over names who defeated you and where")
	check(int(GameState.progress.get("starglitter", 0)) >= sg0, "Defeat still keeps earned Starglitter")
	await snapshot("qa_game_over")
	get_tree().paused = false
	GameState.run = null


# --------------------------------------------------------------------------
# Milestone 5 — hub, meta progression, save/load, Geo, events
# --------------------------------------------------------------------------
const HUB := preload("res://scenes/hub/hub.tscn")
const DIALOGUE := preload("res://scripts/ui/dialogue_box.gd")
const META_SHOP := preload("res://scripts/ui/meta_shop_screen.gd")
const RECORDS := preload("res://scripts/ui/records_screen.gd")
const STARFELL := preload("res://scripts/combat/starfell_sword.gd")
const WAKE := preload("res://scripts/combat/wake_of_earth.gd")


func fresh_progress() -> void:
	GameState.progress = GameState.default_progress.duplicate(true)
	GameState.selected_element = Element.Type.ANEMO


func _test_meta() -> void:
	fresh_progress()
	check(not GameState.buy_upgrade("vitality"), "Upgrades can't be bought without Starglitter")
	GameState.progress["starglitter"] = 2000
	for i in 5:
		GameState.buy_upgrade("vitality")
	check(GameState.upgrade_rank("vitality") == 5 and not GameState.buy_upgrade("vitality"), "Upgrades stop at their max rank")
	check(GameState.starglitter() == 1550, "Upgrade costs rise with each rank (450 spent)")
	for id in ["might", "fortune", "fortune", "recovery", "mastery", "favor", "favor", "grace", "swiftness"]:
		GameState.buy_upgrade(id)
	var base := load(GameState.BASE_STATS_PATH) as PlayerStats
	GameState.selected_weapon_id = "sword"
	GameState.start_run(11)
	var r = GameState.run
	check(is_equal_approx(r.stats.max_hp, base.max_hp + 50.0) and is_equal_approx(r.hp, r.stats.max_hp), "Vitality: +50 Max HP at rank 5")
	check(is_equal_approx(r.stats.attack, base.attack * 1.05), "Dandelion Might: +5% ATK")
	check(is_equal_approx(r.stats.dash_cooldown, base.dash_cooldown * 0.92), "Windborne Steps: shorter dash cooldown")
	check(r.mora == 60, "Guild Stipend: start with 60 Mora")
	check(is_equal_approx(float(r.mods.get("chamber_heal", 0.0)), 4.0), "Dandelion Tea: heal after each chamber")
	check(is_equal_approx(r.stats.reaction_bonus, base.reaction_bonus + 0.08), "Elemental Insight: +8% reaction damage")
	check(r.rarity_luck == 2 and r.revives == 1, "Archon's Favor and Statue's Grace carry into the descent")
	# Rarity luck raises the average rarity
	var plain := RunState.new()
	plain.setup("sword", base, 5)
	var lucky := RunState.new()
	lucky.setup("sword", base, 5)
	lucky.rarity_luck = 8
	var sum_plain := 0
	var sum_lucky := 0
	for i in 400:
		sum_plain += plain._roll_rarity(0)
		sum_lucky += lucky._roll_rarity(0)
	check(sum_lucky > sum_plain, "Archon's Favor makes rarer blessings more likely (%d vs %d)" % [sum_lucky, sum_plain])
	# Save / load round trip
	GameState.save_progress()
	GameState.save_progress()
	GameState.progress["upgrades"] = {}
	GameState.progress["starglitter"] = 0
	GameState.load_progress()
	check(GameState.upgrade_rank("vitality") == 5 and GameState.starglitter() > 0, "Permanent upgrades and Starglitter are saved and loaded")
	# Corrupted save → the backup copy is used
	var f := FileAccess.open(GameState.PROGRESS_PATH, FileAccess.WRITE)
	f.store_string("this is not a save file [[[")
	f.close()
	GameState.progress["upgrades"] = {}
	GameState.load_progress()
	check(GameState.upgrade_rank("vitality") == 5, "A corrupted save is recovered from the backup")
	# Both corrupted → keep going with what we have, no crash
	for path in [GameState.PROGRESS_PATH, GameState.PROGRESS_BACKUP_PATH]:
		var g := FileAccess.open(path, FileAccess.WRITE)
		g.store_string("@@@")
		g.close()
	GameState.progress["starglitter"] = 77
	GameState.load_progress()
	check(GameState.starglitter() == 77, "Missing or broken saves never crash the game")
	# Wrong value types are ignored
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "starglitter", "lots")
	cfg.set_value("progress", "upgrades", {"vitality": 99, "fake": 3})
	cfg.save(GameState.PROGRESS_PATH)
	GameState.load_progress()
	check(GameState.starglitter() == 77 and GameState.upgrade_rank("vitality") == 5 and GameState.upgrade_rank("fake") == 0, "Damaged values in a save are clamped or ignored")
	# Statue's Grace
	GameState.run = null
	fresh_progress()
	GameState.progress["upgrades"] = {"grace": 1}
	GameState.start_run(31)
	await new_run_room()
	player.iframes = 0.0
	player.take_damage(9999.0, player.global_position + Vector2(10, 0))
	check(not player.is_dead() and is_equal_approx(player.hp, player.stats.max_hp * 0.5) and GameState.run.revives == 0, "Statue's Grace: rise again once with 50% HP")
	player.iframes = 0.0
	player.take_damage(9999.0, player.global_position + Vector2(10, 0))
	check(player.is_dead(), "Statue's Grace works only once per descent")
	await secs(1.5)
	get_tree().paused = false
	# Chamber heal
	fresh_progress()
	GameState.progress["upgrades"] = {"recovery": 2}
	GameState.start_run(32)
	await new_run_room()
	player.iframes = 999.0
	player.hp = 40.0
	await secs(2.0)
	await clear_room()
	check(player.hp > 40.0 + player.stats.max_hp * 0.07, "Dandelion Tea heals after a chamber is cleared")
	# Unlock gating
	GameState.run = null
	fresh_progress()
	var leaked := 0
	for seed_value in 25:
		var rs := RunState.new()
		rs.setup("sword", base, seed_value)
		for row in rs.map:
			for nd in row:
				var pv := str(nd.get("provider", ""))
				if pv != "" and not MetaDB.BASE_GIVERS.has(pv):
					leaked += 1
	check(leaked == 0, "Locked blessing givers never appear on the map")
	var art_leak := 0
	var ra := RunState.new()
	ra.setup("sword", base, 3)
	for i in 30:
		for o in ra.roll_offers("artifact", ""):
			if not MetaDB.BASE_ARTIFACTS.has(str(o["id"])):
				art_leak += 1
	check(art_leak == 0, "Locked artifacts are never offered")
	check(not GameState.buy_unlock("giver_xiangling"), "Unlocks need enough Starglitter")
	GameState.progress["starglitter"] = 500
	check(GameState.buy_unlock("giver_xiangling") and RunState.available_providers().has("xiangling"), "Lisa's archives unlock new blessing givers")
	check(not GameState.buy_unlock("giver_xiangling"), "An unlock can't be bought twice")
	check(not GameState.select_element("geo") and not GameState.is_element_available("geo"), "Geo starts locked")
	GameState.record_boss_defeat(90.0)
	check(GameState.is_element_available("geo") and GameState.select_element("geo") and GameState.selected_element == Element.Type.GEO, "Defeating Maguu Kenki awakens the Geo Traveler")
	fresh_progress()


func _test_geo() -> void:
	fresh_progress()
	GameState.progress["unlocks"] = ["element_geo"]
	GameState.select_element("geo")
	GameState.selected_weapon_id = "sword"
	await new_arena()
	check(player.current_element == Element.Type.GEO, "The Traveler uses the selected element (Geo)")
	player.global_position = Vector2(-200, 0)
	player.aim_override = Vector2.RIGHT
	var t1 = await target(Vector2(-90, 0), PY)
	player.skill_cd = 0.0
	player.buf_skill = 0.2
	await secs(0.6)
	var cons := get_tree().get_nodes_in_group("geo_constructs")
	check(cons.size() == 1 and t1.hp < 5000.0, "Starfell Sword: a meteor hits and leaves a stone construct")
	check(get_tree().get_nodes_in_group("crystal_shards").size() >= 1, "Geo on an aura Crystallizes (shield shard)")
	var solid := false
	if cons.size() == 1:
		for c in cons[0].get_children():
			solid = solid or c is StaticBody2D
	check(solid, "The construct is solid (blocks movement)")
	await secs(1.0)
	var hp_before: float = t1.hp
	player.energy = player.stats.burst_cost
	player.buf_burst = 0.2
	await secs(0.2)
	check(get_tree().get_nodes_in_group("geo_constructs").is_empty(), "Wake of Earth shatters the constructs")
	await secs(2.2)
	check(hp_before - t1.hp > 0.0, "Wake of Earth's shockwaves damage nearby enemies")
	await snapshot("qa_geo")
	fresh_progress()


func _test_events() -> void:
	var found := 0
	for seed_value in 20:
		var rs := RunState.new()
		rs.setup("sword", load(GameState.BASE_STATS_PATH), seed_value)
		for nd in rs.map[2]:
			if str(nd["type"]) == "event" and RunState.EVENT_NPCS.has(str(nd.get("npc", ""))):
				found += 1
	check(found == 20, "Every descent has an NPC encounter in chamber 3")
	fresh_progress()
	GameState.start_run(400)
	var run = GameState.run
	run.depth = 2
	run.node_index = 0
	run._set_type(2, 0, "event")
	run.map[2][0]["npc"] = "venti"
	check(RewardIcons.node_name(run.map[2][0]) == "Encounter: Venti", "Encounters show who is waiting on the map")
	await new_run_room()
	var guest = null
	for it in arena.interactables:
		if it.kind == "npc":
			guest = it
	check(guest != null and arena.doors.size() > 0 and not arena.doors[0].enabled, "The encounter guest waits; doors stay closed until you choose")
	player.hp = 30.0
	arena.use(guest)
	await get_tree().process_frame
	check(arena.event_box != null and arena.event_box.choices.size() == 2, "Talking opens a dialogue with two choices")
	await snapshot("qa_event")
	if arena.event_box != null:
		arena.event_box.choose("song")
	await get_tree().process_frame
	check(player.hp > 30.0 + run.stats.max_hp * 0.3 and arena.doors[0].enabled, "Venti's ballad heals, then the doors open")
	# Furina's wager changes Mora either way
	run.depth = 2
	run.node_index = 1
	run._set_type(2, 1, "event")
	run.map[2][1]["npc"] = "furina"
	run.mora = 100
	await new_run_room()
	arena.start_event("furina")
	await get_tree().process_frame
	arena.event_box.choose("wager")
	await get_tree().process_frame
	check(run.mora == 200 or run.mora == 50, "Furina's wager doubles or halves your Mora (%d)" % run.mora)
	# Bennett's risky shortcut: lose HP, get a blessing choice
	arena.start_event("bennett")
	await get_tree().process_frame
	player.hp = 80.0
	arena.event_box.choose("risk")
	await get_tree().process_frame
	check(is_equal_approx(player.hp, 60.0) and find_screen(REWARD_SCREEN) != null, "Bennett's shortcut costs HP and offers an Epic+ blessing")
	var scr = find_screen(REWARD_SCREEN)
	var all_epic := true
	if scr != null:
		for o in scr._offers:
			all_epic = all_epic and int(o["rarity"]) >= 2
		scr._choose(0)
	check(all_epic, "Bennett's blessings are at least Epic")
	await get_tree().process_frame
	get_tree().paused = false
	# Abandoning keeps Starglitter and records the run
	var sg0 := GameState.starglitter()
	run.rooms_cleared = 3
	arena.abandon()
	await get_tree().process_frame
	check(arena._summary != null and arena._summary.all_text().contains("your own decision"), "Abandoning a descent shows the summary")
	check(GameState.starglitter() > sg0 and (GameState.progress["run_history"] as Array).size() >= 1, "Abandoning still keeps Starglitter and records the run")
	var has_return := false
	if arena._summary != null:
		for n in arena._summary.find_children("*", "Button", true, false):
			has_return = has_return or (n as Button).text == "Return to Mondstadt"
	check(has_return, "The summary leads back to Mondstadt")
	get_tree().paused = false
	GameState.run = null
	fresh_progress()


func new_hub() -> void:
	if is_instance_valid(arena):
		arena.queue_free()
		await get_tree().process_frame
	get_tree().paused = false
	arena = HUB.instantiate()
	arena.transitions_enabled = false
	add_child(arena)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = arena.player


func _station(h, kind: String, npc: String = ""):
	for s in h.stations:
		if s.kind == kind and (npc == "" or s.npc_id == npc):
			return s
	return null


func _finish_dialogue(box) -> void:
	for i in 40:
		if not is_instance_valid(box) or box._choice_box.visible:
			return
		box.advance()
		await get_tree().process_frame


func _test_hub() -> void:
	fresh_progress()
	await new_hub()
	var hub = arena
	check(is_instance_valid(player) and not player.combat_enabled, "Mondstadt hub loads; the Traveler walks but can't attack")
	var ok_all := true
	for spec in [["statue", ""], ["gate", ""], ["npc", "venti"], ["npc", "katheryne"], ["npc", "lisa"], ["npc", "amber"]]:
		ok_all = ok_all and _station(hub, spec[0], spec[1]) != null
	check(ok_all, "Hub has the Statue, the Domain Gate, Venti, Katheryne, Lisa and Amber")
	var ev := InputEventAction.new()
	ev.action = "attack"
	ev.pressed = true
	player._unhandled_input(ev)
	check(player.buf_attack <= 0.0, "Attacks are disabled in the hub")
	var p0: Vector2 = player.global_position
	Input.action_press("move_up")
	await secs(0.3)
	Input.action_release("move_up")
	check(player.global_position.y < p0.y - 40.0, "The Traveler can walk around Mondstadt")
	await snapshot("qa_hub")
	# Statue of the Seven
	GameState.progress["starglitter"] = 200
	var statue = _station(hub, "statue")
	player.global_position = statue.global_position + Vector2(0, 130)
	await get_tree().process_frame
	await get_tree().process_frame
	check(hub.focus == statue, "Walking up to the Statue shows its prompt")
	hub.use(statue)
	await get_tree().process_frame
	var shop = hub.ui
	check(shop != null and shop.get_script() == META_SHOP and shop.mode == "upgrades", "The Statue opens the upgrade screen")
	if shop != null:
		var first: bool = shop.try_buy(0)
		var second: bool = shop.try_buy(0)
		check(not first and second and GameState.upgrade_rank("vitality") == 1, "Upgrades need a confirm click, then apply")
		await snapshot("qa_upgrades")
		shop._close()
	await get_tree().process_frame
	check(hub.ui == null and hub.evolution()["flowers"] == 3, "Buying an upgrade makes flowers bloom in the plaza")
	# Venti — story dialogue
	hub.talk("venti")
	await get_tree().process_frame
	var box = hub.ui
	check(box != null and box.get_script() == DIALOGUE and hub.last_dialogue_id == "venti_intro", "Venti tells the story on the first visit")
	check(player.input_locked, "The Traveler can't walk away mid-conversation")
	await snapshot("qa_hub_dialogue")
	await _finish_dialogue(box)
	await get_tree().process_frame
	check(hub.ui == null and (GameState.progress["dialogue_seen"] as Array).has("venti_intro"), "Finished conversations are remembered")
	check(hub.pick_conversation("venti").get("id", "") == "", "Afterwards Venti uses idle lines")
	GameState.progress["deaths"] = 1
	check(hub.pick_conversation("venti").get("id", "") == "venti_first_fall", "New conversations appear as you progress (after a fall)")
	# Katheryne → records
	hub.talk("katheryne")
	await get_tree().process_frame
	await _finish_dialogue(hub.ui)
	await get_tree().process_frame
	check(hub.ui != null and hub.ui.get_script() == RECORDS, "Katheryne shows the records board")
	if hub.ui != null:
		check(str(hub.ui.lines[0][0]) == "Descents started", "Records list lifetime statistics")
		hub.ui._close()
	await get_tree().process_frame
	# Lisa → archives
	hub.talk("lisa")
	await get_tree().process_frame
	await _finish_dialogue(hub.ui)
	await get_tree().process_frame
	check(hub.ui != null and hub.ui.get_script() == META_SHOP and hub.ui.mode == "archives", "Lisa opens the archives (unlocks)")
	if hub.ui != null:
		hub.ui._close()
	await get_tree().process_frame
	# Amber → choice
	hub.talk("amber")
	await get_tree().process_frame
	var abox = hub.ui
	await _finish_dialogue(abox)
	check(is_instance_valid(abox) and abox.choices.size() == 2, "Amber offers the training grounds")
	if is_instance_valid(abox):
		abox.choose("stay")
	await get_tree().process_frame
	# Domain Gate
	hub.open_gate()
	await get_tree().process_frame
	var panel = hub._weapon_panel
	check(panel != null and panel.visible and panel._element_buttons.has("geo") and panel._element_buttons["geo"].disabled, "The Domain Gate offers weapons and elements (Geo locked)")
	hub.begin_descent()
	check(GameState.run != null and GameState.run.active and int(GameState.progress["runs_started"]) == 1, "The Domain Gate starts a descent")
	GameState.run = null
	# The plaza evolves
	GameState.progress["runs_started"] = 4
	GameState.progress["bosses_defeated"] = 1
	GameState.progress["unlocks"] = ["giver_fischl"]
	await new_hub()
	var evo: Dictionary = arena.evolution()
	check(evo["lanterns"] == 4 and evo["banners"] and evo["trophy"] and evo["library"], "Mondstadt changes as you progress (lanterns, banners, trophy, library)")
	check(_station(arena, "gate").golden, "The Domain Gate turns golden after defeating Maguu Kenki")
	await snapshot("qa_hub_evolved")
	arena.queue_free()
	await get_tree().process_frame
	fresh_progress()


## Interactive dialogue: hub topic menus (data, conditions, menu loop,
## goodbye, Esc, station functions) and encounter opening variants.
func _test_dialogue_topics() -> void:
	# --- Data ---
	var f := FileAccess.open("res://data/dialogue/hub.json", FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text()) if f != null else null
	check(typeof(data) == TYPE_DICTIONARY, "hub.json parses")
	var lines_ok := true
	var counts_ok := true
	var ids_ok := true
	var known := {}
	for npc in ["venti", "katheryne", "lisa", "amber"]:
		var d: Dictionary = data.get(npc, {}) if typeof(data) == TYPE_DICTIONARY else {}
		var talks: Array = d.get("talks", [])
		var topics: Array = d.get("topics", [])
		var idle: Array = d.get("idle", [])
		counts_ok = counts_ok and talks.size() >= 4 and topics.size() >= 3 and topics.size() <= 5 and idle.size() >= 5
		for entry in talks + topics:
			var ls = entry.get("lines", [])
			lines_ok = lines_ok and typeof(ls) == TYPE_ARRAY and not (ls as Array).is_empty()
			if typeof(ls) == TYPE_ARRAY:
				for l in ls:
					lines_ok = lines_ok and str(l).strip_edges() != ""
			var id := str(entry.get("id", ""))
			ids_ok = ids_ok and id != "" and id != "bye" and not known.has(id)
			known[id] = true
		for t in topics:
			lines_ok = lines_ok and str(t.get("text", "")) != ""
		for i in idle:
			lines_ok = lines_ok and typeof(i) == TYPE_ARRAY and not (i as Array).is_empty()
	check(lines_ok and ids_ok, "Every hub talk, topic and idle line has text; ids are unique")
	check(counts_ok, "Each hub NPC has 4+ talks, 3-5 topics and 5+ idle lines")

	# --- Topic menu ---
	fresh_progress()
	for id in ["venti_intro", "katheryne_intro", "lisa_intro", "amber_intro"]:
		GameState.mark_dialogue_seen(id)
	await new_hub()
	var hub = arena
	var ids: Array = []
	for c in hub.menu_choices("venti"):
		ids.append(str(c["id"]))
	check(ids.has("venti_t_domain") and not ids.has("venti_t_givers") and not ids.has("venti_t_kenki") and ids.back() == "bye",
		"Topic menu: starting topics, later ones hidden, Goodbye last")
	hub.talk("venti")
	await get_tree().process_frame
	var box = hub.ui
	check(box != null and box.get_script() == DIALOGUE and hub.last_dialogue_id == "" and box.choices.size() == ids.size(),
		"With no story pending, talking opens a greeting + the topic menu")
	await _finish_dialogue(box)
	check(is_instance_valid(box) and box._choice_box.visible, "The topic menu appears after the greeting")
	await snapshot("qa_hub_topics")
	if is_instance_valid(box):
		box.choose("venti_t_domain")
	await get_tree().process_frame
	var topic_lines: Array = hub._find_topic("venti", "venti_t_domain").get("lines", [])
	check(is_instance_valid(box) and hub.ui == box and hub.last_topic_id == "venti_t_domain" and box.lines == topic_lines and not box._choice_box.visible,
		"Choosing a topic plays its lines in the same box")
	await _finish_dialogue(box)
	var back := false
	var marked_new := true
	if is_instance_valid(box):
		back = box._choice_box.visible and str(box.choices.back()["id"]) == "bye"
		for c in box.choices:
			if str(c["id"]) == "venti_t_domain":
				marked_new = str(c["text"]).contains("(new)")
	check(back and not marked_new and (GameState.progress["dialogue_seen"] as Array).has("venti_t_domain"),
		"After a topic the menu returns; asked topics are remembered")
	if is_instance_valid(box):
		box.choose("bye")
	await get_tree().process_frame
	check(hub.ui == null and not is_instance_valid(box) and not player.input_locked, "Goodbye closes the conversation")
	# Esc leaves too
	hub.talk("lisa")
	await get_tree().process_frame
	var esc := InputEventAction.new()
	esc.action = "pause"
	esc.pressed = true
	if hub.ui != null:
		hub.ui._unhandled_input(esc)
	await get_tree().process_frame
	check(hub.ui == null and not hub._menu_panel.visible, "Esc closes a conversation")

	# --- Conditions ---
	GameState.progress["runs_started"] = 1
	GameState.progress["bosses_defeated"] = 1
	ids.clear()
	for c in hub.menu_choices("venti"):
		ids.append(str(c["id"]))
	check(ids.has("venti_t_givers") and ids.has("venti_t_kenki") and ids.size() <= int(hub.get_script().get_script_constant_map()["MAX_TOPICS"]) + 1,
		"New topics appear as you progress (descents, Maguu Kenki); the menu stays short")
	GameState.progress["chambers_cleared"] = 8
	var amber_ids: Array = []
	for t in hub.available_topics("amber"):
		amber_ids.append(str(t["id"]))
	check(not amber_ids.has("amber_t_kenki"), "Topics can also disappear (bosses_max)")
	check(not hub._cond_ok({"weapon": "bow"}) and not hub._cond_ok({"unlock_kind": "artifact"}) and not hub._cond_ok({"upgrades_min": 3}),
		"Weapon, archive and upgrade conditions start closed")
	GameState.progress["unlocked_weapons"] = ["sword", "bow"]
	GameState.progress["unlocks"] = ["artifact_deepwood"]
	GameState.progress["upgrades"] = {"vitality": 3}
	check(hub._cond_ok({"weapon": "bow", "weapons_min": 2, "unlock_kind": "artifact", "unlocks_min": 1, "upgrades_min": 3, "seen": "venti_t_domain"}),
		"Conditions read weapon unlocks, archive unlocks, upgrades and asked topics")

	# --- A story talk leads into the menu ---
	GameState.progress["deaths"] = 1
	hub.talk("venti")
	await get_tree().process_frame
	box = hub.ui
	check(hub.last_dialogue_id == "venti_first_fall" and box != null and box.choices.size() >= 2 and str(box.choices.back()["id"]) == "bye",
		"A pending story talk plays first, then the topic menu")
	await _finish_dialogue(box)
	if is_instance_valid(box):
		box.choose("bye")
	await get_tree().process_frame
	check(hub.ui == null and (GameState.progress["dialogue_seen"] as Array).has("venti_first_fall"), "The story talk is remembered after leaving the menu")

	# --- Station functions stay reachable ---
	for spec in [["katheryne", "records"], ["lisa", "archives"]]:
		hub.talk(spec[0])
		await get_tree().process_frame
		var sbox = hub.ui
		var has_station := false
		if sbox != null:
			for c in sbox.choices:
				has_station = has_station or str(c["id"]) == spec[1]
		await _finish_dialogue(sbox)
		if is_instance_valid(sbox):
			sbox.choose(spec[1])
		await get_tree().process_frame
		var screen = hub.ui
		if spec[0] == "katheryne":
			check(has_station and screen != null and screen.get_script() == RECORDS, "Katheryne's menu: \"Show me the records\" opens the records")
		else:
			check(has_station and screen != null and screen.get_script() == META_SHOP and screen.mode == "archives", "Lisa's menu: \"Open the archives\" opens the archives")
		if screen != null and screen.has_method("_close"):
			screen._close()
		await get_tree().process_frame
	var amber_station := false
	for c in hub.menu_choices("amber"):
		amber_station = amber_station or str(c["id"]) == "train"
	hub.talk("amber")
	await get_tree().process_frame
	box = hub.ui
	await _finish_dialogue(box)
	if is_instance_valid(box):
		box.choose("train")
	await get_tree().process_frame
	check(amber_station and hub.ui == null and GameState.run == null, "Amber's menu still leads to the training grounds")
	arena.queue_free()
	await get_tree().process_frame

	# --- Encounter openings ---
	var rr = load("res://scripts/rooms/run_room.gd")
	var events: Dictionary = rr.get_script_constant_map()["EVENTS"]
	var expected := {"bennett": ["risk", "safe"], "furina": ["wager", "applause"], "nahida": ["knowledge", "seed"], "venti": ["song", "wind"]}
	var ev_ok := true
	for npc in expected:
		var sets: Array = rr.event_line_sets(npc)
		ev_ok = ev_ok and sets.size() >= 3
		for s in sets:
			ev_ok = ev_ok and typeof(s) == TYPE_ARRAY and (s as Array).size() >= 1
		var cids: Array = []
		for c in events[npc]["choices"]:
			cids.append(str(c["id"]))
		ev_ok = ev_ok and cids == expected[npc]
		for cid in cids:
			ev_ok = ev_ok and str((events[npc].get("reactions", {}) as Dictionary).get(cid, "")) != ""
	check(ev_ok, "Every encounter has 3 openings, the same choice ids and a reaction line per choice")
	fresh_progress()
	GameState.start_run(402)
	var run = GameState.run
	run.depth = 2
	run.node_index = 0
	run._set_type(2, 0, "event")
	run.map[2][0]["npc"] = "furina"
	await new_run_room()
	var openings := {}
	var in_sets := true
	for i in 6:
		arena.start_event("furina")
		await get_tree().process_frame
		in_sets = in_sets and rr.event_line_sets("furina").has(arena.event_lines) and arena.event_box.lines == arena.event_lines
		openings[str(arena.event_lines[0])] = true
		arena.event_box.choose("applause")
		await get_tree().process_frame
	check(in_sets and openings.size() >= 2, "Repeat encounters vary their opening lines (%d different)" % openings.size())
	check(arena.last_event_reaction == "Finally, some appreciation!" and arena.doors[0].enabled, "The guest reacts to your choice, then the doors open")
	get_tree().paused = false
	GameState.run = null
	fresh_progress()


# --------------------------------------------------------------------------
# UI art: giver emblems, category badges, NPC portraits
# --------------------------------------------------------------------------
func _test_ui_art() -> void:
	var d := BoonDB.data()
	var missing: Array = []
	for b in d.get("blessings", []):
		var p := str(b.get("provider", ""))
		if not Emblems.has_provider(p) and not missing.has(p):
			missing.append(p)
	check(missing.is_empty(), "Every blessing giver has a drawn emblem (missing: %s)" % str(missing))
	var cats: Array = []
	for list in ["blessings", "refinements", "artifacts"]:
		for b in d.get(list, []):
			var c := str(b.get("category", ""))
			if not Emblems.CATEGORY_ICONS.has(c) and not cats.has(c):
				cats.append(c)
	check(cats.is_empty(), "Every blessing category has a badge icon (missing: %s)" % str(cats))
	var no_look: Array = []
	for id in NpcArt.NPCS:
		if str(NpcArt.info(id).get("look", "")) == "":
			no_look.append(id)
	check(no_look.is_empty(), "Every NPC has a portrait style (missing: %s)" % str(no_look))


# --------------------------------------------------------------------------
# Milestone 6 — sprite rendering pipeline (visual only, behind a debug switch)
# --------------------------------------------------------------------------
func _test_meta_strip(n: int, w: int = 256) -> ImageTexture:
	var img := Image.create(w * n, 256, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 0, 1, 1))
	return ImageTexture.create_from_image(img)


func _test_sprite_pipeline() -> void:
	AetherSprite.set_mode(AetherSprite.Mode.OFF)
	AetherSprite.clear_registered()
	GameState.run = null
	GameState.selected_weapon_id = "sword"
	await new_arena()
	# Default stays procedural
	check(not AetherSprite.active() and not player._art_params()["sprite"], "Sprite rendering is OFF by default (procedural Aether)")
	check(player.get_node_or_null("CharacterLayer") != null and player.get_node_or_null("FrontFxLayer") != null, "Visual layers exist (character + front effects)")
	check(not AetherSprite.draw_body(player, player._art_params()), "With the switch OFF the sprite renderer draws nothing")

	# 8-direction picker
	var ok := true
	for i in 8:
		ok = ok and Direction8.pick(Direction8.vector_of(i), -1) == i
	check(ok, "Direction picker maps the 8 slice centres to E, SE, S, SW, W, NW, N, NE")
	check(Direction8.pick(Vector2.RIGHT.rotated(deg_to_rad(25)), Direction8.E) == Direction8.E
		and Direction8.pick(Vector2.RIGHT.rotated(deg_to_rad(31)), Direction8.E) == Direction8.SE
		and Direction8.pick(Vector2.RIGHT.rotated(deg_to_rad(25)), -1) == Direction8.SE,
		"Direction picker has a 6 degree anti-flicker band")
	check(Direction8.pick(Vector2.ZERO, Direction8.NW) == Direction8.NW, "Standing still keeps the last direction")
	check(Direction8.strip_of(Direction8.W) == "e" and Direction8.strip_of(Direction8.NW) == "ne" and Direction8.strip_of(Direction8.SW) == "se"
		and Direction8.is_flipped(Direction8.W) and Direction8.is_flipped(Direction8.NW) and Direction8.is_flipped(Direction8.SW)
		and not Direction8.is_flipped(Direction8.S) and not Direction8.is_flipped(Direction8.N) and not Direction8.is_flipped(Direction8.E),
		"W, NW and SW reuse mirrored E, NE and SE strips")

	# Metadata loader
	var meta := {"anim": "idle", "dir": "e", "fps": 10, "loop": false, "frame_size": [256, 256], "anchor": [128, 236],
		"frames": [{"hand": [178, 150], "grip_angle": 30, "weapon_behind": true, "impact": true}]}
	var e := AetherSprite.make_entry(_test_meta_strip(4), meta)
	check(not e.is_empty() and e["n"] == 4 and is_equal_approx(e["fps"], 10.0) and not e["loop"]
		and e["anchor"] == Vector2(128, 236) and e["frames"][0]["hand"] == Vector2(178, 150)
		and e["frames"][0]["behind"] and e["frames"][0]["impact"] and e["frames"][1]["hand"] == null,
		"Strip + JSON metadata load (frames, fps, loop, anchor, hand, behind, impact)")
	check(AetherSprite.make_entry(_test_meta_strip(1, 300), {}).is_empty(), "A strip that is not a whole number of 256 px frames is rejected")
	var d := AetherSprite.make_entry(_test_meta_strip(8), {})
	check(d["n"] == 8 and d["loop"] and d["anchor"] == AetherSprite.ANCHOR, "Missing JSON falls back to safe defaults")
	check(AetherSprite.frame_index(e, 0.35) == 3 and AetherSprite.frame_index(e, 5.0) == 3 and AetherSprite.frame_index(d, 1.0) == 0,
		"Frame timing: looping strips wrap, one-shot strips hold the last frame")

	# Production files are not assumed to exist
	AetherSprite.set_mode(AetherSprite.Mode.SPRITES)
	AetherSprite.reload_files()
	if AetherSprite.strip_count() == 0:
		var pp: Dictionary = player._art_params()
		check(pp["sprite"] and AetherSprite.resolve(pp).is_empty() and not AetherSprite.draw_body(player, pp),
			"No production sprites yet: SPRITES mode falls back to the procedural Aether")
	else:
		check(AetherSprite.has_anim("idle", "s"), "Production sprites found: idle south strip loads")
		await _snapshot_directions("qa_m6_sprite_directions")
	await secs(0.1)
	check(is_instance_valid(player) and not player.is_dead(), "SPRITES mode without art runs without errors")

	# Injected strips: hand anchors, mirroring, layering
	check(AetherSprite.register("idle", "e", _test_meta_strip(1), {"fps": 8, "frames": [{"hand": [178, 150], "weapon_behind": true}]}),
		"Code-injected strip registers")
	var pe := {"sprite": true, "anim": "idle", "anim_t": 0.0, "dir8": Direction8.E, "facing": 1.0, "lean": 0.0, "squash": 1.0}
	var h1 = AetherSprite.hand_local(pe)
	pe["dir8"] = Direction8.W
	var h2 = AetherSprite.hand_local(pe)
	check(h1 is Vector2 and h1.is_equal_approx(Vector2(25, -43)) and h2 is Vector2 and h2.is_equal_approx(Vector2(-25, -43)),
		"Hand anchor converts to world space at 0.5 scale and mirrors for W (%s / %s)" % [str(h1), str(h2)])
	check(AetherSprite.weapon_behind(pe), "Per-frame weapon_behind flag is read")
	pe["anim"] = "burst"
	pe["dir8"] = Direction8.E
	var rb := AetherSprite.resolve(pe)
	check(not rb.is_empty() and rb["anim"] == "idle" and not rb["exact"] and AetherSprite.hand_local(pe) == null,
		"A missing animation shows idle, and the weapon keeps the code's hand position")
	AetherSprite.clear_registered()

	# TEST frames in the real game
	AetherSprite.set_mode(AetherSprite.Mode.TEST)
	check(AetherSprite.strip_count() == 10, "TEST mode builds in-memory test frames (idle + run x 5 directions)")
	Input.action_press("move_right")
	await secs(0.3)
	check(player.dir8 == Direction8.E and player.sprite_anim == "run" and not player._art_params()["flip"], "Running east shows the east run strip")
	await snapshot("qa_m6_sprite_test_run_e")
	Input.action_release("move_right")
	Input.action_press("move_left")
	await secs(0.3)
	var pl: Dictionary = player._art_params()
	check(player.dir8 == Direction8.W and pl["flip"] and player.facing < 0.0, "Running west mirrors the east strip; facing still follows movement")
	var hl = AetherSprite.hand_local(pl)
	check(hl is Vector2 and player._visual_hand(pl).is_equal_approx(hl), "The weapon grip sits on the painted hand anchor")
	Input.action_release("move_left")
	Input.action_press("move_up")
	await secs(0.3)
	Input.action_release("move_up")
	check(player.dir8 == Direction8.N and AetherSprite.weapon_behind(player._art_params()), "Facing north draws the weapon behind the body")
	await secs(0.4)
	check(player.sprite_anim == "idle" and player.dir8 == Direction8.N, "Stopping switches to idle and keeps the direction")
	await snapshot("qa_m6_sprite_test_idle_n")
	player.flash = 1.0
	player._update_visual(0.0)
	check(is_equal_approx(float(player._flash_mat.get_shader_parameter("flash")), 1.0), "Hit flash drives the character shader in sprite mode")
	player.flash = 0.0
	player.dash_cd = 0.0
	player.buf_dash = 0.15  # same way the existing dash test starts a dash
	await secs(0.08)
	var ghosts := 0
	var ghost_sprite := true
	for n in player.get_parent().get_children():
		if n.get_script() == player.AFTERIMAGE:
			ghosts += 1
			ghost_sprite = ghost_sprite and n.params.get("sprite", false)
	check(ghosts > 0 and ghost_sprite, "Dash afterimages copy the sprite frame in sprite mode (%d ghosts)" % ghosts)
	await secs(0.3)
	check(WeaponSprites.has_sprite("sword") == ResourceLoader.exists("res://assets/weapons/sword.png"),
		"Weapon PNG is used only if it exists (procedural sword until Phase C)")

	# 3D model strips (F8): Idle + Run rendered from the rigged Blender model
	AetherSprite.set_mode(AetherSprite.Mode.SPRITES)
	if not AetherSprite.use_3d:
		AetherSprite.toggle_3d()
	AetherSprite.reload_files()
	var ok3 := true
	for st in Direction8.PAINTED:
		for an in ["idle", "run"]:
			var en: Dictionary = AetherSprite._files.get(an, {}).get(st, {})
			ok3 = ok3 and not en.is_empty() and str(en.get("src", "")).contains("sheets_3d") and int(en["n"]) >= 8
	check(ok3, "F8 loads the 3D-model Idle and Run strips for all 5 painted directions (8+ frames each)")
	check(AetherSprite.status_label() == "SPRITES 3D", "Status label shows SPRITES 3D while the 3D strips are on")
	player.sprite_anim = "idle"
	await _snapshot_directions("qa_3d_model_directions")
	Input.action_press("move_right")
	await secs(0.3)
	var p3: Dictionary = player._art_params()
	var r3 := AetherSprite.resolve(p3)
	check(not r3.is_empty() and r3["anim"] == "run" and AetherSprite.hand_local(p3) is Vector2, "Running with the 3D strips uses the run strip and its hand anchor")
	await snapshot("qa_3d_model_run_e")
	Input.action_release("move_right")
	AetherSprite.toggle_3d()
	check(not AetherSprite.use_3d and not str(AetherSprite._files.get("idle", {}).get("s", {}).get("src", "sheets_3d")).contains("sheets_3d"),
		"Pressing F8 again goes back to the painted strips")

	# Switch back: original behaviour
	AetherSprite.set_mode(AetherSprite.Mode.OFF)
	player.flash = 0.0
	player._update_visual(0.0)
	await secs(0.1)
	var po: Dictionary = player._art_params()
	check(not po["sprite"] and player._visual_hand(po) == player._hand_pos(), "Switching OFF restores the procedural hand position")
	check(is_equal_approx(float(player._flash_mat.get_shader_parameter("flash")), 0.0), "Switching OFF disables the sprite flash shader")
	await snapshot("qa_m6_procedural_restored")
	AetherSprite.set_mode(AetherSprite.Mode.OFF)
	AetherSprite.clear_registered()


## Saves one image with Aether in all 8 directions (current render mode),
## cropped around the player, for visual review of art and mirroring.
func _snapshot_directions(shot_name: String) -> void:
	await clear_enemies()
	var crops: Array = []
	for i in 8:
		player.dir8 = i
		player.facing = -1.0 if Direction8.is_flipped(i) else 1.0
		player.velocity = Vector2.ZERO
		await get_tree().physics_frame
		player.dir8 = i
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img == null:
			return
		var k := float(img.get_width()) / get_viewport().get_visible_rect().size.x
		var c: Vector2 = player.get_global_transform_with_canvas().origin * k
		var r := Rect2i(int(c.x - 90 * k), int(c.y - 150 * k), int(180 * k), int(190 * k))
		crops.append(img.get_region(r))
	var w: int = crops[0].get_width()
	var out := Image.create(w * 8, crops[0].get_height(), false, crops[0].get_format())
	for i in 8:
		out.blit_rect(crops[i], Rect2i(Vector2i.ZERO, crops[i].get_size()), Vector2i(w * i, 0))
	out.save_png("res://docs/" + shot_name + ".png")
