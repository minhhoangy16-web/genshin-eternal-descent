class_name BoonDB
extends RefCounted
## Read-only access to res://data/blessings/boons.json — blessings (by
## provider), duo blessings, weapon refinements and artifacts.
## Each entry: id, provider, name, desc (with {v}), category, element,
## effects: [{"mod": key, "v": [per-rarity values]} or
##           {"stat": PlayerStats field, "op": "add"/"mult", "v": [...], "pct": bool}]

const PATH := "res://data/blessings/boons.json"
const RARITY_NAMES := ["Common", "Rare", "Epic", "Legendary"]
const RARITY_COLORS := [Color(0.88, 0.88, 0.9), Color(0.42, 0.72, 1.0), Color(0.78, 0.5, 1.0), Color(1.0, 0.78, 0.3)]
const RARITY_WEIGHTS := [60.0, 28.0, 10.0, 2.0]
const BLESSING_PROVIDERS := ["venti", "zhongli", "bennett", "kazuha", "xiangling", "fischl", "xingqiu", "nahida"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				_data = parsed
		if _data.is_empty():
			push_error("BoonDB: could not load " + PATH)
			_data = {"providers": {}, "blessings": [], "refinements": [], "artifacts": []}
	return _data


static func provider(id: String) -> Dictionary:
	var providers: Dictionary = data().get("providers", {})
	return providers.get(id, {})


static func provider_color(id: String) -> Color:
	if id == "duo":
		return Color(0.55, 1.0, 0.65)
	var c = provider(id).get("color", [1, 1, 1])
	return Color(float(c[0]), float(c[1]), float(c[2]))


static func all_entries() -> Array:
	var d := data()
	var out: Array = []
	out.append_array(d.get("blessings", []))
	out.append_array(d.get("refinements", []))
	out.append_array(d.get("artifacts", []))
	return out


static func find(id: String) -> Dictionary:
	for e in all_entries():
		if str(e.get("id", "")) == id:
			return e
	return {}


## Entries of a reward kind: "blessing" (by provider), "refinement"
## (for a weapon), "artifact" or "duo".
static func pool(kind: String, provider_id: String, weapon_id: String) -> Array:
	var out: Array = []
	var d := data()
	match kind:
		"blessing":
			for e in d.get("blessings", []):
				if str(e.get("provider", "")) == provider_id:
					out.append(e)
		"duo":
			for e in d.get("blessings", []):
				if str(e.get("provider", "")) == "duo":
					out.append(e)
		"refinement":
			for e in d.get("refinements", []):
				if str(e.get("weapon", "")) == weapon_id:
					out.append(e)
		"artifact":
			out.append_array(d.get("artifacts", []))
	return out


static func effect_value(eff: Dictionary, rarity: int) -> float:
	var vals: Array = eff.get("v", [0.0])
	if vals.is_empty():
		return 0.0
	return float(vals[clampi(rarity, 0, vals.size() - 1)])


## Player-facing description with the rarity's value filled in.
static func describe(entry: Dictionary, rarity: int) -> String:
	var desc := str(entry.get("desc", ""))
	var effects: Array = entry.get("effects", [])
	if desc.contains("{v}") and not effects.is_empty():
		var eff: Dictionary = effects[0]
		var v := absf(effect_value(eff, rarity))
		if bool(eff.get("pct", false)):
			v *= 100.0
		desc = desc.replace("{v}", str(roundi(v)))
	return desc


static func rarity_label(entry: Dictionary, rarity: int) -> String:
	match str(entry.get("provider", "")):
		"weapon":
			return "Refinement"
		"artifact":
			return "Artifact"
		"duo":
			return "Duo"
	return RARITY_NAMES[clampi(rarity, 0, 3)]


static func rarity_color(entry: Dictionary, rarity: int) -> Color:
	match str(entry.get("provider", "")):
		"weapon":
			return Color(0.85, 0.88, 0.95)
		"artifact":
			return Color(0.78, 0.58, 1.0)
		"duo":
			return Color(0.55, 1.0, 0.65)
	return RARITY_COLORS[clampi(rarity, 0, 3)]
