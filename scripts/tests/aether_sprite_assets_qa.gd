extends Node
## Run this scene in a scratch project to exercise the actual production art.

const ARENA := preload("res://scenes/rooms/combat_arena.tscn")
const HILICHURL := preload("res://scenes/enemies/hilichurl.tscn")
const RUN_DIRECTIONS := [Direction8.E, Direction8.SE, Direction8.S, Direction8.SW,
	Direction8.W, Direction8.NW, Direction8.N, Direction8.NE]
const CAPTURE_SIZE := Vector2i(160, 190)

var passed := 0
var failed := 0


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print("PASS  ", label)
	else:
		failed += 1
		push_error("FAIL  " + label)


func _f7() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_F7
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame


func _check_assets() -> void:
	_check(AetherSprite.strip_count() == 50, "SPRITES loads all locomotion and sword strips")
	for anim in ["idle", "run", "run_shoulder", "slash_a", "slash_b", "thrust", "overhead", "charge_release",
			"sword_charge_hold", "sword_dash"]:
		var strike: bool = anim not in ["idle", "run", "run_shoulder"]
		var fps := 48.0 if strike else (8.0 if anim == "idle" else 12.0)
		var frames := 8
		if anim == "sword_charge_hold":
			frames = 12
		elif strike and anim != "sword_dash":
			frames = 16
		for direction in RUN_DIRECTIONS:
			var p := {"anim": anim, "dir8": direction, "anim_t": 0.0}
			var label := "%s %s" % [anim, Direction8.name_of(direction)]
			var chosen := AetherSprite.resolve(p)
			if chosen.is_empty():
				_check(false, label + " resolves")
				continue
			var entry: Dictionary = chosen["entry"]
			var texture: Texture2D = entry["tex"]
			var image := texture.get_image()
			var valid: bool = (chosen["exact"] and chosen["flip"] == Direction8.is_flipped(direction)
				and entry["n"] == frames and entry["fps"] == fps and bool(entry["loop"]) != strike
				and entry["anchor"] == Vector2(128, 236) and image != null
				and image.get_size() == Vector2i(frames * 256, 256) and image.has_mipmaps())
			if valid:
				for frame in frames:
					p["anim_t"] = (float(frame) + 0.1) / fps
					if strike:
						p["sword_progress"] = float(frame) / float(frames - 1)
					var hand: Vector2 = entry["frames"][frame]["hand"]
					var pixel := Vector2i(hand) + Vector2i(frame * 256, 0)
					var actual = AetherSprite.hand_local(p)
					valid = (valid and Rect2(Vector2.ZERO, Vector2(256, 256)).has_point(hand)
						and image.get_pixelv(pixel).a >= 0.39 and actual is Vector2
						and AetherSprite.resolve(p)["idx"] == frame)
			_check(valid, label + " resolves with opaque grips, correct timing and mipmaps")


func _capture_player(player: Node2D) -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var viewport := get_viewport()
	var image := viewport.get_texture().get_image()
	var ratio := Vector2(image.get_size()) / viewport.get_visible_rect().size
	var center := Vector2i(player.get_global_transform_with_canvas().origin * ratio)
	var crop := image.get_region(Rect2i(center - Vector2i(CAPTURE_SIZE.x >> 1, 128), CAPTURE_SIZE))
	crop.convert(Image.FORMAT_RGB8)
	return crop


func _play_combo(player, folder: String) -> void:
	player.aim_override = Vector2.RIGHT
	Input.action_press("move_right")
	await get_tree().create_timer(0.25).timeout
	var saved := true
	var seen: Array[String] = []
	var recovered := false
	var stride_frames := {}
	var previous_gait := -1.0
	var continuous := true
	for frame in 57:
		if frame == 6:
			player.buf_attack = 0.15
		elif frame == 51:
			Input.action_release("move_right")
		if player.state == player.S.ATTACK:
			var pose: Dictionary = player._art_params()
			var gait: float = pose.get("gait_time", -1.0)
			continuous = continuous and gait >= previous_gait
			previous_gait = gait
			var body: Dictionary = AetherSprite.resolve(pose)
			var run_pose: Dictionary = AetherSprite.resolve({"anim": "run", "dir8": pose["gait_direction"], "anim_t": gait})
			if body["entry"].has("upper") and run_pose["entry"].has("legs") and pose["moving"] > 0.02:
				stride_frames[run_pose["idx"]] = true
			if not seen.has(player.sprite_anim):
				seen.append(player.sprite_anim)
			if player.combo_index < 3 and player.st >= player.weapon.duration() * 0.55:
				player.buf_attack = 0.15
		elif seen.size() == 4 and player.sprite_anim == "run":
			recovered = true
		if folder.is_empty():
			await get_tree().physics_frame
			await get_tree().physics_frame
		else:
			var picture := await _capture_player(player)
			saved = picture.save_png(folder.path_join("%02d.png" % frame)) == OK and saved
	Input.action_release("move_right")
	_check(seen == ["slash_a", "slash_b", "thrust", "overhead"] and recovered,
		"The live four-hit combo plays in order and recovers into Run")
	_check(continuous and stride_frames.size() >= 4, "Moving sword combo advances independent painted leg frames across hits")
	if not folder.is_empty():
		_check(saved, "Saved the live run, four-hit combo and recovery sequence")


