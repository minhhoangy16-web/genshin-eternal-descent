class_name Emblems
extends RefCounted
## Vector emblems for blessing givers and blessing categories.
## Original, simplified symbols drawn in code (no image files), so they stay
## sharp at any size and match the procedural art of the rest of the game.
## Every function draws around centre `c` and fits inside radius `r`.

const W := Color(1, 1, 1)

const ELEMENT_COLORS := {
	"Anemo": Color(0.45, 1.0, 0.8),
	"Geo": Color(1.0, 0.8, 0.35),
	"Pyro": Color(1.0, 0.5, 0.25),
	"Hydro": Color(0.35, 0.66, 1.0),
	"Electro": Color(0.72, 0.48, 1.0),
	"Dendro": Color(0.55, 0.85, 0.3),
	"Cryo": Color(0.6, 0.9, 1.0),
}

const CATEGORY_ICONS := {
	"Normal Attack": "sword",
	"Charged Attack": "charged",
	"Elemental Skill": "skill",
	"Elemental Burst": "burst",
	"Dash": "dash",
	"Reaction": "reaction",
	"Defense": "shield",
	"Damage": "damage",
	"Critical": "crit",
	"Healing": "heal",
	"Companion": "companion",
	"Elemental": "element",
	"Duo": "duo",
	"Weapon": "sword",
	"Artifact Set": "flower",
}


static func has_provider(provider: String) -> bool:
	return provider in ["venti", "zhongli", "bennett", "kazuha", "xiangling", "fischl", "xingqiu", "nahida", "duo"]


static func element_color(element: String) -> Color:
	return ELEMENT_COLORS.get(element, Color(0.85, 0.85, 0.9))


## Giver emblem in white over a coloured disc (the disc is drawn by the caller).
## `shade` is used for small cut-outs inside the white shapes.
static func draw_provider(ci: CanvasItem, c: Vector2, provider: String, r: float, shade: Color) -> void:
	match provider:
		"venti":
			_venti(ci, c, r, shade)
		"zhongli":
			_zhongli(ci, c, r, shade)
		"bennett":
			_bennett(ci, c, r, shade)
		"kazuha":
			_kazuha(ci, c, r, shade)
		"xiangling":
			_xiangling(ci, c, r, shade)
		"fischl":
			_fischl(ci, c, r, shade)
		"xingqiu":
			_xingqiu(ci, c, r, shade)
		"nahida":
			_nahida(ci, c, r, shade)
		"duo":
			_duo(ci, c, r)


## Small category badge: dark disc, coloured ring, white symbol.
static func draw_category_badge(ci: CanvasItem, c: Vector2, category: String, r: float, col: Color, element: String = "") -> void:
	ci.draw_circle(c, r + 2.0, Color(0, 0, 0, 0.6))
	ci.draw_circle(c, r, Color(0.07, 0.09, 0.13))
	ci.draw_arc(c, r, 0.0, TAU, 28, col, maxf(1.5, r * 0.12))
	draw_category(ci, c, category, r * 0.72, element)


