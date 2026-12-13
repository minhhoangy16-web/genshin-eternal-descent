class_name RunState
extends RefCounted
## Everything about the current descent: the room map, where Aether is,
## HP/energy/Mora carried between chambers, and every blessing, weapon
## refinement and artifact collected. Lives in GameState.run.

const SIZES := [1, 3, 3, 3, 3, 3, 3, 2, 1]  # chambers per depth (last = Guardian)
const TEMPLATES := ["ruins_court", "long_hall", "cross_shrine", "broken_terrace", "wind_garden"]
const REWARD_WEIGHTS := {"blessing": 50.0, "refinement": 15.0, "mora": 15.0, "max_hp": 10.0, "artifact": 10.0}
const MAX_HP_REWARD := 15.0

var active := true
var weapon_id := "sword"
var element: int = Element.Type.ANEMO
var stats: PlayerStats
var hp := 100.0
var energy := 0.0
var mora := 0
var mods := {}
var boons: Array = []  # [{"id": String, "rarity": int}]
var map: Array = []  # [depth] -> Array of node Dictionaries
var depth := 0
var node_index := 0
var path: Array = []  # [[depth, index], ...]
var rooms_cleared := 0
var kills := 0
var reactions: Dictionary = {}  # reaction name -> times triggered this descent
var damage_dealt := 0.0
var damage_taken := 0.0
var best_hit := 0.0
var mora_earned := 0
var last_hit_by := ""  # who landed the last hit on the Traveler
var boss_time := 0.0  # seconds spent fighting the boss
var rarity_luck := 0  # Archon's Favor ranks (hub upgrade)
var revives := 0  # Statue's Grace: rise again this many times
var events_seen: Array = []

## NPCs that can host an event chamber.
const EVENT_NPCS := ["bennett", "furina", "nahida", "venti"]
var run_time := 0.0
var outcome := ""  # "", "victory", "defeat"
var rng := RandomNumberGenerator.new()

## Each fighting chamber has an elemental theme (its slimes, mages and
## hazards) — see run_room.gd.
const CHAMBER_ELEMENTS := ["pyro", "hydro", "electro", "cryo", "dendro"]


func setup(weapon: String, base: PlayerStats, seed_value: int = -1) -> void:
	weapon_id = weapon
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	stats = base.duplicate() as PlayerStats
	hp = stats.max_hp
	generate_map()
	depth = 0
	node_index = 0
	path = [[0, 0]]


# --------------------------------------------------------------------------
# Map
# --------------------------------------------------------------------------
## Adds Mora and counts it for the run statistics.
func add_mora(amount: int) -> void:
	mora += amount
	mora_earned += amount


func generate_map() -> void:
	map = []
	for d in SIZES.size():
		var row: Array = []
		var used: Array = []
		for i in int(SIZES[d]):
			row.append(_make_node(d, i, used))
		map.append(row)
	_apply_specials()
	for d in SIZES.size() - 1:
		for i in int(SIZES[d]):
			map[d][i]["links"] = _links(i, int(SIZES[d]), int(SIZES[d + 1]))
	map[SIZES.size() - 1][0]["links"] = []


func _make_node(d: int, i: int, used_providers: Array) -> Dictionary:
	var node := {"depth": d, "index": i, "type": "combat", "reward": "blessing", "provider": "",
		"template": TEMPLATES[rng.randi() % TEMPLATES.size()], "links": [], "rarity_bonus": 0}
	node["element"] = CHAMBER_ELEMENTS[rng.randi() % CHAMBER_ELEMENTS.size()]
	if d == 0:
		node["template"] = "ruins_court"
		node["element"] = "pyro"
		node["provider"] = _pick_provider(used_providers)
		return node
	_roll_reward(node, used_providers)
	return node


