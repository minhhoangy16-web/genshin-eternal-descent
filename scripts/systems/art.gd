class_name Art
extends RefCounted
## Small procedural drawing helpers shared by all placeholder art.
## Every helper must be called from inside the target CanvasItem's _draw().

const OUTLINE := Color(0.07, 0.06, 0.1, 1.0)


static func ellipse_points(c: Vector2, rx: float, ry: float, seg: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in seg:
		var a := TAU * float(i) / float(seg)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, seg: int = 20) -> void:
	if rx < 0.5 or ry < 0.5:
		return
	ci.draw_colored_polygon(ellipse_points(c, rx, ry, seg), col)


## Ellipse with a dark outline (gives the "inked" anime look).
static func ellipse_o(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, w: float = 2.5) -> void:
	ellipse(ci, c, rx + w, ry + w, Color(OUTLINE, col.a))
	ellipse(ci, c, rx, ry, col)


static func poly(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	ci.draw_colored_polygon(pts, col)


## Filled polygon with a dark outline.
static func poly_o(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float = 2.5) -> void:
	ci.draw_colored_polygon(pts, col)
	var closed := pts.duplicate()
	closed.append(pts[0])
	ci.draw_polyline(closed, Color(OUTLINE, col.a), w, true)


static func shadow(ci: CanvasItem, c: Vector2, rx: float, alpha: float = 0.32) -> void:
	ellipse(ci, c, rx, rx * 0.38, Color(0.0, 0.0, 0.0, alpha))