static func draw_category(ci: CanvasItem, c: Vector2, category: String, r: float, element: String = "") -> void:
	var w := maxf(1.5, r * 0.18)
	match str(CATEGORY_ICONS.get(category, "")):
		"sword":
			_sword(ci, c, r, w)
		"charged":
			_sword(ci, c + Vector2(r * 0.12, -r * 0.05), r * 0.85, w)
			ci.draw_arc(c, r * 0.95, PI * 0.55, PI * 1.25, 12, W, w * 0.8)
		"skill":
			_star4(ci, c, r * 0.95, r * 0.3, W)
			ci.draw_arc(c, r * 0.55, 0.0, TAU, 20, W, w * 0.6)
		"burst":
			for i in 8:
				var a := float(i) * TAU / 8.0
				var len: float = r if i % 2 == 0 else r * 0.65
				ci.draw_line(c + Vector2.from_angle(a) * r * 0.3, c + Vector2.from_angle(a) * len, W, w)
			ci.draw_circle(c, r * 0.24, W)
		"dash":
			for k in 2:
				var x := (float(k) - 0.5) * r * 0.7
				ci.draw_polyline(PackedVector2Array([c + Vector2(x - r * 0.3, -r * 0.6), c + Vector2(x + r * 0.25, 0), c + Vector2(x - r * 0.3, r * 0.6)]), W, w)
		"reaction":
			ci.draw_arc(c + Vector2(-r * 0.3, 0), r * 0.55, 0.0, TAU, 20, W, w)
			ci.draw_arc(c + Vector2(r * 0.3, 0), r * 0.55, 0.0, TAU, 20, W, w)
			ci.draw_circle(c, r * 0.16, W)
		"shield":
			var pts := PackedVector2Array([c + Vector2(0, -r * 0.9), c + Vector2(r * 0.75, -r * 0.6), c + Vector2(r * 0.65, r * 0.2), c + Vector2(0, r * 0.95), c + Vector2(-r * 0.65, r * 0.2), c + Vector2(-r * 0.75, -r * 0.6)])
			_fill(ci, pts, W)
			ci.draw_line(c + Vector2(0, -r * 0.55), c + Vector2(0, r * 0.55), Color(0.07, 0.09, 0.13), w * 0.7)
		"damage":
			_fill(ci, PackedVector2Array([c + Vector2(0, -r * 0.95), c + Vector2(r * 0.7, -r * 0.1), c + Vector2(r * 0.25, -r * 0.1), c + Vector2(r * 0.25, r * 0.85), c + Vector2(-r * 0.25, r * 0.85), c + Vector2(-r * 0.25, -r * 0.1), c + Vector2(-r * 0.7, -r * 0.1)]), W)
		"crit":
			ci.draw_arc(c, r * 0.6, 0.0, TAU, 20, W, w)
			for i in 4:
				var d := Vector2.from_angle(float(i) * PI * 0.5)
				ci.draw_line(c + d * r * 0.35, c + d * r, W, w)
			ci.draw_circle(c, r * 0.14, W)
		"heal":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.22, -r * 0.8), Vector2(r * 0.44, r * 1.6)), W)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.8, -r * 0.22), Vector2(r * 1.6, r * 0.44)), W)
		"companion":
			ci.draw_circle(c + Vector2(0, r * 0.3), r * 0.42, W)
			for i in 4:
				var a := PI + PI * (0.18 + 0.213 * float(i))
				ci.draw_circle(c + Vector2(0, r * 0.25) + Vector2.from_angle(a) * r * 0.78, r * 0.2, W)
		"element":
			var col := element_color(element)
			var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.7, 0), c + Vector2(0, r), c + Vector2(-r * 0.7, 0)])
			_fill(ci, pts, col)
			_fill(ci, PackedVector2Array([c + Vector2(0, -r * 0.55), c + Vector2(r * 0.35, 0), c + Vector2(0, r * 0.1), c + Vector2(-r * 0.35, 0)]), col.lightened(0.6))
		"duo":
			ci.draw_arc(c + Vector2(-r * 0.28, 0), r * 0.5, 0.0, TAU, 20, W, w)
			ci.draw_arc(c + Vector2(r * 0.28, 0), r * 0.5, 0.0, TAU, 20, Color(0.55, 1.0, 0.65), w)
		"flower":
			for i in 5:
				var a := -PI / 2.0 + float(i) * TAU / 5.0
				ci.draw_circle(c + Vector2.from_angle(a) * r * 0.5, r * 0.36, W)
			ci.draw_circle(c, r * 0.26, Color(0.78, 0.58, 1.0))
		_:
			ci.draw_circle(c, r * 0.3, W)


# --- giver emblems -----------------------------------------------------------

## Venti: a feather caught in a gust.
static func _venti(ci: CanvasItem, c: Vector2, r: float, shade: Color) -> void:
	var a := c + Vector2(-r * 0.42, r * 0.55)
	var b := c + Vector2(r * 0.38, -r * 0.6)
	_fill(ci, _leaf(a, b, r * 0.32, 0.15), W)
	ci.draw_line(a + (b - a) * 0.05, b - (b - a) * 0.1, shade, maxf(1.5, r * 0.06))
	for i in 3:
		var t := 0.35 + float(i) * 0.17
		var p := a.lerp(b, t)
		var n := (b - a).normalized().orthogonal()
		ci.draw_line(p, p + n * r * 0.18 - (b - a).normalized() * r * 0.1, shade, maxf(1.0, r * 0.04))
	ci.draw_line(a, a + (a - b).normalized() * r * 0.22, W, maxf(1.5, r * 0.07))
	ci.draw_arc(c + Vector2(r * 0.05, r * 0.1), r * 0.72, PI * 0.15, PI * 0.62, 14, W, maxf(1.5, r * 0.08))
	ci.draw_arc(c + Vector2(-r * 0.05, -r * 0.05), r * 0.72, PI * 1.15, PI * 1.55, 14, W, maxf(1.5, r * 0.08))


