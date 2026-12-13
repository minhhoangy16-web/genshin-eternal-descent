extends Node2D
## Child drawing layer of the Traveler, used only while sprite rendering is on
## (AetherSprite debug switch). Child nodes draw on top of the player's own
## _draw(), so the order becomes:
##   player._draw()  - ground shadow, charge ring
##   CHARACTER layer - weapon behind, body, weapon in front (hit-flash shader)
##   FRONT_FX layer  - swing trails, charging effects, debug label
## With the switch OFF these layers draw nothing and the player draws
## everything itself, exactly as before.

enum Kind { CHARACTER, FRONT_FX }

var player: Node = null
var kind: int = Kind.CHARACTER


func _draw() -> void:
	if is_instance_valid(player) and AetherSprite.active():
		player.draw_layer(self, kind)
