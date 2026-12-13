extends "res://scripts/rooms/combat_arena.gd"
## One chamber of a descent, built from GameState.run's current map node.
## Types: combat, elite, treasure, healing, shop, boss (Maguu Kenki).
## Flow (Hades-like): fight → claim the reward → choose an exit door
## (each door shows the reward of the chamber behind it) → next chamber.

const InteractableScript := preload("res://scripts/interactables/interactable.gd")
const RewardScreenScript := preload("res://scripts/ui/reward_screen.gd")
const ShopScreenScript := preload("res://scripts/ui/shop_screen.gd")
const MapScreenScript := preload("res://scripts/ui/map_screen.gd")

## Curated room templates (randomly picked per chamber by RunState).
const TEMPLATE_DATA := {
	"ruins_court": {"name": "Mondstadt Ruins", "bounds": Rect2(-1000, -620, 2000, 1240),
		"pillars": [Vector2(-560, -250), Vector2(560, -250), Vector2(-560, 320), Vector2(560, 320)], "tint": Color(1, 1, 1)},
	"long_hall": {"name": "Long Hall", "bounds": Rect2(-1250, -480, 2500, 960),
		"pillars": [Vector2(-650, -170), Vector2(650, -170), Vector2(-650, 200), Vector2(0, -170), Vector2(650, 200)], "tint": Color(0.92, 0.96, 1.0)},
	"cross_shrine": {"name": "Cross Shrine", "bounds": Rect2(-900, -700, 1800, 1400),
		"pillars": [Vector2(0, -360), Vector2(-470, 30), Vector2(470, 30)], "tint": Color(1.0, 0.96, 0.88)},
	"broken_terrace": {"name": "Broken Terrace", "bounds": Rect2(-850, -560, 1700, 1120),
		"pillars": [Vector2(-460, -170), Vector2(460, 230), Vector2(-330, 290)], "tint": Color(0.9, 1.0, 0.94)},
	"wind_garden": {"name": "Wind Garden", "bounds": Rect2(-1100, -650, 2200, 1300),
		"pillars": [Vector2(-470, -230), Vector2(470, -230), Vector2(-620, 140), Vector2(620, 140)], "tint": Color(0.86, 1.0, 0.92)},
	"sanctuary": {"name": "Wayside Sanctuary", "bounds": Rect2(-700, -460, 1400, 920), "pillars": [], "tint": Color(1.0, 0.97, 0.9)},
	"kenki_shrine": {"name": "Kenki's Shrine", "bounds": Rect2(-1050, -680, 2100, 1360),
		"pillars": [Vector2(-800, -450), Vector2(800, -450), Vector2(-800, 470), Vector2(800, 470)], "tint": Color(0.84, 0.9, 1.08)},
}

## For each chamber element, the elements its hazards may use (chosen so
## that hazards and enemies react with each other).
const REACT_PAIRS := {
	"pyro": ["hydro", "electro", "cryo"],
	"hydro": ["electro", "cryo", "pyro"],
	"electro": ["hydro", "pyro", "cryo"],
	"cryo": ["hydro", "electro", "pyro"],
	"dendro": ["hydro", "pyro", "electro"],
}
const MAGE_ELEMENTS := ["pyro", "hydro", "electro", "cryo"]
const HazardScript := preload("res://scripts/rooms/hazard.gd")

const RunSummaryScript := preload("res://scripts/ui/run_summary.gd")
const DialogueScript := preload("res://scripts/ui/dialogue_box.gd")