## Zhongli: a faceted geo crystal with stone corners.
static func _zhongli(ci: CanvasItem, c: Vector2, r: float, shade: Color) -> void:
	var o := PackedVector2Array([c + Vector2(0, -r * 0.72), c + Vector2(r * 0.6, 0), c + Vector2(0, r * 0.72), c + Vector2(-r * 0.6, 0)])
	_fill(ci, o, W)
	var i := PackedVector2Array([c + Vector2(0, -r * 0.36), c + Vector2(r * 0.3, 0), c + Vector2(0, r * 0.36), c + Vector2(-r * 0.3, 0)])
	_fill(ci, i, shade)
	ci.draw_line(c + Vector2(0, -r * 0.72), c + Vector2(0, -r * 0.36), shade, maxf(1.0, r * 0.05))
	ci.draw_line(c + Vector2(0, r * 0.72), c + Vector2(0, r * 0.36), shade, maxf(1.0, r * 0.05))
	ci.draw_circle(c, r * 0.1, W)
	for k in 4:
		var d := Vector2.from_angle(PI * 0.25 + float(k) * PI * 0.5)
		var p := c + d * r * 0.72
		ci.draw_line(p - d.orthogonal() * r * 0.12, p + d.orthogonal() * r * 0.12, W, maxf(1.5, r * 0.08))


## Bennett: a bold flame with a lucky sparkle.
static func _bennett(ci: CanvasItem, c: Vector2, r: float, shade: Color) -> void:
	_fill(ci, _flame(c + Vector2(-r * 0.08, r * 0.08), r * 0.78), W)
	_fill(ci, _flame(c + Vector2(-r * 0.08, r * 0.3), r * 0.38), shade)
	_star4(ci, c + Vector2(r * 0.5, -r * 0.48), r * 0.26, r * 0.07, W)


## Kazuha: a maple leaf drifting on the wind.
static func _kazuha(ci: CanvasItem, c: Vector2, r: float, shade: Color) -> void:
	var half := [Vector2(0.0, -1.0), Vector2(0.14, -0.66), Vector2(0.3, -0.74), Vector2(0.22, -0.36), Vector2(0.6, -0.52), Vector2(0.95, -0.4), Vector2(0.7, -0.2), Vector2(0.8, -0.04), Vector2(0.4, 0.04), Vector2(0.6, 0.32), Vector2(0.32, 0.24), Vector2(0.1, 0.36)]
	var pts := PackedVector2Array()
	var lc := c + Vector2(0, -r * 0.08)
	for v in half:
		pts.append(lc + v * r * 0.78)
	for k in range(half.size() - 1, -1, -1):
		var v: Vector2 = half[k]
		if v.x > 0.0:
			pts.append(lc + Vector2(-v.x, v.y) * r * 0.78)
	_fill(ci, pts, W)
	var base := lc + Vector2(0, r * 0.26)
	ci.draw_line(base, base + Vector2(r * 0.1, r * 0.52), W, maxf(1.5, r * 0.08))
	for v in [Vector2(0, -0.78), Vector2(0.62, -0.38), Vector2(-0.62, -0.38), Vector2(0.4, 0.2), Vector2(-0.4, 0.2)]:
		ci.draw_line(base, lc + v * r * 0.7, shade, maxf(1.0, r * 0.045))
	ci.draw_arc(c + Vector2(-r * 0.15, r * 0.2), r * 0.72, PI * 0.6, PI * 0.95, 10, W, maxf(1.5, r * 0.06))