func _check_sword_directions(player, shots: Array[Image], capture: bool) -> void:
	var start: Vector2 = player.position
	for direction in RUN_DIRECTIONS:
		player.position = start
		player.aim_override = Direction8.vector_of(direction)
		player.aim_dir = player.aim_override
		player._start_attack(0)
		await get_tree().create_timer(0.10).timeout
		var swing: Dictionary = player._art_params()
		var exact_swing := AetherSprite.resolve(swing)
		player.dash_cd = 0.0
		player.buf_dash = 0.15
		await get_tree().create_timer(0.095).timeout
		var dash: Dictionary = player._art_params()
		var grip: Vector2 = player._visual_hand(dash)
		var dash_pose: Dictionary = player._weapon_visual_pose(dash, grip)
		_check(swing["dir8"] == direction and swing["anim"] == "slash_a" and exact_swing.get("exact", false)
			and player.state == player.S.DASH and dash["dir8"] == direction and dash["anim"] == "sword_dash"
			and AetherSprite.hand_local(dash) is Vector2
			and Vector2(dash_pose["grip"]).is_equal_approx(grip)
			and Vector2.from_angle(dash_pose["angle"]).dot(player.dash_dir) < 0.1,
			"%s cancels a real slash into its bound trailing-sword dash" % Direction8.name_of(direction))
		if capture and direction == Direction8.E:
			shots.append(await _capture_player(player))
		await get_tree().create_timer(0.19).timeout
	player.position = start