func _roll_reward(node: Dictionary, used_providers: Array) -> void:
	var total := 0.0
	for k in REWARD_WEIGHTS:
		total += float(REWARD_WEIGHTS[k])
	var roll := rng.randf() * total
	var chosen := "blessing"
	for k in REWARD_WEIGHTS:
		roll -= float(REWARD_WEIGHTS[k])
		if roll <= 0.0:
			chosen = k
			break
	node["reward"] = chosen
	node["provider"] = _pick_provider(used_providers) if chosen == "blessing" else ""


## Blessing givers this player has unlocked (hub progression).
static func available_providers() -> Array:
	var out: Array = []
	for p in BoonDB.BLESSING_PROVIDERS:
		if GameState.is_giver_available(str(p)):
			out.append(p)
	return out


func _pick_provider(used: Array) -> String:
	var all := available_providers()
	var options: Array = []
	for p in all:
		if not used.has(p):
			options.append(p)
	if options.is_empty():
		options = all.duplicate()
	var p: String = options[rng.randi() % options.size()]
	used.append(p)
	return p


func _set_type(d: int, i: int, type: String) -> void:
	var node: Dictionary = map[d][i]
	node["type"] = type
	match type:
		"healing", "shop":
			node["reward"] = "none"
			node["provider"] = ""
			node["template"] = "sanctuary"
		"treasure":
			node["reward"] = "artifact"
			node["provider"] = ""
			node["template"] = "sanctuary"
		"elite":
			node["rarity_bonus"] = 1
			if node["reward"] != "blessing" and node["reward"] != "artifact":
				node["reward"] = "artifact"
		"boss":
			node["reward"] = "none"
			node["provider"] = ""
			node["template"] = "kenki_shrine"
		"event":
			node["reward"] = "none"
			node["provider"] = ""
			node["template"] = "sanctuary"
			node["npc"] = EVENT_NPCS[rng.randi() % EVENT_NPCS.size()]


func _apply_specials() -> void:
	_set_type(3, rng.randi() % 3, "healing")
	_set_type(4, rng.randi() % 3, "elite")
	_set_type(5, rng.randi() % 3, "shop")
	if rng.randf() < 0.5:
		_set_type(2, rng.randi() % 3, "treasure")
	# One NPC encounter on the way (Bennett, Furina, Nahida or Venti).
	var ev_i := rng.randi() % 3
	if str(map[2][ev_i]["type"]) == "treasure":
		ev_i = (ev_i + 1) % 3
	_set_type(2, ev_i, "event")
	_set_type(6, rng.randi() % 3, "elite" if rng.randf() < 0.5 else "treasure")
	_set_type(7, 0, "healing" if rng.randf() < 0.5 else "shop")
	_set_type(SIZES.size() - 1, 0, "boss")


static func _links(i: int, n: int, m: int) -> Array:
	if m <= 1:
		return [0]
	if n <= 1:
		var all: Array = []
		for j in m:
			all.append(j)
		return all
	var center := roundi(float(i) * float(m - 1) / float(n - 1))
	var out: Array = [center]
	var alt: int = center + 1 if center + 1 < m else center - 1
	if alt >= 0 and alt != center:
		out.append(alt)
	out.sort()
	return out


func current() -> Dictionary:
	return map[depth][node_index]


func exits() -> Array:
	var out: Array = []
	if depth + 1 >= map.size():
		return out
	for j in current().get("links", []):
		out.append(map[depth + 1][int(j)])
	return out


func advance(next_index: int) -> void:
	depth += 1
	node_index = clampi(next_index, 0, map[depth].size() - 1)
	path.append([depth, node_index])


func total_depths() -> int:
	return map.size()


# --------------------------------------------------------------------------
# Boons
# --------------------------------------------------------------------------
func mod(key: String) -> float:
	return float(mods.get(key, 0.0))


func has_boon(id: String) -> bool:
	for b in boons:
		if str(b["id"]) == id:
			return true
	return false


func provider_count(provider_id: String) -> int:
	var n := 0
	for b in boons:
		if str(BoonDB.find(str(b["id"])).get("provider", "")) == provider_id:
			n += 1
	return n