## Xiangling: a hooked chili pepper with a little flame.
static func _xiangling(ci: CanvasItem, c: Vector2, r: float, shade: Color) -> void:
	var p0 := c + Vector2(-r * 0.42, -r * 0.42)
	var p1 := c + Vector2(-r * 0.45, r * 0.55)
	var p2 := c + Vector2(r * 0.6, r * 0.55)
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	var n := 16
	for k in n + 1:
		var t := float(k) / float(n)
		var p := p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)
		var tan := (p1 - p0).lerp(p2 - p1, t).normalized()
		var wdt := r * 0.22 * pow(1.0 - t, 0.7) * minf(1.0, 0.55 + t * 3.0)
		top.append(p + tan.orthogonal() * wdt)
		bot.append(p - tan.orthogonal() * wdt)
	bot.reverse()
	top.append_array(bot)
	_fill(ci, top, W)
	var cap := p0 + Vector2(r * 0.02, -r * 0.02)
	_fill(ci, PackedVector2Array([cap + Vector2(-r * 0.24, r * 0.02), cap + Vector2(-r * 0.08, -r * 0.1), cap + Vector2(r * 0.1, -r * 0.06), cap + Vector2(r * 0.24, r * 0.06), cap + Vector2(0, r * 0.12)]), W)
	ci.draw_line(cap + Vector2(-r * 0.24, r * 0.07), cap + Vector2(r * 0.24, r * 0.1), shade, maxf(1.0, r * 0.04))
	ci.draw_line(cap + Vector2(0, -r * 0.06), cap + Vector2(r * 0.1, -r * 0.3), W, maxf(1.5, r * 0.08))
	ci.draw_arc(c + Vector2(-r * 0.05, r * 0.05), r * 0.3, PI * 0.6, PI * 0.95, 8, shade, maxf(1.0, r * 0.05))
	_fill(ci, _flame(c + Vector2(r * 0.42, -r * 0.3), r * 0.42), W)


## Fischl: a night raven over a lightning mark.
static func _fischl(ci: CanvasItem, c: Vector2, r: float, shade: Color) -> void:
	var b := c + Vector2(0, -r * 0.18)
	var wing := PackedVector2Array([b + Vector2(0, r * 0.08), b + Vector2(-r * 0.3, -r * 0.2), b + Vector2(-r * 0.82, -r * 0.3), b + Vector2(-r * 0.55, -r * 0.05), b + Vector2(-r * 0.75, r * 0.02), b + Vector2(-r * 0.35, r * 0.12), b + Vector2(-r * 0.12, r * 0.32), b + Vector2(0, r * 0.45), b + Vector2(r * 0.12, r * 0.32), b + Vector2(r * 0.35, r * 0.12), b + Vector2(r * 0.75, r * 0.02), b + Vector2(r * 0.55, -r * 0.05), b + Vector2(r * 0.82, -r * 0.3), b + Vector2(r * 0.3, -r * 0.2)])
	_fill(ci, wing, W)
	ci.draw_circle(b + Vector2(0, -r * 0.05), r * 0.14, W)
	ci.draw_circle(b + Vector2(r * 0.04, -r * 0.07), r * 0.04, shade)
	_fill(ci, PackedVector2Array([c + Vector2(r * 0.08, r * 0.3), c + Vector2(-r * 0.2, r * 0.58), c + Vector2(r * 0.0, r * 0.58), c + Vector2(-r * 0.12, r * 0.85), c + Vector2(r * 0.24, r * 0.5), c + Vector2(r * 0.04, r * 0.5), c + Vector2(r * 0.18, r * 0.3)]), W)


## Xingqiu: a raindrop crossed by a slender blade.
static func _xingqiu(ci: CanvasItem, c: Vector2, r: float, shade: Color) -> void:
	var dc := c + Vector2(-r * 0.05, r * 0.2)
	var drop := PackedVector2Array([dc + Vector2(0, -r * 0.82)])
	for k in 25:
		var a := -PI * 0.15 + float(k) / 24.0 * PI * 1.3
		drop.append(dc + Vector2(cos(a), sin(a)) * r * 0.45)
	_fill(ci, drop, W)
	ci.draw_arc(dc + Vector2(-r * 0.12, r * 0.05), r * 0.22, PI * 0.6, PI * 1.1, 8, shade, maxf(1.0, r * 0.06))
	var s0 := c + Vector2(-r * 0.75, r * 0.7)
	var s1 := c + Vector2(r * 0.75, -r * 0.72)
	ci.draw_line(s0, s1, shade, maxf(3.0, r * 0.16))
	ci.draw_line(s0, s1, W, maxf(1.5, r * 0.08))
	var g := s0.lerp(s1, 0.2)
	var n := (s1 - s0).normalized().orthogonal()
	ci.draw_line(g - n * r * 0.18, g + n * r * 0.18, W, maxf(2.0, r * 0.1))


