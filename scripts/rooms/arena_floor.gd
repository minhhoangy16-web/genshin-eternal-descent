extends Node2D
## Static procedural floor and walls for a Mondstadt ruin chamber.
## Drawn once (Godot caches the result until queue_redraw()).

var bounds := Rect2(-1000, -620, 2000, 1240)

const TEAL := Color(0.45, 1.0, 0.8)
const GOLD := Color(0.86, 0.72, 0.42)


func _ready() -> void:
	z_index = -10


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261120
	var b := bounds

	# Outer void and grass
	draw_rect(b.grow(700.0), Color(0.05, 0.08, 0.1))
	draw_rect(b.grow(130.0), Color(0.2, 0.34, 0.23))

	# Grout base then stone tiles
	draw_rect(b, Color(0.2, 0.22, 0.26))
	var ts := 80.0
	var cols := ceili(b.size.x / ts)
	var rows := ceili(b.size.y / ts)
	for cx in cols:
		for cy in rows:
			var r := Rect2(b.position.x + cx * ts + 2.0, b.position.y + cy * ts + 2.0, ts - 4.0, ts - 4.0)
			r = r.intersection(b)
			if r.size.x < 2.0 or r.size.y < 2.0:
				continue
			var v := rng.randf_range(-0.035, 0.035)
			var base := Color(0.47 + v, 0.5 + v, 0.53 + v)
			if (cx + cy) % 2 == 0:
				base = base.darkened(0.03)
			if rng.randf() < 0.07:
				base = base.darkened(0.15)
			draw_rect(r, base)
			draw_rect(Rect2(r.position, Vector2(r.size.x, 4.0)), base.lightened(0.1))
			draw_rect(Rect2(r.position.x, r.end.y - 4.0, r.size.x, 4.0), base.darkened(0.12))
			if rng.randf() < 0.14:
				var a := r.position + Vector2(rng.randf_range(10.0, 60.0), rng.randf_range(10.0, 40.0))
				var crack := PackedVector2Array([a, a + Vector2(rng.randf_range(-16.0, 16.0), rng.randf_range(8.0, 18.0)), a + Vector2(rng.randf_range(-18.0, 18.0), rng.randf_range(22.0, 34.0))])
				draw_polyline(crack, base.darkened(0.4), 1.5)
			if rng.randf() < 0.12:
				var mp := r.position + Vector2(rng.randf_range(15.0, 65.0), rng.randf_range(15.0, 65.0))
				Art.ellipse(self, mp, rng.randf_range(10.0, 22.0), rng.randf_range(6.0, 12.0), Color(0.35, 0.55, 0.3, 0.45))

	_draw_dais(b.get_center())
	_draw_walls(b, rng)
	_draw_plants(b, rng)


## Central wind sigil — the domain's anchor point.
func _draw_dais(c: Vector2) -> void:
	draw_circle(c, 250.0, Color(0.33, 0.39, 0.44))
	draw_circle(c, 236.0, Color(0.4, 0.46, 0.5))
	draw_arc(c, 250.0, 0.0, TAU, 96, GOLD, 4.0)
	draw_arc(c, 205.0, 0.0, TAU, 96, Color(TEAL, 0.35), 3.0)
	for i in 3:
		var a0 := float(i) * TAU / 3.0
		draw_arc(c + Vector2.from_angle(a0) * 60.0, 72.0, a0 + 0.5, a0 + 3.3, 32, Color(TEAL, 0.38), 7.0)
	for i in 16:
		var a := float(i) * TAU / 16.0
		var p := c + Vector2.from_angle(a) * 222.0
		draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Color(GOLD, 0.7))
	draw_circle(c, 28.0, Color(TEAL, 0.22))
	draw_circle(c, 10.0, Color(1, 1, 1, 0.35))


