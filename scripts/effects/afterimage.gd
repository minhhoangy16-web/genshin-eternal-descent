extends Node2D
## Fading dash afterimage of the Traveler.

var params: Dictionary = {}
var life := 0.22
var _t := 0.0


func _ready() -> void:
	modulate = Color(0.55, 1.0, 0.9, 0.55)


func _process(delta: float) -> void:
	_t += delta
	modulate.a = 0.55 * (1.0 - _t / life)
	if _t >= life:
		queue_free()


func _draw() -> void:
	# Sprite mode (Milestone 6 debug switch): copy the current painted frame.
	if params.get("sprite", false) and AetherSprite.draw_body(self, params):
		return
	AetherArt.draw_body(self, params)