## NPC encounters (event chambers): opening lines + two choices each.
## "variants" are alternative openings (one set is picked with the run's
## rng, so repeat encounters vary); "reactions" is a short line the guest
## says after each choice. Choice ids and effects are fixed (see
## _on_event_choice).
const EVENTS := {
	"bennett": {"lines": ["Whoa, Traveler! Careful, this place keeps rearranging itself...",
		"I found a shortcut through the unstable part. Super risky. Wanna try? My luck can't be THAT bad... right?"],
		"variants": [
			["Traveler! Fancy meeting you here. Don't mind the scorch marks, that's normal for me.",
				"There's a crack in the wall that leads somewhere deeper. Could be a shortcut, could be a trap. Want to find out together?"],
			["Oh, hey! I got lost three times, but I think I finally found something good!",
				"A shortcut through the collapsing part of the domain. It'll sting a bit... but the treasure could be great!"]],
		"choices": [{"id": "risk", "text": "Take the shortcut (lose 25% of current HP, choose an Epic+ blessing)"},
			{"id": "safe", "text": "Patch up together instead (heal 25% Max HP)"}],
		"reactions": {"risk": "See? My luck is turning!", "safe": "Bandages for everyone!"}},
	"furina": {"lines": ["Ah! An audience at last. How fitting.",
		"I propose a wager, a performance worthy of the stage! Fortune favours the bold... usually."],
		"variants": [
			["Silence, please! The star of the stage has arrived. ...Oh. It's only you, Traveler.",
				"No matter! Every great performance needs a gamble. Stake your Mora and let fate write the ending!"],
			["Do you hear that? Applause! ...Or perhaps the walls rebuilding. Either way, it's for me.",
				"Let us raise the stakes, Traveler! A wager, with your Mora in the leading role!"]],
		"choices": [{"id": "wager", "text": "Accept the wager (50%: double your Mora, 50%: lose half of it)"},
			{"id": "applause", "text": "Politely applaud (heal 15% Max HP)"}],
		"reactions": {"wager": "Bravo! Such drama!", "applause": "Finally, some appreciation!"}},
	"nahida": {"lines": ["Hello, Traveler. I have been listening to this domain's dreams.",
		"It rebuilds itself from memories of battle. Knowledge is a kind of strength. Which would you like?"],
		"variants": [
			["Ah, Traveler. I hoped our paths would cross in here.",
				"This domain dreams the same battles again and again. I could help you read them, or plant something for later."],
			["Shh... listen. The walls are remembering something.",
				"Every chamber here is the memory of a fight. Shall I share what I have learned, or give you a seed to grow?"]],
		"choices": [{"id": "knowledge", "text": "Learn its patterns (+15% reaction damage this descent)"},
			{"id": "seed", "text": "Take a seed of wisdom (a Rare+ blessing from a random giver)"}],
		"reactions": {"knowledge": "Knowledge suits you.", "seed": "Let it grow in your own way."}},
	"venti": {"lines": ["Ehe! Fancy meeting you all the way down here.",
		"The winds are restless in this place... How about a song before you go on?"],
		"variants": [
			["Ehe~ Surprised? The wind goes everywhere, even down here.",
				"You look tired. A song might help... or perhaps a stronger breeze?"],
			["Oh! Traveler! I was just... exploring. Definitely not hiding from Jean.",
				"Since you're here, let me lend a hand. Music or wind, your pick!"]],
		"choices": [{"id": "song", "text": "Request a ballad (heal 35% Max HP)"},
			{"id": "wind", "text": "Ask for a gale (a Rare+ Venti blessing)"}],
		"reactions": {"song": "Ehe~ Feeling better?", "wind": "May the wind guide you!"}},
}

var run = null
var hazards: Array = []
var _summary = null
var _new_best := false
var node: Dictionary = {}
var doors: Array = []
var interactables: Array = []
var reward_orb = null
var transitions_enabled := true  # QA turns this off to stay in one scene
var focus = null
var _leaving := false
var _map = null


func _ready() -> void:
	run = GameState.run
	if run == null or not run.active:
		GameState.start_run()
		run = GameState.run
	node = run.current()
	var tpl: Dictionary = TEMPLATE_DATA.get(str(node.get("template", "ruins_court")), TEMPLATE_DATA["ruins_court"])
	bounds = tpl["bounds"]
	pillars = (tpl["pillars"] as Array).duplicate()
	floor_tint = tpl["tint"]
	title_text = "%s  ·  CHAMBER %d / %d" % [str(tpl["name"]).to_upper(), run.depth + 1, run.total_depths()]
	waves = _make_waves()
	heal_between_waves = 0.0
	auto_start = false
	super._ready()
	hud.run = run
	player.on_room_start()
	_create_doors()
	_place_hazards()
	_setup_room()


