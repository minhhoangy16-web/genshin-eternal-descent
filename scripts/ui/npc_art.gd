class_name NpcArt
extends RefCounted
## Placeholder art for the Genshin NPCs (hub residents and event guests):
## a small standing figure for the world and a portrait for dialogue boxes.
## Original, simplified shapes in each character's colour scheme.

const NPCS := {
	"venti": {"name": "Venti", "title": "Bard of Mondstadt", "hair": Color(0.16, 0.15, 0.22), "outfit": Color(0.18, 0.5, 0.42), "accent": Color(0.45, 0.95, 0.8), "skin": Color(1.0, 0.88, 0.78), "hat": true},
	"katheryne": {"name": "Katheryne", "title": "Adventurers' Guild", "hair": Color(0.55, 0.36, 0.25), "outfit": Color(0.92, 0.9, 0.85), "accent": Color(0.85, 0.7, 0.35), "skin": Color(1.0, 0.88, 0.8), "hat": false},
	"lisa": {"name": "Lisa", "title": "Librarian of the Knights", "hair": Color(0.45, 0.32, 0.26), "outfit": Color(0.42, 0.25, 0.55), "accent": Color(0.75, 0.55, 1.0), "skin": Color(1.0, 0.87, 0.78), "hat": true},
	"amber": {"name": "Amber", "title": "Outrider", "hair": Color(0.45, 0.25, 0.18), "outfit": Color(0.8, 0.22, 0.2), "accent": Color(1.0, 0.8, 0.5), "skin": Color(1.0, 0.86, 0.76), "hat": false},
	"bennett": {"name": "Bennett", "title": "Adventurer", "hair": Color(0.88, 0.86, 0.75), "outfit": Color(0.42, 0.35, 0.22), "accent": Color(1.0, 0.55, 0.3), "skin": Color(1.0, 0.87, 0.78), "hat": false},
	"furina": {"name": "Furina", "title": "Star of the Stage", "hair": Color(0.85, 0.9, 1.0), "outfit": Color(0.16, 0.22, 0.45), "accent": Color(0.45, 0.7, 1.0), "skin": Color(1.0, 0.9, 0.84), "hat": true},
	"nahida": {"name": "Nahida", "title": "Lesser Lord Kusanali", "hair": Color(0.92, 0.93, 0.9), "outfit": Color(0.9, 0.95, 0.88), "accent": Color(0.55, 0.85, 0.3), "skin": Color(1.0, 0.9, 0.84), "hat": false},
	"zhongli": {"name": "Zhongli", "title": "Consultant", "hair": Color(0.25, 0.18, 0.14), "outfit": Color(0.32, 0.22, 0.15), "accent": Color(1.0, 0.78, 0.35), "skin": Color(1.0, 0.88, 0.78), "hat": false},
}


static func info(id: String) -> Dictionary:
	return NPCS.get(id, {"name": id.capitalize(), "title": "", "hair": Color(0.4, 0.4, 0.4), "outfit": Color(0.5, 0.5, 0.55), "accent": Color(0.8, 0.8, 0.8), "skin": Color(1.0, 0.88, 0.8), "hat": false})


