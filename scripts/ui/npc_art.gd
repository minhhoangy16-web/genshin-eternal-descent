class_name NpcArt
extends RefCounted
## Placeholder art for the Genshin NPCs (hub residents and event guests):
## a small standing figure for the world and a portrait for dialogue boxes.
## Original, simplified shapes in each character's colour scheme.

const NPCS := {
	"venti": {"name": "Venti", "title": "Bard of Mondstadt", "hair": Color(0.16, 0.15, 0.22), "outfit": Color(0.18, 0.5, 0.42), "accent": Color(0.45, 0.95, 0.8), "skin": Color(1.0, 0.88, 0.78), "hat": true, "eye": Color(0.3, 0.85, 0.75), "look": "venti"},
	"katheryne": {"name": "Katheryne", "title": "Adventurers' Guild", "hair": Color(0.55, 0.36, 0.25), "outfit": Color(0.92, 0.9, 0.85), "accent": Color(0.85, 0.7, 0.35), "skin": Color(1.0, 0.88, 0.8), "hat": false, "eye": Color(0.35, 0.7, 0.75), "look": "katheryne"},
	"lisa": {"name": "Lisa", "title": "Librarian of the Knights", "hair": Color(0.45, 0.32, 0.26), "outfit": Color(0.42, 0.25, 0.55), "accent": Color(0.75, 0.55, 1.0), "skin": Color(1.0, 0.87, 0.78), "hat": true, "eye": Color(0.4, 0.7, 0.45), "look": "lisa"},
	"amber": {"name": "Amber", "title": "Outrider", "hair": Color(0.45, 0.25, 0.18), "outfit": Color(0.8, 0.22, 0.2), "accent": Color(1.0, 0.8, 0.5), "skin": Color(1.0, 0.86, 0.76), "hat": false, "eye": Color(0.85, 0.55, 0.2), "look": "amber"},
	"bennett": {"name": "Bennett", "title": "Adventurer", "hair": Color(0.88, 0.86, 0.75), "outfit": Color(0.42, 0.35, 0.22), "accent": Color(1.0, 0.55, 0.3), "skin": Color(1.0, 0.87, 0.78), "hat": false, "eye": Color(0.45, 0.75, 0.4), "look": "bennett"},
	"furina": {"name": "Furina", "title": "Star of the Stage", "hair": Color(0.85, 0.9, 1.0), "outfit": Color(0.16, 0.22, 0.45), "accent": Color(0.45, 0.7, 1.0), "skin": Color(1.0, 0.9, 0.84), "hat": true, "eye": Color(0.4, 0.6, 1.0), "look": "furina"},
	"nahida": {"name": "Nahida", "title": "Lesser Lord Kusanali", "hair": Color(0.92, 0.93, 0.9), "outfit": Color(0.9, 0.95, 0.88), "accent": Color(0.55, 0.85, 0.3), "skin": Color(1.0, 0.9, 0.84), "hat": false, "eye": Color(0.45, 0.8, 0.35), "look": "nahida"},
	"zhongli": {"name": "Zhongli", "title": "Consultant", "hair": Color(0.25, 0.18, 0.14), "outfit": Color(0.32, 0.22, 0.15), "accent": Color(1.0, 0.78, 0.35), "skin": Color(1.0, 0.88, 0.78), "hat": false, "eye": Color(0.95, 0.7, 0.25), "look": "zhongli"},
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


## Portrait for dialogue boxes, drawn inside `rect`: a bust with layered
## hair, anime-style eyes and one signature accessory per character.
static func draw_portrait(ci: CanvasItem, id: String, rect: Rect2) -> void:
	var d := info(id)
	var accent: Color = d["accent"]
	var outfit: Color = d["outfit"]
	var hair: Color = d["hair"]
	var skin: Color = d["skin"]
	var eye: Color = d.get("eye", accent)
	var look: String = str(d.get("look", ""))
	var s := rect.size.x / 200.0
	var c := rect.position + Vector2(rect.size.x * 0.5, rect.size.y * 0.5)
	var o := Art.OUTLINE
	# background: tinted band, soft halo and a faint diamond pattern
	ci.draw_rect(rect, Color(0.05, 0.07, 0.11))
	var bands := 8
	for i in bands:
		var t := float(i) / float(bands)
		var h := rect.size.y / float(bands)
		ci.draw_rect(Rect2(rect.position + Vector2(0, t * rect.size.y), Vector2(rect.size.x, h + 1.0)), Color(accent.r, accent.g, accent.b, 0.26 * (1.0 - t)))
	ci.draw_circle(c + Vector2(0, -16) * s, 78.0 * s, Color(accent.r, accent.g, accent.b, 0.12))
	ci.draw_arc(c + Vector2(0, -16) * s, 84.0 * s, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, 0.25), 2.0 * s)
	for k in 6:
		var p := rect.position + Vector2(rect.size.x * (0.08 + 0.17 * float(k)), rect.size.y * (0.12 + 0.06 * float(k % 2)))
		_diamond(ci, p, 5.0 * s, Color(accent.r, accent.g, accent.b, 0.22))
	var bottom := rect.position.y + rect.size.y
	# hair behind the head
	_hair_back(ci, c, s, hair, accent, look)
	# neck and shoulders
	Art.poly(ci, PackedVector2Array([c + Vector2(-14, 20) * s, c + Vector2(14, 20) * s, c + Vector2(16, 52) * s, c + Vector2(-16, 52) * s]), skin.darkened(0.12))
	var sh := PackedVector2Array([Vector2(c.x - 88 * s, bottom), c + Vector2(-78, 70) * s, c + Vector2(-46, 46) * s, c + Vector2(46, 46) * s, c + Vector2(78, 70) * s, Vector2(c.x + 88 * s, bottom)])
	Art.poly_o(ci, sh, outfit, 3.0 * s)
	Art.poly(ci, PackedVector2Array([c + Vector2(-46, 46) * s, c + Vector2(-16, 50) * s, c + Vector2(0, 80) * s, c + Vector2(16, 50) * s, c + Vector2(46, 46) * s, c + Vector2(30, 62) * s, c + Vector2(0, 96) * s, c + Vector2(-30, 62) * s]), outfit.lightened(0.25))
	ci.draw_polyline(PackedVector2Array([c + Vector2(-46, 47) * s, c + Vector2(-30, 62) * s, c + Vector2(0, 96) * s, c + Vector2(30, 62) * s, c + Vector2(46, 47) * s]), accent, 3.0 * s)
	_diamond(ci, c + Vector2(0, 100) * s, 7.0 * s, accent)
	# face with a soft chin
	var face := PackedVector2Array()
	for k in 24:
		var a := TAU * float(k) / 24.0
		var v := Vector2(cos(a) * 44.0, sin(a) * 46.0)
		if v.y > 10.0:
			v.x *= 1.0 - (v.y - 10.0) / 36.0 * 0.35
			v.y += (v.y - 10.0) * 0.18
		face.append(c + (Vector2(0, -16) + v) * s)
	Art.poly_o(ci, face, skin, 3.0 * s)
	# eyes, brows, blush, mouth
	for side in [-1.0, 1.0]:
		var ec := c + Vector2(17.0 * side, -8) * s
		Art.ellipse(ci, ec, 9.0 * s, 11.0 * s, Color(1, 1, 1))
		Art.ellipse(ci, ec + Vector2(0, 1.5) * s, 7.0 * s, 9.5 * s, eye.darkened(0.25))
		Art.ellipse(ci, ec + Vector2(0, 3.5) * s, 5.0 * s, 6.0 * s, eye.lightened(0.15))
		Art.ellipse(ci, ec + Vector2(0, 1.5) * s, 3.2 * s, 4.5 * s, o)
		ci.draw_circle(ec + Vector2(-2.5 * side, -3) * s, 2.4 * s, Color(1, 1, 1))
		ci.draw_circle(ec + Vector2(2.5 * side, 5) * s, 1.2 * s, Color(1, 1, 1, 0.8))
		ci.draw_arc(ec + Vector2(0, 2) * s, 11.5 * s, PI * 1.12, PI * 1.88, 10, o, 3.2 * s)
		ci.draw_line(ec + Vector2(9.5 * side, -5) * s, ec + Vector2(12.5 * side, -8) * s, o, 2.2 * s)
		ci.draw_line(ec + Vector2(-8 * side, -19) * s, ec + Vector2(8 * side, -21) * s, hair.darkened(0.3), 2.5 * s)
		Art.ellipse(ci, c + Vector2(27.0 * side, 10) * s, 7.0 * s, 3.5 * s, Color(1.0, 0.5, 0.5, 0.28))
	ci.draw_arc(c + Vector2(0, 12) * s, 5.0 * s, 0.35, PI - 0.35, 8, Color(0.55, 0.25, 0.28), 2.2 * s)
	# fringe and accessories
	_fringe(ci, c, s, hair, look)
	_accessory(ci, c, s, d, look)
	ci.draw_rect(rect, Color(accent.r, accent.g, accent.b, 0.9), false, 3.0)


