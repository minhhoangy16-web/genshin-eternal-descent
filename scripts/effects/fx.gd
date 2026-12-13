extends Node2D
## Lightweight procedural effect that frees itself when finished.
## kinds: "spark", "ring", "swirl", "burst", "puff", "bolt" (uses `to`),
## "shards" (ice shatter), "flame", "petals" (Dendro bloom).
## Spawn through GameState.fx(kind, position, color, radius, life).

var kind := "spark"
var color := Color.WHITE
var radius := 40.0
var life := 0.3
var t := 0.0
var _angles: Array = []
var _rot := 0.0
var to := Vector2.ZERO  # "bolt": end point relative to the start
var _jitter: Array = []


func _ready() -> void:
	_rot = randf() * TAU
	for i in 7:
		_angles.append(randf() * TAU)
	for i in 6:
		_jitter.append(randf_range(-1.0, 1.0))


func _process(delta: float) -> void:
	t += delta
	if t >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := clampf(t / life, 0.0, 1.0)
	var inv := 1.0 - k
	match kind:
		"spark":
			for a in _angles:
				var dir := Vector2.from_angle(a)
				var r0 := radius * (0.2 + k)
				var r1 := r0 + radius * 0.6 * inv
				draw_line(dir * r0, dir * r1, Color(color, inv), 4.0 * inv + 1.0)
			if inv > 0.05:
				draw_circle(Vector2.ZERO, radius * 0.35 * inv, Color(1, 1, 1, 0.9 * inv))
		"ring":
			draw_arc(Vector2.ZERO, radius * (0.3 + 0.7 * k), 0.0, TAU, 48, Color(color, inv), 7.0 * inv + 1.0)
		"swirl":
			if inv > 0.05:
				draw_circle(Vector2.ZERO, radius * (0.4 + 0.6 * k), Color(color, 0.15 * inv))
			for i in 3:
				var a0 := _rot + k * 5.0 + float(i) * TAU / 3.0
				draw_arc(Vector2.ZERO, radius * (0.35 + 0.65 * k), a0, a0 + 2.0, 24, Color(color, 0.9 * inv), 8.0 * inv + 2.0)
		"burst":
			draw_circle(Vector2.ZERO, radius * (0.4 + 0.6 * k), Color(color, 0.45 * inv))
			draw_arc(Vector2.ZERO, radius * (0.4 + 0.6 * k), 0.0, TAU, 40, Color(color.lightened(0.3), inv), 4.0)
		"puff":
			for i in 5:
				var a := _rot + float(i) * TAU / 5.0
				var p := Vector2.from_angle(a) * radius * (0.3 + 0.7 * k)
				p.y *= 0.5
				var pr := radius * 0.35 * inv + 1.0
				draw_circle(p, pr, Color(color, 0.45 * inv))
		"bolt":
			var n := _jitter.size()
			var perp := to.orthogonal().normalized()
			var pts := PackedVector2Array([Vector2.ZERO])
			for i in n:
				var f := float(i + 1) / float(n + 1)
				pts.append(to * f + perp * float(_jitter[i]) * 16.0 * (0.4 + inv))
			pts.append(to)
			draw_polyline(pts, Color(color, 0.45 * inv), 9.0 * inv + 2.0)
			draw_polyline(pts, Color(1, 1, 1, inv), 2.5)
		"shards":
			for a in _angles:
				var dir := Vector2.from_angle(a)
				var p0 := dir * radius * (0.15 + 0.85 * k)
				var side := dir.orthogonal() * 6.0 * inv
				Art.poly(self, PackedVector2Array([p0 + dir * 14.0 * inv, p0 + side, p0 - dir * 6.0, p0 - side]), Color(color, inv))
		"flame":
			for i in 5:
				var a := _rot + float(i) * TAU / 5.0
				var p := Vector2.from_angle(a) * radius * 0.4 * (0.5 + k)
				p.y -= radius * 0.8 * k
				draw_circle(p, radius * 0.3 * inv + 2.0, Color(color, 0.6 * inv))
				draw_circle(p, radius * 0.14 * inv + 1.0, Color(1.0, 0.95, 0.6, 0.8 * inv))
		"petals":
			for i in 7:
				var a := _rot + float(i) * TAU / 7.0 + k * 1.5
				var p := Vector2.from_angle(a) * radius * (0.2 + 0.8 * k)
				var d := Vector2.from_angle(a + 0.8) * 9.0 * inv
				Art.poly(self, PackedVector2Array([p - d, p + d.orthogonal() * 0.6, p + d, p - d.orthogonal() * 0.6]), Color(color, 0.9 * inv))
