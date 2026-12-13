extends StaticBody2D
## Broken Mondstadt column. Blocks movement and enemy projectiles.

var radius := 30.0
var height := 120.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	cs.shape = shape
	add_child(cs)


func _draw() -> void:
	var stone := Color(0.64, 0.66, 0.69)
	var dark := Color(0.45, 0.47, 0.51)
	var w := radius * 0.85
	Art.shadow(self, Vector2(8, 2), radius * 1.6, 0.35)
	Art.ellipse_o(self, Vector2(0, -4), radius + 9.0, (radius + 9.0) * 0.45, dark)
	Art.poly_o(self, PackedVector2Array([
		Vector2(-w, -6), Vector2(-w, -height), Vector2(-w * 0.4, -height - 10.0),
		Vector2(0, -height + 4.0), Vector2(w * 0.5, -height - 6.0),
		Vector2(w, -height + 12.0), Vector2(w, -6)]), stone)
	# Shading and fluting
	Art.poly(self, PackedVector2Array([
		Vector2(w * 0.35, -8), Vector2(w * 0.35, -height + 2.0),
		Vector2(w - 1.0, -height + 13.0), Vector2(w - 1.0, -8)]), Color(0, 0, 0, 0.14))
	for fx in [-0.5, 0.0, 0.5]:
		var x: float = w * fx
		draw_line(Vector2(x, -12), Vector2(x, -height + 14.0), Color(0.3, 0.32, 0.36, 0.5), 2.0)
	# Glowing Anemo rune
	var rune := Vector2(0, -height * 0.55)
	draw_circle(rune, 13.0, Color(0.45, 1.0, 0.8, 0.15))
	draw_arc(rune, 8.0, 0.3, 5.2, 16, Color(0.45, 1.0, 0.8, 0.85), 2.5)
	# Moss
	Art.ellipse(self, Vector2(-w * 0.5, -22), 10.0, 6.0, Color(0.33, 0.55, 0.3, 0.8))
	Art.ellipse(self, Vector2(w * 0.4, -height + 18.0), 8.0, 5.0, Color(0.33, 0.55, 0.3, 0.7))