static func _diamond(ci: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	Art.poly(ci, PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.7, 0), p + Vector2(0, r), p + Vector2(-r * 0.7, 0)]), col)


static func _hair_back(ci: CanvasItem, c: Vector2, s: float, hair: Color, accent: Color, look: String) -> void:
	var back := hair.darkened(0.2)
	var length := 30.0
	match look:
		"lisa", "amber", "furina", "zhongli":
			length = 78.0
		"katheryne":
			length = 52.0
		"nahida":
			length = 40.0
	var pts := PackedVector2Array([c + Vector2(-50, -24) * s, c + Vector2(-40, -62) * s, c + Vector2(0, -74) * s, c + Vector2(40, -62) * s, c + Vector2(50, -24) * s, c + Vector2(54, length) * s, c + Vector2(30, length - 10) * s, c + Vector2(-30, length - 10) * s, c + Vector2(-54, length) * s])
	Art.poly_o(ci, pts, back, 3.0 * s)
	if look == "venti":
		for side in [-1.0, 1.0]:
			for k in 3:
				ci.draw_circle(c + Vector2(48.0 * side, 6.0 + 12.0 * float(k)) * s, 6.0 * s, back)
			ci.draw_circle(c + Vector2(48.0 * side, 44) * s, 5.0 * s, accent)
	if look == "nahida":
		Art.poly_o(ci, PackedVector2Array([c + Vector2(40, -40) * s, c + Vector2(80, -20) * s, c + Vector2(92, 30) * s, c + Vector2(70, 60) * s, c + Vector2(66, 10) * s, c + Vector2(44, -14) * s]), hair, 3.0 * s)