func _draw_walls(b: Rect2, rng: RandomNumberGenerator) -> void:
	# Back (north) wall face — sells the angled 3/4 perspective.
	var wall_h := 160.0
	var top := Rect2(b.position.x - 130.0, b.position.y - wall_h, b.size.x + 260.0, wall_h)
	draw_rect(top, Color(0.3, 0.32, 0.38))
	var brick_h := 32.0
	var row := 0
	var y := top.position.y
	while y < top.end.y - 1.0:
		var x: float = top.position.x - (40.0 if row % 2 == 1 else 0.0)
		while x < top.end.x:
			var v := rng.randf_range(-0.04, 0.04)
			var bc := Color(0.4 + v, 0.42 + v, 0.48 + v)
			var br := Rect2(x + 2.0, y + 2.0, 76.0, brick_h - 4.0).intersection(top)
			if br.size.x > 1.0 and br.size.y > 1.0:
				draw_rect(br, bc)
				draw_rect(Rect2(br.position, Vector2(br.size.x, 3.0)), bc.lightened(0.12))
			x += 80.0
		y += brick_h
		row += 1
	# Wall cap
	draw_rect(Rect2(top.position.x, top.position.y - 18.0, top.size.x, 20.0), Color(0.58, 0.6, 0.64))
	draw_rect(Rect2(top.position.x, top.position.y - 18.0, top.size.x, 4.0), Color(0.75, 0.77, 0.8))
	# Mondstadt banners and wind lanterns
	var bx := b.position.x + 120.0
	var i := 0
	while bx < b.end.x - 60.0:
		if i % 2 == 0:
			_draw_banner(Vector2(bx, top.position.y + 8.0))
		else:
			_draw_lantern(Vector2(bx, top.position.y + 70.0))
		bx += 210.0
		i += 1
	# Contact shadow where wall meets floor
	draw_rect(Rect2(b.position.x, b.position.y, b.size.x, 30.0), Color(0, 0, 0, 0.28))

	# Side and front ledges
	var ledge := Color(0.27, 0.29, 0.34)
	draw_rect(Rect2(b.position.x - 130.0, b.position.y, 130.0, b.size.y + 70.0), ledge)
	draw_rect(Rect2(b.end.x, b.position.y, 130.0, b.size.y + 70.0), ledge)
	draw_rect(Rect2(b.position.x - 6.0, b.position.y, 6.0, b.size.y), Color(0.55, 0.57, 0.6))
	draw_rect(Rect2(b.end.x, b.position.y, 6.0, b.size.y), Color(0.55, 0.57, 0.6))
	draw_rect(Rect2(b.position.x - 130.0, b.end.y, b.size.x + 260.0, 70.0), Color(0.22, 0.24, 0.28))
	draw_rect(Rect2(b.position.x - 130.0, b.end.y, b.size.x + 260.0, 6.0), Color(0.55, 0.57, 0.6))


func _draw_banner(p: Vector2) -> void:
	var cloth := Color(0.17, 0.48, 0.56)
	Art.poly_o(self, PackedVector2Array([
		p + Vector2(-24, 0), p + Vector2(24, 0), p + Vector2(24, 96),
		p + Vector2(0, 116), p + Vector2(-24, 96)]), cloth, 2.0)
	draw_rect(Rect2(p + Vector2(-30, -6), Vector2(60, 7)), GOLD)
	draw_circle(p + Vector2(0, 46), 13.0, GOLD)
	draw_arc(p + Vector2(0, 46), 8.0, 0.4, 4.6, 16, cloth, 3.0)


func _draw_lantern(p: Vector2) -> void:
	draw_circle(p, 26.0, Color(TEAL, 0.12))
	draw_circle(p, 14.0, Color(TEAL, 0.25))
	draw_rect(Rect2(p + Vector2(-8, -10), Vector2(16, 20)), Color(0.82, 1.0, 0.92))
	draw_rect(Rect2(p + Vector2(-10, -13), Vector2(20, 4)), GOLD)
	draw_rect(Rect2(p + Vector2(-10, 10), Vector2(20, 4)), GOLD)


func _draw_plants(b: Rect2, rng: RandomNumberGenerator) -> void:
	# Grass tufts and small white Cecilia-like flowers along the floor edges.
	for i in 140:
		var side := rng.randi() % 3
		var p := Vector2.ZERO
		if side == 0:
			p = Vector2(rng.randf_range(b.position.x, b.end.x), b.position.y + rng.randf_range(32.0, 70.0))
		elif side == 1:
			p = Vector2(b.position.x + rng.randf_range(4.0, 50.0), rng.randf_range(b.position.y + 30.0, b.end.y))
		else:
			p = Vector2(b.end.x - rng.randf_range(4.0, 50.0), rng.randf_range(b.position.y + 30.0, b.end.y))
		var g := Color(0.32, 0.55 + rng.randf_range(-0.08, 0.08), 0.3)
		for k in 3:
			var off := float(k - 1) * 4.0
			Art.poly(self, PackedVector2Array([p + Vector2(off - 3.0, 0), p + Vector2(off + 3.0, 0), p + Vector2(off * 2.0, -rng.randf_range(8.0, 16.0))]), g)
		if rng.randf() < 0.18:
			var fp := p + Vector2(rng.randf_range(-8.0, 8.0), -10.0)
			for j in 4:
				draw_circle(fp + Vector2.from_angle(float(j) * TAU / 4.0) * 3.0, 2.6, Color(0.97, 0.97, 1.0))
			draw_circle(fp, 1.8, Color(1.0, 0.85, 0.4))