func _process(delta: float) -> void:
	if phase != "dead" and phase != "victory":
		run.run_time += delta
		if is_instance_valid(boss) and boss.is_targetable():
			run.boss_time += delta
	_update_focus()


# --------------------------------------------------------------------------
# Chamber setup
# --------------------------------------------------------------------------
func chamber_element() -> String:
	return str(node.get("element", "pyro"))


## The hazard element: one that reacts with the chamber's element.
func hazard_element() -> String:
	var pairs: Array = REACT_PAIRS.get(chamber_element(), ["hydro"])
	return str(pairs[(run.depth + int(node.get("index", 0))) % pairs.size()])


func _mage_kind(elem: String) -> String:
	return "mage_" + elem if MAGE_ELEMENTS.has(elem) else "mage"


func _make_waves() -> Array:
	var d: int = run.depth
	var e := chamber_element()
	var h := hazard_element()
	var slime := "slime_" + e
	match str(node.get("type", "combat")):
		"combat":
			if d == 0:
				return [{"hilichurl": 3, slime: 1}]
			var w1 := {"hilichurl": 2 + floori(d / 3.0), "shooter": 1 + floori(d / 4.0), slime: 1 + floori(d / 4.0)}
			var list: Array = [w1]
			if d >= 2:
				var w2 := {"hilichurl": 2 + floori(d / 3.0), "shooter": 1, "slime_" + h: 1}
				if d >= 3:
					w2[_mage_kind(e)] = 1
				list.append(w2)
			return list
		"elite":
			return [{"hilichurl": 3, "shooter": 2, slime: 1},
				{"hilichurl": 2, "shooter": 2, _mage_kind(e): 1 + floori(d / 5.0), "slime_" + h: 1}]
		"boss":
			return [{"kenki": 1}]
	return []


## Places this chamber's elemental hazards.
func _place_hazards() -> void:
	var t := str(node.get("type", "combat"))
	if t != "combat" and t != "elite" and t != "boss":
		return
	var d: int = run.depth
	var count: int = 1 if d == 0 else (2 if d < 4 else 3)
	var kinds: Array = []
	var h := Element.from_name(hazard_element())
	for i in count:
		var k: String = HazardScript.kind_for_element(h)
		if i == count - 1 and d >= 3:
			if h == Element.Type.PYRO:
				k = "vent"
			elif h == Element.Type.ELECTRO:
				k = "pylon"
		kinds.append(k)
	if t == "boss":
		kinds = ["puddle", "puddle"]  # Wet him, then Swirl his own frost: Frozen
	var placed: Array = []
	for k in kinds:
		var pos := _hazard_point(placed)
		placed.append(pos)
		var hz = HazardScript.new()
		hz.kind = k
		hz.radius = 105.0 if k != "pylon" else 150.0
		hazard_root.add_child(hz)
		hz.global_position = pos
		hazards.append(hz)


func _hazard_point(placed: Array) -> Vector2:
	var spawn := Vector2(0, bounds.end.y - 220.0)
	var best := Vector2.ZERO
	for attempt in 40:
		var p := random_point(200.0)
		if p.y < bounds.position.y + 260.0 or p.distance_to(spawn) < 330.0:
			continue
		var ok := true
		for q in pillars:
			if p.distance_to(q) < 170.0:
				ok = false
		for q2 in placed:
			if p.distance_to(q2) < 280.0:
				ok = false
		if ok:
			return p
		best = p
	return best