static func _fringe(ci: CanvasItem, c: Vector2, s: float, hair: Color, look: String) -> void:
	var top := c + Vector2(0, -64) * s
	var pts := PackedVector2Array([c + Vector2(-50, -18) * s, c + Vector2(-48, -50) * s, c + Vector2(-26, -70) * s, top, c + Vector2(26, -70) * s, c + Vector2(48, -50) * s, c + Vector2(50, -18) * s])
	var tips := [-40.0, -22.0, -6.0, 10.0, 26.0, 42.0]
	var depth := [-6.0, -28.0, -22.0, -30.0, -24.0, -4.0]
	if look == "bennett":
		depth = [-14.0, -38.0, -30.0, -36.0, -34.0, -12.0]
	elif look == "zhongli" or look == "katheryne":
		depth = [-4.0, -34.0, -40.0, -26.0, -30.0, -2.0]
	var fr := PackedVector2Array([c + Vector2(-50, -18) * s])
	for k in tips.size():
		fr.append(c + Vector2(tips[k], depth[k]) * s)
		if k < tips.size() - 1:
			fr.append(c + Vector2((tips[k] + tips[k + 1]) * 0.5, -46.0) * s)
	fr.append(c + Vector2(50, -18) * s)
	fr.append(c + Vector2(48, -52) * s)
	fr.append(c + Vector2(24, -72) * s)
	fr.append(top)
	fr.append(c + Vector2(-26, -72) * s)
	fr.append(c + Vector2(-48, -52) * s)
	if Geometry2D.triangulate_polygon(fr).is_empty():
		fr = pts
	Art.poly(ci, fr, hair)
	ci.draw_arc(c + Vector2(-10, -54) * s, 22.0 * s, PI * 1.15, PI * 1.6, 8, hair.lightened(0.35), 3.0 * s)
	if look == "zhongli":
		ci.draw_line(c + Vector2(-44, -30) * s, c + Vector2(-42, 0) * s, hair.lightened(0.0), 5.0 * s)