## Standing figure, feet at (0, 0), ~100 px tall. t animates breathing.
static func draw_npc(ci: CanvasItem, id: String, t: float, facing: float = 1.0) -> void:
	var d := info(id)
	var bob := sin(t * 2.0) * 1.5
	Art.shadow(ci, Vector2(0, 2), 24.0, 0.3)
	ci.draw_set_transform(Vector2(0, -bob), 0.0, Vector2(facing, 1.0))
	var outfit: Color = d["outfit"]
	var accent: Color = d["accent"]
	var hair: Color = d["hair"]
	var skin: Color = d["skin"]
	# legs + body
	Art.poly_o(ci, PackedVector2Array([Vector2(-12, -38), Vector2(12, -38), Vector2(10, 0), Vector2(2, 0), Vector2(0, -20), Vector2(-2, 0), Vector2(-10, 0)]), outfit.darkened(0.3))
	Art.poly_o(ci, PackedVector2Array([Vector2(-17, -74), Vector2(17, -74), Vector2(20, -36), Vector2(-20, -36)]), outfit)
	ci.draw_line(Vector2(-16, -48), Vector2(16, -48), accent, 3.0)
	# head
	Art.ellipse_o(ci, Vector2(0, -88), 13.0, 14.0, skin)
	Art.poly(ci, PackedVector2Array([Vector2(-14, -92), Vector2(-12, -102), Vector2(0, -105), Vector2(13, -100), Vector2(15, -86), Vector2(8, -96), Vector2(-6, -95), Vector2(-15, -80)]), hair)
	ci.draw_circle(Vector2(5, -88), 2.0, Color(0.1, 0.08, 0.1))
	ci.draw_circle(Vector2(-3, -88), 2.0, Color(0.1, 0.08, 0.1))
	if bool(d["hat"]):
		Art.poly_o(ci, PackedVector2Array([Vector2(-20, -100), Vector2(20, -100), Vector2(6, -110), Vector2(-4, -122), Vector2(-10, -108)]), outfit.darkened(0.15), 1.5)
		ci.draw_circle(Vector2(12, -104), 3.5, accent)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Portrait for dialogue boxes, drawn inside `rect`.
static func draw_portrait(ci: CanvasItem, id: String, rect: Rect2) -> void:
	var d := info(id)
	var accent: Color = d["accent"]
	ci.draw_rect(rect, Color(0.05, 0.07, 0.11))
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.5)), Color(accent.r, accent.g, accent.b, 0.18))
	var c := rect.get_center() + Vector2(0, rect.size.y * 0.08)
	var s := rect.size.x / 200.0
	var outfit: Color = d["outfit"]
	var hair: Color = d["hair"]
	var skin: Color = d["skin"]
	Art.poly(ci, PackedVector2Array([c + Vector2(-80, 110) * s, c + Vector2(-60, 40) * s, c + Vector2(60, 40) * s, c + Vector2(80, 110) * s]), outfit)
	ci.draw_line(c + Vector2(-50, 70) * s, c + Vector2(50, 70) * s, accent, 5.0 * s)
	Art.ellipse_o(ci, c + Vector2(0, -10) * s, 46.0 * s, 52.0 * s, skin, 3.0)
	Art.poly(ci, PackedVector2Array([c + Vector2(-50, -20) * s, c + Vector2(-44, -58) * s, c + Vector2(0, -70) * s, c + Vector2(46, -56) * s, c + Vector2(52, -10) * s, c + Vector2(28, -44) * s, c + Vector2(-20, -40) * s, c + Vector2(-52, 20) * s]), hair)
	ci.draw_circle(c + Vector2(-16, -6) * s, 5.0 * s, Color(0.12, 0.1, 0.14))
	ci.draw_circle(c + Vector2(16, -6) * s, 5.0 * s, Color(0.12, 0.1, 0.14))
	ci.draw_circle(c + Vector2(-14, -8) * s, 1.8 * s, accent.lightened(0.5))
	ci.draw_circle(c + Vector2(18, -8) * s, 1.8 * s, accent.lightened(0.5))
	ci.draw_arc(c + Vector2(0, 16) * s, 9.0 * s, 0.3, PI - 0.3, 10, Color(0.6, 0.3, 0.3), 2.0)
	if bool(d["hat"]):
		Art.poly(ci, PackedVector2Array([c + Vector2(-66, -46) * s, c + Vector2(66, -46) * s, c + Vector2(20, -76) * s, c + Vector2(-10, -104) * s, c + Vector2(-26, -70) * s]), outfit.darkened(0.2))
		ci.draw_circle(c + Vector2(40, -58) * s, 8.0 * s, accent)
	ci.draw_rect(rect, Color(accent.r, accent.g, accent.b, 0.9), false, 3.0)