func _setup_room() -> void:
	var t := str(node.get("type", "combat"))
	match t:
		"combat", "elite":
			var head := "CHAMBER %d" % (run.depth + 1)
			var sub := "Reward: " + RewardIcons.node_name(node)
			if t == "elite":
				head = "ELITE CHAMBER"
			hud.show_banner(head, sub, 2.0)
			_start_next_wave(1.6)
		"boss":
			show_wave_banner = false
			hud.show_banner("MAGUU KENKI", "The masked ronin bars the way out of the domain", 2.6)
			Audio.play("wave", -2.0)
			_start_next_wave(2.4)
		"healing":
			phase = "rest"
			_add_interactable("fountain", Vector2(0, -60))
			hud.show_banner("STATUE OF THE SEVEN", "A moment of respite", 2.0)
			_open_doors()
		"shop":
			phase = "rest"
			if not node.has("shop_stock"):
				node["shop_stock"] = run.make_shop_stock()
			_add_interactable("merchant", Vector2(0, -40))
			hud.show_banner("MARJORIE'S STALL", "Spend your Mora wisely", 2.0)
			_open_doors()
		"treasure":
			phase = "rest"
			_add_interactable("chest", Vector2(0, -40))
			hud.show_banner("TREASURE VAULT", "Relics of forgotten heroes", 2.0)
			_open_doors()
		"event":
			phase = "event"
			var npc := str(node.get("npc", "venti"))
			var guest = _add_interactable("npc", Vector2(0, -60))
			guest.npc_id = npc
			hud.show_banner("AN UNEXPECTED ENCOUNTER", str(NpcArt.info(npc)["name"]) + " is waiting here", 2.0)


func _create_doors() -> void:
	var exits: Array = run.exits()
	var n := exits.size()
	if n == 0:
		return
	var span := minf(bounds.size.x * 0.3, 420.0)
	for k in n:
		var x := 0.0
		if n > 1:
			x = lerpf(-span, span, float(k) / float(n - 1))
		var door = _add_interactable("door", Vector2(x, bounds.position.y + 60.0))
		door.node_data = exits[k]
		door.link_index = int(exits[k]["index"])
		door.enabled = false
		door.radius = 110.0
		doors.append(door)


func _add_interactable(kind: String, pos: Vector2):
	var it = InteractableScript.new()
	it.kind = kind
	it.position = pos
	world.add_child(it)
	interactables.append(it)
	return it


func _open_doors() -> void:
	for d in doors:
		d.enabled = true
	if not doors.is_empty() and phase != "rest":
		hud.show_banner("CHOOSE YOUR PATH", "Walk to a door and press E  ·  Tab for the map", 2.2)
	Audio.play("wave", -8.0)


# --------------------------------------------------------------------------
# Enemies
# --------------------------------------------------------------------------
func _on_enemy_spawned(e) -> void:
	if e.get("is_boss") == true:
		boss = e  # bosses are tuned by hand, not scaled by depth
		e.phase_changed.connect(_on_boss_phase)
		return
	var d: int = run.depth
	e.scale_stats(1.0 + float(d) * 0.1, 1.0 + float(d) * 0.05)
	if str(node.get("type", "combat")) == "elite" and randf() < 0.5:
		e.make_elite()


func _on_boss_phase(new_phase: int) -> void:
	var subs := ["", "", "Frost answers his blade — clones and crescents", "His final form — beware Kenki's Judgment"]
	hud.show_banner("PHASE %d" % new_phase, str(subs[clampi(new_phase, 0, 3)]), 2.0)


func _on_enemy_killed(e) -> void:
	run.kills += 1
	var m := int(e.mora_value)
	run.add_mora(m)
	var epos: Vector2 = e.global_position
	GameState.damage_number(epos + Vector2(0, -40), "+%d Mora" % m, RewardIcons.MORA, 20)