## Nahida: a sprout rising from a seed of wisdom.
static func _nahida(ci: CanvasItem, c: Vector2, r: float, shade: Color) -> void:
	var base := c + Vector2(0, r * 0.45)
	ci.draw_arc(base, r * 0.32, PI, TAU, 12, W, maxf(1.5, r * 0.08))
	ci.draw_line(base, c + Vector2(0, -r * 0.25), W, maxf(1.5, r * 0.09))
	_fill(ci, _leaf(c + Vector2(0, -r * 0.05), c + Vector2(-r * 0.62, -r * 0.55), r * 0.24, 0.0), W)
	_fill(ci, _leaf(c + Vector2(0, -r * 0.2), c + Vector2(r * 0.58, -r * 0.7), r * 0.22, 0.0), W)
	ci.draw_line(c + Vector2(0, -r * 0.05), c + Vector2(-r * 0.45, -r * 0.42), shade, maxf(1.0, r * 0.04))
	ci.draw_line(c + Vector2(0, -r * 0.2), c + Vector2(r * 0.42, -r * 0.55), shade, maxf(1.0, r * 0.04))
	ci.draw_circle(c + Vector2(0, -r * 0.32), r * 0.11, W)


## Duo: two linked rings.
static func _duo(ci: CanvasItem, c: Vector2, r: float) -> void:
	var w := maxf(2.0, r * 0.14)
	ci.draw_arc(c + Vector2(-r * 0.25, 0), r * 0.42, 0.0, TAU, 24, W, w)
	ci.draw_arc(c + Vector2(r * 0.25, 0), r * 0.42, 0.0, TAU, 24, Color(1, 1, 1, 0.85), w)
	ci.draw_arc(c + Vector2(-r * 0.25, 0), r * 0.42, -0.6, 0.6, 8, W, w)
	_star4(ci, c + Vector2(0, -r * 0.62), r * 0.2, r * 0.06, W)


# --- helpers -----------------------------------------------------------------

## Filled polygon that never trips the triangulator (falls back to the hull).
static func _fill(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	if pts.size() < 3:
		return
	if Geometry2D.triangulate_polygon(pts).is_empty():
		pts = Geometry2D.convex_hull(pts)
	ci.draw_colored_polygon(pts, col)


static func _sword(ci: CanvasItem, c: Vector2, r: float, w: float) -> void:
	var tip := c + Vector2(r * 0.75, -r * 0.75)
	var hilt := c + Vector2(-r * 0.45, r * 0.45)
	ci.draw_line(hilt, tip, W, w * 1.2)
	var n := (tip - hilt).normalized().orthogonal()
	ci.draw_line(hilt - n * r * 0.32, hilt + n * r * 0.32, W, w)
	ci.draw_line(hilt, hilt + (hilt - tip).normalized() * r * 0.35, W, w)


static func _star4(ci: CanvasItem, c: Vector2, r: float, inner: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 8:
		var a := -PI / 2.0 + float(k) * PI / 4.0
		pts.append(c + Vector2.from_angle(a) * (r if k % 2 == 0 else inner))
	_fill(ci, pts, col)


## Leaf / feather outline from a to b with the given half-width.
static func _leaf(a: Vector2, b: Vector2, width: float, curl: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var d := b - a
	var n := d.normalized().orthogonal()
	var steps := 12
	for k in steps + 1:
		var t := float(k) / float(steps)
		pts.append(a + d * t + n * (sin(t * PI) * width + sin(t * PI * 2.0) * width * curl))
	for k in range(steps - 1, 0, -1):
		var t := float(k) / float(steps)
		pts.append(a + d * t - n * (sin(t * PI) * width * 0.8 - sin(t * PI * 2.0) * width * curl))
	return pts


static func _flame(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 13:
		var a := PI * 0.15 + float(k) / 12.0 * PI * 0.7
		pts.append(c + Vector2(cos(a), sin(a)) * r * 0.55 + Vector2(0, r * 0.05))
	pts.append(c + Vector2(-r * 0.55, -r * 0.2))
	pts.append(c + Vector2(-r * 0.3, -r * 0.1))
	pts.append(c + Vector2(-r * 0.25, -r * 0.55))
	pts.append(c + Vector2(-r * 0.02, -r * 0.3))
	pts.append(c + Vector2(r * 0.12, -r * 0.95))
	pts.append(c + Vector2(r * 0.32, -r * 0.35))
	pts.append(c + Vector2(r * 0.45, -r * 0.5))
	pts.append(c + Vector2(r * 0.55, -r * 0.05))
	return _ccw_fix(pts)


static func _ccw_fix(pts: PackedVector2Array) -> PackedVector2Array:
	if Geometry2D.triangulate_polygon(pts).is_empty():
		return Geometry2D.convex_hull(pts)
	return pts
