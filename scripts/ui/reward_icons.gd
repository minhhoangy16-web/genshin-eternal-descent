class_name RewardIcons
extends RefCounted
## Procedural icons for rewards and room types (doors, map, cards, shop).

const MORA := Color(1.0, 0.82, 0.35)
const HEART := Color(1.0, 0.42, 0.5)
const HEAL := Color(0.45, 1.0, 0.6)
const ARTIFACT := Color(0.78, 0.58, 1.0)
const REFINE := Color(0.82, 0.86, 0.95)
const SHOP := Color(0.95, 0.7, 0.35)
const GUARDIAN := Color(1.0, 0.35, 0.35)
const EVENT := Color(0.98, 0.62, 0.8)


static func node_color(node: Dictionary) -> Color:
	match str(node.get("type", "combat")):
		"healing":
			return HEAL
		"shop":
			return SHOP
		"treasure":
			return ARTIFACT
		"boss":
			return GUARDIAN
		"event":
			return EVENT
	return reward_color(str(node.get("reward", "")), str(node.get("provider", "")))


static func reward_color(reward: String, provider: String) -> Color:
	match reward:
		"blessing":
			return BoonDB.provider_color(provider)
		"refinement":
			return REFINE
		"mora":
			return MORA
		"max_hp":
			return HEART
		"artifact":
			return ARTIFACT
	return Color(0.7, 0.7, 0.75)


static func reward_name(reward: String, provider: String) -> String:
	match reward:
		"blessing":
			return str(BoonDB.provider(provider).get("name", "?")) + "'s Blessing"
		"refinement":
			return "Weapon Refinement"
		"mora":
			return "Mora"
		"max_hp":
			return "Max HP (Sweet Madame)"
		"artifact":
			return "Artifact"
	return ""


static func node_name(node: Dictionary) -> String:
	var t := str(node.get("type", "combat"))
	match t:
		"healing":
			return "Statue of the Seven (heal)"
		"shop":
			return "Marjorie's Stall (shop)"
		"treasure":
			return "Treasure Vault (artifact)"
		"boss":
			return "Maguu Kenki (boss)"
		"event":
			return "Encounter: " + str(NpcArt.info(str(node.get("npc", "venti")))["name"])
	var prefix: String = "Elite: " if t == "elite" else ""
	return prefix + reward_name(str(node.get("reward", "")), str(node.get("provider", "")))


## Icon for a map node / door.
static func draw_node_icon(ci: CanvasItem, c: Vector2, node: Dictionary, r: float) -> void:
	var t := str(node.get("type", "combat"))
	match t:
		"healing":
			_base(ci, c, r, HEAL)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.15, -r * 0.5), Vector2(r * 0.3, r)), Color(1, 1, 1))
			ci.draw_rect(Rect2(c + Vector2(-r * 0.5, -r * 0.15), Vector2(r, r * 0.3)), Color(1, 1, 1))
		"shop":
			_base(ci, c, r, SHOP)
			_coin(ci, c + Vector2(-r * 0.2, r * 0.1), r * 0.38)
			_coin(ci, c + Vector2(r * 0.25, -r * 0.15), r * 0.34)
		"treasure":
			_base(ci, c, r, ARTIFACT)
			_chest(ci, c, r * 0.55)
		"boss":
			_base(ci, c, r, GUARDIAN)
			Art.poly(ci, PackedVector2Array([c + Vector2(-r * 0.55, -r * 0.1), c + Vector2(-r * 0.75, -r * 0.7), c + Vector2(-r * 0.25, -r * 0.35)]), Color(1, 1, 1))
			Art.poly(ci, PackedVector2Array([c + Vector2(r * 0.55, -r * 0.1), c + Vector2(r * 0.25, -r * 0.35), c + Vector2(r * 0.75, -r * 0.7)]), Color(1, 1, 1))
			ci.draw_circle(c + Vector2(0, r * 0.1), r * 0.42, Color(1, 1, 1))
			ci.draw_circle(c + Vector2(-r * 0.15, r * 0.05), r * 0.09, Color(0.3, 0.05, 0.05))
			ci.draw_circle(c + Vector2(r * 0.15, r * 0.05), r * 0.09, Color(0.3, 0.05, 0.05))
		"event":
			_base(ci, c, r, EVENT)
			# speech bubble
			ci.draw_circle(c + Vector2(0, -r * 0.1), r * 0.48, Color(1, 1, 1))
			Art.poly(ci, PackedVector2Array([c + Vector2(-r * 0.25, r * 0.25), c + Vector2(-r * 0.05, r * 0.3), c + Vector2(-r * 0.4, r * 0.6)]), Color(1, 1, 1))
			for i in 3:
				ci.draw_circle(c + Vector2((float(i) - 1.0) * r * 0.22, -r * 0.1), r * 0.07, EVENT.darkened(0.3))
		_:
			draw_reward_icon(ci, c, str(node.get("reward", "")), str(node.get("provider", "")), r)
	if t == "elite":
		ci.draw_arc(c, r + 5.0, 0.0, TAU, 32, Color(1.0, 0.8, 0.3), 3.0)
		_star(ci, c + Vector2(r * 0.75, -r * 0.75), r * 0.3, Color(1.0, 0.8, 0.3))