# --------------------------------------------------------------------------
# Clearing and rewards
# --------------------------------------------------------------------------
func _on_cleared() -> void:
	phase = "cleared"
	run.rooms_cleared += 1
	for w in GameState.record_chamber_clear():
		_on_weapon_unlocked(str(w))
	if str(node.get("type", "")) == "boss":
		_run_victory()
		return
	hud.show_banner("CHAMBER CLEARED", "Claim your reward", 1.8)
	if is_instance_valid(player) and player.mod("chamber_heal") > 0.0:
		player.heal(run.stats.max_hp * player.mod("chamber_heal") / 100.0)
	Audio.play("wave", -4.0)
	_spawn_reward()


func _spawn_reward() -> void:
	var r := str(node.get("reward", "none"))
	if r == "none":
		_open_doors()
		return
	reward_orb = _add_interactable("reward", Vector2(0, 40))
	reward_orb.reward_kind = r
	reward_orb.provider = str(node.get("provider", ""))


## Grants a reward. Card rewards open the reward screen; `on_done` runs after.
func grant(kind: String, provider_id: String, min_rarity: int = 0, on_done: Callable = Callable()) -> void:
	match kind:
		"blessing", "refinement", "artifact":
			var offers: Array = run.roll_offers(kind, provider_id, 3, min_rarity)
			if offers.is_empty():
				run.add_mora(50)
				hud.show_banner("NOTHING LEFT TO OFFER", "+50 Mora instead", 1.8)
				if on_done.is_valid():
					on_done.call()
				return
			var scr = RewardScreenScript.new()
			add_child(scr)
			scr.setup(kind, provider_id, offers)
			scr.chosen.connect(_on_card_chosen.bind(on_done))
		"mora":
			var amount: int = run.mora_reward()
			run.add_mora(amount)
			hud.show_banner("+%d MORA" % amount, "", 1.4)
			Audio.play("victory", -8.0)
			if on_done.is_valid():
				on_done.call()
		"max_hp":
			add_max_hp(RunState.MAX_HP_REWARD)
			hud.show_banner("MAX HP +%d" % roundi(RunState.MAX_HP_REWARD), "Sweet Madame — delicious!", 1.6)
			if on_done.is_valid():
				on_done.call()
		_:
			if on_done.is_valid():
				on_done.call()


func _on_card_chosen(id: String, rarity: int, on_done: Callable) -> void:
	var before: float = run.stats.max_hp
	run.add_boon(id, rarity)
	var gained: float = run.stats.max_hp - before
	if gained > 0.0:
		player.hp = minf(player.hp + gained, run.stats.max_hp)
	var entry := BoonDB.find(id)
	hud.show_banner(str(entry.get("name", "")).to_upper(), BoonDB.describe(entry, rarity), 2.2)
	if on_done.is_valid():
		on_done.call()


func add_max_hp(amount: float) -> void:
	run.stats.max_hp += amount
	player.hp = minf(player.hp + amount, run.stats.max_hp)


func apply_shop_item(item: Dictionary) -> void:
	match str(item["kind"]):
		"heal":
			player.heal(run.stats.max_hp * 0.3)
		"max_hp":
			add_max_hp(15.0)
		"blessing":
			grant("blessing", str(item.get("provider", "")))
		"refinement":
			grant("refinement", "")
		"artifact":
			grant("artifact", "")


# --------------------------------------------------------------------------
# Interaction
# --------------------------------------------------------------------------
func _update_focus() -> void:
	focus = null
	if not is_instance_valid(player) or player.is_dead():
		hud.prompt_text = ""
		return
	var best_d := INF
	for it in interactables:
		if not is_instance_valid(it) or not it.in_range(player.global_position):
			continue
		var d: float = it.global_position.distance_to(player.global_position)
		if d < best_d:
			best_d = d
			focus = it
	hud.prompt_text = focus.prompt() if focus != null else ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and focus != null:
		get_viewport().set_input_as_handled()
		use(focus)
	elif event.is_action_pressed("map"):
		get_viewport().set_input_as_handled()
		open_map()


func open_map() -> void:
	if is_instance_valid(_map) or get_tree().paused:
		return
	_map = MapScreenScript.new()
	add_child(_map)
	_map.open(run)