func add_boon(id: String, rarity: int = 0) -> bool:
	var entry := BoonDB.find(id)
	if entry.is_empty() or has_boon(id):
		return false
	boons.append({"id": id, "rarity": rarity})
	for eff in entry.get("effects", []):
		var v := BoonDB.effect_value(eff, rarity)
		if eff.has("mod"):
			var key := str(eff["mod"])
			mods[key] = mod(key) + v
		elif eff.has("stat"):
			_apply_stat(str(eff["stat"]), str(eff.get("op", "add")), v)
	return true


func _apply_stat(field: String, op: String, v: float) -> void:
	var cur: float = stats.get(field)
	if op == "mult":
		stats.set(field, cur * (1.0 + v))
	else:
		stats.set(field, cur + v)
	if field == "max_hp" and v > 0.0:
		hp += v


## Three distinct offers (fewer if the pool runs dry). Blessing offers can
## include a Duo blessing once both of its providers have been chosen.
func roll_offers(kind: String, provider_id: String, count: int = 3, min_rarity: int = 0) -> Array:
	var avail: Array = []
	for e in BoonDB.pool(kind, provider_id, weapon_id):
		if has_boon(str(e["id"])):
			continue
		if kind == "artifact" and not GameState.is_artifact_available(str(e["id"])):
			continue
		avail.append(e)
	_shuffle(avail)
	var offers: Array = []
	for e in avail.slice(0, count):
		var r: int = _roll_rarity(min_rarity) if kind == "blessing" else 0
		offers.append({"id": str(e["id"]), "rarity": r})
	if kind == "blessing":
		for duo in BoonDB.pool("duo", "", weapon_id):
			if has_boon(str(duo["id"])):
				continue
			var pair: Array = duo.get("duo", [])
			if not pair.has(provider_id):
				continue
			var ok := true
			for p in pair:
				if provider_count(str(p)) < 1:
					ok = false
			if ok and (offers.size() < count or rng.randf() < 0.5):
				if offers.size() >= count:
					offers.pop_back()
				offers.append({"id": str(duo["id"]), "rarity": 3})
				break
	return offers


func _roll_rarity(min_rarity: int) -> int:
	var total := 0.0
	for r in range(min_rarity, 4):
		total += float(BoonDB.RARITY_WEIGHTS[r])
	var roll := rng.randf() * total
	var picked := min_rarity
	for r in range(min_rarity, 4):
		roll -= float(BoonDB.RARITY_WEIGHTS[r])
		if roll <= 0.0:
			picked = r
			break
	# Archon's Favor: a chance per rank to raise the rarity one tier.
	for i in rarity_luck:
		if picked < 3 and rng.randf() < 0.08:
			picked += 1
	return picked


func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func mora_reward() -> int:
	return 60 + depth * 12


# --------------------------------------------------------------------------
# Shop
# --------------------------------------------------------------------------
func make_shop_stock() -> Array:
	var stock: Array = [
		{"kind": "heal", "name": "Sweet Madame", "desc": "Restore 30% of your Max HP.", "price": 45},
		{"kind": "max_hp", "name": "Mondstadt Hash Brown", "desc": "Max HP +15 (and heal 15).", "price": 75},
	]
	var extra: Array = [
		{"kind": "blessing", "name": "", "desc": "Choose 1 of 3 blessings from %s.", "price": 110},
		{"kind": "refinement", "name": "Weapon Refinement", "desc": "Choose 1 of 3 upgrades for your weapon.", "price": 130},
		{"kind": "artifact", "name": "Artifact Box", "desc": "Choose 1 of 3 artifacts.", "price": 100},
	]
	_shuffle(extra)
	for item in extra.slice(0, 2):
		if item["kind"] == "blessing":
			var givers := available_providers()
			var p: String = givers[rng.randi() % givers.size()]
			var pname := str(BoonDB.provider(p).get("name", p))
			item["provider"] = p
			item["name"] = pname + "'s Blessing"
			item["desc"] = item["desc"] % pname
		stock.append(item)
	return stock
