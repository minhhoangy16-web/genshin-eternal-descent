class_name WeaponSprites
extends RefCounted
## Optional painted weapon sprites (Milestone 6, Phase C).
##
## Each weapon is painted once, horizontal, pointing right (+X), at 2x display
## size. Files live in res://assets/weapons/: <art>.png plus an optional
## weapons.json {"sword": {"grip": [24, 32]}, ...}. The grip pixel is placed on
## the hand and the sprite is rotated by the weapon's angle from the existing
## weapon code. When a PNG is missing the procedural WeaponArt is used.

const DIR := "res://assets/weapons/"
const SCALE := 0.5
## Default grip pixels from the asset specification (canvas sizes in brackets).
const DEFAULT_GRIP := {
	"sword": Vector2(24, 32),  # 192x64
	"claymore": Vector2(30, 48),  # 288x96
	"polearm": Vector2(60, 32),  # 384x64
	"bow": Vector2(40, 96),  # 96x192
	"catalyst": Vector2(64, 56),  # 128x112
}

static var _cache := {}  # art -> {tex, grip} or {} when absent
static var _grips := {}
static var _grips_loaded := false


static func reload() -> void:
	_cache = {}
	_grips = {}
	_grips_loaded = false


static func _grip_of(art: String) -> Vector2:
	if not _grips_loaded:
		_grips_loaded = true
		if FileAccess.file_exists(DIR + "weapons.json"):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(DIR + "weapons.json"))
			if parsed is Dictionary:
				_grips = parsed
	if _grips.get(art) is Dictionary and _grips[art].get("grip") is Array and _grips[art]["grip"].size() >= 2:
		return Vector2(float(_grips[art]["grip"][0]), float(_grips[art]["grip"][1]))
	return DEFAULT_GRIP.get(art, Vector2(24, 32))


static func get_sprite(art: String) -> Dictionary:
	if not _cache.has(art):
		var path := DIR + art + ".png"
		if ResourceLoader.exists(path):
			var tex := load(path) as Texture2D
			_cache[art] = {"tex": tex, "grip": _grip_of(art)} if tex != null else {}
		else:
			_cache[art] = {}
	return _cache[art]


static func has_sprite(art: String) -> bool:
	return not get_sprite(art).is_empty()


## Draws the weapon sprite with its grip on `hand`. Returns false when no
## sprite exists so WeaponArt can draw the procedural weapon instead.
static func draw(ci: CanvasItem, art: String, hand: Vector2, angle: float, p: Dictionary, glow: Color = Color.TRANSPARENT) -> bool:
	var s := get_sprite(art)
	if s.is_empty():
		return false
	var sc: float = SCALE * float(p.get("scale", 1.0))
	# Mirrored body: flip the weapon on its long axis so edges and the bow's
	# belly keep facing the same way relative to Aether.
	var fy := -1.0 if p.get("flip", false) else 1.0
	ci.draw_set_transform(hand, angle, Vector2(sc, sc * fy))
	if glow.a > 0.0 and art == "sword":
		ci.draw_line(Vector2(18, 0), Vector2(126, 0), glow, 20.0, true)
	ci.draw_texture(s["tex"], -s["grip"], Color(1, 1, 1, p.get("alpha", 1.0)))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true