func _ready() -> void:
	var arena = ARENA.instantiate()
	arena.auto_start = false
	add_child(arena)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var player = arena.player
	_check(AetherSprite.mode_name() == "OFF", "Procedural rendering starts active")
	var sword := WeaponSprites.get_sprite("sword")
	_check(not sword.is_empty() and sword["grip"] == Vector2(24, 32)
		and sword["tex"].get_size() == Vector2(192, 64), "Gold sword sprite loads on the authored grip")
	await _f7()
	_check(AetherSprite.mode_name() == "SPRITES", "F7 activates production sprites")
	_check_assets()

	var shots: Array[Image] = []
	var captures := OS.get_cmdline_user_args()
	var capture := not captures.is_empty() and DisplayServer.get_name() != "headless"
	if capture:
		shots.append(await _capture_player(player))
	Input.action_press("move_right")
	await get_tree().create_timer(0.25).timeout
	var east: Dictionary = player._art_params()
	var hand: Vector2 = player._visual_hand(east)
	var lifted: Dictionary = player._weapon_visual_pose(east, hand)
	_check(east["dir8"] == Direction8.E and east["anim"] == "run"
		and player.weapon_carry == player.Carry.FLOATING and lifted["behind"]
		and Vector2(lifted["grip"]).x < -25.0 and hand.distance_to(lifted["grip"]) > 20.0,
		"Running with an empty room floats the weapon behind the body")
	if capture:
		shots.append(await _capture_player(player))
	var enemy = HILICHURL.instantiate()
	enemy.position = Vector2(-560, -360)
	arena.world.add_child(enemy)
	enemy.set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	east = player._art_params()
	hand = player._visual_hand(east)
	var shoulder: Dictionary = player._weapon_visual_pose(east, hand)
	_check(player.weapon_carry == player.Carry.SHOULDER and east["anim"] == "run_shoulder"
		and AetherSprite.hand_local(east) is Vector2 and Vector2(shoulder["grip"]).is_equal_approx(hand)
		and hand.y < -55.0 and cos(shoulder["angle"]) < -0.7,
		"A live enemy switches the sword to the raised shoulder grip")
	if capture:
		shots.append(await _capture_player(player))
	Input.action_release("move_right")
	Input.action_press("move_left")
	await get_tree().create_timer(0.3).timeout
	var west: Dictionary = player._art_params()
	var west_pose: Dictionary = player._weapon_visual_pose(west, player._visual_hand(west))
	_check(west["dir8"] == Direction8.W and west["anim"] == "run_shoulder"
		and cos(west_pose["angle"]) > 0.7
		and AetherSprite.resolve(west).get("flip", false), "West mirrors the shoulder pose and sword angle")
	if capture:
		shots.append(await _capture_player(player))
	var before_grip: Vector2 = west_pose["grip"]
	player.aim_override = Vector2.LEFT
	player.buf_attack = 0.15
	await get_tree().physics_frame
	await get_tree().physics_frame
	var windup: Dictionary = player._art_params()
	var windup_grip: Vector2 = player._visual_hand(windup)
	_check(player.state == player.S.ATTACK and player.weapon_carry == player.Carry.HELD
		and windup["anim"] == "slash_a" and windup_grip.distance_to(before_grip) < 14.0,
		"The sword attack enters from the previous raised arm without a grip snap")
	await get_tree().create_timer(0.095).timeout
	var slash: Dictionary = player._art_params()
	var slash_grip: Vector2 = player._visual_hand(slash)
	_check(slash["anim"] == "slash_a" and AetherSprite.resolve(slash).get("idx", -1) >= 4
		and slash_grip.distance_to(windup_grip) > 5.0
		and slash_grip.is_equal_approx(AetherSprite.hand_local(slash))
		and Vector2(player._weapon_visual_pose(slash, slash_grip)["grip"]).is_equal_approx(slash_grip),
		"During the swing the animated glove moves and the sword uses that exact grip")
	if capture:
		shots.append(await _capture_player(player))
	await get_tree().create_timer(0.09).timeout
	if capture:
		shots.append(await _capture_player(player))
	for frame in 30:
		if player.state != player.S.ATTACK:
			break
		await get_tree().physics_frame
	_check(player.state == player.S.NORMAL and player._sword_blend < player.SWORD_BLEND_TIME
		and player.sprite_anim == "run_shoulder",
		"Attack recovery blends directly back into the running shoulder pose")
	enemy.queue_free()
	await get_tree().create_timer(0.16).timeout
	_check(player.weapon_carry == player.Carry.FLOATING,
		"Running floats the weapon again after the last enemy leaves")
	player.equip(GameState.get_weapon_data("bow"))
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(player.weapon_data.art == "bow" and player.weapon_carry == player.Carry.FLOATING,
		"The safe run also floats a non-sword weapon")
	Input.action_release("move_left")
	await get_tree().create_timer(0.25).timeout
	_check(player.sprite_anim == "idle" and player.weapon_carry == player.Carry.HELD, "Releasing movement returns to Idle")
	player.equip(GameState.get_weapon_data("sword"))
	Input.action_press("attack")
	player.attack_held = true
	player._enter_charge()
	await get_tree().create_timer(0.32).timeout
	var hold: Dictionary = player._art_params()
	_check(player.state == player.S.CHARGING and hold["anim"] == "sword_charge_hold"
		and AetherSprite.resolve(hold).get("idx", -1) == 11 and AetherSprite.hand_local(hold) is Vector2,
		"Charge settles on the final pose and keeps the hand bound")
	if capture:
		shots.append(await _capture_player(player))
	player.aim_override = Vector2.UP
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(player.state == player.S.CHARGING and player.dir8 == Direction8.N
		and player._sword_blend < player.SWORD_BLEND_TIME,
		"Turning aim during a held charge blends the old and new direction")
	Input.action_release("attack")
	await get_tree().create_timer(0.16).timeout
	var charged: Dictionary = player._art_params()
	_check(charged["anim"] == "charge_release" and AetherSprite.resolve(charged).get("idx", -1) >= 4
		and AetherSprite.hand_local(charged) is Vector2, "Charged release uses its own animated grip")
	await get_tree().create_timer(0.42).timeout
	var grounded := AetherSprite.grip_aligned_transform(Transform2D.IDENTITY, Vector2(9, -52), Vector2(14, 8))
	_check((grounded * Vector2(12, 0)).is_equal_approx(Vector2(12, 0))
		and (grounded * Vector2(9, -52)).is_equal_approx(Vector2(23, -44)),
		"Grip alignment anchors the ground line while moving the upper body")
	await _check_sword_directions(player, shots, capture)
	await _play_combo(player, captures[1] if capture and captures.size() > 1 else "")
	await get_tree().create_timer(0.25).timeout
	await _f7()
	_check(AetherSprite.mode_name() == "TEST", "F7 cycles to diagnostic sprites")
	await _f7()
	_check(AetherSprite.mode_name() == "OFF" and player._visual_hand(player._art_params()) == player._hand_pos(),
		"F7 restores the procedural body and weapon grip")
	player._start_attack(0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var initial: Vector2 = player._visual_hand(player._art_params())
	await get_tree().create_timer(0.12).timeout
	var procedural: Dictionary = player._art_params()
	var wrist: Vector2 = player._visual_hand(procedural)
	_check(procedural.has("sword_progress") and wrist.distance_to(initial) > 5.0
		and Vector2(player._weapon_visual_pose(procedural, wrist)["grip"]).is_equal_approx(wrist),
		"The procedural arm follows the sword grip during the swing too")
	await get_tree().create_timer(0.25).timeout

	if capture:
		var sheet := Image.create_empty(CAPTURE_SIZE.x * shots.size(), CAPTURE_SIZE.y, false, Image.FORMAT_RGB8)
		for index in shots.size():
			sheet.blit_rect(shots[index], Rect2i(Vector2i.ZERO, CAPTURE_SIZE), Vector2i(index * CAPTURE_SIZE.x, 0))
		_check(sheet.save_png(captures[0]) == OK, "Saved the live Godot viewport comparison")
	print("AETHER ASSET QA: %d passed, %d failed" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)
