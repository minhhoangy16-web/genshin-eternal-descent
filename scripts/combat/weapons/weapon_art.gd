class_name WeaponArt
extends RefCounted
## Weapon visuals. Unpainted weapons and icons use the procedural art below.

const GOLD := Color(0.93, 0.75, 0.36)
const STEEL := Color(0.86, 0.9, 0.97)
const DARK_STEEL := Color(0.6, 0.65, 0.74)


static func length_of(art: String) -> float:
	match art:
		"claymore":
			return 92.0
		"polearm":
			return 124.0
		"bow":
			return 60.0
		"catalyst":
			return 40.0
	return 63.0


## Draws a weapon with its grip at `hand`, pointing along `angle`.
static func draw(ci: CanvasItem, art: String, hand: Vector2, angle: float, p: Dictionary, glow: Color = Color(0, 0, 0, 0)) -> void:
	# The finished sword is also used with the procedural character.
	if (art == "sword" or p.get("sprite", false)) and WeaponSprites.draw(ci, art, hand, angle, p, glow):
		return
	match art:
		"claymore":
			_claymore(ci, hand, angle, p, glow)
		"polearm":
			_polearm(ci, hand, angle, p, glow)
		"bow":
			_bow(ci, hand, angle, p)
		"catalyst":
			_catalyst(ci, hand, p)
		_:
			AetherArt.draw_sword(ci, hand, angle, p, glow)


static func _claymore(ci: CanvasItem, hand: Vector2, angle: float, p: Dictionary, glow: Color) -> void:
	var sc: float = p.get("scale", 1.0)
	ci.draw_set_transform(hand, angle, Vector2(sc, sc))
	if glow.a > 0.0:
		ci.draw_line(Vector2(14, 0), Vector2(90, 0), glow, 18.0)
	Art.poly_o(ci, PackedVector2Array([
		Vector2(14, -8), Vector2(76, -9), Vector2(92, 0), Vector2(76, 9), Vector2(14, 8)]),
		AetherArt.c(DARK_STEEL, p), 2.5)
	Art.poly(ci, PackedVector2Array([Vector2(16, -8), Vector2(76, -9), Vector2(90, -1), Vector2(16, -1)]), AetherArt.c(STEEL, p))
	ci.draw_line(Vector2(20, 2), Vector2(72, 2), AetherArt.c(Color(0.35, 0.38, 0.45), p), 2.0)
	ci.draw_rect(Rect2(8, -15, 7, 30), AetherArt.c(GOLD, p))
	ci.draw_rect(Rect2(-14, -3, 22, 6), AetherArt.c(Color(0.32, 0.2, 0.14), p))
	Art.ellipse_o(ci, Vector2(-16, 0), 4.5, 4.5, AetherArt.c(GOLD, p), 1.5)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _polearm(ci: CanvasItem, hand: Vector2, angle: float, p: Dictionary, glow: Color) -> void:
	var sc: float = p.get("scale", 1.0)
	ci.draw_set_transform(hand, angle, Vector2(sc, sc))
	if glow.a > 0.0:
		ci.draw_line(Vector2(80, 0), Vector2(126, 0), glow, 12.0)
	ci.draw_line(Vector2(-44, 0), Vector2(98, 0), AetherArt.c(Art.OUTLINE, p), 6.0)
	ci.draw_line(Vector2(-43, 0), Vector2(97, 0), AetherArt.c(Color(0.5, 0.2, 0.17), p), 3.5)
	for x in [-30.0, 20.0, 90.0]:
		ci.draw_rect(Rect2(x, -3, 5, 6), AetherArt.c(GOLD, p))
	Art.poly_o(ci, PackedVector2Array([Vector2(94, -6), Vector2(108, -4), Vector2(126, 0), Vector2(108, 4), Vector2(94, 6)]), AetherArt.c(STEEL, p), 2.0)
	Art.ellipse(ci, Vector2(90, 8), 3.0, 6.0, AetherArt.c(Color(0.85, 0.2, 0.2), p))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _bow(ci: CanvasItem, hand: Vector2, angle: float, p: Dictionary) -> void:
	var sc: float = p.get("scale", 1.0)
	var pull: float = p.get("pull", 0.0)
	ci.draw_set_transform(hand, angle, Vector2(sc, sc))
	ci.draw_arc(Vector2(-14, 0), 36.0, -1.2, 1.2, 24, AetherArt.c(Art.OUTLINE, p), 7.0)
	ci.draw_arc(Vector2(-14, 0), 36.0, -1.2, 1.2, 24, AetherArt.c(Color(0.55, 0.38, 0.22), p), 4.0)
	ci.draw_arc(Vector2(-14, 0), 36.0, -0.25, 0.25, 8, AetherArt.c(GOLD, p), 4.0)
	var top := Vector2(-14, 0) + Vector2.from_angle(-1.2) * 36.0
	var bottom := Vector2(-14, 0) + Vector2.from_angle(1.2) * 36.0
	var nock := Vector2(top.x - 26.0 * pull, 0)
	var string_col := AetherArt.c(Color(0.95, 0.95, 0.9), p)
	ci.draw_line(top, nock, string_col, 1.5)
	ci.draw_line(nock, bottom, string_col, 1.5)
	if pull > 0.05:
		var arrow_col: Color = p.get("arrow_color", Color.WHITE)
		ci.draw_line(nock, Vector2(30, 0), AetherArt.c(Color(0.6, 0.42, 0.25), p), 2.5)
		Art.poly(ci, PackedVector2Array([Vector2(38, 0), Vector2(30, -4), Vector2(30, 4)]), AetherArt.c(Color(0.92, 0.92, 0.96), p))
		ci.draw_circle(Vector2(34, 0), 4.0 + 6.0 * pull, Color(arrow_col, 0.25 * pull))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _catalyst(ci: CanvasItem, hand: Vector2, p: Dictionary) -> void:
	var sc: float = p.get("scale", 1.0)
	ci.draw_set_transform(hand, 0.0, Vector2(sc, sc))
	Art.poly_o(ci, PackedVector2Array([Vector2(-16, -12), Vector2(16, -12), Vector2(16, 12), Vector2(-16, 12)]), AetherArt.c(Color(0.3, 0.45, 0.62), p), 2.0)
	ci.draw_line(Vector2(0, -12), Vector2(0, 12), AetherArt.c(GOLD, p), 2.0)
	var orb: Color = p.get("orb_color", Color(0.45, 1.0, 0.8))
	ci.draw_circle(Vector2(0, -26), 11.0, AetherArt.c(Color(orb, 0.35), p))
	ci.draw_circle(Vector2(0, -26), 6.0, AetherArt.c(orb.lightened(0.5), p))
	ci.draw_line(Vector2(-12, -6), Vector2(12, -6), AetherArt.c(Color(0.85, 0.78, 0.6), p), 2.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Weapon icon centred on `center` (for menus).
static func draw_icon(ci: CanvasItem, center: Vector2, art: String, size: float, available: bool) -> void:
	var p := {"scale": size, "alpha": 1.0 if available else 0.45}
	if not available:
		p["tint"] = 0.0
	var ang := -PI * 0.25
	if art == "catalyst":
		draw(ci, art, center + Vector2(0, 10.0 * size), 0.0, p)
		return
	if art == "bow":
		draw(ci, art, center + Vector2(6, 0) * size, -PI * 0.5 + 0.2, p)
		return
	var length := length_of(art) * size
	var hand := center - Vector2.from_angle(ang) * length * 0.45
	draw(ci, art, hand, ang, p)