func use(it) -> void:
	if not is_instance_valid(it) or it.used_up or not it.enabled:
		return
	match str(it.kind):
		"door":
			enter_door(int(it.link_index))
		"reward":
			it.used_up = true
			it.visible = false
			grant(str(it.reward_kind), str(it.provider), int(node.get("rarity_bonus", 0)), _open_doors)
		"fountain":
			it.used_up = true
			player.heal(run.stats.max_hp * 0.4)
			Audio.play("skill", -4.0)
			hud.show_banner("THE ANEMO ARCHON'S BLESSING", "Your wounds close", 1.8)
		"merchant":
			var shop = ShopScreenScript.new()
			add_child(shop)
			shop.setup(self)
		"chest":
			it.used_up = true
			run.add_mora(40)
			Audio.play("victory", -6.0)
			grant("artifact", "")
		"npc":
			it.used_up = true
			start_event(str(it.npc_id))


## Event chamber: dialogue, then the chosen effect, then the doors open.
var event_box = null
var event_lines: Array = []  # the opening picked for the current encounter
var last_event_reaction := ""


## Every opening an encounter guest can use (the first is the original).
static func event_line_sets(npc: String) -> Array:
	var ev: Dictionary = EVENTS.get(npc, EVENTS["venti"])
	var sets: Array = [ev["lines"]]
	sets.append_array(ev.get("variants", []))
	return sets


func start_event(npc: String) -> void:
	var ev: Dictionary = EVENTS.get(npc, EVENTS["venti"])
	var sets := event_line_sets(npc)
	event_lines = sets[run.rng.randi() % sets.size()]
	event_box = DialogueScript.new()
	add_child(event_box)
	event_box.setup(npc, event_lines, ev["choices"])
	event_box.finished.connect(_on_event_choice.bind(npc))
	player.input_locked = true


## A short line floats above the guest after a choice.
func _event_reaction(npc: String, choice: String) -> void:
	var ev: Dictionary = EVENTS.get(npc, EVENTS["venti"])
	last_event_reaction = str((ev.get("reactions", {}) as Dictionary).get(choice, ""))
	if last_event_reaction == "":
		return
	var pos: Vector2 = player.global_position
	for it in interactables:
		if is_instance_valid(it) and str(it.kind) == "npc":
			pos = it.global_position
	var info := NpcArt.info(npc)
	var l := UiStyle.label(last_event_reaction, 24, info["accent"], 6)
	l.z_index = 70
	l.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(l)
	l.reset_size()
	l.global_position = pos + Vector2(-l.size.x * 0.5, -170.0)
	var tw := l.create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)


func _on_event_choice(choice: String, npc: String) -> void:
	event_box = null
	player.input_locked = false
	run.events_seen.append("%s:%s" % [npc, choice])
	_event_reaction(npc, choice)
	var max_hp: float = run.stats.max_hp
	match choice:
		"risk":
			player.hp = maxf(1.0, player.hp * 0.75)
			GameState.damage_number(player.global_position + Vector2(0, -90), "Ouch!", Color(1.0, 0.5, 0.4), 26)
			grant("blessing", "bennett", 2, _open_doors)
			return
		"safe":
			player.heal(max_hp * 0.25)
		"wager":
			if run.rng.randf() < 0.5:
				run.add_mora(run.mora)
				hud.show_banner("THE CROWD ROARS", "Your Mora doubles!", 1.8)
			else:
				run.mora = int(run.mora / 2.0)
				hud.show_banner("A TRAGIC TWIST", "Half of your Mora is gone", 1.8)
		"applause":
			player.heal(max_hp * 0.15)
		"knowledge":
			run.stats.reaction_bonus += 0.15
			player.stats.reaction_bonus = run.stats.reaction_bonus
			hud.show_banner("INSIGHT", "+15% reaction damage", 1.6)
		"seed":
			var givers := RunState.available_providers()
			grant("blessing", str(givers[run.rng.randi() % givers.size()]), 1, _open_doors)
			return
		"song":
			player.heal(max_hp * 0.35)
			GameState.fx("swirl", player.global_position + Vector2(0, -40), Element.color_of(Element.Type.ANEMO), 120.0, 0.6)
		"wind":
			grant("blessing", "venti", 1, _open_doors)
			return
	_open_doors()


