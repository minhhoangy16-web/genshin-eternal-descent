extends Camera2D
## Smooth follow camera with mouse look-ahead and trauma-based screen shake.

var target: Node2D = null
var trauma := 0.0
var lookahead := 0.16


func _ready() -> void:
	add_to_group("game_camera")
	position_smoothing_enabled = true
	position_smoothing_speed = 7.0
	limit_smoothed = true
	zoom = Vector2(1.12, 1.12)
	make_current()


func add_trauma(amount: float) -> void:
	if not GameState.settings.get("screen_shake", true):
		return
	trauma = minf(trauma + amount, 1.0)


func _process(delta: float) -> void:
	if is_instance_valid(target):
		var look := (get_global_mouse_position() - target.global_position) * lookahead
		look = look.limit_length(140.0)
		global_position = target.global_position + Vector2(0, -30) + look
	trauma = maxf(trauma - delta * 2.0, 0.0)
	var s := trauma * trauma * 22.0
	offset = Vector2(randf_range(-s, s), randf_range(-s, s))
