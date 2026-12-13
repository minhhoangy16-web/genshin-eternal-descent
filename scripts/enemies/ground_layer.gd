extends Node2D
## Child of every enemy, drawn below characters (z_index -5) so attack
## telegraphs and summon circles appear on the floor.

var host = null


func _ready() -> void:
	z_index = -5


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if is_instance_valid(host):
		host.draw_ground(self)
