extends Node2D
## Mondstadt plaza ground and scenery for the hub, drawn procedurally.
## Decorations grow with progression (set by hub.gd before adding):
##   lanterns_lit  lit lanterns (descents started, max 6)
##   flowers       Cecilia flower clusters (upgrade ranks bought)
##   banners       Knights' banners by the statue (Maguu Kenki defeated)
##   trophy        Kenki's mask on the guild board
##   library_lit   Lisa's corner glows (archives unlocked)

var bounds := Rect2(-1000, -640, 2000, 1220)
var lanterns_lit := 0
var flowers := 0
var banners := false
var trophy := false
var library_lit := false
var _t := 0.0

const LANTERNS := [Vector2(-420, -120), Vector2(420, -120), Vector2(-480, 300), Vector2(480, 300), Vector2(-260, 470), Vector2(260, 470)]


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var b := bounds
	# grass
	draw_rect(b.grow(400.0), Color(0.3, 0.46, 0.3))
	for i in 160:
		var x := b.position.x + fmod(float(i) * 173.3, b.size.x)
		var y := b.position.y + fmod(float(i) * 97.7, b.size.y)
		draw_line(Vector2(x, y), Vector2(x + 4, y - 10), Color(0.38, 0.56, 0.34), 2.0)
	# plaza (cobblestone ellipse) and paths
	draw_set_transform(Vector2(0, 40), 0.0, Vector2(1.0, 0.62))
	draw_circle(Vector2.ZERO, 760.0, Color(0.62, 0.6, 0.56))
	draw_circle(Vector2.ZERO, 740.0, Color(0.7, 0.68, 0.63))
	for r in [200.0, 380.0, 560.0]:
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 72, Color(0.6, 0.58, 0.53), 3.0)
	for i in 24:
		var a := float(i) * TAU / 24.0
		draw_line(Vector2.from_angle(a) * 200.0, Vector2.from_angle(a) * 740.0, Color(0.62, 0.6, 0.55), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# houses along the north edge
	for i in 8:
		var x := b.position.x + 60.0 + float(i) * 250.0
		var y := b.position.y + 10.0
		var w := 200.0
		Art.poly_o(self, PackedVector2Array([Vector2(x, y + 120), Vector2(x + w, y + 120), Vector2(x + w, y + 30), Vector2(x, y + 30)]), Color(0.93, 0.9, 0.82), 2.5)
		var roof: Color = Color(0.78, 0.36, 0.25) if i % 2 == 0 else Color(0.3, 0.42, 0.62)
		Art.poly_o(self, PackedVector2Array([Vector2(x - 14, y + 34), Vector2(x + w + 14, y + 34), Vector2(x + w * 0.5, y - 40)]), roof, 2.5)
		draw_line(Vector2(x, y + 70), Vector2(x + w, y + 70), Color(0.45, 0.3, 0.2), 4.0)
		draw_rect(Rect2(x + 30, y + 80, 30, 30), Color(0.95, 0.85, 0.5, 0.8) if i % 3 == 0 else Color(0.35, 0.45, 0.55))
		draw_rect(Rect2(x + w - 70, y + 70, 36, 50), Color(0.42, 0.28, 0.2))
	# windmill (west)
	var wm := Vector2(b.position.x + 120, b.position.y + 300)
	Art.poly_o(self, PackedVector2Array([wm + Vector2(-30, 120), wm + Vector2(30, 120), wm + Vector2(18, -40), wm + Vector2(-18, -40)]), Color(0.9, 0.86, 0.76), 2.5)
	for k in 4:
		var a2 := _t * 0.6 + float(k) * PI * 0.5
		var tip := wm + Vector2(0, -40) + Vector2.from_angle(a2) * 110.0
		draw_line(wm + Vector2(0, -40), tip, Color(0.5, 0.36, 0.26), 6.0)
		Art.poly(self, PackedVector2Array([wm + Vector2(0, -40) + Vector2.from_angle(a2) * 30.0, tip, tip + Vector2.from_angle(a2 + 1.4) * 26.0]), Color(0.95, 0.93, 0.88, 0.9))
	# fountain
	var f := Vector2(0, 140)
	draw_set_transform(f, 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, 120.0, Color(0.55, 0.56, 0.6))
	draw_circle(Vector2.ZERO, 104.0, Color(0.35, 0.6, 0.85))
	for i in 3:
		var k2 := fmod(_t * 0.5 + float(i) / 3.0, 1.0)
		draw_arc(Vector2.ZERO, 100.0 * k2, 0.0, TAU, 40, Color(1, 1, 1, 0.4 * (1.0 - k2)), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Art.poly_o(self, PackedVector2Array([f + Vector2(-12, 0), f + Vector2(12, 0), f + Vector2(8, -60), f + Vector2(-8, -60)]), Color(0.75, 0.77, 0.82), 2.0)
	for i in 6:
		var a3 := float(i) * TAU / 6.0 + _t
		draw_circle(f + Vector2(0, -60) + Vector2(cos(a3) * 20.0, -10.0 + absf(sin(_t * 3.0 + float(i))) * 14.0), 3.0, Color(0.75, 0.9, 1.0, 0.8))
	# guild desk + board (west)
	var g := Vector2(-680, -230)
	Art.poly_o(self, PackedVector2Array([g + Vector2(-90, 20), g + Vector2(90, 20), g + Vector2(90, -20), g + Vector2(-90, -20)]), Color(0.55, 0.38, 0.25), 2.5)
	Art.poly_o(self, PackedVector2Array([g + Vector2(-130, -110), g + Vector2(-30, -110), g + Vector2(-30, -200), g + Vector2(-130, -200)]), Color(0.62, 0.45, 0.3), 2.5)
	for k3 in 4:
		draw_rect(Rect2(g + Vector2(-122 + float(k3 % 2) * 46, -192 + floorf(float(k3) / 2.0) * 40), Vector2(36, 30)), Color(0.95, 0.92, 0.82))
	if trophy:
		var m := g + Vector2(40, -150)
		Art.ellipse_o(self, m, 22.0, 24.0, Color(0.86, 0.2, 0.18), 2.0)
		Art.poly(self, PackedVector2Array([m + Vector2(-10, -18), m + Vector2(-20, -40), m + Vector2(-2, -22)]), Color(0.95, 0.9, 0.8))
		Art.poly(self, PackedVector2Array([m + Vector2(10, -18), m + Vector2(20, -40), m + Vector2(2, -22)]), Color(0.95, 0.9, 0.8))
	# Lisa's reading corner (south-west)
	var l := Vector2(-720, 200)
	for k4 in 2:
		var x2 := l.x - 120.0 + float(k4) * 110.0
		Art.poly_o(self, PackedVector2Array([Vector2(x2, l.y - 40), Vector2(x2 + 90, l.y - 40), Vector2(x2 + 90, l.y - 200), Vector2(x2, l.y - 200)]), Color(0.45, 0.3, 0.22), 2.5)
		for row in 3:
			for bk in 5:
				var bc: Color = [Color(0.6, 0.3, 0.6), Color(0.3, 0.45, 0.7), Color(0.75, 0.6, 0.3), Color(0.4, 0.6, 0.4)][(bk + row + k4) % 4]
				draw_rect(Rect2(x2 + 8 + float(bk) * 15.0, l.y - 190 + float(row) * 50.0, 12, 40), bc)
	if library_lit:
		draw_circle(l + Vector2(-20, -120), 140.0, Color(0.75, 0.55, 1.0, 0.1 + 0.05 * sin(_t * 2.0)))
	# training grounds (south-east)
	var tg := Vector2(760, 230)
	for k5 in 2:
		var d := tg + Vector2(float(k5) * 90.0 - 40.0, 0)
		draw_line(d, d + Vector2(0, -80), Color(0.5, 0.35, 0.22), 6.0)
		Art.ellipse_o(self, d + Vector2(0, -90), 24.0, 28.0, Color(0.85, 0.75, 0.55), 2.0)
		draw_circle(d + Vector2(0, -90), 10.0, Color(0.8, 0.25, 0.2))
	# lanterns
	for i in LANTERNS.size():
		var p: Vector2 = LANTERNS[i]
		draw_line(p, p + Vector2(0, -90), Color(0.25, 0.22, 0.22), 5.0)
		var lit := i < lanterns_lit
		if lit:
			draw_circle(p + Vector2(0, -98), 34.0, Color(1.0, 0.8, 0.4, 0.16 + 0.05 * sin(_t * 3.0 + float(i))))
		Art.poly_o(self, PackedVector2Array([p + Vector2(-10, -110), p + Vector2(10, -110), p + Vector2(12, -88), p + Vector2(-12, -88)]), Color(1.0, 0.85, 0.45) if lit else Color(0.4, 0.38, 0.36), 2.0)
	# Cecilia flowers (one cluster per upgrade rank)
	for i in mini(flowers, 30):
		var a4 := float(i) * 2.399
		var r2 := 620.0 + fmod(float(i) * 37.0, 90.0)
		var p2 := Vector2(cos(a4) * r2, 40.0 + sin(a4) * r2 * 0.62)
		for pe in 3:
			draw_circle(p2 + Vector2(float(pe) * 7.0 - 7.0, -4.0 * float(pe % 2)), 4.0, Color(0.97, 0.97, 1.0))
		draw_circle(p2, 2.0, Color(1.0, 0.85, 0.4))
	# Knights of Favonius banners by the statue
	if banners:
		for s in [-1.0, 1.0]:
			var bp := Vector2(200.0 * s, -360)
			draw_line(bp, bp + Vector2(0, -200), Color(0.3, 0.25, 0.2), 5.0)
			var sway := sin(_t * 1.5) * 6.0
			Art.poly_o(self, PackedVector2Array([bp + Vector2(0, -196), bp + Vector2(56, -196), bp + Vector2(56 + sway, -100), bp + Vector2(28 + sway, -116), bp + Vector2(0 + sway, -100)]), Color(0.25, 0.4, 0.75), 2.0)
			draw_circle(bp + Vector2(28 + sway * 0.5, -160), 12.0, Color(0.95, 0.85, 0.5))
