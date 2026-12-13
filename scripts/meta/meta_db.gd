class_name MetaDB
extends RefCounted
## Permanent progression catalogue (spent with Starglitter in the hub).
##   UPGRADES  ranked boosts bought at the Statue of the Seven
##   UNLOCKS   one-time unlocks from Lisa's archives in the Knights' library
## Purchases are stored in GameState.progress ("upgrades", "unlocks").
## Rule of thumb: upgrades soften mistakes, they never replace skill.

const UPGRADES := [
	{"id": "vitality", "name": "Vitality of the Wind", "desc": "+10 Max HP per rank.", "costs": [30, 50, 80, 120, 170]},
	{"id": "might", "name": "Dandelion Might", "desc": "+5% ATK per rank.", "costs": [40, 70, 110, 160, 220]},
	{"id": "swiftness", "name": "Windborne Steps", "desc": "Dash cooldown -8% per rank.", "costs": [50, 90, 140]},
	{"id": "fortune", "name": "Guild Stipend", "desc": "Start each descent with +30 Mora per rank.", "costs": [30, 50, 80, 120]},
	{"id": "recovery", "name": "Dandelion Tea", "desc": "Heal 4% Max HP per rank after each cleared chamber.", "costs": [60, 100, 150]},
	{"id": "mastery", "name": "Elemental Insight", "desc": "Reactions deal +8% damage per rank.", "costs": [60, 110, 170]},
	{"id": "favor", "name": "Archon's Favor", "desc": "Each rank: 8% chance that a blessing is one rarity higher.", "costs": [90, 160]},
	{"id": "grace", "name": "Statue's Grace", "desc": "Once per descent, rise again with 50% HP when you fall.", "costs": [200]},
]

## kind: giver (blessing provider), artifact, element.
const UNLOCKS := [
	{"id": "giver_xiangling", "kind": "giver", "target": "xiangling", "name": "Xiangling's Recipes", "desc": "Xiangling can appear and offer Pyro blessings (Guoba!).", "cost": 80},
	{"id": "giver_fischl", "kind": "giver", "target": "fischl", "name": "Fischl's Grimoire", "desc": "Fischl can appear and offer Electro blessings (Oz!).", "cost": 80},
	{"id": "giver_xingqiu", "kind": "giver", "target": "xingqiu", "name": "Xingqiu's Novel", "desc": "Xingqiu can appear and offer Hydro blessings (Rain Screen).", "cost": 100},
	{"id": "giver_nahida", "kind": "giver", "target": "nahida", "name": "Nahida's Notes", "desc": "Nahida can appear and offer Dendro blessings (Bloom builds).", "cost": 120},
	{"id": "artifact_crimson_witch", "kind": "artifact", "target": "crimson_witch", "name": "Crimson Witch of Flames", "desc": "Adds this artifact set to treasure vaults and shops.", "cost": 60},
	{"id": "artifact_thundering_fury", "kind": "artifact", "target": "thundering_fury", "name": "Thundering Fury", "desc": "Adds this artifact set to treasure vaults and shops.", "cost": 60},
	{"id": "artifact_heart_of_depth", "kind": "artifact", "target": "heart_of_depth", "name": "Heart of Depth", "desc": "Adds this artifact set to treasure vaults and shops.", "cost": 60},
	{"id": "artifact_deepwood", "kind": "artifact", "target": "deepwood", "name": "Deepwood Memories", "desc": "Adds this artifact set to treasure vaults and shops.", "cost": 60},
	{"id": "artifact_archaic_petra", "kind": "artifact", "target": "archaic_petra", "name": "Archaic Petra", "desc": "Adds this artifact set to treasure vaults and shops.", "cost": 60},
	{"id": "element_geo", "kind": "element", "target": "geo", "name": "Resonance of Geo", "desc": "The Traveler can choose Geo at the Domain Gate (Starfell Sword, Wake of Earth). Also earned by defeating Maguu Kenki.", "cost": 300},
]

## Available from the start (no unlock needed).
const BASE_GIVERS := ["venti", "zhongli", "bennett", "kazuha"]
const BASE_ARTIFACTS := ["viridescent", "gladiator", "noblesse", "emblem", "blizzard", "wanderer", "millelith", "berserker"]
const ELEMENTS := ["anemo", "geo"]


static func upgrade(id: String) -> Dictionary:
	for u in UPGRADES:
		if str(u["id"]) == id:
			return u
	return {}


static func unlock(id: String) -> Dictionary:
	for u in UNLOCKS:
		if str(u["id"]) == id:
			return u
	return {}


static func max_rank(id: String) -> int:
	return (upgrade(id).get("costs", []) as Array).size()


## Cost of the next rank, or -1 when maxed.
static func next_cost(id: String, rank: int) -> int:
	var costs: Array = upgrade(id).get("costs", [])
	if rank >= costs.size():
		return -1
	return int(costs[rank])


## Applies every purchased upgrade to a fresh RunState.
static func apply_to_run(run, ranks: Dictionary) -> void:
	var r_v := int(ranks.get("vitality", 0))
	if r_v > 0:
		run.stats.max_hp += 10.0 * r_v
		run.hp = run.stats.max_hp
	var r_m := int(ranks.get("might", 0))
	if r_m > 0:
		run.stats.attack *= 1.0 + 0.05 * r_m
	var r_s := int(ranks.get("swiftness", 0))
	if r_s > 0:
		run.stats.dash_cooldown *= 1.0 - 0.08 * r_s
	var r_f := int(ranks.get("fortune", 0))
	if r_f > 0:
		run.mora += 30 * r_f
	var r_r := int(ranks.get("recovery", 0))
	if r_r > 0:
		run.mods["chamber_heal"] = 4.0 * r_r
	var r_x := int(ranks.get("mastery", 0))
	if r_x > 0:
		run.stats.reaction_bonus += 0.08 * r_x
	run.rarity_luck = int(ranks.get("favor", 0))
	run.revives = int(ranks.get("grace", 0))