static func _accessory(ci: CanvasItem, c: Vector2, s: float, d: Dictionary, look: String) -> void:
	var accent: Color = d["accent"]
	var outfit: Color = d["outfit"]
	match look:
		"venti":
			Art.poly_o(ci, PackedVector2Array([c + Vector2(-58, -50) * s, c + Vector2(56, -58) * s, c + Vector2(40, -78) * s, c + Vector2(4, -96) * s, c + Vector2(-34, -86) * s]), outfit.darkened(0.15), 3.0 * s)
			for k in 5:
				var a := -PI / 2.0 + float(k) * TAU / 5.0
				ci.draw_circle(c + Vector2(34, -74) * s + Vector2.from_angle(a) * 6.0 * s, 4.5 * s, Color(0.95, 0.97, 1.0))
			ci.draw_circle(c + Vector2(34, -74) * s, 3.0 * s, accent)
		"lisa":
			Art.poly_o(ci, PackedVector2Array([c + Vector2(-92, -52) * s, c + Vector2(92, -56) * s, c + Vector2(44, -70) * s, c + Vector2(20, -120) * s, c + Vector2(-10, -136) * s, c + Vector2(-6, -112) * s, c + Vector2(-40, -70) * s]), outfit.darkened(0.25), 3.0 * s)
			ci.draw_line(c + Vector2(-42, -68) * s, c + Vector2(44, -70) * s, accent, 5.0 * s)
			ci.draw_circle(c + Vector2(30, -76) * s, 6.0 * s, Color(0.85, 0.25, 0.45))
		"amber":
			for side in [-1.0, 1.0]:
				Art.poly_o(ci, PackedVector2Array([c + Vector2(4 * side, -70) * s, c + Vector2(30 * side, -116) * s, c + Vector2(50 * side, -104) * s, c + Vector2(22 * side, -66) * s]), Color(0.85, 0.15, 0.15), 3.0 * s)
			ci.draw_circle(c + Vector2(0, -72) * s, 7.0 * s, Color(0.7, 0.1, 0.12))
		"bennett":
			ci.draw_line(c + Vector2(-50, -46) * s, c + Vector2(50, -48) * s, Color(0.35, 0.25, 0.18), 6.0 * s)
			for side in [-1.0, 1.0]:
				Art.ellipse_o(ci, c + Vector2(16.0 * side, -50) * s, 13.0 * s, 10.0 * s, Color(0.45, 0.35, 0.25), 2.5 * s)
				Art.ellipse(ci, c + Vector2(16.0 * side, -50) * s, 8.0 * s, 6.0 * s, Color(1.0, 0.65, 0.35))
				ci.draw_circle(c + Vector2(16.0 * side - 3.0, -53) * s, 2.0 * s, Color(1, 1, 1, 0.8))
		"furina":
			Art.poly_o(ci, PackedVector2Array([c + Vector2(4, -62) * s, c + Vector2(54, -70) * s, c + Vector2(48, -78) * s, c + Vector2(44, -108) * s, c + Vector2(14, -104) * s, c + Vector2(14, -74) * s, c + Vector2(4, -70) * s]), outfit.darkened(0.1), 3.0 * s)
			ci.draw_line(c + Vector2(14, -78) * s, c + Vector2(46, -82) * s, accent, 4.0 * s)
		"nahida":
			var leaf := PackedVector2Array()
			for k in 13:
				var t := float(k) / 12.0
				leaf.append(c + Vector2(30 + t * 34, -58 - t * 18 - sin(t * PI) * 10.0) * s)
			for k in range(11, 0, -1):
				var t := float(k) / 12.0
				leaf.append(c + Vector2(30 + t * 34, -58 - t * 18 + sin(t * PI) * 8.0) * s)
			Art.poly_o(ci, leaf, accent, 2.5 * s)
			ci.draw_line(c + Vector2(30, -58) * s, c + Vector2(62, -76) * s, accent.darkened(0.35), 1.5 * s)
		"zhongli":
			ci.draw_line(c + Vector2(-46, 8) * s, c + Vector2(-46, 30) * s, accent, 2.0 * s)
			_diamond(ci, c + Vector2(-46, 32) * s, 6.0 * s, accent)
			ci.draw_line(c + Vector2(-48, 38) * s, c + Vector2(-50, 54) * s, accent.darkened(0.2), 3.0 * s)
			ci.draw_line(c + Vector2(-44, 38) * s, c + Vector2(-42, 54) * s, accent.darkened(0.2), 3.0 * s)
		"katheryne":
			Art.poly_o(ci, PackedVector2Array([c + Vector2(-44, -60) * s, c + Vector2(44, -60) * s, c + Vector2(38, -74) * s, c + Vector2(-38, -74) * s]), Color(0.95, 0.94, 0.9), 2.5 * s)
			_diamond(ci, c + Vector2(0, -68) * s, 7.0 * s, accent)
	if look == "" and bool(d.get("hat", false)):
		ci.draw_circle(c + Vector2(40, -58) * s, 8.0 * s, accent)