func enter_door(link_index: int) -> void:
	if _leaving:
		return
	_leaving = true
	player.save_to_run()
	run.advance(link_index)
	Audio.play("dash", -4.0)
	if transitions_enabled:
		GameState.goto_scene_fade(GameState.RUN_ROOM_SCENE)


# --------------------------------------------------------------------------
# End of the descent
# --------------------------------------------------------------------------
func _run_victory() -> void:
	phase = "victory"
	var prev_best: float = float(GameState.progress.get("best_clear_time", 0.0))
	GameState.end_run("victory")
	var unlocks: Array = GameState.record_run_victory(run.run_time)
	new_unlocks.append_array(unlocks)
	_new_best = prev_best <= 0.0 or run.run_time < prev_best
	hud.show_banner("MAGUU KENKI FALLS", "The domain releases you, Traveler", 2.8)
	Audio.play("victory")
	await get_tree().create_timer(2.8, false).timeout
	if is_inside_tree():
		_show_end_screen(true)


## Starglitter: kept between descents (spent in the hub, Milestone 5).
func starglitter_reward(victory: bool) -> int:
	if victory:
		return 100 + run.rooms_cleared * 10 + int(run.mora / 10.0)
	return run.rooms_cleared * 8 + int(run.mora / 20.0)


func _show_end_screen(victory: bool) -> void:
	if not victory:
		GameState.end_run("defeat")
	if _summary != null:
		return
	var sg := starglitter_reward(victory)
	var total := GameState.award_starglitter(sg)
	if victory:
		GameState.record_boss_defeat(run.boss_time)
	GameState.record_run_history({
		"outcome": "victory" if victory else "defeat",
		"weapon": str(player.weapon_data.weapon_name) if is_instance_valid(player) else run.weapon_id,
		"element": Element.name_of(run.element),
		"chambers": run.rooms_cleared,
		"time": run.run_time,
		"kills": run.kills,
	})
	_summary = RunSummaryScript.new()
	add_child(_summary)
	_summary.setup(run, victory, {
		"starglitter": sg,
		"starglitter_total": total,
		"unlocks": new_unlocks,
		"new_best": victory and _new_best,
		"weapon": str(player.weapon_data.weapon_name) if is_instance_valid(player) else "",
	}, _to_hub, _menu)
	get_tree().paused = true


func _new_descent() -> void:
	GameState.start_run()
	GameState.goto_scene_fade(GameState.RUN_ROOM_SCENE)


func abandon() -> void:
	if _summary != null:
		return
	get_tree().paused = false
	GameState.end_run("defeat")
	run.last_hit_by = "your own decision"
	phase = "dead"
	_show_end_screen(false)


## After a descent the wind carries the Traveler back to Mondstadt.
func _to_hub() -> void:
	GameState.run = null
	if transitions_enabled:
		GameState.goto_scene_fade(GameState.HUB_SCENE)


func is_finished() -> bool:
	return phase == "dead" or phase == "victory"


func get_status_text() -> String:
	if is_instance_valid(boss) and phase == "fighting":
		return ""  # the boss bar takes over
	match phase:
		"rest":
			return "Mora %d   ·   Tab: map" % int(run.mora)
		"cleared":
			return "Chamber cleared  ·  claim your reward, then choose a door"
		"dead":
			return "Defeated"
		"victory":
			return "Descent complete"
	if wave_index < 0:
		return "Prepare yourself"
	return "Wave %d / %d   ·   Enemies remaining: %d" % [wave_index + 1, waves.size(), alive]
