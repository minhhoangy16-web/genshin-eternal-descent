extends Node2D
## Floating damage / reaction text. Spawn via GameState.damage_number().

var text := ""
var color := Color.WHITE
var font_size := 28
var life := 0.0
var vel := Vector2.ZERO


func _ready() -> void:
	vel = Vector2(randf_range(-40.0, 40.0), -170.0)


func _process(delta: float) -> void:
	life += delta
	position += vel * delta
	vel.y += 320.0 * delta
	vel.x *= 0.96
	modulate.a = clampf(1.6 - life * 1.7, 0.0, 1.0)
	var pop := 1.0 + maxf(0.0, 0.18 - life) * 2.5
	scale = Vector2(pop, pop)
	if life > 1.0:
		queue_free()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := Vector2(-w * 0.5, 0.0)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(0, 0, 0, 0.85))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