static func draw_reward_icon(ci: CanvasItem, c: Vector2, reward: String, provider: String, r: float) -> void:
	var col := reward_color(reward, provider)
	_base(ci, c, r, col)
	match reward:
		"blessing":
			draw_provider_glyph(ci, c, provider, r)
		"refinement":
			ci.draw_line(c + Vector2(-r * 0.5, r * 0.5), c + Vector2(r * 0.45, -r * 0.45), Color(1, 1, 1), r * 0.16)
			ci.draw_line(c + Vector2(-r * 0.3, r * 0.05), c + Vector2(-r * 0.05, r * 0.3), Color(1, 1, 1), r * 0.12)
			ci.draw_circle(c + Vector2(r * 0.5, -r * 0.5), r * 0.1, Color(1, 1, 1))
		"mora":
			_coin(ci, c, r * 0.55)
		"max_hp":
			ci.draw_circle(c + Vector2(-r * 0.22, -r * 0.12), r * 0.28, Color(1, 1, 1))
			ci.draw_circle(c + Vector2(r * 0.22, -r * 0.12), r * 0.28, Color(1, 1, 1))
			Art.poly(ci, PackedVector2Array([c + Vector2(-r * 0.48, -r * 0.02), c + Vector2(r * 0.48, -r * 0.02), c + Vector2(0, r * 0.52)]), Color(1, 1, 1))
		"artifact":
			for i in 5:
				var a := -PI / 2.0 + float(i) * TAU / 5.0
				ci.draw_circle(c + Vector2.from_angle(a) * r * 0.3, r * 0.2, Color(1, 1, 1, 0.95))
			ci.draw_circle(c, r * 0.16, ARTIFACT.darkened(0.3))


## Provider emblem (see Emblems); unknown givers fall back to their initial.
static func draw_provider_glyph(ci: CanvasItem, c: Vector2, provider: String, r: float) -> void:
	if Emblems.has_provider(provider):
		Emblems.draw_provider(ci, c, provider, r, BoonDB.provider_color(provider).darkened(0.1))
		return
	var info := BoonDB.provider(provider)
	var letter := str(info.get("glyph", str(info.get("name", "?")).substr(0, 1)))
	if provider == "duo":
		letter = "∞"
	var font := ThemeDB.fallback_font
	var size := int(r * (1.05 if letter.length() < 2 else 0.8))
	var w := r * 2.0
	ci.draw_string_outline(font, c + Vector2(-r, r * 0.36), letter, HORIZONTAL_ALIGNMENT_CENTER, w, size, 4, Color(0, 0, 0, 0.6))
	ci.draw_string(font, c + Vector2(-r, r * 0.36), letter, HORIZONTAL_ALIGNMENT_CENTER, w, size, Color(1, 1, 1))


static func _base(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(c, r + 3.0, Color(0, 0, 0, 0.55))
	ci.draw_circle(c, r, col.darkened(0.35))
	ci.draw_circle(c, r * 0.82, col.darkened(0.1))
	ci.draw_arc(c, r, 0.0, TAU, 32, col.lightened(0.3), 2.0)


static func _coin(ci: CanvasItem, c: Vector2, r: float) -> void:
	ci.draw_circle(c, r, Color(0.55, 0.38, 0.1))
	ci.draw_circle(c, r * 0.85, Color(1.0, 0.85, 0.4))
	ci.draw_arc(c, r * 0.55, 0.0, TAU, 20, Color(0.75, 0.55, 0.15), 2.0)


static func _chest(ci: CanvasItem, c: Vector2, r: float) -> void:
	ci.draw_rect(Rect2(c + Vector2(-r, -r * 0.2), Vector2(r * 2.0, r * 1.1)), Color(0.55, 0.32, 0.15))
	ci.draw_rect(Rect2(c + Vector2(-r, -r * 0.7), Vector2(r * 2.0, r * 0.5)), Color(0.68, 0.42, 0.2))
	ci.draw_rect(Rect2(c + Vector2(-r * 0.15, -r * 0.35), Vector2(r * 0.3, r * 0.4)), Color(1.0, 0.85, 0.4))


static func _star(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + float(i) * PI / 5.0
		var rr: float = r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2.from_angle(a) * rr)
	ci.draw_colored_polygon(pts, col)
